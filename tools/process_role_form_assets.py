"""把一念三态与无极三态卡面原图处理成游戏内贴图，并归档原件。

源目录：``../山海伏魔录_素材原件/待加入``（已归档的图也会在 ``已加入/角色三态`` 找到，
因此脚本可以重复运行）。输出：``assets/textures/roles/`` 与
``assets/textures/cards/``。白底只按“与画面边缘连通”的区域去除，内部高光/白瓣
保持不透明；只对实际带“豆包AI生成”水印的四张图清右下角背景区。
加 ``--cards-only`` 时只重出无极三态卡框（242×372，外侧白底透明），不动角色立绘。
"""

from __future__ import annotations

import csv
import json
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
SOURCE_ROOT = ROOT.parent / "山海伏魔录_素材原件"
PENDING_DIR = SOURCE_ROOT / "待加入"
ARCHIVED_DIR = SOURCE_ROOT / "已加入" / "角色三态"
ROLE_DIR = ROOT / "assets" / "textures" / "roles"
CARD_DIR = ROOT / "assets" / "textures" / "cards"
REPORT_PATH = ROOT / ".plan-mode" / "role_form_assets_report.json"
HASH_PATH = ROOT / ".plan-mode" / "source_hashes.csv"

# (输出路径, 输出尺寸, 处理类型, 水印清除区（原图像素；None 表示无水印）)
ROLE_SPECS = [
    {
        "source": "一念普通状态能量.png",
        "output": "roles/yinian_energy.png",
        "size": (512, 512),
        "kind": "icon",
        "watermark": (1230, 1420, 1536, 1536),
    },
    {
        "source": "一念神化状态能量1.png",
        "output": "roles/yinian_energy_god.png",
        "size": (512, 512),
        "kind": "icon",
        "watermark": (1230, 1420, 1536, 1536),
        # 神化球体外圈是生成图自带的白底光晕，硬抠后会留下不规则白边；
        # 先按半径淡出，再裁到球体重新充满 512 画布，只去掉白边、不缩小主图标。
        "radial_alpha_fade": (0.46, 0.50),
    },
    {
        "source": "一念神化状态能量2.png",
        "output": "roles/yinian_energy_god_orbit.png",
        "size": (256, 256),
        "kind": "icon",
        "watermark": None,
    },
    {
        "source": "一念魔化状态能量1.png",
        "output": "roles/yinian_energy_demon.png",
        "size": (512, 512),
        "kind": "icon",
        "watermark": (1640, 1915, 2048, 2048),
    },
    {
        "source": "一念魔化状态能量2.png",
        "output": "roles/yinian_energy_demon_orbit.png",
        "size": (256, 256),
        "kind": "icon",
        "watermark": (1630, 1900, 2048, 2048),
    },
    {
        "source": "一念-神化.png",
        "output": "roles/yinian_ingame_god.png",
        "size": (600, 1000),
        "kind": "form",
        "watermark": None,
        # 神化立绘的袈裟/光环很宽；按 3:5 画布显示时会显得人物偏小，
        # 这里居中裁到 alpha 高度的 70% 宽，人物放大且保留主要光环与袍摆。
        "crop_aspect": 0.70,
    },
    {
        "source": "一念-魔化.png",
        "output": "roles/yinian_ingame_demon.png",
        "size": (600, 1000),
        "kind": "form",
        "watermark": None,
        # 魔化立绘的火焰/袍摆横向很宽；同样居中裁到 70% 宽，避免人物缩成一小只。
        "crop_aspect": 0.70,
    },
]

CARD_SOURCE = "无极三态卡面-阴+阳+阴阳.png"
# 三联图的三块卡面范围：保留全部边框装饰，不居中裁切。
CARD_OUTPUTS = [
    ("cards/wuji_cardframe_yin.png", (8, 15, 504, 970)),
    ("cards/wuji_cardframe_yang.png", (520, 15, 1012, 970)),
    ("cards/wuji_cardframe_neutral.png", (1029, 15, 1526, 970)),
]
CARD_SIZE = (242, 372)

# 白底判定和抗锯齿过渡参数（源图像素尺度）。
WHITE_FLOOD_THRESHOLD = 28
ALPHA_FEATHER_RADIUS = 0.8
ALPHA_VISIBLE_CUTOFF = 8


def _find_source(name: str) -> Path:
    for directory in (PENDING_DIR, ARCHIVED_DIR):
        candidate = directory / name
        if candidate.is_file():
            return candidate
    raise FileNotFoundError("找不到源素材：%s（查过待加入与已加入/角色三态）" % name)


def _clear_watermark(image: Image.Image, box: tuple[int, int, int, int] | None) -> Image.Image:
    if box is None:
        return image
    cleared = image.copy()
    draw = ImageDraw.Draw(cleared)
    draw.rectangle(box, fill=(255, 255, 255))
    return cleared


def _marker_color(image: Image.Image) -> tuple[int, int, int]:
    data = np.asarray(image)
    for marker in ((255, 0, 255), (0, 255, 0), (255, 255, 0)):
        if not np.any(np.all(data[:, :, :3] == np.array(marker), axis=2)):
            return marker
    raise RuntimeError("无法找到未使用的泛洪标记色。")


def remove_outer_white(image: Image.Image) -> tuple[Image.Image, int]:
    """去除与画面边缘连通的白色背景，保留被前景包住的内部白色。

    用 PIL 的 floodfill（按颜色相近的连通区域），再从四个角和四边种子点出发，
    这样即使主体把背景切成多块也能清干净。最后只对 alpha 边缘做轻微羽化。
    """
    rgb = image.convert("RGB")
    work = rgb.copy()
    marker = _marker_color(rgb)
    width, height = rgb.size
    seeds = [(0, 0), (width - 1, 0), (0, height - 1), (width - 1, height - 1)]
    step = max(width, height) // 8
    for x in range(0, width, max(step, 1)):
        seeds.append((x, 0))
        seeds.append((x, height - 1))
    for y in range(0, height, max(step, 1)):
        seeds.append((0, y))
        seeds.append((width - 1, y))
    for seed in seeds:
        if work.getpixel(seed) != marker:
            ImageDraw.floodfill(work, seed, marker, thresh=WHITE_FLOOD_THRESHOLD)
    background = np.all(np.asarray(work) == np.array(marker), axis=2)
    alpha = np.where(background, 0, 255).astype(np.uint8)
    alpha_image = Image.fromarray(alpha, "L").filter(
        ImageFilter.GaussianBlur(ALPHA_FEATHER_RADIUS))
    rgba = Image.merge("RGBA", (*rgb.split(), alpha_image))
    return rgba, int(background.sum())


def _alpha_bbox(image: Image.Image, padding: int = 0) -> tuple[int, int, int, int]:
    alpha = np.asarray(image.getchannel("A"))
    ys, xs = np.where(alpha > ALPHA_VISIBLE_CUTOFF)
    if len(xs) == 0:
        raise RuntimeError("贴图处理失败：没有留下任何前景像素。")
    left = max(0, int(xs.min()) - padding)
    top = max(0, int(ys.min()) - padding)
    right = min(image.width, int(xs.max()) + 1 + padding)
    bottom = min(image.height, int(ys.max()) + 1 + padding)
    return left, top, right, bottom


def _radial_alpha_fade(image: Image.Image, start: float, end: float) -> Image.Image:
    """按归一化半径把 alpha 淡出；用于清掉主图标外圈不规则的生成图光晕。"""
    data = np.asarray(image.convert("RGBA")).astype(np.float32)
    height, width = data.shape[:2]
    yy, xx = np.mgrid[0:height, 0:width]
    radius = np.sqrt((xx - width / 2.0 + 0.5) ** 2
        + (yy - height / 2.0 + 0.5) ** 2) / (min(width, height) / 2.0)
    factor = np.clip((end - radius) / max(end - start, 1e-6), 0.0, 1.0)
    data[:, :, 3] *= factor
    return Image.fromarray(data.astype(np.uint8), "RGBA")


def _fit_transparent(image: Image.Image, size: tuple[int, int], kind: str,
        crop_aspect: float = 0.0) -> Image.Image:
    image = image.convert("RGBA")
    box = _alpha_bbox(image)
    cropped = image.crop(box)
    target_w, target_h = size
    if kind == "icon":
        # 图标保持方形居中，四周留一点透明余量，避免被圆形遮罩/轨道边缘切到。
        margin = 0.04 if target_w >= 512 else 0.06
        inner_w = max(1, round(target_w * (1.0 - margin * 2.0)))
        inner_h = max(1, round(target_h * (1.0 - margin * 2.0)))
    else:
        # 立绘按脚底对齐：底边不留透明边，否则会浮空；顶部/水平可留白。
        if crop_aspect > 0.0:
            desired_w = max(1, round(cropped.height * crop_aspect))
            if desired_w < cropped.width:
                left = max(0, (cropped.width - desired_w) // 2)
                cropped = cropped.crop(
                    (left, 0, min(cropped.width, left + desired_w), cropped.height))
        inner_w = target_w
        inner_h = target_h
    scale = min(inner_w / cropped.width, inner_h / cropped.height)
    new_size = (max(1, round(cropped.width * scale)),
        max(1, round(cropped.height * scale)))
    resized = cropped.resize(new_size, Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", size, (0, 0, 0, 0))
    if kind == "icon":
        x = round((target_w - new_size[0]) / 2.0)
        y = round((target_h - new_size[1]) / 2.0)
    else:
        x = round((target_w - new_size[0]) / 2.0)
        y = target_h - new_size[1]
    canvas.alpha_composite(resized, (max(0, x), max(0, y)))
    return canvas


def _save_png(image: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    if image.mode == "RGBA":
        image.save(path, format="PNG", optimize=True)
    else:
        image.convert("RGB").save(path, format="PNG", optimize=True)


def _append_hash(path_text: str, source_path: Path) -> None:
    import hashlib
    digest = hashlib.sha256(source_path.read_bytes()).hexdigest().upper()
    rows: list[dict[str, str]] = []
    if HASH_PATH.is_file():
        with HASH_PATH.open("r", encoding="utf-8-sig", newline="") as handle:
            rows = list(csv.DictReader(handle))
    rows = [row for row in rows if row.get("path") != path_text]
    rows.append({"path": path_text, "sha256": digest,
        "bytes": str(source_path.stat().st_size)})
    with HASH_PATH.open("w", encoding="utf-8", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=["path", "sha256", "bytes"])
        writer.writeheader()
        writer.writerows(rows)


def _archive_source(source: Path, report: dict) -> None:
    ARCHIVED_DIR.mkdir(parents=True, exist_ok=True)
    destination = ARCHIVED_DIR / source.name
    if source.parent == PENDING_DIR:
        shutil.move(str(source), str(destination))
    report["archived"] = str(destination)


def _process_role_asset(spec: dict) -> dict:
    source = _find_source(spec["source"])
    source_image = Image.open(source)
    cleared = _clear_watermark(source_image, spec["watermark"])
    rgba, removed = remove_outer_white(cleared)
    output = ROLE_DIR.parent / spec["output"]
    processed = _fit_transparent(rgba, spec["size"], spec["kind"],
        spec.get("crop_aspect", 0.0))
    fade = spec.get("radial_alpha_fade")
    if fade is not None:
        processed = _radial_alpha_fade(processed, float(fade[0]), float(fade[1]))
        processed = _fit_transparent(processed, spec["size"], spec["kind"],
            spec.get("crop_aspect", 0.0))
    _save_png(processed, output)
    alpha = processed.getchannel("A")
    report = {
        "source": str(source),
        "output": str(output.relative_to(ROOT)).replace("\\", "/"),
        "source_size": list(source_image.size),
        "output_size": list(processed.size),
        "background_pixels_removed": removed,
        "alpha_extrema": list(alpha.getextrema()),
        "watermark_cleared": spec["watermark"] is not None,
    }
    _archive_source(source, report)
    _append_hash("角色三态\\" + source.name, ARCHIVED_DIR / source.name)
    return report


def _process_card_sheet() -> list[dict]:
    source = _find_source(CARD_SOURCE)
    sheet = Image.open(source).convert("RGB")
    reports: list[dict] = []
    for output_name, box in CARD_OUTPUTS:
        cropped = sheet.crop(box)
        # 卡框外侧的白底与画面边缘连通；内部白色云纹被边框包住，不会受影响（决策 #288）。
        cleaned, removed = remove_outer_white(cropped)
        processed = cleaned.resize(CARD_SIZE, Image.Resampling.LANCZOS).convert("RGBA")
        output = CARD_DIR.parent / output_name
        _save_png(processed, output)
        reports.append({
            "source": str(source),
            "output": str(output.relative_to(ROOT)).replace("\\", "/"),
            "source_size": list(sheet.size),
            "crop_box": list(box),
            "output_size": list(processed.size),
            "background_pixels_removed": removed,
            "alpha_extrema": list(processed.getchannel("A").getextrema()),
        })
    _archive_source(source, reports[0])
    for report in reports:
        report["archived"] = reports[0]["archived"]
    _append_hash("角色三态\\" + source.name, ARCHIVED_DIR / source.name)
    return reports


def main() -> None:
    cards_only = "--cards-only" in sys.argv
    reports = [] if cards_only else [_process_role_asset(spec) for spec in ROLE_SPECS]
    reports.extend(_process_card_sheet())
    REPORT_PATH.parent.mkdir(parents=True, exist_ok=True)
    REPORT_PATH.write_text(json.dumps(reports, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8")
    for report in reports:
        print("%s <- %s | %s" % (report["output"],
            Path(report["source"]).name, report["output_size"]))
    print("PROCESSED %d; archived %s" % (len(reports),
        ARCHIVED_DIR.relative_to(SOURCE_ROOT)))
    print("REPORT %s" % REPORT_PATH)


if __name__ == "__main__":
    main()
