"""Build the final zhulong review plate for docs/art_review/zhulong_redraw/."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
OUT = HERE / "out"
REPO = Path(r"E:\代码\山海经\shanhaifumo")
DEST = REPO / "docs" / "art_review" / "zhulong_redraw"

W, H = 1600, 900
PAPER = (231, 222, 204)
INK = (45, 37, 31)
MUTED = (111, 93, 76)
CARD = (242, 235, 222)
DARK = (24, 21, 19)
LINE = (185, 164, 136)
ACCENT = (151, 45, 34)
FB = r"C:\Windows\Fonts\msyhbd.ttc"
FR = r"C:\Windows\Fonts\msyh.ttc"
FS = r"C:\Windows\Fonts\simsun.ttc"


def font(path, size):
    return ImageFont.truetype(path, size)


clean = Image.open(OUT / "s1_pro_clean.png").convert("RGBA")
before = Image.open(OUT / "s1_pro_420.png").convert("RGBA")
assert clean.size == before.size == (420, 512)

sheet = Image.new("RGB", (W, H), PAPER)
d = ImageDraw.Draw(sheet)
d.rectangle([0, 0, W, 8], fill=ACCENT)
d.text((60, 30), "烛龙 · 全龙立绘终稿", font=font(FB, 48), fill=INK)
d.text((64, 98), "S1 Pro 修爪稿 · 去白边后接入  ·  420×512 RGBA 透明 PNG", font=font(FS, 26), fill=MUTED)
d.text((W - 60, 62), "2026-12-26", font=font(FR, 24), fill=MUTED, anchor="ra")
d.line([60, 144, W - 60, 144], fill=LINE, width=2)

# Three 470-wide columns share the same top line.
COL_Y, COL_W, COL_H = 168, 472, 642
for x in (60, 564, 1068):
    d.rounded_rectangle([x, COL_Y, x + COL_W, COL_Y + COL_H], radius=8, fill=CARD, outline=LINE, width=2)

# 1. Final on paper.
d.text((84, COL_Y + 22), "终稿 · 宣纸底", font=font(FB, 30), fill=INK)
art1 = clean
x1 = 60 + (COL_W - art1.width) // 2
y1 = COL_Y + 118
sheet.paste(art1, (x1, y1), art1)
d.rectangle([x1 - 1, y1 - 1, x1 + art1.width, y1 + art1.height], outline=(200, 185, 160), width=1)

# 2. Final on a dark ink ground to make the edge check obvious.
d.text((588, COL_Y + 22), "同一张 · 深墨底", font=font(FB, 30), fill=INK)
dark = Image.new("RGBA", clean.size, DARK + (255,))
dark.alpha_composite(clean)
x2 = 564 + (COL_W - clean.width) // 2
sheet.paste(dark.convert("RGB"), (x2, y1))
d.rectangle([x2 - 1, y1 - 1, x2 + clean.width, y1 + clean.height], outline=(200, 185, 160), width=1)

# 3. Same tail/mane boundary, before and after the defringe pass.
d.text((1092, COL_Y + 22), "边缘对照 · 同一处", font=font(FB, 30), fill=INK)
d.text((1092, COL_Y + 66), "深墨底上放大，勿与画面内的高光混淆", font=font(FR, 17), fill=MUTED)
crop = (140, 335, 230, 445)


def comp(im):
    b = Image.new("RGBA", im.size, DARK + (255,))
    b.alpha_composite(im)
    return b.convert("RGB")


for i, (im, label, cut) in enumerate([(before, "处理前 · 可见浅边", (255, 150, 80)), (clean, "处理后 · 终稿", (0, 190, 145))]):
    c = comp(im).crop(crop)
    c = c.resize((c.width * 2, c.height * 2), Image.Resampling.NEAREST)
    xx = 1068 + (COL_W - c.width) // 2
    yy = COL_Y + 128 + i * 264
    sheet.paste(c, (xx, yy))
    d.rectangle([xx - 1, yy - 1, xx + c.width, yy + c.height], outline=cut, width=2)
    d.text((xx, yy - 29), label, font=font(FB, 20), fill=cut)

d.line([60, 832, W - 60, 832], fill=LINE, width=2)
d.text((60, 848), "来源：E 底稿 → Qwen-Image 图生图修爪（标准版 → Pro）→ 去白边、边界颜色净化、预乘 alpha 缩小到 420×512。",
       font=font(FR, 18), fill=MUTED)

DEST.mkdir(parents=True, exist_ok=True)
preview_path = DEST / "preview_zhulong_redraw.jpg"
sheet.save(preview_path, quality=93, subsampling=0, optimize=True)
print("saved", preview_path, preview_path.stat().st_size, sheet.size)
