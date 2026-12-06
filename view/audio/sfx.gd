@tool
class_name Sfx
extends RefCounted


static func play(node: Node, name: String, db: float) -> void:
	if node == null or not node.is_inside_tree():
		return
	var a := node.get_tree().get_first_node_in_group("audio")
	if a != null:
		a.call("play", name, db)
