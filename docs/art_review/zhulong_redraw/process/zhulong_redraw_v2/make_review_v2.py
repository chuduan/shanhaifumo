from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
OUT = HERE / "out"

W, H = 1600, 960
PAPER = (231, 222, 204)
INK = (45, 37, 31)
MUTED = (111, 93, 76)
CARD = (242, 235, 222)
LINE = (185, 164, 136)
ACCENT = (151, 45, 34)


def f(path, size):
    return ImageFont.truetype(path, size)


FB = r"C:\Windows\Fonts\msyhbd.ttc"
FR = r"C:\Windows\Fonts\msyh.ttc"
FS = r"C:\Windows\Fonts\simsun.ttc"

sheet = Image.new("RGB", (W, H), PAPER)
d = ImageDraw.Draw(sheet)
d.rectangle([0, 0, W, 8], fill=ACCENT)
d.text((64, 38), "烛龙 · 赤龙新稿", font=f(FB, 50), fill=INK)
d.text((68, 108), "全龙形  ·  赤色千里  ·  其视乃明", font=f(FS, 28), fill=MUTED)
d.text((W - 64, 64), "审阅候选  /  尚未接入", font=f(FR, 24), fill=MUTED, anchor="ra")
d.line([64, 156, W - 64, 156], fill=LINE, width=2)


def panel(x, tag, label, note, accent):
    y, pw, ph = 188, 716, 690
    d.rounded_rectangle([x, y, x + pw, y + ph], radius=8, fill=CARD, outline=LINE, width=2)
    d.rectangle([x + 1, y + 1, x + pw - 1, y + 11], fill=accent)
    d.text((x + 28, y + 26), label, font=f(FB, 34), fill=INK)
    d.text((x + 32, y + 78), note, font=f(FR, 21), fill=MUTED)
    art = Image.open(OUT / f"{tag}_420.png").convert("RGBA")
    ax = x + (pw - art.width) // 2
    ay = y + 128
    # Faint interior vignette for judging transparency, not part of the asset.
    d.rectangle([ax - 1, ay - 1, ax + art.width, ay + art.height], outline=(205, 192, 170), width=1)
    sheet.paste(art, (ax, ay), art)
    d.text((x + pw - 28, y + ph - 24), "420 × 512  ·  RGBA 透明底", font=f(FR, 18), fill=MUTED, anchor="rs")
    return ax, ay


panel(64, "c", "候选 C", "长身蜿蜒，备选", (122, 97, 72))
panel(820, "e", "候选 E  ·  推荐首选", "龙形与神态更稳，建议以此稿精修", ACCENT)

d.line([64, 902, W - 64, 902], fill=LINE, width=2)
d.text((64, 918), "本地审阅稿，未替换游戏内贴图。生成：Qwen-Image-3.0。接入前请先定稿。",
       font=f(FR, 20), fill=MUTED)

out = OUT / "preview_zhulong_v2.png"
sheet.save(out)
print("saved", out, sheet.size)
