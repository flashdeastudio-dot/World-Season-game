@tool
class_name MapSleep
extends RefCounted


static func set_awake(screen: SubViewportContainer, awake: bool) -> void:
	var vp := screen.get_node("View") as SubViewport
	screen.visible = awake
	vp.process_mode = Node.PROCESS_MODE_INHERIT if awake else Node.PROCESS_MODE_DISABLED
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if awake else SubViewport.UPDATE_DISABLED
