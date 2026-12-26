"""放大查看无极卡框外沿是否有白色光晕：裁上边与左边的边缘区域，8× 放大，分别叠在深色与品红底上。"""

from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
CARD_DIR = ROOT / "assets" / "textures" / "cards"
NAMES = ["wuji_cardframe_yin.png", "wuji_cardframe_yang.png", "wuji_cardframe_neutral.png",
         "yinian_cardframe_demon.png", "yinian_cardframe_god.png"]
# (x, y, w, h) 取左上角区域，包含外沿过渡带
CROP = (0, 0, 96, 96)
SCALE = 6
BGS = [(30, 30, 30), (255, 0, 255)]


def main() -> None:
    w, h = CROP[2], CROP[3]
    cell_w, cell_h = w * SCALE, h * SCALE
    sheet = Image.new("RGB", (cell_w * len(BGS) * len(NAMES) + 10 * len(NAMES), cell_h + 30), (60, 60, 60))
    draw = ImageDraw.Draw(sheet)
    for index, name in enumerate(NAMES):
        with Image.open(CARD_DIR / name) as image:
            rgba = image.convert("RGBA")
        crop = rgba.crop(CROP).resize((cell_w, cell_h), Image.Resampling.NEAREST)
        for bg_index, bg in enumerate(BGS):
            cell = Image.new("RGBA", crop.size, bg + (255,))
            cell.alpha_composite(crop)
            x = index * (cell_w * len(BGS) + 10) + bg_index * cell_w
            sheet.paste(cell.convert("RGB"), (x, 30))
        draw.text((index * (cell_w * len(BGS) + 10), 5), name + "  (dark | magenta)", fill=(255, 255, 255))
    sheet.save(ROOT / ".plan-mode" / "cardframe_edge_zoom.png")
    print("ok")


if __name__ == "__main__":
    main()
