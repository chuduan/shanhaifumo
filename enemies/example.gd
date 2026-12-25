extends EnemyBehavior

## 示例敌人：示范「只写声明」的用法——不写任何逻辑就有行为。
## 敌人名就是这个文件名：`example`。
##
## 交付自己敌人时照抄本文件的结构即可；做完后本文件可以删掉。
## 完整说明见 `docs/handoff.md`。


func _init() -> void:
	idle_profile = "humanoid"
	display_name = "示例山魈"
	# 意图的循环序列：只写种类，不写数值（数值进 data/，见不变量 2）
	intent_names = PackedStringArray(["attack", "attack", "defend"])
	# 美术还没有，先留空：get_texture() 会返回 null，不影响使用
	texture_path = ""
