"""本轮功能批次的静态验收：素材规格、资源配置、实现标记、测试、文档与 readme。

用法（项目根目录）：
    python .plan-mode/feature_batch_acceptance.py
"""

from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent


def read(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="utf-8")


def check(ok: bool, message: str) -> bool:
    if not ok:
        print(f"FAIL: {message}", file=sys.stderr)
    return ok


def git(*args: str) -> subprocess.CompletedProcess:
    return subprocess.run(["git", *args], cwd=ROOT, capture_output=True, text=True)


def main() -> int:
    # ---- 8 张秘技图标 ----
    icon_files = [
        "yunlan_ultimate.png", "yunliu_jueqi.png", "baguaguidao.png",
        "yinyang_daozhuan.png", "wangyin_duanwang.png", "yinian_luocha.png",
        "yinian_jiushi.png", "yinian_jingshi_wuliangjie.png",
    ]
    icons_ok = True
    for name in icon_files:
        path = ROOT / "assets" / "textures" / "roles" / name
        icons_ok &= check(path.exists(), f"缺少图标 {name}")
        if not path.exists():
            continue
        image = Image.open(path)
        icons_ok &= check(image.size == (512, 512), f"{name} 不是 512×512：{image.size}")
        icons_ok &= check(image.mode == "RGBA", f"{name} 不是 RGBA：{image.mode}")
        alpha = image.getchannel("A")
        icons_ok &= check(alpha.getbbox() == (0, 0, 512, 512),
            f"{name} 的圆形 alpha 未填满画布：{alpha.getbbox()}")
        for corner in ((0, 0), (511, 0), (0, 511), (511, 511)):
            icons_ok &= check(alpha.getpixel(corner) <= 5,
                f"{name} {corner} 角未透明")
        icons_ok &= check(alpha.getpixel((256, 256)) >= 240,
            f"{name} 中心不透明度不足")

    # 无极能量图裁掉透明留白并填满 512²
    energy_path = ROOT / "assets" / "textures" / "roles" / "energy.png"
    energy_ok = check(energy_path.exists(), "缺少 energy.png")
    if energy_path.exists():
        energy = Image.open(energy_path)
        energy_ok &= check(energy.size == (512, 512), f"energy.png 不是 512²：{energy.size}")
        energy_ok &= check(energy.mode == "RGBA", f"energy.png 不是 RGBA：{energy.mode}")
        energy_ok &= check(energy.getchannel("A").getbbox() == (0, 0, 512, 512),
            "energy.png 仍有透明留白")
    icons_ok &= energy_ok

    # ---- 两张海报 ----
    posters_ok = True
    for name in ("wuji_poster.png", "yinian_poster.png"):
        path = ROOT / "assets" / "textures" / "roles" / name
        posters_ok &= check(path.exists(), f"缺少海报 {name}")
        if path.exists():
            image = Image.open(path)
            posters_ok &= check(image.size == (1920, 1080),
                f"{name} 不是 1920×1080：{image.size}")
    posters_ok &= check("240, 0, 1920, 945" in read("tools/process_role_posters.py"),
        "无极海报的 16:9 去水印取景未记录在处理脚本里")

    # ---- 资源映射 ----
    mapping_ok = True
    ultimate_files = {
        "yunliu_jueqi.tres": "yunliu_jueqi.png",
        "wangyin_duanwang.tres": "wangyin_duanwang.png",
        "yinyang_daozhuan.tres": "yinyang_daozhuan.png",
        "yinian_luocha.tres": "yinian_luocha.png",
        "yinian_jiushi.tres": "yinian_jiushi.png",
        "yinian_jingshi_wuliangjie.tres": "yinian_jingshi_wuliangjie.png",
    }
    for resource_name, icon_name in ultimate_files.items():
        text = read(f"data/ultimates/{resource_name}")
        mapping_ok &= check(f"roles/{icon_name}" in text,
            f"{resource_name} 未引用 roles/{icon_name}")
        mapping_ok &= check("ultimate_texture = ExtResource" in text,
            f"{resource_name} 缺少 ultimate_texture")
    wuji_text = read("data/roles/wuji.tres")
    mapping_ok &= check("roles/baguaguidao.png" in wuji_text,
        "wuji.tres 未引用 baguaguidao.png")
    mapping_ok &= check("ultimate_texture = ExtResource" in wuji_text,
        "wuji.tres 的八卦归道缺少 ultimate_texture")
    yunlan_text = read("data/roles/yunlan.tres")
    mapping_ok &= check("roles/yunlan_ultimate.png" in yunlan_text,
        "yunlan.tres 未引用 yunlan_ultimate.png")
    mapping_ok &= check("poster_texture = ExtResource" in wuji_text,
        "wuji.tres 缺少 poster_texture")
    mapping_ok &= check("roles/wuji_poster.png" in wuji_text,
        "wuji.tres 未引用 wuji_poster.png")
    yinian_text = read("data/roles/yinian.tres")
    mapping_ok &= check("roles/yinian_poster.png" in yinian_text,
        "yinian.tres 未引用 yinian_poster.png")

    # ---- 难度 ----
    difficulty_ok = True
    difficulty_text = read("data/difficulty_settings.tres")
    expected_difficulty = [
        ('difficulty_id = "easy"', 'display_name = "简单"', "0.8", "0.9"),
        ('difficulty_id = "normal"', 'display_name = "普通"', "1.0", "1.0"),
        ('difficulty_id = "hard"', 'display_name = "困难"', "1.25", "1.1"),
        ('difficulty_id = "hell"', 'display_name = "地狱"', "1.5", "1.25"),
    ]
    for diff_id, display, damage, health in expected_difficulty:
        difficulty_ok &= check(diff_id in difficulty_text, f"缺少难度 {diff_id}")
        difficulty_ok &= check(display in difficulty_text, f"缺少难度名 {display}")
        difficulty_ok &= check(f"enemy_damage_multiplier = {damage}" in difficulty_text,
            f"{display} 的伤害倍率不是 {damage}")
        difficulty_ok &= check(f"enemy_health_multiplier = {health}" in difficulty_text,
            f"{display} 的生命倍率不是 {health}")
    difficulty_ok &= check('default_difficulty_id = "normal"' in difficulty_text,
        "默认难度不是普通")
    for rel in ("scripts/difficulty_level_definition.gd", "scripts/difficulty_settings.gd"):
        difficulty_ok &= check((ROOT / rel).exists(), f"缺少 {rel}")

    # ---- 存档与实现标记 ----
    save_ok = True
    save_text = read("scripts/save_manager.gd")
    for marker in (
        "signal save_slots_changed", "SAVE_SLOTS_PATH", "saves.json",
        "func get_save_slots", "func get_current_save_id", "func get_current_save",
        "func select_save", "func create_save", "func rename_save",
        "func delete_save", "func mark_level_cleared", "func is_level_unlocked",
        "func save_progress_text", "func next_level_number", "func max_level_number",
        "func get_difficulty_id", "func set_difficulty_id", "func get_difficulty",
    ):
        save_ok &= check(marker in save_text, f"save_manager.gd 缺少 {marker}")
    battle_text = read("scripts/battle.gd")
    battle_state_text = read("scripts/battle_enemy_state.gd")
    in_game_text = read("scripts/in_game.gd")
    map_text = read("scripts/map_screen.gd")
    settings_text = read("scripts/settings_overlay.gd")
    for marker in ("new_difficulty: DifficultyLevelDefinition",
            "_difficulty_damage_multiplier", "_difficulty_health_multiplier",
            "mark_level_cleared"):
        save_ok &= check(marker in battle_text or marker in in_game_text,
            f"战斗 / 局内缺少 {marker}")
    save_ok &= check("new_health_multiplier" in battle_state_text
        and "health_multiplier" in battle_state_text,
        "BattleEnemyState 未接入生命倍率")
    save_ok &= check("is_level_unlocked" in map_text and "save_slots_changed" in map_text,
        "MapScreen 未接入解锁 / 存档信号")
    for marker in ("DifficultyOptions", "ContentBox_save", "SaveNameDialog",
            "SaveDeleteDialog", "SaveReadonlyHint", "set_in_game"):
        save_ok &= check(marker in settings_text, f"SettingsOverlay 缺少 {marker}")
    save_ok &= check("ContentBox_save" in settings_text and "NewSaveButton" in settings_text,
        "设置存档页实现不完整")

    # ---- 测试 ----
    tests_ok = True
    test_files = sorted((ROOT / "tests").glob("*_smoke.gd"))
    tests_ok &= check(len(test_files) == 57,
        f"测试数应为 57，实际 {len(test_files)}")
    for name in ("ultimate_icons_smoke.gd", "difficulty_smoke.gd",
            "save_slots_smoke.gd", "level_unlock_smoke.gd"):
        tests_ok &= check((ROOT / "tests" / name).exists(), f"缺少新测试 {name}")
    tests_ok &= check("8 项秘技应各用一张不同图标" in read("tests/ultimate_icons_smoke.gd"),
        "ultimate_icons 测试缺少 8 图标唯一性断言")
    tests_ok &= check("局内难度必须禁用" in read("tests/difficulty_smoke.gd"),
        "difficulty 测试缺少局内只读断言")
    tests_ok &= check("删光后应自动剩一档" in read("tests/save_slots_smoke.gd"),
        "save_slots 测试缺少删空重建断言")
    tests_ok &= check("未通关第 4 关时海经第 5 关应锁定" in read("tests/level_unlock_smoke.gd"),
        "level_unlock 测试缺少跨图解锁断言")
    tests_ok &= check("wuji.poster_texture != null" in read("tests/role_select_smoke.gd"),
        "role_select 测试未更新无极海报断言")
    tests_ok &= check("yunliu_jueqi.png" in read("tests/ultimate_play_fx_smoke.gd"),
        "ultimate_play_fx 测试未更新图标断言")
    tests_ok &= check("enemy_two_left_rise" in read("tests/in_game_smoke.gd"),
        "in_game 测试缺少双敌左移断言")
    tests_ok &= check("436, 124" in read("tests/main_menu_smoke.gd"),
        "main_menu 测试缺少按钮加高断言")

    # ---- 决策与文档 ----
    decisions_text = read("docs/bible/99_decisions.md")
    decisions_ok = all(f"## 决策 #{number} — 2026-12-26" in decisions_text
        for number in range(297, 302))

    docs_ok = True
    doc_expectations = {
        "docs/bible/03_rules.md": ["难度倍率", "enemy_damage_multiplier", "roundi"],
        "docs/bible/05_ui_hud/index.md": ["存档页", "难度下拉", "局内只读"],
        "docs/bible/05_ui_hud/battle.md": ["264×396", "enemy_two_left_rise", "512×512"],
        "docs/bible/05_ui_hud/main_menu.md": ["436×124"],
        "docs/bible/11_assets.md": ["wuji_poster.png", "yinian_poster.png",
            "energy.png", "512×512"],
        "docs/bible/12_levels.md": ["闯关解锁已实现", "cleared_levels"],
        "docs/bible/13_outer_flow.md": ["存档与闯关", "saves.json"],
        "docs/bible/14_roles.md": ["wuji_poster.png", "baguaguidao.png", "yunliu_jueqi.png"],
        "docs/bible/07_file_layout.md": ["process_ultimate_icons.py",
            "process_role_posters.py", "process_wuji_energy_icon.py", "saves.json"],
        "docs/bible/_index.md": ["已实现（决策 #301）", "难度选项"],
        "docs/bible/08_naming.md": ["多存档与难度", "ContentBox_save"],
        "docs/handoff.md": ["ultimate_icons", "difficulty", "save_slots",
            "level_unlock", "saves.json"],
        "docs/Priority_Backlog.md": ["已完成（决策 #301）"],
    }
    for rel, needles in doc_expectations.items():
        text = read(rel)
        for needle in needles:
            docs_ok &= check(needle in text, f"{rel} 缺少文档标记 {needle}")

    # ---- readme 未改 / git diff --check ----
    readme_result = git("diff", "--quiet", "HEAD", "--", "readme.md")
    readme_unchanged = readme_result.returncode == 0
    diff_check = git("diff", "--check")
    diff_check_exit = diff_check.returncode

    acceptance_exit = 0 if all([
        icons_ok, posters_ok, mapping_ok, difficulty_ok, save_ok, tests_ok,
        decisions_ok, docs_ok, readme_unchanged, diff_check_exit == 0,
    ]) else 1

    print(
        f"ICONS_OK={icons_ok}; POSTERS_OK={posters_ok}; MAPPING_OK={mapping_ok}; "
        f"DIFFICULTY_OK={difficulty_ok}; SAVE_OK={save_ok}; TESTS_OK={tests_ok}; "
        f"DECISIONS_OK={decisions_ok}; DOCS_OK={docs_ok}; "
        f"README_UNCHANGED={readme_unchanged}; DIFF_CHECK_EXIT={diff_check_exit}; "
        f"ACCEPTANCE_EXIT={acceptance_exit}"
    )
    return acceptance_exit


if __name__ == "__main__":
    raise SystemExit(main())
