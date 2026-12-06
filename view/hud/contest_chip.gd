@tool
class_name ContestChip
extends Control

signal opened

var world: World


func _init() -> void:
	custom_minimum_size = Vector2(460, 40)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = "Состязание стихий: открыть таблицу славы (C)"


func _gui_input(event: InputEvent) -> void:
	if UiKit.press_point(event).x >= 0.0:
		accept_event()
		opened.emit()


func refresh() -> void:
	visible = world != null and not world.rivalry.contest.is_empty()
	queue_redraw()


func _draw() -> void:
	if world == null or world.rivalry.contest.is_empty():
		return
	var r := world.rivalry
	HudWidgets.panel(self, Rect2(Vector2.ZERO, size), Palette.GOLD)
	Icons.draw(self, "laurel", Vector2(18, 20), 9.0, Palette.GOLD, Palette.PAPER)
	var def: Array = Rivalry.CONTESTS[r.contest["id"]]
	draw_string(Palette.sans_bold(), Vector2(34, 17), Lang.t(def[0]), HORIZONTAL_ALIGNMENT_LEFT, 190, 13, Palette.INK)
	draw_string(Palette.sans(), Vector2(34, 32), Lang.t("ещё %d дн." % r.days_left(world)), HORIZONTAL_ALIGNMENT_LEFT, 190, 11, Palette.INK_SOFT)
	var sc := r.scores(world)
	var top := 1.0
	for s in 4:
		top = maxf(top, sc[s])
	var lead := r.standings(world)[0]
	for s in 4:
		var x := 210.0 + s * 62.0
		var h := 22.0 * clampf(sc[s] / top, 0.0, 1.0)
		draw_rect(Rect2(Vector2(x, 8), Vector2(54, 24)), Color(0, 0, 0, 0.35))
		draw_rect(Rect2(Vector2(x, 31 - h), Vector2(54, h)), Color(Palette.PEOPLE[s], 0.85))
		if s == world.player:
			draw_rect(Rect2(Vector2(x, 8), Vector2(54, 24)), Palette.INK, false, 1.5)
		UiKit.glyph(self, s, Vector2(x + 12, 20), 6, Palette.INK if s == lead else Palette.PAPER)
