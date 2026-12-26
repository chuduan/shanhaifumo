import base64
import json
import sys
import urllib.request
from pathlib import Path

HERE = Path(__file__).resolve().parent
from audit_v2 import read_key

ENDPOINT = "https://dashscope.aliyuncs.com/compatible-mode/v1/chat/completions"


def ask(paths, question, model="qwen3-vl-plus"):
    content = [{"type": "text", "text": question}]
    for p in paths:
        b64 = base64.b64encode(Path(p).read_bytes()).decode("ascii")
        content.append({"type": "image_url", "image_url": {"url": "data:image/jpeg;base64," + b64}})
    body = {"model": model, "messages": [{"role": "user", "content": content}], "temperature": 0.2, "max_tokens": 1600}
    req = urllib.request.Request(ENDPOINT, data=json.dumps(body).encode("utf-8"), method="POST", headers={
        "Authorization": "Bearer " + read_key(), "Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=240) as r:
        payload = json.load(r)
    text = payload["choices"][0]["message"]["content"]
    if isinstance(text, list):
        text = "\n".join(x.get("text", "") for x in text if isinstance(x, dict))
    return text


if __name__ == "__main__":
    tag = sys.argv[1]
    q = (
        "图1是作者认可的赤龙底稿E，图2是对它的修改稿" + tag + "。请以美术审稿人眼光对比：\n"
        "1) 图2是不是同一条龙、同一姿态和构图？有没有把龙头、身体走向、配色或整体画风改坏，或产生明显变形、抠图边？\n"
        "2) 在图2里数爪：可见几条腿/几只爪？两条前腿是否已经从腰腹移到颈后胸肩正确位置、连接自然不悬空、不挡脸？两只后腿的髋/膝/爪是否解剖自然，是否还有多余/错位/畸形/与尾毛糊在一起？\n"
        "3) 图2有哪些新缺陷？相比图1是否真的修对了四肢？若不行，最该改哪里、下一步怎么改？是否比图1更好？\n"
        "请具体，不奉承，200-350字。"
    )
    for model in ("qwen3-vl-plus", "qwen3.8-omni-flash"):
        t = ask([HERE / "raw" / "e.png", HERE / "raw" / f"{tag}.png"], q, model=model)
        print("=====", tag, model, "=====")
        print(t)
        (HERE / "raw" / f"{tag}_compare_{model.replace('.', '_')}.txt").write_text(t or "", encoding="utf-8")
