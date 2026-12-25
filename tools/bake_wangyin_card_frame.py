"""把「网瘾少年卡面」原件处理成游戏用卡面：擦掉左上角烤死的耗电数字，再缩到 242×372。

为什么要擦：`CardView` 会在左上角圆圈里用 Label 动态画**当前耗电量**
（`CardSettings.battery_cost_rect`），贴图上再烤一个数字就会和它叠在一起。

做法：原点数「6」在 1024 空间里位于圆心约 (150,160)、半径约 105 的深蓝圆盘内。
按**同一半径上非白色像素的中位色**建一张径向色表，把圆盘内部重绘成色表，数字连同它的
白色辉光一起去掉；最外一圈发光环保留。最后 LANCZOS 缩到 `CardSettings.card_size`（242×372）。

用法：
    python tools/bake_wangyin_card_frame.py

输入（只读，不改原件）：
    山海伏魔录_素材原件/待加入/网瘾少年卡面.png
输出：
    assets/textures/cards/wangyin_cardframe_default.png   （242×372）
    <临时目录>/wangyin_cardframe_badge_preview.png        （4× 的圆圈检查图）
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT.parent / "山海伏魔录_素材原件" / "待加入" / "网瘾少年卡面.png"
SOURCE_ARCHIVED = ROOT.parent / "山海伏魔录_素材原件" / "已加入" / "网瘾少年卡面.png"
OUTPUT = ROOT / "assets" / "textures" / "cards" / "wangyin_cardframe_default.png"

# 源图规格与目标规格（目标必须等于 CardSettings.card_size，见 05_ui_hud/card.md）。
SOURCE_SIZE = (1024, 1536)
TARGET_SIZE = (242, 372)

# 左上角耗电圆圈（1024 空间实测）：圆心、外半径。
BADGE_CENTER = (150.0, 160.0)
BADGE_RADIUS = 105.0
# 圆盘内部重绘到外半径的这个比例为止；更外面是发光环，保留原样。
BADGE_FILL_RATIO = 0.94
# 与发光环的重叠带：从这里开始做 alpha 混回原图，避免出现硬边。
BADGE_BLEND_START = 0.86


def _is_near_white(rgb: tuple[int, int, int]) -> bool:
    r, g, b = rgb
    return min(r, g, b) > 190 and (max(r, g, b) - min(r, g, b)) < 40


def _build_radial_profile(img: Image.Image) -> dict[int, tuple[int, int, int]]:
    """按半径统计非白色像素的中位色（数字是白色，会被自动排除）。"""
    pixels = img.load()
    cx, cy = BADGE_CENTER
    radius = int(BADGE_RADIUS)
    buckets: dict[int, list[tuple[int, int, int]]] = {}
    for y in range(max(0, int(cy - radius)), int(cy + radius) + 1):
        for x in range(max(0, int(cx - radius)), int(cx + radius) + 1):
            dx = x - cx
            dy = y - cy
            dist = (dx * dx + dy * dy) ** 0.5
            if dist > radius * BADGE_FILL_RATIO:
                continue
            r, g, b, a = pixels[x, y]
            if a < 160:
                continue
            if _is_near_white((r, g, b)):
                continue
            buckets.setdefault(int(dist), []).append((r, g, b))

    profile: dict[int, tuple[int, int, int]] = {}
    last: tuple[int, int, int] | None = None
    for dist in range(radius + 1):
        samples = buckets.get(dist, [])
        if samples:
            samples.sort()
            mid = samples[len(samples) // 2]
            last = mid
            profile[dist] = mid
        elif last is not None:
            profile[dist] = last
    # 空桶补齐：向外沿用最近的已知色，再向内回填。
    known = sorted(profile)
    for dist in range(radius + 1):
        if dist in profile:
            continue
        below = [k for k in known if k < dist]
        profile[dist] = profile[below[-1]] if below else profile[known[0]]

    # 平滑：逐半径的中位色会有台阶，抹平成一层连续渐变（窗口约占半径的 12%）。
    window = max(int(radius * 0.12), 3)
    smoothed: dict[int, tuple[int, int, int]] = {}
    for dist in range(radius + 1):
        lo = max(0, dist - window)
        hi = min(radius, dist + window)
        values = [profile[i] for i in range(lo, hi + 1)]
        smoothed[dist] = tuple(
            int(sum(v[channel] for v in values) / len(values)) for channel in range(3)
        )
    return smoothed


def erase_badge_digit(img: Image.Image) -> Image.Image:
    """把圆盘内部重绘成径向色表；与发光环重叠的一带做 alpha 混回。"""
    img = img.convert("RGBA")
    profile = _build_radial_profile(img)
    src = img.copy()
    src_pixels = src.load()
    pixels = img.load()
    cx, cy = BADGE_CENTER
    radius = BADGE_RADIUS
    outer = radius * BADGE_FILL_RATIO
    blend_start = radius * BADGE_BLEND_START
    for y in range(max(0, int(cy - radius)), int(cy + radius) + 1):
        for x in range(max(0, int(cx - radius)), int(cx + radius) + 1):
            dx = x - cx
            dy = y - cy
            dist = (dx * dx + dy * dy) ** 0.5
            if dist > outer:
                continue
            fill = profile[int(dist)]
            base = src_pixels[x, y]
            if dist < blend_start:
                pixels[x, y] = (fill[0], fill[1], fill[2], base[3])
            else:
                t = (dist - blend_start) / max(outer - blend_start, 1.0)
                pixels[x, y] = (
                    int(fill[0] * (1 - t) + base[0] * t),
                    int(fill[1] * (1 - t) + base[1] * t),
                    int(fill[2] * (1 - t) + base[2] * t),
                    base[3],
                )
    # 一道很轻的模糊，抹掉径向色表的台阶感（只在圆盘内生效）。
    blurred = img.filter(ImageFilter.GaussianBlur(2.0))
    mask = Image.new("L", img.size, 0)
    mask_pixels = mask.load()
    for y in range(max(0, int(cy - radius)), int(cy + radius) + 1):
        for x in range(max(0, int(cx - radius)), int(cx + radius) + 1):
            dist = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
            if dist <= blend_start:
                mask_pixels[x, y] = 255
    img = Image.composite(blurred, img, mask)
    return img


def main() -> None:
    source = SOURCE if SOURCE.exists() else SOURCE_ARCHIVED
    if not source.exists():
        raise SystemExit(f"找不到素材原件：{SOURCE} / {SOURCE_ARCHIVED}")
    img = Image.open(source).convert("RGBA")
    if img.size != SOURCE_SIZE:
        raise SystemExit(f"素材尺寸变了（{img.size}），请重新量圆心/半径后再跑。")

    cleaned = erase_badge_digit(img)

    # 4× 圆圈检查图，方便肉眼确认数字没了、发光环还在。
    cx, cy = BADGE_CENTER
    pad = int(BADGE_RADIUS * 1.35)
    crop = cleaned.crop((int(cx - pad), int(cy - pad), int(cx + pad), int(cy + pad)))
    crop = crop.resize((crop.width * 2, crop.height * 2), Image.LANCZOS)
    tmp_preview = Path(__import__("tempfile").gettempdir()) / "wangyin_cardframe_badge_preview.png"
    crop.save(tmp_preview, "PNG")

    card = cleaned.resize(TARGET_SIZE, Image.LANCZOS)
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    card.save(OUTPUT, "PNG")

    print(f"卡面已写入：{OUTPUT}（{card.width}×{card.height}）")
    print(f"圆圈检查图：{tmp_preview}")


if __name__ == "__main__":
    main()