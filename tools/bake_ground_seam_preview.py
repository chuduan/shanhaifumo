"""把现有「阶段背景 + 地面」按战斗场景的版式拼合，输出接缝对照图，供美术按图重画。

用法：
    python tools/bake_ground_seam_preview.py

背景按 1920×1080 铺满；地面按 `InGameSettings.ground_rect`（0,560,1920,520）缩放贴上去，
并加上与 `assets/shaders/ground_feather.gdshader` 相同的顶部羽化（默认 90px 线性、最顶边全透），
所以图里看到的就是「程序羽化之后」的效果——美术需要重画到接缝在羽化后也看不出横向断层的程度。

输出：docs/art_review/ground_seams/<地面名>.png（每张 1920×1080）
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
BATTLE_DIR = ROOT / "assets" / "textures" / "battle"
LEVELS_DIR = ROOT / "assets" / "textures" / "levels"
OUT_DIR = ROOT / "docs" / "art_review" / "ground_seams"

VIEW_W, VIEW_H = 1920, 1080
GROUND_RECT = (0, 560, 1920, 520)
FEATHER_HEIGHT = 90
FEATHER_CURVE = 1.0
FEATHER_MIN_ALPHA = 0.0
# 对照图只用于美术看接缝，压到 1600×900 的 JPEG（96 MB 的 PNG 会白吃仓库体积）。
PREVIEW_SIZE = (1600, 900)
JPEG_QUALITY = 88


def background_for(ground_name: str) -> Path:
    """battle_ground_1_5_field2.png → level1_5_field2_background.png。"""
    stem = ground_name[len("battle_ground_") : -len(".png")]
    return LEVELS_DIR / f"level{stem}_background.png"


def feather_ground(ground: Image.Image) -> Image.Image:
    """按 shader 的公式给顶部一段做 alpha 羽化。"""
    ground = ground.convert("RGBA")
    width, height = ground.size
    span = max(FEATHER_HEIGHT, 1)
    alpha = ground.getchannel("A")
    pixels = alpha.load()
    for y in range(min(height, span)):
        t = min(max(y / span, 0.0), 1.0)
        smooth = t * t * (3.0 - 2.0 * t)  # smoothstep
        edge = smooth ** FEATHER_CURVE
        factor = FEATHER_MIN_ALPHA + (1.0 - FEATHER_MIN_ALPHA) * edge
        for x in range(width):
            pixels[x, y] = int(pixels[x, y] * factor)
    ground.putalpha(alpha)
    return ground


def build_one(ground_path: Path) -> Path | None:
    background_path = background_for(ground_path.name)
    if not background_path.exists():
        print(f"跳过（缺背景）：{ground_path.name}")
        return None
    background = Image.open(background_path).convert("RGB").resize(
        (VIEW_W, VIEW_H), Image.LANCZOS
    )
    ground = Image.open(ground_path).convert("RGBA").resize(
        (GROUND_RECT[2], GROUND_RECT[3]), Image.LANCZOS
    )
    # 现状：地面原样贴上去（横向硬边在那里）。
    before = background.copy()
    before.paste(ground, (GROUND_RECT[0], GROUND_RECT[1]), ground)
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    before.resize(PREVIEW_SIZE, Image.LANCZOS).save(
        OUT_DIR / f"{ground_path.stem}_before.jpg", "JPEG", quality=JPEG_QUALITY
    )

    feathered = feather_ground(ground)
    canvas = background.copy()
    canvas.paste(feathered, (GROUND_RECT[0], GROUND_RECT[1]), feathered)
    canvas = canvas.convert("RGB")

    out_path = OUT_DIR / f"{ground_path.stem}_after.jpg"
    canvas.resize(PREVIEW_SIZE, Image.LANCZOS).save(out_path, "JPEG", quality=JPEG_QUALITY)
    return out_path


def main() -> None:
    grounds = sorted(BATTLE_DIR.glob("battle_ground_*.png"))
    made = 0
    for ground_path in grounds:
        if build_one(ground_path) is not None:
            made += 1
    print(f"已输出 {made} 张接缝对照图到 {OUT_DIR}")


if __name__ == "__main__":
    main()