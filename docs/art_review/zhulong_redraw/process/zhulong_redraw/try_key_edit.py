import base64
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

import gen_zhulong as g
import edit_zhulong as e


def main():
    src = Path(sys.argv[1])
    out_idx = int(sys.argv[2])
    prompt = sys.argv[3]
    if Path(prompt).is_file():
        prompt = Path(prompt).read_text(encoding="utf-8").strip()
    t = (Path(os.environ["USERPROFILE"]) / ".dsh" / ".credentials.yaml").read_text(encoding="utf-8")
    m = re.search(r"^\s*GAN_BAILIAN_API_KEY:\s*[\"']?([^\s\"']+)", t, re.M)
    key = m.group(1).strip()
    b64 = base64.b64encode(src.read_bytes()).decode("ascii")
    body = {
        "model": "qwen-image-3.0",
        "input": {"messages": [{"role": "user", "content": [
            {"image": "data:image/png;base64," + b64},
            {"text": prompt},
        ]}]},
        "parameters": {"size": "1328*1328", "prompt_extend": False, "watermark": False},
    }
    req = urllib.request.Request(g.ENDPOINT, data=json.dumps(body, ensure_ascii=False).encode("utf-8"),
                                 method="POST", headers={
                                     "Authorization": "Bearer " + key,
                                     "Content-Type": "application/json; charset=utf-8"})
    t0 = time.time()
    try:
        with urllib.request.urlopen(req, timeout=300) as r:
            payload = json.loads(r.read().decode("utf-8"))
    except urllib.error.HTTPError as ex:
        print("HTTP ERROR", ex.code, ex.read().decode("utf-8", "replace")[:1200])
        return
    (g.OUT / f"c{out_idx}_edit_response.json").write_text(json.dumps(payload, ensure_ascii=False, indent=2), encoding="utf-8")
    print("elapsed", round(time.time() - t0, 1), "keys", list(payload))
    url = None
    try:
        for c in payload["output"]["choices"][0]["message"]["content"]:
            if isinstance(c, dict):
                for k in ("image", "image_url", "url"):
                    v = c.get(k)
                    if isinstance(v, str) and v.startswith("http"):
                        url = v
                        break
            if url:
                break
    except Exception as ex:
        print("parse warning", repr(ex))
    if not url:
        print(json.dumps(payload, ensure_ascii=False)[:1500])
        return
    with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"}), timeout=180) as r:
        blob = r.read()
    p = g.OUT / f"c{out_idx}.png"
    p.write_bytes(blob)
    print("saved", p, len(blob))


if __name__ == "__main__":
    main()
