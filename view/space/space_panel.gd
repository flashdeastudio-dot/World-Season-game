@tool
class_name SpacePanel
extends PanelContainer

signal aim(kind: String)
signal acted
signal picked(site: int)

const WIDE := 256.0

var world: World
var layer := "solar"
var selected := -1
var list: VBoxContainer
var signature := ""


func _init() -> void:
	list = PixelScreen.side_list(self, Palette.INK_VOID, WIDE)


func refresh(force: bool) -> void:
	if world == null or not is_visible_in_tree():
		return
	var sig := "solar %d" % world.day
	if sig == signature and not force:
		return
	signature = sig
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	_solar(world.peoples[world.player])


func _text(t: String, fs: int, col: Color, bold: bool) -> void:
	list.add_child(UiKit.label(t, fs, col, bold, WIDE))


func _solar(me: People) -> void:
	_text("Солнечная система", 18, Palette.INK, true)
	_text("Здесь видно, как далеко ушёл народ: Земля, орбита, Луна, Марс. Дальше только галактика.", 12, Palette.INK_SOFT, false)
	for body: String in ["earth", "moon", "mars"]:
		var name: String = "Луна" if body == "moon" else SolarDraw.BODIES[body][4]
		_text("%s: %s" % [name, SolarDraw.status(world, body)], 13, Palette.GOLD, false)
	_text("Кристаллы времени: %d" % roundi(world.luna.crystals[world.player]), 12, Palette.INK_VOID, false)
	_text(DayNight.label(world.day), 12, Palette.INK_SOFT, false)
	if me.era < 7:
		_text("Галактика откроется в следующую эпоху.", 12, Palette.INK_VOID, false)
