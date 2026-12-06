@tool
class_name ScreenFit
extends Node

const BASE := Vector2(1280, 720)

static var built := BASE

var screen: Control
var wait := -1.0


func _init(target: Control = null) -> void:
	screen = target
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	fit()
	get_tree().root.size_changed.connect(func() -> void: wait = 0.4)


static func view() -> Vector2:
	var tree := Engine.get_main_loop() as SceneTree
	if Engine.is_editor_hint() or tree == null or tree.root == null:
		return BASE
	var v := tree.root.get_visible_rect().size
	return v if v.x > 0.0 and v.y > 0.0 else BASE


static func wide(low: Vector2i) -> Vector2i:
	var v := view()
	return Vector2i(maxi(low.x, ceili(low.y * v.x / v.y)), maxi(low.y, ceili(low.x * v.y / v.x)))


static func stale() -> bool:
	return not is_equal_approx(float(Global.gfx["ui_scale"]), Hud.applied_scale) or not view().is_equal_approx(built) or Phone.on != Phone.wanted()


func fit() -> void:
	if screen != null:
		screen.size = view()


func _process(delta: float) -> void:
	if wait < 0.0:
		return
	wait -= delta
	if wait < 0.0:
		fit()
		if stale():
			Signals.settings_changed.emit()
