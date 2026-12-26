import base64
import json
import os
import re
import sys
import urllib.error
import urllib.request
from pathlib import Path

HERE = Path(__file__).resolve().parent
CRED = Path(os.environ["USERPROFILE"]) / ".dsh" / ".credentials.yaml"
ENDPOINT = "https://dashscope.aliyuncs.com/compatible-mode/v1/chat/completions"

QUESTION = (
    "你是游戏美术审稿人。这是《山海经》终章Boss“烛龙”的新立绘候选，不奉承，用中文具体指出问题。"
    "设计要求只有两点：1）全龙形态的东方中国龙，不是人面，不是人形；2）通体朱赤、身躯极长（赤色千里）；"
    "两只眼睛全睁、瞳如烈日，眼中金光把云缘照成白昼（其视也明）。另要求无钟山、无山、无地面、无文字印章边框，纯白背景。"
    "请依次回答：A. 第一眼看到什么，是否一条清晰优雅的赤色中国龙、有没有人的面孔；"
    "B. 数一数头、眼、角、须、腿/爪、尾，是否有缺眼/多余肢体/合并/畸形，龙首五官是否有问题；"
    "C. 两眼是否醒目、是否有神光照射云海的效果（还是只发亮/变火眼/看不清？），缩到 220 像素宽的缩略图时眼睛和龙形还看不看得清；"
    "D. 躯干是否读得出‘千里’的长，构图是臃肿/太短/被云遮/比例怪吗；"
    "E. 配色和画风是否是朱砂水墨重彩、质量完成度如何，有没有像低质AI拼贴、线条糊、纹理乱、抠图边、背景灰、水印等硬伤；"
    "F. 最值得保留2点、最该改3点。若不宜采用，直说。300-500字。"
)


def read_key():
    text = CRED.read_text(encoding="utf-8")
    for name in ("GAN_BAILIAN_API_KEY", "BAILIAN_API_KEY"):
        m = re.search(r"^\s*" + name + r":\s*[\"']?([^\s\"']+)", text, re.M)
        if m:
            return m.group(1).strip()
    raise SystemExit("no usable key")


def ask_image(path, question=QUESTION, model="qwen3-vl-plus"):
    b64 = base64.b64encode(Path(path).read_bytes()).decode("ascii")
    body = {
        "model": model,
        "messages": [{"role": "user", "content": [
            {"type": "text", "text": question},
            {"type": "image_url", "image_url": {"url": "data:image/png;base64," + b64}},
        ]}],
        "temperature": 0.2,
        "max_tokens": 1500,
    }
    req = urllib.request.Request(ENDPOINT, data=json.dumps(body).encode("utf-8"), method="POST", headers={
        "Authorization": "Bearer " + read_key(),
        "Content-Type": "application/json",
    })
    try:
        with urllib.request.urlopen(req, timeout=240) as r:
            payload = json.load(r)
    except urllib.error.HTTPError as e:
        print("HTTP", e.code, e.read().decode("utf-8", "replace")[:800])
        return None
    text = payload["choices"][0]["message"]["content"]
    if isinstance(text, list):
        text = "\n".join(x.get("text", "") for x in text if isinstance(x, dict))
    return text


if __name__ == "__main__":
    for arg in sys.argv[1:]:
        p = Path(arg)
        txt = ask_image(p)
        print("===== " + p.name + " =====")
        print(txt)
        if txt:
            out = p.with_suffix(".audit.txt")
            out.write_text(txt, encoding="utf-8")
