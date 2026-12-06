@tool
class_name TitleMenu
extends Control

signal resume
signal fresh
signal net_requested
signal new_requested
static var frame := Vector2i(320, 180)

var scene: Node2D
var time := 0.0
var since := 0.0
var buttons := {}
var main_box: VBoxContainer
var net_box: VBoxContainer
var note: Label


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	frame = ScreenFit.wide(Vector2i(320, 180))
	scene = Node2D.new()
	scene.draw.connect(_paint)
	var vp := PixelScreen.make(self, frame, scene)
	vp.transparent_bg = true
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.PaperBox.new(16.0, Palette.GOLD))
	card.position = Vector2(80, 250)
	add_child(card)
	var stack := VBoxContainer.new()
	card.add_child(stack)
	main_box = _box(stack)
	net_box = _box(stack)
	net_box.visible = false
	var rows: Array = [
		["resume", "Продолжить", true],
		["new", "Новый мир", false],
		["net", "Сетевая игра", false],
		["sound", "", false],
		["music", "", false],
		["events", "", false],
		["gfx", "Настройки", false],
		["quit", "Выйти", false],
	]
	for row: Array in rows:
		_button(main_box, row)
	for row: Array in [["global", "Глобальная игра", false], ["lan", "Сетевая игра (Wi-Fi)", false], ["back", "Назад", false]]:
		_button(net_box, row)
	note = Label.new()
	note.text = "Серверы глобальной игры пока в разработке"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(260, 0)
	note.add_theme_color_override("font_color", Palette.INK)
	note.visible = false
	net_box.add_child(note)
	buttons["global"].pressed.connect(func() -> void: note.visible = true)
	buttons["lan"].pressed.connect(func() -> void: net_requested.emit())
	buttons["back"].pressed.connect(func() -> void: _net_menu(false))
	buttons["resume"].pressed.connect(func() -> void: _leave(true))
	buttons["new"].pressed.connect(func() -> void: new_requested.emit())
	buttons["sound"].pressed.connect(func() -> void: _flip("sound_on"))
	buttons["music"].pressed.connect(func() -> void: _flip("music_on"))
	buttons["events"].pressed.connect(func() -> void: _flip("auto_events"))
	buttons["gfx"].pressed.connect(func() -> void: Signals.settings_requested.emit())
	buttons["net"].pressed.connect(func() -> void: _net_menu(true))
	buttons["quit"].pressed.connect(func() -> void: get_tree().quit())


func _box(parent: Control) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	parent.add_child(box)
	return box


func _button(box: VBoxContainer, row: Array) -> void:
	var b := HudOverlay.TextButton.new(row[1], row[2])
	b.custom_minimum_size = Vector2(260, 38)
	box.add_child(b)
	buttons[row[0]] = b


func _net_menu(on: bool) -> void:
	main_box.visible = not on
	net_box.visible = on
	note.visible = false


func open(can_resume: bool) -> void:
	_net_menu(false)
	buttons["resume"].visible = can_resume
	buttons["new"].primary = not can_resume
	visible = true
	_labels()


func _leave(go_on: bool) -> void:
	visible = false
	if go_on:
		resume.emit()
	else:
		fresh.emit()


func _flip(key: String) -> void:
	if key == "music_on":
		var a := get_tree().get_first_node_in_group("audio")
		if a != null:
			a.call("toggle_music")
		else:
			Global.music_on = not Global.music_on
	elif key == "auto_events":
		Global.set_auto_events(Global.world, not Global.auto_events)
	else:
		Global.sound_on = not Global.sound_on
		Global.save_settings()
	_labels()


func _labels() -> void:
	buttons["sound"].text = "Звуки: %s" % ("вкл" if Global.sound_on else "выкл")
	buttons["music"].text = "Музыка: %s" % ("вкл" if Global.music_on else "выкл")
	buttons["events"].text = "События: %s" % ("советник" if Global.auto_events else "решаю сам")
	for b: Control in buttons.values():
		b.queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	time += delta
	since += delta
	if since > 1.0 / 20.0:
		since = 0.0
		scene.queue_redraw()


func _paint() -> void:
	var a := EventArt.Art.new(scene, Vector2.ZERO, 1.0)
	var name := Global.TITLE.to_upper()
	var w := PixelFont.width(name, 3)
	var x0 := (frame.x - w) / 2
	a.rect(x0 - 8, 8, w + 14, 32, Color(Palette.PAPER, 0.85))
	a.rect(x0 - 8, 8, w + 14, 1, Palette.GOLD)
	a.rect(x0 - 8, 39, w + 14, 1, Palette.GOLD)
	PixelFont.write(a, name, Vector2i(x0, 13), 3, Palette.GOLD)
