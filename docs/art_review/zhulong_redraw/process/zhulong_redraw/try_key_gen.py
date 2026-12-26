import json
import os
import re
import sys
from pathlib import Path

import gen_zhulong as g


def main():
    name = sys.argv[1]
    idx = int(sys.argv[2])
    t = (Path(os.environ["USERPROFILE"]) / ".dsh" / ".credentials.yaml").read_text(encoding="utf-8")
    m = re.search(r"^\s*" + name + r":\s*[\"']?([^\s\"']+)", t, re.M)
    if not m:
        raise SystemExit("key " + name + " not found")
    key = m.group(1).strip()
    g.read_key = lambda: (name, key)
    prompts = json.loads((g.HERE / "prompts.json").read_text(encoding="utf-8"))
    if len(sys.argv) > 3 and Path(sys.argv[3]).is_file():
        prompt = Path(sys.argv[3]).read_text(encoding="utf-8").strip()
    else:
        prompt = prompts[idx if idx < len(prompts) else 1]
    print("using", name, "for c%d" % idx)
    print("RESULT", g.generate(idx, prompt))


if __name__ == "__main__":
    main()
