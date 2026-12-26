"""把「待加入/秘技图标」的 8 张原图处理成 512×512 圆形透明图标并归档原件。

用法（项目根目录）：
    python tools/process_ultimate_icons.py

处理规则：
- 普通图标：按与角落底色的差异找出圆形徽记的内容框，裁成正方形，再套抗锯齿圆形 alpha。
- 全服掉线断网重连.png：原图是含浏览器界面的截图，先按暗色区域定位圆形徽记并裁出，
  再套圆形 alpha。
- 输出写到 assets/textures/roles/；原件移动到工程外 已加入/秘技图标/。
"""

from __future__ import annotations

import json
import shutil
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SOURCE_DIR = ROOT.parent / "山海伏魔录_素材原件" / "待加入" / "秘技图标"
ARCHIVE_DIR = ROOT.parent / "山海伏魔录_素材原件" / "已加入" / "秘技图标"
OUTPUT_DIR = ROOT / "assets" / "textures" / "roles"
PREVIEW_PATH = ROOT / ".plan-mode" / "ultimate_icons_preview.png"
REPORT_PATH = ROOT / ".plan-mode" / "ultimate_icons_report.json"

TARGET_SIZE = 512
MASK_SUPERSAMPLE = 4
CONTENT_MARGIN = 6
DARK_THRESHOLD = 90

# 原图 → 输出文件名（无尽炁海沿用既有 yunlan_ultimate.png 路径）
MAPPING = {
    "九转轮回身.png": "yinian_jiushi.png",
    "云流绝炁.png": "yunliu_jueqi.png",
    "全服掉线断网重连.png": "wangyin_duanwang.png",
    "八卦归道.png": "baguaguidao.png",
    "净世无量劫.png": "yinian_jingshi_wuliangjie.png",
    "无尽炁海.png": "yunlan_ultimate.png",
    "罗刹焚世炎.png": "yinian_luocha.png",
    "阴阳倒转.png": "yinyang_daozhuan.png",
}

# 截图类原图：先按暗色圆形徽记定位，不走普通内容框。
SCREENSHOT_SOURCES = {"全服掉线断网重连.png"}


def _corner_background(image: Image.Image) -> tuple[int, int, int]:
    width, height = image.size
    corners = [
        image.getpixel((0, 0)),
        image.getpixel((width - 1, 0)),
        image.getpixel((0, height - 1)),
        image.getpixel((width - 1, height - 1)),
    ]
    channels = []
    for channel in range(3):
        values = sorted(int(color[channel]) for color in corners)
        channels.append(values[len(values) // 2])
    return tuple(channels)


def _crop_square(image: Image.Image, left: int, top: int, right: int, bottom: int) -> Image.Image:
    width, height = image.size
    side = max(right - left, bottom - top)
    side = min(side, width, height)
    center_x = (left + right) // 2
    center_y = (top + bottom) // 2
    x0 = max(0, min(center_x - side // 2, width - side))
    y0 = max(0, min(center_y - side // 2, height - side))
    return image.crop((x0, y0, x0 + side, y0 + side))


def _content_crop(image: Image.Image) -> Image.Image:
    rgb = image.convert("RGB")
    background = _corner_background(rgb)
    diff = ImageChops.difference(rgb, Image.new("RGB", rgb.size, background)).convert("L")
    mask = diff.point(lambda value: 255 if value > 24 else 0)
    bbox = mask.getbbox()
    if bbox is None:
        return rgb
    left, top, right, bottom = bbox
    return _crop_square(rgb, left - CONTENT_MARGIN, top - CONTENT_MARGIN,
        right + CONTENT_MARGIN, bottom + CONTENT_MARGIN)


def _screenshot_crop(image: Image.Image) -> Image.Image:
    rgb = image.convert("RGB")
    luminance = np.asarray(rgb, dtype=np.float32).mean(axis=2)
    dark = luminance < DARK_THRESHOLD
    height, width = dark.shape
    rows = dark.mean(axis=1)
    cols = dark.mean(axis=0)
    row_band = np.where(rows > 0.3)[0]
    col_band = np.where(cols > 0.3)[0]
    if row_band.size == 0 or col_band.size == 0:
        raise ValueError("找不到圆形徽记的暗色区域")
    center_y = int((row_band.min() + row_band.max()) // 2)
    center_x = int((col_band.min() + col_band.max()) // 2)
    # 用穿过中心的暗色范围求圆的直径；再对齐圆心。
    row_pixels = np.where(dark[center_y])[0]
    col_pixels = np.where(dark[:, center_x])[0]
    left, right = int(row_pixels.min()), int(row_pixels.max())
    top, bottom = int(col_pixels.min()), int(col_pixels.max())
    side = max(right - left + 1, bottom - top + 1)
    center_x = (left + right) // 2
    center_y = (top + bottom) // 2
    side = min(side, width, height)
    x0 = max(0, min(center_x - side // 2, width - side))
    y0 = max(0, min(center_y - side // 2, height - side))
    return rgb.crop((x0, y0, x0 + side, y0 + side))


def _circle_alpha(image: Image.Image, size: int = TARGET_SIZE) -> Image.Image:
    square = image.resize((size, size), Image.LANCZOS).convert("RGBA")
    big = size * MASK_SUPERSAMPLE
    mask = Image.new("L", (big, big), 0)
    draw = ImageDraw.Draw(mask)
    inset = MASK_SUPERSAMPLE
    draw.ellipse((inset, inset, big - 1 - inset, big - 1 - inset), fill=255)
    mask = mask.resize((size, size), Image.LANCZOS)
    square.putalpha(mask)
    return square


def _make_preview(outputs: dict[str, Image.Image]) -> None:
    cell = 300
    columns = 4
    rows = (len(outputs) + columns - 1) // columns
    label_height = 30
    sheet = Image.new("RGB", (columns * cell, rows * (cell + label_height)), (30, 30, 30))
    draw = ImageDraw.Draw(sheet)
    for index, (name, icon) in enumerate(outputs.items()):
        x = (index % columns) * cell + 10
        y = (index // columns) * (cell + label_height) + 10
        thumb = icon.resize((cell - 20, cell - 20), Image.LANCZOS)
        sheet.paste(thumb, (x, y), thumb)
        draw.text((x, y + cell - 10), name, fill=(240, 240, 240))
    PREVIEW_PATH.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(PREVIEW_PATH)


def main() -> int:
    if not SOURCE_DIR.is_dir():
        raise SystemExit(f"找不到素材目录：{SOURCE_DIR}")
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    ARCHIVE_DIR.mkdir(parents=True, exist_ok=True)

    report = {"target_size": TARGET_SIZE, "icons": []}
    outputs: dict[str, Image.Image] = {}
    sources = sorted(SOURCE_DIR.glob("*.png"))
    if not sources:
        raise SystemExit(f"素材目录里没有 PNG：{SOURCE_DIR}")
    missing = [name for name in MAPPING if not (SOURCE_DIR / name).exists()]
    if missing:
        raise SystemExit(f"缺少素材：{', '.join(missing)}")

    for source_name, output_name in MAPPING.items():
        source_path = SOURCE_DIR / source_name
        image = Image.open(source_path).convert("RGB")
        crop = _screenshot_crop(image) if source_name in SCREENSHOT_SOURCES \
            else _content_crop(image)
        icon = _circle_alpha(crop)
        output_path = OUTPUT_DIR / output_name
        icon.save(output_path, "PNG", optimize=True)
        outputs[output_name] = icon
        alpha_bbox = icon.getchannel("A").getbbox()
        report["icons"].append({
            "source": source_name,
            "output": output_name,
            "size": list(icon.size),
            "alpha_bbox": list(alpha_bbox) if alpha_bbox else None,
            "bytes": output_path.stat().st_size,
        })
        print(f"{source_name} -> {output_name} {icon.size} alpha_bbox={alpha_bbox}")

    _make_preview(outputs)

    for source_name in MAPPING:
        source_path = SOURCE_DIR / source_name
        target_path = ARCHIVE_DIR / source_name
        if source_path.exists():
            shutil.move(str(source_path), str(target_path))

    report["preview"] = str(PREVIEW_PATH.relative_to(ROOT)).replace("\\", "/")
    report["archive_dir"] = str(ARCHIVE_DIR)
    REPORT_PATH.write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"preview: {PREVIEW_PATH}")
    print(f"archive: {ARCHIVE_DIR}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
