"""5 个新音效接入的静态验收。

检查：
- 5 个 wav 的格式 / 时长 / 非静音；
- 对应 .import、原件归档、待加入源文件已移除、哈希一致；
- AudioManager 的映射与文档 / 决策 #295 / backlog；
- readme.md 未被改动、git diff --check 通过。

输出固定字段供 P0-EXEC.yml 记录；任一失败时退出码为 1。
"""

from __future__ import annotations

import hashlib
import json
import subprocess
import sys
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ASSET_DIR = ROOT / "assets" / "audio" / "sfx"
SOURCE_ROOT = ROOT.parent / "山海伏魔录_素材原件"
PENDING_DIR = SOURCE_ROOT / "待加入"
ARCHIVE_DIR = SOURCE_ROOT / "已加入" / "音效"
REPORT_PATH = ROOT / ".plan-mode" / "audio_sfx_report.json"
README_PATH = ROOT / "readme.md"
DECISIONS_PATH = ROOT / "docs" / "bible" / "99_decisions.md"

SOUNDS = [
    {"id": "menu_button", "source": "菜单按钮.wav", "channels": 2, "seconds": 0.40},
    {"id": "start_battle", "source": "开始战斗.wav", "channels": 2, "seconds": 0.48},
    {"id": "ultimate_click", "source": "奥义点击音效.wav", "channels": 1, "seconds": 1.55},
    {"id": "gain_shield", "source": "获得护盾.wav", "channels": 2, "seconds": 2.05},
    {"id": "attack_hit", "source": "攻击命中.wav", "channels": 2, "seconds": 0.92},
]

README_BASELINE = "版本：2026年12月25日 17:34"
AUDIO_MANAGER = ROOT / "scripts" / "audio_manager.gd"
TEST_DIR = ROOT / "tests"
DOCS = ROOT / "docs"
BIBLE = DOCS / "bible"


def _sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest().upper()


def _read(path: Path) -> str:
    return path.read_text(encoding="utf-8-sig")


def _check_wave(path: Path, expected: dict[str, object]) -> bool:
    if not path.is_file():
        return False
    try:
        with wave.open(str(path), "rb") as handle:
            channels = handle.getnchannels()
            width = handle.getsampwidth()
            rate = handle.getframerate()
            frames = handle.readframes(handle.getnframes())
    except (wave.Error, OSError, EOFError):
        return False
    seconds = len(frames) / (channels * width * rate) if rate and channels and width else 0.0
    return (
        channels == expected["channels"]
        and width == 2
        and rate == 48000
        and abs(seconds - float(expected["seconds"])) <= 0.01
        and any(byte != 0 for byte in frames)
    )


def main() -> int:
    failures: list[str] = []
    report = json.loads(_read(REPORT_PATH)) if REPORT_PATH.is_file() else {}
    report_by_id = {entry.get("id"): entry for entry in report.get("sounds", [])}

    sound_files_ok = True
    source_archived = True
    pending_removed = True
    import_files_ok = True
    hashes_ok = True
    for sound in SOUNDS:
        output = ASSET_DIR / f"{sound['id']}.wav"
        archive = ARCHIVE_DIR / sound["source"]
        pending = PENDING_DIR / sound["source"]
        if not _check_wave(output, sound):
            sound_files_ok = False
            failures.append(f"音效文件格式 / 时长 / 非静音不符：{output}")
        if not output.with_name(output.name + ".import").is_file():
            import_files_ok = False
            failures.append(f"缺少导入旁文件：{output.name}.import")
        if not archive.is_file():
            source_archived = False
            failures.append(f"原件未归档：{archive}")
        if pending.exists():
            pending_removed = False
            failures.append(f"待加入仍残留源文件：{pending}")
        if archive.is_file() and output.is_file():
            if _sha256(archive) != _sha256(output):
                hashes_ok = False
                failures.append(f"输出与原件哈希不一致：{output.name}")
            entry = report_by_id.get(sound["id"], {})
            if entry.get("sha256") != _sha256(output) or entry.get("bytes") != output.stat().st_size:
                hashes_ok = False
                failures.append(f"报告记录不一致：{sound['id']}")

    audio_source = _read(AUDIO_MANAGER)
    audio_map_ok = all(
        f'"res://assets/audio/sfx/{sound["id"]}.wav"' in audio_source
        for sound in SOUNDS
    ) and "func play_sfx" in audio_source and "func button_sfx_id" in audio_source

    docs_checks = {
        "06_audio": (
            (BIBLE / "06_audio.md").is_file()
            and all(sound["id"] in _read(BIBLE / "06_audio.md") for sound in SOUNDS)
            and "player_hit_visual" in _read(BIBLE / "06_audio.md")
            and "player_shield_gained" in _read(BIBLE / "06_audio.md")
            and "sfx_id" in _read(BIBLE / "06_audio.md")
        ),
        "_index": "| 已建立 |" in _read(BIBLE / "_index.md")
        and "06_audio.md" in _read(BIBLE / "_index.md"),
        "11_assets": all(
            f"assets/audio/sfx/{sound['id']}.wav" in _read(BIBLE / "11_assets.md")
            for sound in SOUNDS
        ),
        "07_file_layout": (
            "audio_manager_smoke.gd" in _read(BIBLE / "07_file_layout.md")
            and "process_audio_sfx.py" in _read(BIBLE / "07_file_layout.md")
            and "assets/audio/" in _read(BIBLE / "07_file_layout.md")
        ),
        "08_naming": (
            "sfx_id" in _read(BIBLE / "08_naming.md")
            and "player_hit_visual" in _read(BIBLE / "08_naming.md")
            and "player_shield_gained" in _read(BIBLE / "08_naming.md")
        ),
        "handoff": (
            "audio_manager" in _read(DOCS / "handoff.md")
            and "5 个音效" in _read(DOCS / "handoff.md")
        ),
        "backlog_audio_removed": "`AUDIO-1`" not in _read(DOCS / "Priority_Backlog.md"),
        "audio_test_exists": (TEST_DIR / "audio_manager_smoke.gd").is_file(),
    }
    docs_ok = all(docs_checks.values())
    failures.extend(f"文档检查失败：{name}" for name, ok in docs_checks.items() if not ok)

    decision_text = _read(DECISIONS_PATH)
    decision_295 = "## 决策 #295 — 2026-12-25" in decision_text \
        and "AudioManager.SFX" in decision_text

    readme_unchanged = README_PATH.is_file() and _read(README_PATH).strip() == README_BASELINE

    diff_result = subprocess.run(
        ["git", "diff", "--check"],
        cwd=ROOT,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )
    diff_check_exit = diff_result.returncode

    checks = {
        "SOUND_FILES_OK": sound_files_ok,
        "SOURCE_ARCHIVED": source_archived,
        "PENDING_REMOVED": pending_removed,
        "IMPORT_FILES_OK": import_files_ok,
        "HASHES_OK": hashes_ok,
        "AUDIO_MAP_OK": audio_map_ok,
        "DOCS_OK": docs_ok,
        "DECISION_295": decision_295,
        "README_UNCHANGED": readme_unchanged,
    }
    for name, value in checks.items():
        print(f"{name}={value}")
    print(f"DIFF_CHECK_EXIT={diff_check_exit}")
    for failure in failures:
        print(f"FAILED: {failure}", file=sys.stderr)
    if diff_result.stdout.strip():
        print(diff_result.stdout.strip(), file=sys.stderr)
    acceptance_ok = all(checks.values()) and diff_check_exit == 0
    print(f"ACCEPTANCE_EXIT={0 if acceptance_ok else 1}")
    return 0 if acceptance_ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
