"""检查 9 张卡牌外框的边缘白底残留。

对每张外框：
- 报告图片模式 / 尺寸；
- 统计「四边各 3px 带内」的近白不透明像素占比（白底残留的直接证据）；
- 统计四角 12×12 区域的近白不透明像素占比；
- 把外框合成到品红底上（白边一眼可见），拼成对比图。

输出：.plan-mode/cardframe_edge_report.json、.plan-mode/cardframe_edge_sheet.png
"""

from __future__ import annotations

import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
CARD_DIR = ROOT / "assets" / "textures" / "cards"
FRAMES = [
    "default_cardframe_default.png",
    "wuji_cardframe_yin.png",
    "wuji_cardframe_yang.png",
    "wuji_cardframe_neutral.png",
    "wangyin_cardframe_default.png",
    "yinian_cardframe_default.png",
    "yinian_cardframe_god.png",
    "yinian_cardframe_demon.png",
    "yunlan_cardframe_default.png",
]
MAGENTA = (255, 0, 255)
NEAR_WHITE = 232  # 三通道都 >= 该值视为近白
BAND = 3
SCALE = 2


def _near_white(rgb: np.ndarray) -> np.ndarray:
    return (rgb[..., 0] >= NEAR_WHITE) & (rgb[..., 1] >= NEAR_WHITE) & (rgb[..., 2] >= NEAR_WHITE)


def _inspect(name: str) -> dict:
    path = CARD_DIR / name
    with Image.open(path) as image:
        mode = image.mode
        size = image.size
        rgba = image.convert("RGBA")
    arr = np.asarray(rgba).astype(np.int16)
    rgb = arr[..., :3]
    alpha = arr[..., 3]
    opaque = alpha >= 128
    white = _near_white(rgb) & opaque
    h, w = alpha.shape
    band = np.zeros((h, w), dtype=bool)
    band[:BAND, :] = True
    band[-BAND:, :] = True
    band[:, :BAND] = True
    band[:, -BAND:] = True
    corner = np.zeros((h, w), dtype=bool)
    c = 12
    for ys, xs in (((0, c), (0, c)), ((0, c), (w - c, w)), ((h - c, h), (0, c)), ((h - c, h), (w - c, w))):
        corner[ys[0]:ys[1], xs[0]:xs[1]] = True
    return {
        "name": name,
        "mode": mode,
        "size": list(size),
        "transparent_ratio": round(float((alpha < 128).mean()), 4),
        "semi_alpha_ratio": round(float(((alpha > 0) & (alpha < 255)).mean()), 4),
        "edge_band_white_ratio": round(float((white & band).sum() / max(1, band.sum())), 4),
        "corner_white_ratio": round(float((white & corner).sum() / max(1, corner.sum())), 4),
        "edge_band_opaque_ratio": round(float((opaque & band).sum() / max(1, band.sum())), 4),
        "total_white_ratio": round(float(white.mean()), 4),
    }


def main() -> None:
    report = [_inspect(name) for name in FRAMES]
    w, h = 242, 372
    cell_w, cell_h = w * SCALE + 20, h * SCALE + 50
    sheet = Image.new("RGB", (cell_w * 3, cell_h * 3), (40, 40, 40))
    draw = ImageDraw.Draw(sheet)
    for index, name in enumerate(FRAMES):
        with Image.open(CARD_DIR / name) as image:
            frame = image.convert("RGBA").resize((w * SCALE, h * SCALE), Image.Resampling.NEAREST)
        cell = Image.new("RGBA", frame.size, MAGENTA + (255,))
        cell.alpha_composite(frame)
        cx = (index % 3) * cell_w + 10
        cy = (index // 3) * cell_h + 40
        sheet.paste(cell.convert("RGB"), (cx, cy))
        draw.text((cx, cy - 30), name, fill=(255, 255, 255))
    sheet_path = ROOT / ".plan-mode" / "cardframe_edge_sheet.png"
    sheet.save(sheet_path)
    report_path = ROOT / ".plan-mode" / "cardframe_edge_report.json"
    report_path.write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")
    for row in report:
        print("%-32s mode=%s size=%s transparent=%.3f edge_white=%.3f corner_white=%.3f total_white=%.3f" % (
            row["name"], row["mode"], row["size"], row["transparent_ratio"],
            row["edge_band_white_ratio"], row["corner_white_ratio"], row["total_white_ratio"]))


if __name__ == "__main__":
    main()
