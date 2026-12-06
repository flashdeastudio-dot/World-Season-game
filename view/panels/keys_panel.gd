class_name KeysPanel
extends CenterContainer

const HINT := (
	"Нажми на действие, затем на новую клавишу. Геймпад: левый стик двигает карту, курки приближают,"
	+ " A сила стихии, Y силы стихии, X наука, Start пауза, Back книга."
)

var buttons := {}
var waiting := ""
var hint: Label


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0.05, 0.75)
	dim.custom_minimum_size = ScreenFit.view()
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.PaperBox.new(18.0, Palette.GOLD))
	add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)
	vb.add_child(UiKit.label("Клавиши", 22, Palette.INK, true, 640.0))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	vb.add_child(grid)
	for action: String in Keys.NAMES:
		var b := HudOverlay.TextButton.new("", false)
		b.custom_minimum_size = Vector2(316, 32)
		b.pressed.connect(func() -> void: _wait(action))
		grid.add_child(b)
		buttons[action] = b
	hint = UiKit.label(HINT, 12, Palette.INK_SOFT, false, 640.0)
	vb.add_child(hint)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	vb.add_child(row)
	var reset := HudOverlay.TextButton.new("Сбросить", false)
	reset.custom_minimum_size = Vector2(316, 40)
	reset.pressed.connect(
		func() -> void:
			Keys.reset()
			hint.text = "Клавиши вернутся к стандартным после перезапуска игры."
	)
	row.add_child(reset)
	var close := HudOverlay.TextButton.new("Готово", true)
	close.custom_minimum_size = Vector2(316, 40)
	close.pressed.connect(func() -> void: visible = false)
	row.add_child(close)


func open() -> void:
	visible = true
	waiting = ""
	_labels()


func _wait(action: String) -> void:
	waiting = action
	_labels()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not visible or waiting == "" or key == null or not key.pressed:
		return
	if key.physical_keycode != KEY_ESCAPE:
		Keys.rebind(waiting, key.physical_keycode)
	waiting = ""
	_labels()
	get_viewport().set_input_as_handled()


func _labels() -> void:
	for action: String in buttons:
		var shown := "нажми клавишу..." if action == waiting else Keys.label(action)
		buttons[action].text = "%s: %s" % [Keys.NAMES[action], shown]
		buttons[action].queue_redraw()
