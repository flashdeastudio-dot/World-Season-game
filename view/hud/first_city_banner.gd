class_name FirstCityBanner
extends Control

const W := 680.0

var m: Node
var was := false
var why := ""
var mine := false


func _init(main: Node) -> void:
	m = main
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _process(_delta: float) -> void:
	var w: World = m.world
	var on: bool = FirstCity.waiting(w) and m.hud.level == "earth" and not m.hud.title.visible and not m.hud.overlay.visible
	if FirstCity.waiting(w) != was:
		was = FirstCity.waiting(w)
		m.hud.tutorial.refresh()
	visible = on
	if not on:
		return
	mine = FirstCity.needs(w, w.player)
	why = FirstCity.block(w, Vector2i((m.control.cursor / 10.0).floor())) if mine else ""
	position = Vector2((Hud.ui_w - W) * 0.5, 64)
	queue_redraw()


func _draw() -> void:
	var w: World = m.world
	var h := 156.0
	HudWidgets.panel(self, Rect2(Vector2.ZERO, Vector2(W, h)), Palette.GOLD)
	var title := "Выбери место для первого города" if mine else "Ждём других игроков"
	draw_string(Palette.sans_bold(), Vector2(0, 36), Lang.t(title), HORIZONTAL_ALIGNMENT_CENTER, W, 24, Palette.GOLD)
	var body := "Нажми на свободную землю. Рядом сами вырастут ещё две деревни, и вокруг появятся земли народа."
	if not mine:
		body = "Твой город стоит. Время пойдёт, когда все игроки поставят первый город."
	draw_multiline_string(Palette.sans(), Vector2(20, 66), Lang.t(body), HORIZONTAL_ALIGNMENT_CENTER, W - 40, 15, 2, Palette.INK)
	var names := PackedStringArray()
	for s: int in FirstCity.left(w):
		names.append(World.NAMES[s])
	var tail := "Время стоит, пока выбирают: %s" % ", ".join(names)
	draw_string(Palette.sans(), Vector2(20, 114), Lang.t(tail), HORIZONTAL_ALIGNMENT_CENTER, W - 40, 14, Palette.INK_SOFT)
	if mine:
		var note := "Здесь можно ставить город" if why == "" else "Нельзя: " + why
		draw_string(Palette.sans_bold(), Vector2(20, 140), Lang.t(note), HORIZONTAL_ALIGNMENT_CENTER, W - 40, 15, Palette.GOOD if why == "" else Palette.DANGER)
