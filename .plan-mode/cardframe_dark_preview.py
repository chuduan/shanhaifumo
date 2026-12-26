"""处理后的四张卡框 + 一张无极参照，叠在深色手牌区底色上 2× 放大，看局内实际观感。"""

from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
CARD_DIR = ROOT / "assets" / "textures" / "cards"
NAMES = ["yunlan_cardframe_default.png", "yinian_cardframe_default.png",
         "yinian_cardframe_god.png", "yinian_cardframe_demon.png",
         "wuji_cardframe_yin.png"]
SCALE = 2
BGS = [(38, 36, 40), (226, 220, 208)]


def main() -> None:
    w, h = 242 * SCALE, 372 * SCALE
    sheet = Image.new("RGB", ((w + 16) * len(NAMES) + 16, (h + 56) * len(BGS)), (60, 58, 62))
    draw = ImageDraw.Draw(sheet)
    for row, bg in enumerate(BGS):
        y0 = row * (h + 56)
        ImageDraw.Draw(sheet).rectangle((0, y0, sheet.width, y0 + h + 56), fill=bg)
        for index, name in enumerate(NAMES):
            with Image.open(CARD_DIR / name) as image:
                frame = image.convert("RGBA").resize((w, h), Image.Resampling.LANCZOS)
            x = 16 + index * (w + 16)
            sheet.paste(frame, (x, y0 + 40), frame)
            draw.text((x, y0 + 12), name + ("  (dark)" if row == 0 else "  (light)"),
                fill=(230, 230, 230) if row == 0 else (40, 40, 40))
    sheet.save(ROOT / ".plan-mode" / "cardframe_edges_preview.png")
    print("ok")


if __name__ == "__main__":
    main()
