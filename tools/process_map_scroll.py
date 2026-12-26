"""把地图打开卷轴用的新素材处理成轴体与桌面，并归档原件。

源图在 ``../山海伏魔录_素材原件/待加入/卷轴.png``；处理后的原件归档到
``../山海伏魔录_素材原件/已加入/地图/卷轴.png``，因此脚本可以重复运行。

源图是带烘焙棋盘格底与「豆包AI生成」水印的 RGB 图。这里不整图缩放：
- 从木轴右侧的纸面区域取出连续纸面，缩放成 960×1080 的半幅底，再切成
  200×1080 的轴体底与 760×1080 的桌面；这样轴体与桌面在 200px 处连续，
  盒内也不会露出棋盘格；
- 木轴区域从原图裁出，并用与裁切边缘连通的低饱和亮色区域做透明蒙版，
  再叠到轴体底的纸上；
- 水印位于纸面与木轴裁切范围之外，因此裁切后自然被去掉。

输出 ``assets/textures/map/scroll_axle.png``（200×1080，RGBA）与
``assets/textures/map/scroll_desk.png``（760×1080，RGB），写
``.plan-mode/map_scroll_report.json`` 并登记哈希。
"""

from __future__ import annotations

import csv
import hashlib
import json
import shutil
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[1]
SOURCE_ROOT = ROOT.parent / "山海伏魔录_素材原件"
PENDING_DIR = SOURCE_ROOT / "待加入"
ARCHIVED_DIR = SOURCE_ROOT / "已加入" / "地图"
MAP_DIR = ROOT / "assets" / "textures" / "map"
REPORT_PATH = ROOT / ".plan-mode" / "map_scroll_report.json"
HASH_PATH = ROOT / ".plan-mode" / "source_hashes.csv"

SOURCE_NAME = "卷轴.png"
AXLE_OUTPUT = "scroll_axle.png"
DESK_OUTPUT = "scroll_desk.png"
HALF_SIZE = (960, 1080)
AXLE_SIZE = (200, 1080)
DESK_SIZE = (760, 1080)

# 以源图像素为单位：纸面上下边界、木轴裁切范围与纸面取样范围。
# 这些坐标来自对 1728×2304 原图的实测，水印位于 x>410 且 y>2055 的区域，
# 不在木轴裁切（x≤350）或纸面裁切（y≤2028）内。
PAPER_TOP = 275
PAPER_BOTTOM = 2028
AXLE_CROP_BOX = (60, 70, 350, 2234)   # left, top, right, bottom
AXLE_WIDTH = 160
# 木轴右侧的连续纸面（顶 / 底纹饰完整）；整块缩成半幅后按 200/760 切开，
# 轴体的纸底与桌面在 200px 处是连续的，闭卷不会露出地图。
PAPER_X0 = 380
PAPER_X1 = 1727


def _find_source() -> Path:
    for directory in (PENDING_DIR, ARCHIVED_DIR):
        candidate = directory / SOURCE_NAME
        if candidate.is_file():
            return candidate
    raise FileNotFoundError(
        f"找不到源素材：{SOURCE_NAME}（查过待加入与已加入/地图）")


def _file_sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest().upper()


def _append_hash(path_text: str, source_path: Path) -> None:
    rows: list[dict[str, str]] = []
    if HASH_PATH.is_file():
        with HASH_PATH.open("r", encoding="utf-8-sig", newline="") as handle:
            rows = list(csv.DictReader(handle))
    rows = [row for row in rows if row.get("path") != path_text]
    rows.append({
        "path": path_text,
        "sha256": _file_sha256(source_path),
        "bytes": str(source_path.stat().st_size),
    })
    with HASH_PATH.open("w", encoding="utf-8", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=["path", "sha256", "bytes"])
        writer.writeheader()
        writer.writerows(rows)


def _archive_source(source: Path) -> Path:
    ARCHIVED_DIR.mkdir(parents=True, exist_ok=True)
    destination = ARCHIVED_DIR / source.name
    if source.parent == PENDING_DIR:
        if destination.exists():
            destination.unlink()
        shutil.move(str(source), str(destination))
    return destination


def _foreground_alpha(image: Image.Image, box: tuple[int, int, int, int]) -> Image.Image:
    """返回裁切框内的 alpha：只去掉与裁切边缘连通的低饱和亮色背景。"""
    rgb = np.array(image.convert("RGB").crop(box), dtype=np.int16)
    maximum = rgb.max(axis=2)
    minimum = rgb.min(axis=2)
    background_like = (maximum > 225) & ((maximum - minimum) < 14)
    labels, _ = ndimage.label(background_like, structure=np.ones((3, 3), dtype=np.uint8))
    border_labels: list[int] = []
    for edge in (labels[0, :], labels[-1, :], labels[:, 0], labels[:, -1]):
        border_labels.extend(int(value) for value in np.unique(edge) if value != 0)
    background = np.isin(labels, sorted(set(border_labels)))
    alpha = np.where(background, 0, 255).astype(np.uint8)
    return Image.fromarray(alpha, mode="L")


def _build_outputs(image: Image.Image) -> dict[str, object]:
    # 木轴：保留源图的木轴+其右侧自然纸边，用透明蒙版去掉棋盘格背景。
    wood = image.convert("RGBA").crop(AXLE_CROP_BOX)
    wood.putalpha(_foreground_alpha(image, AXLE_CROP_BOX))
    wood = wood.resize((AXLE_WIDTH, AXLE_SIZE[1]), Image.Resampling.LANCZOS)

    # 半幅纸底：从木轴右侧取连续纸面，缩成 960×1080；轴体与桌面从这里切开，
    # 保证轴体右缘与桌面左缘来自同一张纸，闭卷不会露出缝隙。
    half_paper = image.convert("RGB").crop(
        (PAPER_X0, PAPER_TOP, PAPER_X1, PAPER_BOTTOM)).resize(
        HALF_SIZE, Image.Resampling.LANCZOS)
    axle = half_paper.crop((0, 0, AXLE_SIZE[0], AXLE_SIZE[1])).convert("RGBA")
    wood_canvas = Image.new("RGBA", AXLE_SIZE, (0, 0, 0, 0))
    wood_canvas.paste(wood, (0, 0))
    axle = Image.alpha_composite(axle, wood_canvas)
    desk = half_paper.crop((AXLE_SIZE[0], 0, HALF_SIZE[0], HALF_SIZE[1]))
    return {"axle": axle, "desk": desk}


def _save_pngs(outputs: dict[str, Image.Image]) -> None:
    MAP_DIR.mkdir(parents=True, exist_ok=True)
    outputs["axle"].save(MAP_DIR / AXLE_OUTPUT, format="PNG", optimize=True)
    outputs["desk"].save(MAP_DIR / DESK_OUTPUT, format="PNG", optimize=True)


def main() -> None:
    source = _find_source()
    with Image.open(source) as image:
        source_size = image.size
        source_mode = image.mode
        source_format = image.format
        outputs = _build_outputs(image)

    _save_pngs(outputs)
    archive_path = _archive_source(source)

    axle = outputs["axle"]
    desk = outputs["desk"]
    axle_alpha = np.array(axle.getchannel("A"))
    report = {
        "source": str(source),
        "source_size": list(source_size),
        "source_mode": source_mode,
        "source_format": source_format,
        "archive": str(archive_path),
        "source_sha256": _file_sha256(archive_path),
        "outputs": {
            AXLE_OUTPUT: {
                "size": list(axle.size),
                "mode": axle.mode,
                "alpha_min": int(axle_alpha.min()),
                "alpha_max": int(axle_alpha.max()),
                "transparent_pixels": int((axle_alpha == 0).sum()),
            },
            DESK_OUTPUT: {
                "size": list(desk.size),
                "mode": desk.mode,
            },
        },
    }
    REPORT_PATH.parent.mkdir(parents=True, exist_ok=True)
    REPORT_PATH.write_text(
        json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    _append_hash("地图\\" + archive_path.name, archive_path)
    print(json.dumps(report, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
