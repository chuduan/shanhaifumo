from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
from audit_v2 import ask_image

HERE = Path(__file__).resolve().parent
im = Image.open(HERE / "raw" / "e.png").convert("RGB")
W, H = im.size
d = ImageDraw.Draw(im)
font = ImageFont.truetype(r"C:\Windows\Fonts\arialbd.ttf", 44)
for c in range(1, 4):
    x = round(W * c / 4)
    d.line([(x, 0), (x, H)], fill=(0, 230, 255), width=3)
for r in range(1, 4):
    y = round(H * r / 4)
    d.line([(0, y), (W, y)], fill=(0, 230, 255), width=3)
for r in range(4):
    for c in range(4):
        label = "ABCD"[r] + str(c + 1)
        x0 = round(W * c / 4)
        y0 = round(H * r / 4)
        tw = d.textbbox((0, 0), label, font=font)
        w = tw[2] - tw[0]
        d.rectangle([x0 + 4, y0 + 4, x0 + 18 + w, y0 + 54], fill=(0, 0, 0))
        d.text((x0 + 8, y0 + 6), label, font=font, fill=(255, 255, 0))
im.save(HERE / "raw" / "e_grid_4x4.jpg", quality=93)

q = (
    "这是一张赤龙立绘，已叠加4x4网格：横行从上到下A、B、C、D；竖列从左到右1、2、3、4。每格左上角有黑底黄字标签。\n"
    "请先诚实看网格，不要编造。按下列问题简洁回答（总计不超过350字）：\n"
    "1) 哪些格子里有龙爪/腿？请对每只可见肢体给出它占据的格子（例如“B2左下到C2右上”）、属于前腿还是后腿、它附着在龙身哪个部位、从附着点向哪个格子方向伸出、爪尖指向哪个格子。\n"
    "2) 哪些格子是龙头、哪些是尾尖、哪些是躯干？\n"
    "3) 逐只判断前爪：肩是否接在颈后/胸口而不是腰背/尾部？前腿是否显得从错误位置长出、过大/过小或悬空？哪只是最突兀的？\n"
    "4) 逐只判断后爪：髋部是否连着躯干？膝关节弯曲方向自然吗？爪形是几趾？有没有与云、鬃毛、尾根糊在一起或者像额外长了爪？\n"
    "5) 除了四肢，一眼最该改的两处是什么？\n"
    "回答要依据你的观察，不确定就说不确定。"
)
for model in ("qwen3-vl-plus", "qwen3.8-omni-flash"):
    t = ask_image(HERE / "raw" / "e_grid_4x4.jpg", q, model=model)
    print("=====", model, "=====")
    print(t)
    (HERE / "raw" / ("e_grid_4x4_" + model.replace(".", "_") + ".txt")).write_text(t or "", encoding="utf-8")
