import base64
import json
import re
import sys
import urllib.error
import urllib.request
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
RAW = HERE / "raw"
ENDPOINT = "https://dashscope.aliyuncs.com/compatible-mode/v1/chat/completions"
CRED = Path(__import__("os").environ["USERPROFILE"]) / ".dsh" / ".credentials.yaml"


def key():
    text = CRED.read_text(encoding="utf-8")
    for name in ("GAN_BAILIAN_API_KEY", "BAILIAN_API_KEY"):
        m = re.search(r"^\s*" + name + r":\s*[\"']?([^\s\"']+)", text, re.M)
        if m:
            return m.group(1).strip()
    raise SystemExit("no key")


def sheet(tags):
    cell_w, cell_h = 440, 620
    canvas = Image.new("RGB", (cell_w * 3, cell_h * 2), (232, 223, 205))
    d = ImageDraw.Draw(canvas)
    font = ImageFont.truetype(r"C:\Windows\Fonts\msyhbd.ttc", 34)
    for i, tag in enumerate(tags):
        im = Image.open(RAW / f"{tag}.png").convert("RGB")
        im.thumbnail((cell_w - 30, cell_h - 86), Image.Resampling.LANCZOS)
        x = (i % 3) * cell_w + (cell_w - im.width) // 2
        y = (i // 3) * cell_h + 62 + (cell_h - 78 - im.height) // 2
        canvas.paste(im, (x, y))
        d.text(((i % 3) * cell_w + 22, (i // 3) * cell_h + 12), f"{tag.upper()}", font=font, fill=(48, 38, 30))
    p = RAW / "contact_v2.jpg"
    canvas.save(p, quality=93)
    return p


def ask(path, question, model):
    b64 = base64.b64encode(Path(path).read_bytes()).decode("ascii")
    body = {"model": model, "messages": [{"role": "user", "content": [
        {"type": "text", "text": question},
        {"type": "image_url", "image_url": {"url": "data:image/jpeg;base64," + b64}},
    ]}], "temperature": 0.2, "max_tokens": 1200}
    req = urllib.request.Request(ENDPOINT, data=json.dumps(body).encode("utf-8"), method="POST", headers={
        "Authorization": "Bearer " + key(), "Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=240) as r:
        payload = json.load(r)
    t = payload["choices"][0]["message"]["content"]
    if isinstance(t, list):
        t = "\n".join(x.get("text", "") for x in t if isinstance(x, dict))
    return t


if __name__ == "__main__":
    tags = ["a", "b", "c", "d", "e", "f"]
    p = sheet(tags)
    q = (
        "这是同一角色的六张候选立绘（从左上到右下：A B C 第一排；D E F 第二排），供终章Boss“烛龙”使用。"
        "硬性设定：只有纯龙形态、没有人脸；朱赤色；东方中国龙；长身体现千里；两眼全睁如朝日、其视乃明；无钟山无文字。"
        "这些是生成初稿，会有小瑕疵。请按“可直接给美术总监挑稿”的标准，不要吹毛求疵："
        "1) 六张的总体观感排序（从最好到最差）；2) 选出一张最适合继续精修的首选，并说明它比其他几张强在哪里；"
        "3) 首选最值得修的 2 个问题；4) 哪一张可以直接交作者审核（而不是全部枪毙）？若都不行，直说但不能只列缺点。"
        "请简洁，500字内。"
    )
    for model, name in [("qwen3-vl-plus", "vl"), ("qwen3.8-omni-flash", "omni")]:
        try:
            t = ask(p, q, model)
            print("====", name, "====")
            print(t)
            (RAW / f"compare_v2_{name}.txt").write_text(t, encoding="utf-8")
        except Exception as e:
            print("ERR", model, repr(e))
