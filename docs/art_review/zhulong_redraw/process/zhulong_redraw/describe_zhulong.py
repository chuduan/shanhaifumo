import base64
import json
import os
import re
import sys
import urllib.request
import urllib.error
from pathlib import Path

HERE = Path(__file__).resolve().parent
CRED = Path(os.environ["USERPROFILE"]) / ".dsh" / ".credentials.yaml"
ENDPOINT = "https://dashscope.aliyuncs.com/compatible-mode/v1/chat/completions"


def read_key():
    text = CRED.read_text(encoding="utf-8")
    for name in ("GAN_BAILIAN_API_KEY", "BAILIAN_API_KEY"):
        m = re.search(r"^\s*" + name + r":\s*[\"']?([^\s\"']+)", text, re.M)
        if m:
            return m.group(1).strip()
    raise SystemExit("no usable key")


def describe(path, model="qwen3-vl-plus"):
    b64 = base64.b64encode(Path(path).read_bytes()).decode("ascii")
    prompt = ("你是游戏美术审稿人。请仔细看这张中国神话题材的游戏Boss立绘，用中文回答，尽量具体，不要奉承。"
              "要求依次回答：1) 构图与主体是什么，第一眼像不像‘人面蛇身的赤色烛龙’；2) 人脸是否清楚（面部质量、是否像怪物/写实 creepy），"
              "蛇身是否明显、有没有多余肢体或变成西方龙；3) 画面中太阳/月亮/日昼/夜晚、冬夏、寒雾与火焰等设定元素是否可辨认；"
              "4) 轮廓与剪影是否清楚、标题以下缩到220像素宽还能否认出；5) 哪些地方画坏了、糊了、比例奇怪、出现文字/印章/水印/边框、背景不白；"
              "6) 如果重画一版，最值得保留和修改的各两点。")
    body = {
        "model": model,
        "messages": [{"role": "user", "content": [
            {"type": "text", "text": prompt},
            {"type": "image_url", "image_url": {"url": "data:image/png;base64," + b64}},
        ]}],
        "temperature": 0.2,
        "max_tokens": 1200,
    }
    req = urllib.request.Request(ENDPOINT, data=json.dumps(body).encode("utf-8"), method="POST", headers={
        "Authorization": "Bearer " + read_key(),
        "Content-Type": "application/json",
    })
    try:
        with urllib.request.urlopen(req, timeout=180) as r:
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
        print("===== " + p.name + " =====")
        t = describe(p)
        print(t)
        if t:
            (HERE / "raw" / (p.stem + "_desc.txt")).write_text(t, encoding="utf-8")

