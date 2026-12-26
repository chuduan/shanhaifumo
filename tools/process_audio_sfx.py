"""把「待加入」的 5 个新音效接入工程，并归档原件。

源文件在 ``../山海伏魔录_素材原件/待加入/``（中文文件名）；本脚本把它们
按 ASCII 输出名复制到 ``assets/audio/sfx/``，再把原件移到
``../山海伏魔录_素材原件/已加入/音效/``，因此可以重复运行。

输出文件名与 ``AudioManager.SFX`` 中的事件 id 一一对应：
- 菜单按钮.wav        -> menu_button.wav
- 开始战斗.wav        -> start_battle.wav
- 奥义点击音效.wav    -> ultimate_click.wav
- 获得护盾.wav        -> gain_shield.wav
- 攻击命中.wav        -> attack_hit.wav

只做格式校验与非静音校验，不改写音频内容。写
``.plan-mode/audio_sfx_report.json`` 并登记 ``.plan-mode/source_hashes.csv``。
"""

from __future__ import annotations

import array
import csv
import hashlib
import json
import math
import shutil
import sys
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE_ROOT = ROOT.parent / "山海伏魔录_素材原件"
PENDING_DIR = SOURCE_ROOT / "待加入"
ARCHIVED_DIR = SOURCE_ROOT / "已加入" / "音效"
SFX_DIR = ROOT / "assets" / "audio" / "sfx"
REPORT_PATH = ROOT / ".plan-mode" / "audio_sfx_report.json"
HASH_PATH = ROOT / ".plan-mode" / "source_hashes.csv"

SOUNDS = [
    {"id": "menu_button", "source": "菜单按钮.wav", "output": "menu_button.wav"},
    {"id": "start_battle", "source": "开始战斗.wav", "output": "start_battle.wav"},
    {"id": "ultimate_click", "source": "奥义点击音效.wav", "output": "ultimate_click.wav"},
    {"id": "gain_shield", "source": "获得护盾.wav", "output": "gain_shield.wav"},
    {"id": "attack_hit", "source": "攻击命中.wav", "output": "attack_hit.wav"},
]


def _file_sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest().upper()


def _find_source(sound: dict[str, str]) -> tuple[Path, str]:
    pending = PENDING_DIR / sound["source"]
    archived = ARCHIVED_DIR / sound["source"]
    if pending.is_file():
        return pending, "pending"
    if archived.is_file():
        return archived, "archived"
    raise FileNotFoundError(
        f"找不到音效源文件：{sound['source']}（查过待加入与已加入/音效）")


def _analyze_wave(path: Path) -> dict[str, object]:
    with wave.open(str(path), "rb") as handle:
        channels = handle.getnchannels()
        sample_width = handle.getsampwidth()
        sample_rate = handle.getframerate()
        frame_count = handle.getnframes()
        frames = handle.readframes(frame_count)
    if sample_width != 2:
        raise ValueError(f"{path.name} 不是 16-bit PCM（sample_width={sample_width}）")
    samples = array.array("h")
    samples.frombytes(frames)
    if sys.byteorder != "little":
        samples.byteswap()
    peak = max((abs(value) for value in samples), default=0)
    rms = math.sqrt(
        sum(float(value) * float(value) for value in samples) / len(samples)
    ) if samples else 0.0
    return {
        "channels": channels,
        "sample_width": sample_width,
        "sample_rate": sample_rate,
        "frames": frame_count,
        "seconds": round(frame_count / sample_rate, 3) if sample_rate else 0.0,
        "peak": peak,
        "rms": round(rms, 2),
        "silent": peak == 0,
    }


def _append_hash(path_text: str, source_path: Path) -> None:
    rows: list[dict[str, str]] = []
    if HASH_PATH.is_file():
        with HASH_PATH.open("r", encoding="utf-8-sig", newline="") as handle:
            rows = list(csv.DictReader(handle))
    rows = [row for row in rows if row.get("path") != path_text]
    rows.append({
        "path": path_text,
        "sha256": _file_sha256(source_path),
        "bytes": str(source_path.stat().st_size),
    })
    with HASH_PATH.open("w", encoding="utf-8", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=["path", "sha256", "bytes"])
        writer.writeheader()
        writer.writerows(rows)


def _archive_source(source: Path) -> Path:
    ARCHIVED_DIR.mkdir(parents=True, exist_ok=True)
    destination = ARCHIVED_DIR / source.name
    if source.parent == PENDING_DIR:
        if destination.exists():
            destination.unlink()
        shutil.move(str(source), str(destination))
    return destination


def main() -> None:
    SFX_DIR.mkdir(parents=True, exist_ok=True)
    report: dict[str, object] = {
        "source_root": str(SOURCE_ROOT),
        "archive_dir": str(ARCHIVED_DIR),
        "output_dir": str(SFX_DIR),
        "sounds": [],
    }
    for sound in SOUNDS:
        source, origin = _find_source(sound)
        analysis = _analyze_wave(source)
        if analysis["silent"]:
            raise ValueError(f"{source.name} 是静音文件")
        output = SFX_DIR / sound["output"]
        shutil.copyfile(source, output)
        archive_path = _archive_source(source)
        output_sha = _file_sha256(output)
        archive_sha = _file_sha256(archive_path)
        if output_sha != archive_sha:
            raise ValueError(f"{output.name} 与归档原件哈希不一致")
        if output.stat().st_size != archive_path.stat().st_size:
            raise ValueError(f"{output.name} 与归档原件大小不一致")
        _append_hash("音效\\" + archive_path.name, archive_path)
        report["sounds"].append({
            "id": sound["id"],
            "source": sound["source"],
            "source_origin": origin,
            "output": str(output.relative_to(ROOT)).replace("\\", "/"),
            "archive": str(archive_path),
            "bytes": archive_path.stat().st_size,
            "sha256": archive_sha,
            **analysis,
        })

    REPORT_PATH.parent.mkdir(parents=True, exist_ok=True)
    REPORT_PATH.write_text(
        json.dumps(report, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    for entry in report["sounds"]:
        print(
            f"{entry['id']}: {entry['output']} <- {entry['source']} "
            f"({entry['channels']}ch, {entry['sample_rate']}Hz, "
            f"{entry['seconds']}s, peak={entry['peak']}, rms={entry['rms']})"
        )
    print(f"已归档 {len(report['sounds'])} 个音效原件到 {ARCHIVED_DIR}")


if __name__ == "__main__":
    main()
