"""本轮 7 项修复的静态验收：素材、配置引用、文档与工作区状态。"""

from __future__ import annotations

import subprocess
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCE_ROOT = ROOT.parent / "山海伏魔录_素材原件"
SCROLL_ARCHIVE = SOURCE_ROOT / "已加入" / "地图" / "卷轴.png"
SCROLL_PENDING = SOURCE_ROOT / "待加入" / "卷轴.png"


def _unique_colors(path: Path) -> int:
    image = Image.open(path).convert("RGB")
    array = np.asarray(image)
    return int(np.unique(array.reshape(-1, 3), axis=0).shape[0])


def _image_ok(path: Path, size: tuple[int, int], min_colors: int) -> bool:
    if not path.is_file():
        return False
    with Image.open(path) as image:
        if image.size != size:
            return False
    return _unique_colors(path) >= min_colors


def _git(*args: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        ["git", *args], cwd=ROOT, text=True, capture_output=True)


def _text(path: Path) -> str:
    return path.read_text(encoding="utf-8")


def main() -> None:
    scroll_ok = (
        _image_ok(ROOT / "assets/textures/map/scroll_axle.png", (200, 1080), 100)
        and _image_ok(ROOT / "assets/textures/map/scroll_desk.png", (760, 1080), 100)
    )
    deck_icon_ok = _image_ok(
        ROOT / "assets/textures/ui_hud/hud_deck_button.png", (64, 64), 100)
    start_button_ok = _image_ok(
        ROOT / "assets/textures/mainmenu/menu_button_normal.png", (436, 98), 100)
    source_archived = SCROLL_ARCHIVE.is_file() and not SCROLL_PENDING.exists()

    in_game_settings = _text(ROOT / "data/in_game_settings.tres")
    menu_settings = _text(ROOT / "data/menu_settings.tres")
    config_ok = (
        "hud_deck_button.png" in in_game_settings
        and 'texture_normal = ExtResource("201_deck_button")' in in_game_settings
        and "button_label_visible = false" in menu_settings
        and "menu_button_normal.png" in menu_settings
    )

    docs = {
        "05_ui_hud/main_menu.md": ["button_label_visible", "436×98"],
        "05_ui_hud/battle.md": ["hud_deck_button.png", "网瘾少年", "z_index=2"],
        "14_roles.md": ["临时电量优先于永久电量", "不进入无极的旋转整鱼模式"],
        "11_assets.md": ["hud_deck_button.png", "卷轴素材来源", "436×98"],
        "07_file_layout.md": [
            "hud_deck_button.png", "process_map_scroll.py", "process_ui_button_art.py"],
        "08_naming.md": ["button_label_visible"],
    }
    docs_ok = True
    for relative, needles in docs.items():
        content = _text(ROOT / "docs/bible" / relative)
        if not all(needle in content for needle in needles):
            docs_ok = False
            print("MISSING_DOC=" + relative)
    decision_294 = "## 决策 #294 — 2026-12-25" in _text(
        ROOT / "docs/bible/99_decisions.md")

    readme_unchanged = _git("diff", "--quiet", "--", "readme.md").returncode == 0
    diff_check = _git("diff", "--check")

    print(f"SCROLL_ASSETS_OK={scroll_ok}")
    print(f"DECK_ICON_OK={deck_icon_ok}")
    print(f"START_BUTTON_OK={start_button_ok}")
    print(f"SOURCE_ARCHIVED={source_archived}")
    print(f"CONFIG_REFS_OK={config_ok}")
    print(f"DOCS_OK={docs_ok}")
    print(f"DECISION_294={decision_294}")
    print(f"README_UNCHANGED={readme_unchanged}")
    print(f"DIFF_CHECK_EXIT={diff_check.returncode}")

    if diff_check.returncode != 0:
        print(diff_check.stdout.strip())
        print(diff_check.stderr.strip())


if __name__ == "__main__":
    main()
