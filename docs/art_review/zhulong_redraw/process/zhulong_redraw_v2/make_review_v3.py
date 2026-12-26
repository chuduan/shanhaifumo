from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
OUT = HERE / "out"
W, H = 1800, 1000
PAPER = (231, 222, 204)
INK = (45, 37, 31)
MUTED = (111, 93, 76)
CARD = (242, 235, 222)
LINE = (185, 164, 136)
ACCENT = (151, 45, 34)
FB = r"C:\Windows\Fonts\msyhbd.ttc"
FR = r"C:\Windows\Fonts\msyh.ttc"
FS = r"C:\Windows\Fonts\simsun.ttc"


def f(path, size):
    return ImageFont.truetype(path, size)


sheet = Image.new("RGB", (W, H), PAPER)
d = ImageDraw.Draw(sheet)
d.rectangle([0, 0, W, 8], fill=ACCENT)
d.text((64, 38), "烛龙 · 修爪审阅稿", font=f(FB, 50), fill=INK)
d.text((68, 108), "保留原稿 E 的龙头、长身与配色  ·  只改四肢位置与解剖", font=f(FS, 28), fill=MUTED)
d.text((W - 64, 64), "候选  /  尚未接入", font=f(FR, 24), fill=MUTED, anchor="ra")
d.line([64, 156, W - 64, 156], fill=LINE, width=2)


def panel(x, tag, label, note, accent, badge=None):
    y, pw, ph = 188, 520, 690
    d.rounded_rectangle([x, y, x + pw, y + ph], radius=8, fill=CARD, outline=LINE, width=2)
    d.rectangle([x + 1, y + 1, x + pw - 1, y + 11], fill=accent)
    d.text((x + 26, y + 24), label, font=f(FB, 32), fill=INK)
    d.text((x + 30, y + 74), note, font=f(FR, 20), fill=MUTED)
    art = Image.open(OUT / f"{tag}_420.png").convert("RGBA")
    ax = x + (pw - art.width) // 2
    ay = y + 128
    d.rectangle([ax - 1, ay - 1, ax + art.width, ay + art.height], outline=(205, 192, 170), width=1)
    sheet.paste(art, (ax, ay), art)
    d.text((x + pw - 26, y + ph - 24), "420 × 512  ·  RGBA 透明底", font=f(FR, 18), fill=MUTED, anchor="rs")
    if badge:
        tw = d.textbbox((0, 0), badge, font=f(FB, 20))
        bw = tw[2] - tw[0] + 28
        d.rounded_rectangle([x + pw - bw - 24, y + 24, x + pw - 24, y + 64], radius=16, fill=ACCENT)
        d.text((x + pw - bw - 10, y + 30), badge, font=f(FB, 20), fill=(255, 246, 230))


panel(50, "e", "原稿 E", "前爪错位  ·  后爪糊连", (122, 97, 72))
panel(640, "s1", "修爪稿 S1", "前爪回胸肩  ·  后爪分开", (122, 97, 72))
panel(1230, "s1_pro", "修爪稿 S1 Pro", "精修过渡  ·  推荐先看这版", ACCENT, badge="推荐")

d.line([64, 902, W - 64, 902], fill=LINE, width=2)
d.text((64, 918), "本地审阅稿，未替换游戏内贴图；待作者定稿后再接入。由 E 底稿经 Qwen-Image 3.0 编辑。",
       font=f(FR, 20), fill=MUTED)

out = OUT / "preview_zhulong_v3_fixed.png"
sheet.save(out)
print("saved", out, sheet.size)
