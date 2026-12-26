import json
import os
import re
import sys
import time
import urllib.request
import urllib.error
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT = HERE / "raw"
OUT.mkdir(parents=True, exist_ok=True)
CRED = Path(os.environ["USERPROFILE"]) / ".dsh" / ".credentials.yaml"
ENDPOINT = "https://dashscope.aliyuncs.com/api/v1/services/aigc/multimodal-generation/generation"


def read_key():
    text = CRED.read_text(encoding="utf-8")
    for name in ("BAILIAN_API_KEY", "GAN_BAILIAN_API_KEY"):
        m = re.search(r"^\s*" + name + r":\s*[\"']?([^\s\"']+)", text, re.M)
        if m:
            return name, m.group(1).strip()
    raise SystemExit("no usable key found")


def generate(idx, prompt):
    name, key = read_key()
    body = {
        "model": "qwen-image-3.0",
        "input": {"messages": [{"role": "user", "content": [{"text": prompt}]}]},
        "parameters": {"size": "1328*1328", "prompt_extend": False, "watermark": False},
    }
    data = json.dumps(body, ensure_ascii=False).encode("utf-8")
    req = urllib.request.Request(ENDPOINT, data=data, method="POST", headers={
        "Authorization": "Bearer " + key,
        "Content-Type": "application/json; charset=utf-8",
    })
    t0 = time.time()
    try:
        with urllib.request.urlopen(req, timeout=300) as r:
            payload = json.loads(r.read().decode("utf-8"))
    except urllib.error.HTTPError as e:
        print("HTTP ERROR", e.code)
        txt = e.read().decode("utf-8", "replace")
        print(txt[:1000])
        return False
    (OUT / f"c{idx}_response.json").write_text(json.dumps(payload, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"c{idx} response keys={list(payload)} elapsed={time.time()-t0:.1f}s")
    url = None
    try:
        content = payload["output"]["choices"][0]["message"]["content"]
        for c in content:
            if isinstance(c, dict):
                for k in ("image", "image_url", "url"):
                    if isinstance(c.get(k), str) and c[k].startswith("http"):
                        url = c[k]
                        break
            if url:
                break
    except Exception as e:
        print("parse warning", repr(e))
    if not url:
        print(json.dumps(payload, ensure_ascii=False)[:1500])
        return False
    img_req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    with urllib.request.urlopen(img_req, timeout=180) as r:
        blob = r.read()
    p = OUT / f"c{idx}.png"
    p.write_bytes(blob)
    print(f"saved {p} ({len(blob)} bytes)")
    try:
        from PIL import Image
        im = Image.open(p)
        print("format", im.format, im.size, im.mode)
    except Exception as e:
        print("image check warning", repr(e))
    return True


if __name__ == "__main__":
    prompts = json.loads((HERE / "prompts.json").read_text(encoding="utf-8"))
    which = [int(x) for x in sys.argv[1:]] or list(range(len(prompts)))
    for i in which:
        print("generating", i)
        generate(i, prompts[i])
