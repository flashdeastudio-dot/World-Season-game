@tool
class_name PowersBar
extends HBoxContainer

signal aim(kind: String)

const ICONS := {"bless": "laurel", "spring": "summer", "quake": "stone", "plague": "skull", "meteor": "flame"}

var world: World
var faith_chip: Control
var buttons := {}
var signature := ""


func _init() -> void:
	add_theme_constant_override("separation", 6)
	faith_chip = Control.new()
	faith_chip.custom_minimum_size = Vector2(112, 44)
	faith_chip.size_flags_vertical = Control.SIZE_SHRINK_END
	faith_chip.tooltip_text = "Единство копится от довольства и домов общины. Его тратят на силы стихии."
	faith_chip.draw.connect(_draw_faith)
	add_child(faith_chip)
	for id: String in Powers.LIST:
		var def: Array = Powers.LIST[id]
		var b := CommandPanel.CmdButton.new(def[0], "", false, Palette.FAITH, ICONS.get(id, "flame"))
		b.custom_minimum_size.x = 112.0
		b.tooltip_text = "%s: %s. Выбери силу и нажми на карту." % [def[0], def[3]]
		b.pressed.connect(func() -> void: aim.emit("power:" + id))
		add_child(b)
		buttons[id] = b


func set_narrow(on: bool) -> void:
	position.x = 532.0 if on else 192.0
	faith_chip.custom_minimum_size.x = 96.0 if on else 112.0
	reset_size()


func refresh() -> void:
	if world == null:
		return
	var me := world.peoples[world.player]
	var sig := str(floori(me.faith))
	faith_chip.queue_redraw()
	if sig == signature:
		return
	signature = sig
	for id: String in buttons:
		var b: CommandPanel.CmdButton = buttons[id]
		var reason := Powers.block_reason(me, id)
		b.disabled = reason != ""
		b.note = "%d единства" % roundi(Powers.cost(me, id))
		b.queue_redraw()


func _draw_faith() -> void:
	if world == null:
		return
	var ci := faith_chip
	var me := world.peoples[world.player]
	HudWidgets.panel(ci, Rect2(Vector2.ZERO, ci.size), Palette.FAITH)
	Icons.draw(ci, "flame", Vector2(18, 22), 9.0, Palette.FAITH, Palette.PAPER)
	ci.draw_string(Palette.sans_bold(), Vector2(34, 20), Lang.t("Единство %d" % floori(me.faith)), HORIZONTAL_ALIGNMENT_LEFT, 80, 13, Palette.INK)
	HudWidgets.bar(ci, Rect2(Vector2(34, 28), Vector2(ci.size.x - 44, 5)), me.faith / Balance.FAITH_CAP, Palette.FAITH)
	ci.draw_string(
		Palette.sans(),
		Vector2(8, 42),
		Lang.t("дер %d  кам %d" % [roundi(me.wood), roundi(me.stone)]),
		HORIZONTAL_ALIGNMENT_LEFT,
		ci.size.x - 10,
		10,
		Palette.INK_SOFT
	)
