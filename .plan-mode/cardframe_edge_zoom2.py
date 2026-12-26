"""放大查看去底结果：边缘区域叠品红底 6× + alpha 通道灰度图，判断残留是阴影、光晕还是噪点。"""

from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
CARD_DIR = ROOT / "assets" / "textures" / "cards"
NAMES = ["yinian_cardframe_default.png", "yinian_cardframe_god.png",
         "yinian_cardframe_demon.png", "yunlan_cardframe_default.png"]
# 每张看三处：左上角、右边缘中段、底部中段
REGIONS = [(0, 0, 72, 72), (170, 150, 242, 222), (85, 300, 157, 372)]
SCALE = 6


def main() -> None:
    cell_w, cell_h = 72 * SCALE, 72 * SCALE
    sheet = Image.new("RGB", (cell_w * 2 * len(NAMES) + 12 * len(NAMES), (cell_h + 24) * len(REGIONS)), (50, 50, 50))
    draw = ImageDraw.Draw(sheet)
    for col, name in enumerate(NAMES):
        with Image.open(CARD_DIR / name) as image:
            rgba = image.convert("RGBA")
        for row, region in enumerate(REGIONS):
            crop = rgba.crop(region)
            w, h = crop.size
            mag = Image.new("RGBA", crop.size, (255, 0, 255, 255))
            mag.alpha_composite(crop)
            mag = mag.convert("RGB").resize((w * SCALE, h * SCALE), Image.Resampling.NEAREST)
            alpha = crop.getchannel("A").convert("RGB").resize((w * SCALE, h * SCALE), Image.Resampling.NEAREST)
            x0 = col * (cell_w * 2 + 12)
            y0 = row * (cell_h + 24) + 20
            sheet.paste(mag, (x0, y0))
            sheet.paste(alpha, (x0 + cell_w, y0))
            draw.text((x0, y0 - 14), "%s %s  (rgb+magenta | alpha)" % (name[7:14], region), fill=(255, 255, 255))
    sheet.save(ROOT / ".plan-mode" / "cardframe_edge_zoom2.png")
    print("ok")


if __name__ == "__main__":
    main()
