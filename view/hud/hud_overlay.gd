@tool
class_name HudOverlay
extends RefCounted


class TextButton:
	extends BaseButton
	var text := ""
	var primary := true

	func _init(t: String, is_primary: bool = true) -> void:
		text = t
		primary = is_primary
		custom_minimum_size = Vector2(180, 48)
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)

	func _draw() -> void:
		var off := Vector2(2, 2) if is_pressed() else Vector2.ZERO
		draw_rect(Rect2(Vector2(3, 3), size), Palette.SHADOW)
		var face := Palette.GOLD if primary else (Palette.PANEL_EDGE if is_hovered() else Palette.PAPER_DARK)
		if primary and is_hovered():
			face = Palette.GOLD.lightened(0.15)
		var ink := Palette.PAPER if primary else Palette.INK
		draw_rect(Rect2(off, size), face)
		draw_rect(Rect2(off, size), Palette.PANEL_EDGE, false, 1.5)
		draw_string(Palette.sans_bold(), off + Vector2(0, size.y * 0.5 + 6), Lang.t(text), HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, ink)


class SeasonCard:
	extends BaseButton
	var season := 0

	func _init(s: int) -> void:
		season = s
		custom_minimum_size = Vector2(160, 190)
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _draw() -> void:
		var col: Color = Palette.PEOPLE[season]
		var lift := Vector2(0, -4) if is_hovered() else Vector2.ZERO
		var r := Rect2(lift, size)
		HudWidgets.panel(self, r, col)
		draw_rect(Rect2(lift + Vector2(3, 3), Vector2(size.x - 6, 96)), Color(Palette.DEEP_SEASON[season], 0.9))
		var c := lift + Vector2(size.x * 0.5, 52)
		draw_circle(c, 36, Color(col, 0.25))
		draw_circle(c, 28, col)
		UiKit.glyph(self, season, c, 17, Palette.PAPER)
		draw_string(Palette.sans_bold(), lift + Vector2(0, 124), Lang.t(World.NAMES[season]), HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, Palette.INK)
		draw_string(
			Palette.sans(),
			lift + Vector2(0, 148),
			Lang.t("сила «%s»" % World.ABILITIES[season]),
			HORIZONTAL_ALIGNMENT_CENTER,
			size.x,
			13,
			Palette.INK_SEASON[season]
		)
		draw_string(Palette.sans(), lift + Vector2(0, 170), Lang.t(World.PEOPLE[season]), HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Palette.INK_SOFT)


static func _label(parent: Node, font: Font, font_size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Palette.INK)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


static func build(hud: Hud, th: Theme) -> void:
	var overlay := CenterContainer.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.theme = th
	overlay.visible = false
	hud.add_child(overlay)
	hud.overlay = overlay
	overlay.draw.connect(func() -> void: overlay.draw_rect(Rect2(Vector2.ZERO, overlay.size), Color(0.0, 0.0, 0.05, 0.6)))
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.PaperBox.new(26.0, Palette.GOLD))
	overlay.add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	card.add_child(vb)
	hud.overlay_title = _label(vb, Palette.sans_bold(), 30)
	hud.overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.overlay_body = _label(vb, Palette.sans(), 16)
	hud.overlay_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud.overlay_body.custom_minimum_size = Vector2(700, 0)
	hud.choice_box = HBoxContainer.new()
	hud.choice_box.add_theme_constant_override("separation", 14)
	hud.choice_box.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(hud.choice_box)
	for s in 4:
		var sc := SeasonCard.new(s)
		sc.pressed.connect(
			func() -> void:
				overlay.visible = false
				hud.season_chosen.emit(s)
		)
		hud.choice_box.add_child(sc)
	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 14)
	vb.add_child(btns)
	hud.overlay_cancel = TextButton.new("Отмена", false)
	hud.overlay_cancel.pressed.connect(func() -> void: overlay.visible = false)
	btns.add_child(hud.overlay_cancel)
	hud.overlay_ok = TextButton.new("", true)
	hud.overlay_ok.pressed.connect(
		func() -> void:
			overlay.visible = false
			hud.overlay_closed.emit(hud.overlay_restarts)
	)
	btns.add_child(hud.overlay_ok)


static func show_choice(hud: Hud) -> void:
	hud.overlay_title.text = "Выбери свою стихию"
	hud.overlay_body.text = (
		"Ты община своего народа и решаешь за всех. Нажимай на дикую землю у границы, чтобы присоединить её, "
		+ "и на свою землю, чтобы основать поселение. Лови кружки над городами: золото, дерево, камень и стройки. "
		+ "Изучай технологии, веди армии, поднимайся на орбиту и на Луну. "
		+ "В центре мира стоит Сердце Безвременья: разбей его вместе с другими народами, но оно возвращается сильнее. "
		+ "Мир не кончается."
	)
	hud.choice_box.visible = true
	hud.overlay_ok.visible = false
	hud.overlay_cancel.visible = false
	hud.overlay.visible = true


static func show_message(hud: Hud, title: String, body: String, button_text: String, restarts: bool, cancel: bool) -> void:
	hud.overlay_title.text = title
	hud.overlay_body.text = body
	hud.overlay_ok.text = button_text
	hud.overlay_ok.queue_redraw()
	hud.overlay_restarts = restarts
	hud.choice_box.visible = false
	hud.overlay_ok.visible = true
	hud.overlay_cancel.visible = cancel
	hud.overlay.visible = true
