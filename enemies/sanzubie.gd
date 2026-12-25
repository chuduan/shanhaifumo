extends EnemyBehavior

## 三足鳖：被动「食之无蛊疫」——自身免疫中毒（中毒只由它施加给玩家）。
## 当前引擎没有会把中毒施加到敌人身上的途径，因此这里不需要额外逻辑。


func _init() -> void:
	idle_profile = "heavy"
	texture_path = "res://assets/textures/enemies/sanzubie/texture.png"
	display_name = "三足鳖"
	intent_names = PackedStringArray([
		"triple_stomp", "tail_sweep", "submerge", "plague_spray"])