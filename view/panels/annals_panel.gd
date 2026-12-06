@tool
class_name AnnalsPanel
extends Control

signal open_book

const ROW := 40.0
const SHOWN := 14
const COLORS := {
	"war": Palette.DANGER, "fall": Palette.DANGER, "wonder": Palette.GOLD, "era": Palette.GOOD, "omen": Palette.VOID, "law": Palette.FAITH, "goal": Palette.GOOD
}

var world: World


func _init() -> void:
	custom_minimum_size = Vector2(368, 60 + ROW * SHOWN)
	visible = false
	var b := HudOverlay.TextButton.new("Открыть книгу (B)", true)
	b.custom_minimum_size = Vector2(368, 40)
	b.pressed.connect(func() -> void: open_book.emit())
	add_child(b)


func _draw() -> void:
	if world == null:
		return
	var list: Array[Dictionary] = world.plus.annals
	var y := 50.0
	for k in mini(SHOWN, list.size()):
		var e := list[list.size() - 1 - k]
		var col: Color = COLORS.get(e["k"], Palette.INK_SOFT)
		draw_rect(Rect2(Vector2(0, y), Vector2(size.x, ROW - 4)), Palette.PAPER_DARK)
		draw_rect(Rect2(Vector2(0, y), Vector2(3, ROW - 4)), col)
		draw_string(
			Palette.sans_bold(),
			Vector2(10, y + 13),
			Lang.t("Год %d. %s" % [Annals.year(int(e["d"])), Annals.KINDS.get(e["k"], "")]),
			HORIZONTAL_ALIGNMENT_LEFT,
			340,
			11,
			col
		)
		draw_string(Palette.sans(), Vector2(10, y + 28), Lang.t(String(e["t"])), HORIZONTAL_ALIGNMENT_LEFT, size.x - 16, 11, Palette.INK)
		y += ROW
