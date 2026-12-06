@tool
class_name ThreatChip
extends Control

signal focus(cell: Vector2)

var world: World


func _init() -> void:
	custom_minimum_size = Vector2(460, 34)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = "Нажми, чтобы увидеть угрозу на карте"


func refresh() -> void:
	var t := world.threats if world != null else null
	visible = t != null and (not t.giants.is_empty() or t.active())
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if UiKit.press_point(event).x < 0.0 or world == null:
		return
	accept_event()
	var t := world.threats
	if not t.camps.is_empty():
		focus.emit(Vector2(t.camps[0]["pos"]) + Vector2(0.5, 0.5))
	elif not t.giants.is_empty():
		focus.emit(Vector2(t.giants[0]["pos"]))


func _draw() -> void:
	if world == null:
		return
	var t := world.threats
	HudWidgets.panel(self, Rect2(Vector2.ZERO, size), Palette.DANGER)
	Icons.draw(self, "skull", Vector2(18, 17), 8.0, Palette.DANGER, Palette.PAPER)
	var parts: PackedStringArray = []
	if not t.giants.is_empty():
		parts.append("великанов: %d" % t.giants.size())
	if t.active():
		parts.append("%s: лагерей %d, сила %s, налётчиков %d" % [Threats.ALIENS, t.camps.size(), Hud.short_num(t.strength()), t.raiders.size()])
	draw_string(Palette.sans_bold(), Vector2(34, 22), Lang.t("Угроза! " + ", ".join(parts)), HORIZONTAL_ALIGNMENT_LEFT, size.x - 44, 13, Palette.INK)
