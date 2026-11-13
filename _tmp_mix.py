from pathlib import Path

# ---------- 1) 恢复潜龙·守/攻、水镜（states.md 语义） ----------
p = Path("scripts/battle.gd")
s = p.read_text(encoding="utf-8")

s = s.replace('''	# 黄裳：记录本回合受到的污染值为存血（伤害照常扣污染）。''',
'''	# 潜龙·守（states.md）：受伤时所有敌人获得「伤害 × X%」点潜龙·攻。
	if hidden_dragon_guard_percent > 0:
		var attack := maxi(ceili(float(remaining) * float(hidden_dragon_guard_percent) / 100.0), 1)
		for enemy in enemy_states:
			if enemy != null and enemy.is_alive():
				enemy.hidden_dragon_attack += attack
		_log("潜龙·守：敌人获得 %d 点潜龙·攻。" % attack)
	# 黄裳：记录本回合受到的污染值为存血（伤害照常扣污染）。''', 1)

s = s.replace('''	# 水镜：反弹等量伤害，上限为当前护盾（cards.md 口径）。
	if water_mirror_turns > 0 and player_shield > 0:
		var reflected := mini(remaining, player_shield)
		var target := _random_alive_enemy_index()
		if reflected > 0 and target >= 0:
			_damage_enemy(target, reflected, true)
			_log("水镜：反弹 %d 点伤害（上限为当前护盾 %d）。" % [reflected, player_shield])''',
'''	# 水镜（states.md）：损失护盾时，对伤害来源造成等同于损失护盾量的伤害。
	if water_mirror_turns > 0 and shield_lost > 0:
		var target := _random_alive_enemy_index()
		if target >= 0:
			_damage_enemy(target, shield_lost, true)
			_log("水镜：损失 %d 点护盾，对敌人反击 %d 点。" % [shield_lost, shield_lost])''', 1)
s = s.replace("func _player_take_damage(amount: int, _shield_lost: int = 0) -> void:",
              "func _player_take_damage(amount: int, shield_lost: int = 0) -> void:", 1)

old_tick = '''## 回合结束：潜龙·守（乾·阴）——本轮玩家造成的伤害总额 X% 打全体（cards.md 口径）。
func _tick_hidden_dragon_attack() -> void:
	if hidden_dragon_guard_percent <= 0:
		return
	var echo := floori(float(damage_dealt_this_round) * float(hidden_dragon_guard_percent) / 100.0)
	hidden_dragon_guard_percent = 0
	if echo <= 0:
		return
	_log("潜龙：本轮造成 %d 点伤害，回响 %d 点打全体。" % [damage_dealt_this_round, echo])
	_damage_all_enemies(echo)
	enemy_states_changed.emit()'''
new_tick = '''## 回合结束：所有敌人的潜龙·攻结算（受到等量伤害后清零）。
func _tick_hidden_dragon_attack() -> void:
	var any := false
	for index in enemy_states.size():
		var enemy := enemy_states[index]
		if enemy == null or not enemy.is_alive() or enemy.hidden_dragon_attack <= 0:
			continue
		any = true
		var damage := enemy.hidden_dragon_attack
		enemy.hidden_dragon_attack = 0
		_damage_enemy(index, damage, true)
		_log("潜龙·攻：敌人受到 %d 点伤害。" % damage)
	if any:
		enemy_states_changed.emit()'''
assert old_tick in s
s = s.replace(old_tick, new_tick, 1)
p.write_text(s, encoding="utf-8")
print("hidden dragon / water mirror restored")

# ---------- 2) 坤/艮 阴阳护盾 → 永恒护盾（按当前生命值/最大生命值） ----------
p = Path("scripts/card_effect_definition.gd")
s = p.read_text(encoding="utf-8")
if "percent_of_current_health" not in s:
    s = s.replace("@export var apply_to_all: bool = false",
'''@export var apply_to_all: bool = false

## 护盾类：true = 写入「永恒护盾」（可跨回合保留）。
@export var retained_shield: bool = false
## 护盾类：true = 按**当前生命值**取百分比（默认按最大生命值）。
@export var percent_of_current_health: bool = false''', 1)
p.write_text(s, encoding="utf-8")

p = Path("scripts/battle.gd")
s = p.read_text(encoding="utf-8")
old = '''		CardEffectDefinition.Kind.GAIN_SHIELD_PERCENT_MAX_HEALTH:'''
# 找到该分支并替换其实现体
import re
pattern = re.compile(r"(\t\tCardEffectDefinition\.Kind\.GAIN_SHIELD_PERCENT_MAX_HEALTH:\n)((?:\t\t\t.*\n)+)")
m = pattern.search(s)
assert m, "shield percent branch not found"
new_body = '''\t\t\tvar shield_percent := maxi(_effect_value(effect, injected), 0)
\t\t\tvar base_health := pollution_max
\t\t\tif effect.percent_of_current_health:
\t\t\t\tbase_health = maxi(pollution_max - pollution, 0)
\t\t\tvar percent_shield := floori(float(base_health) * float(shield_percent) / 100.0)
\t\t\tif effect.retained_shield:
\t\t\t\tretained_shield = mini(retained_shield + percent_shield, player_shield)
\t\t\t\tplayer_shield += maxi(percent_shield - retained_shield, 0)
\t\t\t\tretained_shield = maxi(retained_shield, percent_shield)
\t\t\telse:
\t\t\t\tplayer_shield += percent_shield
\t\t\tplayer_status_changed.emit()
\t\t\t_log("获得 %d 点%s护盾（当前 %d）。" % [
\t\t\t\tpercent_shield, "永恒" if effect.retained_shield else "", player_shield])
'''
s = s[:m.start(2)] + new_body + s[m.end(2):]
p.write_text(s, encoding="utf-8")
print("shield percent handler updated")

# 卡牌数据：坤·阴阳（当前生命值+永恒）、艮·阴阳（最大生命值+永恒）
p = Path("data/cards/kun.tres")
s = p.read_text(encoding="utf-8")
if "retained_shield" not in s:
    s = s.replace("kind = 17", "kind = 17\nretained_shield = true\npercent_of_current_health = true", 1)
p.write_text(s, encoding="utf-8")

p = Path("data/cards/gen.tres")
s = p.read_text(encoding="utf-8")
if "retained_shield" not in s:
    s = s.replace("kind = 17", "kind = 17\nretained_shield = true", 1)
p.write_text(s, encoding="utf-8")
print("kun/gen shield data updated")