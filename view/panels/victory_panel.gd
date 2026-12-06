@tool
class_name VictoryPanel
extends Control

const ROW := 44.0

var world: World


func _init() -> void:
	custom_minimum_size = Vector2(368, ROW * Victory.TYPES.size() + 8.0)
	visible = false


func _draw() -> void:
	if world == null:
		return
	var y := 4.0
	for type: String in Victory.TYPES:
		var done := world.victories.has(type)
		var frac := clampf(Victory.progress(world, type), 0.0, 1.0)
		var col := Palette.GOOD if done else Palette.GOLD
		draw_rect(Rect2(Vector2(0, y), Vector2(size.x, ROW - 6)), Palette.PAPER_DARK)
		draw_rect(Rect2(Vector2(0, y), Vector2(3, ROW - 6)), col)
		draw_string(
			Palette.sans_bold(), Vector2(10, y + 15), Lang.t(Victory.TYPES[type][0]), HORIZONTAL_ALIGNMENT_LEFT, 220, 13, Palette.GOOD if done else Palette.INK
		)
		var tail := "день %d" % int(world.victories[type]) if done else "%d%%" % roundi(frac * 100.0)
		draw_string(Palette.sans_bold(), Vector2(10, y + 15), Lang.t(tail), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 20, 13, col)
		draw_string(Palette.sans(), Vector2(10, y + 29), Lang.t(Victory.TYPES[type][1]), HORIZONTAL_ALIGNMENT_LEFT, size.x - 20, 11, Palette.INK_SOFT)
		HudWidgets.bar(self, Rect2(Vector2(10, y + 33), Vector2(size.x - 20, 3)), frac, col)
		y += ROW
