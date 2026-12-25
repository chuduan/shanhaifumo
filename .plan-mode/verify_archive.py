import csv
import hashlib
from pathlib import Path

repo = Path(__file__).resolve().parent.parent
root = (repo.parent / "山海伏魔录_素材原件").resolve()
joined = root / "已加入"
pending = root / "待加入"
desktop = Path(r"C:\Users\Administrator\Desktop\新建文件夹")
rows = list(csv.DictReader((repo / ".plan-mode" / "source_hashes.csv").open(encoding="utf-8-sig")))

hash_ok = 0
joined_ok = 0
pending_left = 0
desktop_left = 0
for row in rows:
    rel = row["path"]
    dest = joined / rel
    if dest.exists():
        joined_ok += 1
    if (pending / rel).exists():
        pending_left += 1
    if (desktop / Path(rel).name).exists():
        desktop_left += 1
    if dest.exists():
        digest = hashlib.sha256(dest.read_bytes()).hexdigest().upper()
        if digest == row["sha256"].upper():
            hash_ok += 1

print(f"ARCHIVE_OK {joined_ok}")
print(f"HASHES_OK {hash_ok}")
print(f"DESKTOP_LEFT {desktop_left}")
print(f"PENDING_LEFT {pending_left}")
if joined_ok == 7 and hash_ok == 7 and desktop_left == 0 and pending_left == 0:
    print("ARCHIVE_PASS")
else:
    print("ARCHIVE_FAIL")
    raise SystemExit(1)
