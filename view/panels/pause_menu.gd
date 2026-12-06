class_name PauseMenu
extends CanvasLayer

var box: CenterContainer
var info: Label
var buttons := {}
var slots: SlotsPanel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	box = CenterContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(box)
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.draw.connect(func() -> void: box.draw_rect(Rect2(Vector2.ZERO, box.size), Color(0.0, 0.0, 0.05, 0.65)))
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.PaperBox.new(24.0, Palette.GOLD))
	box.add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)
	var title := Label.new()
	title.text = "Пауза"
	title.add_theme_font_override("font", Palette.sans_bold())
	title.add_theme_font_size_override("font_size", 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	info = Label.new()
	info.add_theme_font_override("font", Palette.sans())
	info.add_theme_color_override("font_color", Palette.INK_SOFT)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.custom_minimum_size = Vector2(300, 0)
	vb.add_child(info)
	for row: Array in [
		["resume", "Продолжить", true, close],
		["save", "Сохранить", false, func() -> void: slots.open(true)],
		["load", "Загрузить", false, func() -> void: slots.open(false)],
		["new", "Новый мир", false, func() -> void: Signals.new_world_requested.emit()],
		["sound", "", false, func() -> void: _audio("toggle_sound")],
		["music", "", false, func() -> void: _audio("toggle_music")],
		["events", "", false, func() -> void: _toggle_events()],
		["gfx", "Настройки", false, func() -> void: Signals.settings_requested.emit()],
		["help", "Справочник (F1)", false, _help],
		["quit", "Выйти", false, func() -> void: get_tree().quit()],
	]:
		var b := HudOverlay.TextButton.new(row[1], row[2])
		b.custom_minimum_size = Vector2(300, 48)
		var fn: Callable = row[3]
		b.pressed.connect(fn)
		vb.add_child(b)
		buttons[row[0]] = b
	visible = false
	var top := CanvasLayer.new()
	top.name = "SettingsLayer"
	top.layer = 21
	top.process_mode = Node.PROCESS_MODE_ALWAYS
	var settings := SettingsPanel.new()
	settings.name = "SettingsPanel"
	top.add_child(settings)
	get_parent().add_child.call_deferred(top)
	slots = SlotsPanel.new()
	add_child(slots)
	Signals.menu_requested.connect(open)
	Signals.toast.connect(func(text: String) -> void: info.text = text if visible else info.text)


func open() -> void:
	if visible:
		close()
		return
	var w := Global.world
	info.text = "Год %d, день %d" % [w.year(), w.day_of_year()] if w != null else ""
	buttons["load"].disabled = Global.latest() == 0 and not Global.has_save(0)
	_audio_labels()
	visible = true
	get_tree().paused = true
	Signals.paused_changed.emit(true)


func _audio(method: String) -> void:
	var a := get_tree().get_first_node_in_group("audio")
	if a != null:
		a.call(method)
	else:
		Global.set("sound_on" if method == "toggle_sound" else "music_on", not Global.get("sound_on" if method == "toggle_sound" else "music_on"))
	_audio_labels()


func _toggle_events() -> void:
	Global.set_auto_events(Global.world, not Global.auto_events)
	_audio_labels()


func _audio_labels() -> void:
	buttons["events"].text = "События: %s" % ("решает советник" if Global.auto_events else "решаю сам")
	buttons["events"].queue_redraw()
	buttons["sound"].text = "Звуки: %s" % ("вкл" if Global.sound_on else "выкл")
	buttons["music"].text = "Музыка (M): %s" % ("вкл" if Global.music_on else "выкл")
	buttons["sound"].queue_redraw()
	buttons["music"].queue_redraw()


func close() -> void:
	visible = false
	get_tree().paused = false
	Signals.paused_changed.emit(false)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("cancel"):
		close()
		get_viewport().set_input_as_handled()


func _help() -> void:
	close()
	var book := get_tree().get_first_node_in_group("handbook")
	if book != null:
		book.call("toggle")
