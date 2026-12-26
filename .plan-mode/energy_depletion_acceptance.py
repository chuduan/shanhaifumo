"""能量枯竭超额出牌 bug 修复的静态验收。

检查源码返回值、回归断言、BUG-34、决策 #296、相关 Bible / handoff 与 readme / whitespace。
"""

from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BATTLE = ROOT / "scripts" / "battle.gd"
BATTLE_TEST = ROOT / "tests" / "battle_smoke.gd"
BUG_LOG = ROOT / "docs" / "bug解决.md"
DECISIONS = ROOT / "docs" / "bible" / "99_decisions.md"
BIBLE = ROOT / "docs" / "bible"
README = ROOT / "readme.md"
README_BASELINE = "版本：2026年12月25日 17:34"


def _read(path: Path) -> str:
    return path.read_text(encoding="utf-8-sig")


def main() -> int:
    failures: list[str] = []
    battle_source = _read(BATTLE)
    match = re.search(
        r"func _apply_energy_depletion_overplay_damage\(\) -> bool:(.*?)(?=\nfunc |\Z)",
        battle_source,
        re.DOTALL,
    )
    body = match.group(1) if match else ""
    code_fix_ok = (
        "return _check_combat_end()" in body
        and "return true" not in body
    )
    if not code_fix_ok:
        failures.append("反噬函数应返回 _check_combat_end() 且不再无条件 return true")

    test_source = _read(BATTLE_TEST)
    regression_tests_ok = all(
        phrase in test_source
        for phrase in [
            "反噬后仍应结算牌面伤害",
            "反噬被护盾完全吸收时仍应结算牌面伤害",
            "反噬致死时不应再结算牌面效果",
            "超额反噬把污染打满时应判负",
        ]
    )
    if not regression_tests_ok:
        failures.append("battle_smoke 缺少完整回归断言")

    bug_34 = (
        "## BUG-34" in _read(BUG_LOG)
        and "能量枯竭" in _read(BUG_LOG)
        and "已解决" in _read(BUG_LOG)
    )
    if not bug_34:
        failures.append("bug解决.md 缺少 BUG-34 / 已解决记录")

    decision_296 = (
        "## 决策 #296 — 2026-12-25" in _read(DECISIONS)
        and "反噬" in _read(DECISIONS)
    )
    if not decision_296:
        failures.append("99_decisions.md 缺少决策 #296")

    docs_checks = {
        "entities": "反噬后牌面效果仍照常结算，只有反噬导致战败才中止"
        in _read(BIBLE / "02_entities.md"),
        "rules": "只有反噬导致战败才中止" in _read(BIBLE / "03_rules.md"),
        "combat": "能量枯竭超额出牌" in _read(BIBLE / "04_combat.md")
        and "不再结算牌面效果" in _read(BIBLE / "04_combat.md"),
        "index": "只有反噬导致战败才中止" in _read(BIBLE / "_index.md"),
        "handoff": "能量枯竭超额出牌" in _read(ROOT / "docs" / "handoff.md")
        and "致死中止" in _read(ROOT / "docs" / "handoff.md"),
    }
    docs_ok = all(docs_checks.values())
    failures.extend(f"文档缺少约定：{name}" for name, ok in docs_checks.items() if not ok)

    readme_unchanged = README.is_file() and _read(README).strip() == README_BASELINE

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
        "REGRESSION_TESTS_OK": code_fix_ok and regression_tests_ok,
        "BUG_34": bug_34,
        "DECISION_296": decision_296,
        "DOCS_OK": docs_ok,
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
