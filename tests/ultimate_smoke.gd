extends SceneTree

## 奥义冒烟测试：验证角色奥义接线、每玩家回合一次和临时炁到期。
## 运行：godot --headless --path . --script res://tests/ultimate_smoke.gd

const IN_GAME_SCENE := "res://scenes/InGame.tscn"
const ROLE_SELECT_SETTINGS := "res://data/role_select_settings.tres"


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var role_settings := load(ROLE_SELECT_SETTINGS) as RoleSelectSettings
	assert(role_settings != null and not role_settings.roles.is_empty())
	var role: RoleDefinition = role_settings.roles[0]
	var scene := load(IN_GAME_SCENE) as PackedScene
	assert(scene != null)
	var screen := scene.instantiate() as Control
	root.add_child(screen)
	screen.call("start_battle", role)

	var battle: Battle = screen.call("battle")
	var ultimate_button := screen.get_node("HUD/HandArea/UltimateButton") as TextureButton
	var energy_button := screen.get_node("HUD/HandArea/EnergyButton") as TextureButton
	assert(battle.can_use_ultimate(), "有非临时炁时奥义应可用")
	assert(not ultimate_button.disabled, "可用奥义按钮不应禁用")
	assert(ultimate_button.tooltip_text.contains(role.ultimate_name),
		"奥义提示应显示角色名称")

	var starting_energy := battle.energy
	ultimate_button.pressed.emit()
	assert(battle.energy == starting_energy * 2
		and battle.temporary_energy == starting_energy,
		"奥义应按非临时炁数量生成临时炁")
	assert(ultimate_button.disabled, "本玩家回合使用后奥义按钮应禁用")
	assert(energy_button.tooltip_text.contains("临时炁：%d" % starting_energy),
		"能量提示应显示临时炁数量")

	ultimate_button.pressed.emit()
	assert(battle.energy == starting_energy * 2,
		"同一玩家回合重复触发奥义不得增加能量")

	_end_turn(battle)
	assert(battle.temporary_energy == 0 and battle.energy == role.starting_energy + role.energy_per_turn,
		"玩家回合结束应清除临时炁，再进入下一回合")
	assert(not ultimate_button.disabled, "下一玩家回合奥义应恢复可用")
	ultimate_button.pressed.emit()
	assert(battle.temporary_energy == role.starting_energy + role.energy_per_turn,
		"奥义应按下一回合的非临时炁量计算")

	print("Ultimate smoke test passed.")
	quit()


## 结束出牌阶段；弃牌阶段是可选操作，测试里一律「一张都不弃」直接确认。
func _end_turn(battle: Battle) -> void:
	battle.end_turn()
	if battle.phase == Battle.Phase.PLAYER_DISCARD:
		assert(battle.confirm_discard())
