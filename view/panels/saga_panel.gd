@tool
class_name SagaPanel
extends VBoxContainer

const WIDE := 368.0
const ART_PX := 2.0

var world: World
var signature := ""


func _init() -> void:
	visible = false
	custom_minimum_size = Vector2(WIDE, 0)
	add_theme_constant_override("separation", 10)


func refresh() -> void:
	if world == null or not visible:
		return
	var chapters := Story.chapters(world)
	var sig := str(chapters.size()) + str(world.choices.seen.size())
	if sig == signature:
		return
	signature = sig
	for c in get_children():
		remove_child(c)
		c.queue_free()
	add_child(_progress(chapters.size()))
	if chapters.is_empty():
		add_child(UiKit.label("Сага начнётся с первых дней мира.", 13, Palette.INK_SOFT, false, WIDE))
	for act: Dictionary in chapters:
		add_child(_chapter(act))
	var tales: PackedStringArray = []
	for id: String in world.choices.seen:
		if not id.begins_with(Story.PREFIX):
			tales.append(EventBook.find(id).get("title", id))
	if not tales.is_empty():
		add_child(UiKit.label("Пережитые истории: %d" % tales.size(), 14, Palette.GOLD, true, WIDE))
		add_child(UiKit.label(", ".join(tales), 12, Palette.INK_SOFT, false, WIDE))


func _progress(done: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(WIDE, 30)
	c.draw.connect(
		func() -> void:
			var n := Story.ACTS.size()
			for k in n:
				var x := 10.0 + k * (WIDE - 20.0) / (n - 1)
				if k < n - 1:
					c.draw_line(Vector2(x, 12), Vector2(10.0 + (k + 1) * (WIDE - 20.0) / (n - 1), 12), Palette.GOLD if k < done - 1 else Palette.RULE, 2.0)
				c.draw_circle(Vector2(x, 12), 6, Palette.GOLD if k < done else Palette.PAPER_DARK)
				c.draw_arc(Vector2(x, 12), 6, 0.0, TAU, 14, Palette.GOLD, 1.5, true)
			c.draw_string(Palette.sans(), Vector2(0, 30), Lang.t("глав прочитано: %d из %d" % [done, n]), HORIZONTAL_ALIGNMENT_LEFT, WIDE, 11, Palette.INK_SOFT)
	)
	return c


func _chapter(act: Dictionary) -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	var art := Control.new()
	art.custom_minimum_size = Vector2(EventArt.SIZE) * ART_PX
	var kind := EventArt.kind_of(act)
	art.draw.connect(
		func() -> void:
			EventArt.paint(art, kind, Vector2.ZERO, ART_PX, 0.0, world.player)
			art.draw_rect(Rect2(Vector2.ZERO, art.size), Palette.GOLD, false, 1.0)
	)
	hb.add_child(art)
	var vb := VBoxContainer.new()
	var width := WIDE - art.custom_minimum_size.x - 10
	vb.add_child(UiKit.label(act["title"], 14, Palette.INK_VOID, true, width))
	vb.add_child(UiKit.label(act["text"], 12, Palette.INK, false, width))
	hb.add_child(vb)
	return hb
