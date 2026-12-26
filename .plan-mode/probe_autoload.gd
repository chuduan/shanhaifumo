extends SceneTree

func _initialize() -> void:
	print("AUTOLOAD_NODE=", root.has_node("AudioManager"))
	print("ROOT_CHILDREN=", root.get_children().map(func(n: Node) -> String: return n.name))
	quit()
