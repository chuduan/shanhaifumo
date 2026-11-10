from pathlib import Path
import re

STATE_DIR = Path("assets/textures/state")
STATE_DIR.mkdir(parents=True, exist_ok=True)

# 风格：64x64，深色圆底 + 浅色图形
BG_NEGATIVE = "#4a2a1e"
BG_POSITIVE = "#23372f"
BG_SPECIAL = "#2b2b3a"
GLYPH = "#e9dcc0"
ACCENT = "#e59a5c"

ICONS = {
    "huangshang": (BG_POSITIVE, '''  <path d="M22 16h20l6 10-6 22H22l-6-22Z" fill="#e9dcc0"/>
  <path d="M26 16 32 26l6-10" fill="none" stroke="#23372f" stroke-width="2"/>
  <path d="M32 26v22" stroke="#23372f" stroke-width="2"/>'''),
    "stored_blood": (BG_SPECIAL, '''  <path d="M32 12c7 11 12 15 12 22a12 12 0 0 1-24 0c0-7 5-11 12-22Z" fill="#e59a5c"/>
  <path d="M26 34h12M26 39h12M26 44h8" stroke="#2b2b3a" stroke-width="2"/>'''),
    "water_mirror": (BG_POSITIVE, '''  <circle cx="32" cy="30" r="13" fill="none" stroke="#e9dcc0" stroke-width="4"/>
  <path d="M22 38c4 3 8 3 12 0s8-3 10 0" fill="none" stroke="#8fb8b0" stroke-width="3"/>'''),
    "shenming": (BG_POSITIVE, '''  <path d="M20 20h14v24H20Z" fill="#e9dcc0"/>
  <path d="M32 26h12v24H32Z" fill="#b9c9a8" opacity="0.9"/>
  <path d="M40 14l6 6-6 6" fill="none" stroke="#e9dcc0" stroke-width="3"/>'''),
    "hidden_dragon_guard": (BG_POSITIVE, '''  <path d="M32 12 48 19v13c0 10-8 17-16 20-8-3-16-10-16-20V19Z" fill="#e9dcc0"/>
  <path d="M24 32c6-6 12 6 18 0" fill="none" stroke="#23372f" stroke-width="3"/>'''),
    "hidden_dragon_attack": (BG_NEGATIVE, '''  <path d="M18 18c10 2 18 8 24 18-8 6-16 6-24 0" fill="#e9dcc0"/>
  <path d="M40 20l8 6-8 6" fill="none" stroke="#e59a5c" stroke-width="3"/>'''),
    "thunder_dormancy": (BG_NEGATIVE, '''  <path d="M36 10 22 34h9l-3 20 14-24h-9Z" fill="#e9dcc0"/>
  <circle cx="32" cy="32" r="27" fill="none" stroke="#e59a5c" stroke-width="1.5" opacity="0.6"/>'''),
    "thunder_dormancy_count": (BG_SPECIAL, '''  <path d="M30 14 20 32h7l-2 16 11-18h-7Z" fill="#e9dcc0"/>
  <path d="M40 30v18M40 30l-4 4M40 30l4 4" stroke="#e59a5c" stroke-width="3" fill="none"/>'''),
}

for name, (bg, glyph) in ICONS.items():
    svg = ('<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">\n'
           '<circle cx="32" cy="32" r="29" fill="%s"/>\n%s\n</svg>\n') % (bg, glyph)
    (STATE_DIR / (name + ".svg")).write_text(svg, encoding="utf-8")
print("icons written:", len(ICONS))

p = Path("data/in_game_settings.tres")
s = p.read_text(encoding="utf-8")

ids = [int(m) for m in re.findall(r'id="(\d+)_state_', s)]
next_id = max(ids) + 1 if ids else 59
ext_lines = []
for offset, name in enumerate(ICONS):
    ext_lines.append('[ext_resource type="Texture2D" path="res://assets/textures/state/%s.svg" id="%d_state_%s"]'
                     % (name, next_id + offset, name))
anchor = "\n[sub_resource type=\"Resource\" id=\"StateIcon_"
first_sub = s.find(anchor)
# 把 ext_resource 插到第一个 sub_resource 之前
s = s[:first_sub] + "\n" + "\n".join(ext_lines) + s[first_sub:]

labels = {
    "huangshang": ("黄裳", "受到的伤害转为存血，回合开始时层数 -1。", 0),
    "stored_blood": ("存血", "记录受到的伤害，可被回复类效果消耗。", 2),
    "water_mirror": ("水镜", "损失护盾时对伤害来源造成等量伤害。", 0),
    "shenming": ("申命", "状态存在时，打出的卡额外结算一次。", 0),
    "hidden_dragon_guard": ("潜龙·守", "受伤时所有敌人获得等量的潜龙·攻。", 0),
    "hidden_dragon_attack": ("潜龙·攻", "回合结束时受到等量伤害并清零。", 1),
    "thunder_dormancy": ("惊雷启蛰", "获得 / 回合结束 / 移除时受到最大生命值 X% 的伤害。", 1),
    "thunder_dormancy_count": ("惊雷启蛰·计数", "归零时移除所有敌人的惊雷启蛰。", 2),
}
sub_blocks = []
for offset, name in enumerate(ICONS):
    display, desc, category = labels[name]
    sub_blocks.append('''[sub_resource type="Resource" id="StateIcon_%s"]
script = ExtResource("28_indicator")
indicator_id = "%s"
display_name = "%s"
description = "%s"
icon_texture = ExtResource("%d_state_%s")
category = %d''' % (name, name, display, desc, next_id + offset, name, category))
s = s.replace('[resource]', "\n".join(sub_blocks) + "\n\n[resource]", 1)

# 扩状态数组
array_marker = 'SubResource("StateIcon_heads")])'
if array_marker in s:
    additions = ", ".join('SubResource("StateIcon_%s")' % name for name in ICONS)
    s = s.replace(array_marker, 'SubResource("StateIcon_heads"), %s])' % additions, 1)
else:
    # 兜底：找 status_icon_definitions 的右括号
    m = re.search(r"status_icon_definitions = Array\[[^\]]*\]\(\[(.*?)\]\)", s, re.S)
    additions = ", ".join('SubResource("StateIcon_%s")' % name for name in ICONS)
    s = s[:m.end(1)] + ", " + additions + s[m.end(1):]

steps = int(re.search(r"load_steps=(\d+)", s).group(1))
s = s.replace("load_steps=%d" % steps, "load_steps=%d" % (steps + 16), 1)
p.write_text(s, encoding="utf-8")
print("settings updated, icons now:", 39 + len(ICONS))