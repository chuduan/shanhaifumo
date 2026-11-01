extends SceneTree

## 开发期工具：列出 `res://enemies/` 里被识别到的敌人，用来确认交付的敌人文件有没有被收到。
## 不参与游戏运行；不需要时整个 tools/ 目录删掉即可。
##
## 运行：godot --path <工程路径> --headless --script res://tools/list_enemies.gd


func _initialize() -> void:
	print("敌人目录：", EnemyBehavior.ENEMY_DIR)
	var ids := EnemyBehavior.get_enemy_ids()
	print("识别到 %d 个敌人（文件名即敌人名）：" % ids.size())
	for enemy_id in ids:
		var enemy := EnemyBehavior.load_enemy(enemy_id)
		if enemy == null:
			print("  %-18s 加载失败：不是 EnemyBehavior 子类（必须 extends EnemyBehavior）" % enemy_id)
			continue
		var intents := enemy.intent_names
		var intent_text := "无（不行动）" if intents.is_empty() else ", ".join(intents)
		print("  %-18s 显示名=%s  美术=%s  意图循环=%s" % [enemy_id,
			enemy.get_display_name(), enemy.texture_path if not enemy.texture_path.is_empty() else "（未设置）",
			intent_text])
		# 走前 4 个敌人回合，看看意图怎么循环、钩子有没有被调
		enemy.on_combat_start()
		for turn in range(1, 5):
			enemy.prepare_enemy_intent(turn)
			print("       第 %d 回合意图：%-10s 行动：%s" % [turn,
				enemy.get_intent(), enemy.on_enemy_act()])
			enemy.on_enemy_turn_end(turn)
	quit()
