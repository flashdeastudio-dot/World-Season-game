class_name SettingsPanel
extends CenterContainer

const SCALES := [0.7, 0.8, 0.85, 0.9, 1.0]
const PIXELS := [1, 2, 3]
const FX := ["низкие", "средние", "высокие"]

var buttons := {}
var note: Label
var keys_panel: KeysPanel


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	draw.connect(func() -> void: draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0.05, 0.7)))
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.PaperBox.new(20.0, Palette.GOLD))
	add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	card.add_child(vb)
	vb.add_child(UiKit.label("Настройки", 24, Palette.INK, true, 620.0))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	vb.add_child(grid)
	for key: String in ["layout", "ui_scale", "pixel", "fx", "citizens", "daynight", "fullscreen", "res", "vsync", "colorblind", "lang"]:
		var b := HudOverlay.TextButton.new("", false)
		b.custom_minimum_size = Vector2(320, 38)
		b.pressed.connect(func() -> void: _cycle(key))
		grid.add_child(b)
		buttons[key] = b
		b.visible = not (OS.has_feature("mobile") and key in ["fullscreen", "res", "vsync"])
	for key: String in ["music", "sfx", "ambience"]:
		var ab := HudOverlay.TextButton.new("", false)
		ab.custom_minimum_size = Vector2(320, 38)
		ab.pressed.connect(func() -> void: _volume(key))
		grid.add_child(ab)
		buttons["mix_" + key] = ab
	var keys := HudOverlay.TextButton.new("Клавиши и геймпад...", false)
	keys.custom_minimum_size = Vector2(320, 38)
	keys.pressed.connect(func() -> void: keys_panel.open())
	grid.add_child(keys)
	keys_panel = KeysPanel.new()
	add_child(keys_panel)
	note = UiKit.label("", 12, Palette.INK_SOFT, false, 620.0)
	vb.add_child(note)
	var close := HudOverlay.TextButton.new("Готово", true)
	close.custom_minimum_size = Vector2(648, 44)
	close.pressed.connect(func() -> void: visible = false)
	vb.add_child(close)
	Signals.settings_requested.connect(open)


func open() -> void:
	visible = true
	_labels()


func _cycle(key: String) -> void:
	var g := Global.gfx
	match key:
		"ui_scale":
			g[key] = SCALES[(SCALES.find(float(g[key])) + 1) % SCALES.size()]
			note.text = "Интерфейс перестроится сразу, мир сохранится."
		"pixel":
			g[key] = PIXELS[(PIXELS.find(int(g[key])) + 1) % PIXELS.size()]
		"fx":
			g[key] = (int(g[key]) + 1) % FX.size()
		"layout":
			g[key] = Phone.MODES[(Phone.MODES.find(String(g.get(key, "auto"))) + 1) % Phone.MODES.size()]
			note.text = "Интерфейс перестроится сразу, мир сохранится."
		"res":
			g[key] = (int(g.get(key, 0)) + 1) % Global.RES.size()
		"colorblind":
			g[key] = (int(g.get(key, 0)) + 1) % Colorblind.MODES.size()
		"lang":
			g[key] = "en" if String(g.get(key, "ru")) == "ru" else "ru"
			Lang.apply()
			note.text = "Язык меняется сразу, включая события и сцены."
		_:
			g[key] = not bool(g[key])
	Global.save_settings()
	if key in ["fullscreen", "res", "vsync"]:
		Global.apply_window()
	Signals.settings_changed.emit()
	_labels()


func _volume(key: String) -> void:
	var steps := [0.0, 0.25, 0.5, 0.75, 1.0]
	var now := float(Global.audio[key])
	var k := 0
	for n in steps.size():
		if absf(steps[n] - now) < 0.01:
			k = n
	Global.audio[key] = steps[(k + 1) % steps.size()]
	Global.save_settings()
	var a := get_tree().get_first_node_in_group("audio")
	if a != null:
		a.call("apply_mix")
	_labels()


func _labels() -> void:
	var g := Global.gfx
	var names := {"music": "Громкость музыки", "sfx": "Громкость эффектов", "ambience": "Звуки мира"}
	for key: String in names:
		buttons["mix_" + key].text = "%s: %d%%" % [names[key], roundi(float(Global.audio[key]) * 100.0)]
		buttons["mix_" + key].queue_redraw()
	var lay: String = {"auto": "авто", "pc": "компьютер", "phone": "телефон"}.get(String(g.get("layout", "auto")), "авто")
	buttons["layout"].text = "Интерфейс: %s" % lay
	buttons["ui_scale"].text = "Размер интерфейса: %d%%" % roundi(float(g["ui_scale"]) * 100.0)
	buttons["pixel"].text = "Пиксели карты: %s" % ["мелкие", "обычные", "крупные"][int(g["pixel"]) - 1]
	buttons["fx"].text = "Качество графики: %s" % FX[int(g["fx"])]
	buttons["daynight"].text = "День и ночь: %s" % ("вкл" if g.get("daynight", true) else "выкл")
	buttons["citizens"].text = "Жители на улицах: %s" % ("вкл" if g["citizens"] else "выкл")
	buttons["fullscreen"].text = "Полный экран: %s" % ("вкл" if g["fullscreen"] else "выкл")
	var r: Vector2i = Global.RES[clampi(int(g.get("res", 0)), 0, Global.RES.size() - 1)]
	buttons["res"].text = "Размер окна: %dx%d" % [r.x, r.y]
	buttons["vsync"].text = "Вертикальная синхронизация: %s" % ("вкл" if g["vsync"] else "выкл")
	buttons["colorblind"].text = "Цвета: %s" % Colorblind.MODES[int(g.get("colorblind", 0))]
	buttons["lang"].text = "Язык: %s" % ("English" if String(g.get("lang", "ru")) == "en" else "Русский")
	for b: Control in buttons.values():
		b.queue_redraw()
