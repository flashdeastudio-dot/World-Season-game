@tool
class_name UiKit
extends RefCounted


class PaperBox:
	extends StyleBox
	var paper := Palette.PAPER
	var accent := Palette.INK

	func _init(margin: float = 10.0, accent_color: Color = Palette.INK) -> void:
		accent = accent_color
		content_margin_left = margin
		content_margin_right = margin
		content_margin_top = margin
		content_margin_bottom = margin

	func _draw(ci: RID, rect: Rect2) -> void:
		UiKit.pixel_frame(func(r: Rect2, c: Color) -> void: RenderingServer.canvas_item_add_rect(ci, r, c), rect.abs(), Color(paper, 0.96), accent)


static func label(text: String, fs: int, col: Color, bold: bool, wrap_width: float) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", Palette.sans_bold() if bold else Palette.sans())
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	if wrap_width > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(wrap_width, 0)
	return l


static func press_point(event: InputEvent) -> Vector2:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		return mb.position
	var st := event as InputEventScreenTouch
	if st != null and st.pressed:
		return st.position
	return Vector2(-1, -1)


static func pixel_frame(put: Callable, r: Rect2, paper: Color, accent: Color) -> void:
	var p := r.position.floor()
	var s := r.size.floor()
	put.call(Rect2(p + Vector2(4, 4), s), Palette.SHADOW)
	put.call(Rect2(p + Vector2(2, 0), Vector2(s.x - 4, s.y)), Palette.OUTLINE)
	put.call(Rect2(p + Vector2(0, 2), Vector2(s.x, s.y - 4)), Palette.OUTLINE)
	put.call(Rect2(p + Vector2(2, 2), s - Vector2(4, 4)), paper)
	put.call(Rect2(p + Vector2(2, 2), Vector2(s.x - 4, 2)), Palette.PANEL_EDGE.lightened(0.15))
	put.call(Rect2(p + Vector2(2, 2), Vector2(2, s.y - 4)), Palette.PANEL_EDGE)
	put.call(Rect2(p + Vector2(2, s.y - 4), Vector2(s.x - 4, 2)), Palette.OUTLINE.lightened(0.08))
	put.call(Rect2(p + Vector2(s.x - 4, 2), Vector2(2, s.y - 4)), Palette.OUTLINE.lightened(0.08))
	for x in range(6, int(s.x) - 6, 4):
		put.call(Rect2(p + Vector2(x, 4), Vector2(2, 2)), Color(accent, 0.9))
	put.call(Rect2(p + Vector2(4, 4), Vector2(2, 2)), accent)
	put.call(Rect2(p + Vector2(s.x - 6, 4), Vector2(2, 2)), accent)


static func glyph(ci: CanvasItem, kind: int, c: Vector2, r: float, col: Color) -> void:
	if r >= 5.0:
		PixelIcons.season(ci, kind, c, r, col)
		return
	match kind:
		World.SPRING:
			for t in 5:
				ci.draw_circle(c + Vector2.from_angle(TAU * t / 5.0 - PI / 2) * r * 0.5, r * 0.38, col)
			ci.draw_circle(c, r * 0.28, Palette.PAPER)
		World.SUMMER:
			ci.draw_circle(c, r * 0.45, col)
			for t in 8:
				var d := Vector2.from_angle(TAU * t / 8.0)
				ci.draw_line(c + d * r * 0.62, c + d * r * 0.95, col, maxf(1.0, r * 0.14))
		World.AUTUMN:
			var pts := PackedVector2Array()
			for t in 13:
				var a := PI * t / 12.0
				pts.append(c + Vector2(sin(a) * r * 0.55, -cos(a) * r).rotated(0.5))
			for t in range(11, 0, -1):
				var a := PI * t / 12.0
				pts.append(c + Vector2(-sin(a) * r * 0.55, -cos(a) * r).rotated(0.5))
			ci.draw_colored_polygon(pts, col)
			ci.draw_line(c + Vector2(0, r).rotated(0.5), c + Vector2(0, -r * 0.8).rotated(0.5), Palette.PAPER, maxf(1.0, r * 0.1))
		World.WINTER:
			for t in 6:
				var d := Vector2.from_angle(TAU * t / 6.0 - PI / 2)
				ci.draw_line(c - d * r, c + d * r, col, maxf(1.0, r * 0.14))
				ci.draw_line(c + d * r * 0.55, c + d * r * 0.55 + d.rotated(0.8) * r * 0.3, col, maxf(1.0, r * 0.1))
				ci.draw_line(c + d * r * 0.55, c + d * r * 0.55 + d.rotated(-0.8) * r * 0.3, col, maxf(1.0, r * 0.1))
		_:
			var eye := PackedVector2Array()
			for t in 17:
				var a := TAU * t / 16.0
				eye.append(c + Vector2(cos(a) * r, sin(a) * r * 0.5))
			ci.draw_colored_polygon(eye, col)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.1, -r * 0.4), Vector2(r * 0.2, r * 0.8)), Palette.PAPER)


class IconButton:
	extends BaseButton
	var icon := "play"
	var tip := ""
	var lit := false

	func _init(icon_name: String, tooltip: String, sz: float = 46.0) -> void:
		icon = icon_name
		tip = tooltip
		tooltip_text = tooltip
		custom_minimum_size = Vector2(sz, sz)
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)

	func set_lit(v: bool) -> void:
		lit = v
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var pressed := is_pressed() or lit
		var down := 2.0 if is_pressed() else 0.0
		draw_rect(Rect2(Vector2(3, 3), size), Palette.SHADOW)
		var face := Palette.INK if pressed else (Palette.PAPER_DARK if is_hovered() else Palette.PAPER)
		var ink := Palette.PAPER if pressed else Palette.INK
		r.position += Vector2(down, down)
		draw_rect(r, face)
		draw_rect(r, Palette.INK, false, 1.5)
		var c := r.get_center()
		var s := size.x * 0.22
		if PixelIcons.has(icon):
			PixelIcons.draw(self, icon, c, maxf(1.0, roundf(size.x / 20.0)), ink, face)
			return
		match icon:
			"pause":
				draw_rect(Rect2(c + Vector2(-s * 0.8, -s), Vector2(s * 0.55, s * 2)), ink)
				draw_rect(Rect2(c + Vector2(s * 0.25, -s), Vector2(s * 0.55, s * 2)), ink)
			"play":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.7, -s), c + Vector2(s, 0), c + Vector2(-s * 0.7, s)]), ink)
			"fast":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 1.1, -s * 0.85), c + Vector2(0, 0), c + Vector2(-s * 1.1, s * 0.85)]), ink)
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.85), c + Vector2(s * 1.1, 0), c + Vector2(0, s * 0.85)]), ink)
			"book":
				draw_rect(Rect2(c + Vector2(-s * 1.1, -s * 0.9), Vector2(s * 1.0, s * 1.8)), ink, false, 1.5)
				draw_rect(Rect2(c + Vector2(s * 0.1, -s * 0.9), Vector2(s * 1.0, s * 1.8)), ink, false, 1.5)
				for t in 3:
					draw_line(c + Vector2(-s * 0.9, -s * 0.4 + t * s * 0.45), c + Vector2(-s * 0.3, -s * 0.4 + t * s * 0.45), ink, 1.0)
			"people":
				for t in 3:
					var x := (t - 1) * s * 0.85
					var big := 1.0 if t == 1 else 0.8
					draw_circle(c + Vector2(x, -s * 0.5 * big), s * 0.32 * big, ink)
					draw_colored_polygon(
						PackedVector2Array([c + Vector2(x - s * 0.45 * big, s * 0.9), c + Vector2(x + s * 0.45 * big, s * 0.9), c + Vector2(x, -s * 0.1)]), ink
					)
			"eye", "eye_off":
				var pts := PackedVector2Array()
				for t in 17:
					var a := TAU * t / 16.0
					pts.append(c + Vector2(cos(a) * s * 1.2, sin(a) * s * 0.65))
				draw_polyline(pts, ink, 1.5, true)
				draw_circle(c, s * 0.35, ink)
				if icon == "eye_off":
					draw_line(c + Vector2(-s * 1.2, s * 1.0), c + Vector2(s * 1.2, -s * 1.0), ink, 2.0)
			"plus":
				draw_line(c + Vector2(-s, 0), c + Vector2(s, 0), ink, 2.5)
				draw_line(c + Vector2(0, -s), c + Vector2(0, s), ink, 2.5)
			"minus":
				draw_line(c + Vector2(-s, 0), c + Vector2(s, 0), ink, 2.5)
			"home":
				for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					var p: Vector2 = c + corner * s
					draw_line(p, p - Vector2(corner.x * s * 0.6, 0), ink, 2.0)
					draw_line(p, p - Vector2(0, corner.y * s * 0.6), ink, 2.0)
			"target":
				draw_arc(c, s * 0.8, 0.0, TAU, 24, ink, 1.5, true)
				draw_circle(c, s * 0.25, ink)
				for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
					draw_line(c + d * s * 0.8, c + d * s * 1.25, ink, 1.5)
			"cloud":
				for t in 3:
					draw_circle(c + Vector2((t - 1) * s * 0.7, s * 0.15 - (0.35 * s if t == 1 else 0.0)), s * (0.62 if t == 1 else 0.48), ink)
				draw_rect(Rect2(c + Vector2(-s * 1.1, s * 0.1), Vector2(s * 2.2, s * 0.5)), ink)
			"crown":
				draw_colored_polygon(
					PackedVector2Array(
						[
							c + Vector2(-s, s * 0.6),
							c + Vector2(-s, -s * 0.5),
							c + Vector2(-s * 0.5, 0),
							c + Vector2(0, -s * 0.8),
							c + Vector2(s * 0.5, 0),
							c + Vector2(s, -s * 0.5),
							c + Vector2(s, s * 0.6)
						]
					),
					ink
				)
			"tech":
				draw_arc(c + Vector2(0, -s * 0.2), s * 0.6, PI * 0.9, PI * 2.1, 16, ink, 2.0, true)
				draw_rect(Rect2(c + Vector2(-s * 0.3, s * 0.2), Vector2(s * 0.6, s * 0.6)), ink)
				for d in [Vector2(-1, -1), Vector2(1, -1), Vector2(0, -1.3)]:
					draw_line(c + d * s * 0.95, c + d * s * 1.2, ink, 1.5)
			"army":
				draw_line(c + Vector2(-s, s), c + Vector2(s * 0.8, -s * 0.8), ink, 2.5)
				draw_line(c + Vector2(s, s), c + Vector2(-s * 0.8, -s * 0.8), ink, 2.5)
				draw_line(c + Vector2(-s * 0.9, s * 0.4), c + Vector2(-s * 0.4, s * 0.9), ink, 2.0)
				draw_line(c + Vector2(s * 0.9, s * 0.4), c + Vector2(s * 0.4, s * 0.9), ink, 2.0)
			"earth", "orbit", "moon":
				var body := ink if icon != "moon" else Color(ink, 0.85)
				draw_circle(c, s * (0.75 if icon != "orbit" else 0.5), body)
				if icon == "orbit":
					draw_arc(c, s * 1.05, 0.0, TAU, 24, ink, 1.5, true)
					draw_circle(c + Vector2(s * 1.05, 0).rotated(-0.7), s * 0.22, ink)
				elif icon == "moon":
					draw_circle(c + Vector2(-s * 0.25, -s * 0.2), s * 0.18, face)
					draw_circle(c + Vector2(s * 0.3, s * 0.25), s * 0.12, face)
				else:
					draw_arc(c, s * 0.75, -0.6, 0.9, 8, face, 2.0, true)
			"nuke":
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 1.2), c + Vector2(s * 0.35, -s * 0.5), c + Vector2(-s * 0.35, -s * 0.5)]), ink)
				draw_rect(Rect2(c + Vector2(-s * 0.35, -s * 0.5), Vector2(s * 0.7, s * 1.3)), ink)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.35, s * 0.4), c + Vector2(-s * 0.8, s), c + Vector2(-s * 0.35, s * 0.8)]), ink)
				draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.35, s * 0.4), c + Vector2(s * 0.8, s), c + Vector2(s * 0.35, s * 0.8)]), ink)
			"gear":
				for t in 8:
					var d := Vector2.from_angle(TAU * t / 8.0)
					draw_line(c + d * s * 0.6, c + d * s * 1.05, ink, 3.0)
				draw_circle(c, s * 0.7, ink)
				draw_circle(c, s * 0.3, face)
			"handshake":
				draw_line(c + Vector2(-s * 1.2, -s * 0.2), c + Vector2(-s * 0.3, s * 0.5), ink, 3.0)
				draw_line(c + Vector2(s * 1.2, -s * 0.2), c + Vector2(s * 0.3, s * 0.5), ink, 3.0)
				draw_line(c + Vector2(-s * 0.5, -s * 0.1), c + Vector2(s * 0.6, s * 0.4), ink, 2.5)
				draw_circle(c + Vector2(0, s * 0.45), s * 0.35, ink)
			"trophy":
				draw_arc(c + Vector2(0, -s * 0.3), s * 0.7, 0.0, PI, 12, ink, 3.0, true)
				draw_rect(Rect2(c + Vector2(-s * 0.7, -s * 1.0), Vector2(s * 1.4, s * 0.7)), ink)
				draw_rect(Rect2(c + Vector2(-s * 0.15, s * 0.3), Vector2(s * 0.3, s * 0.5)), ink)
				draw_rect(Rect2(c + Vector2(-s * 0.6, s * 0.8), Vector2(s * 1.2, s * 0.3)), ink)
			"restart":
				draw_arc(c, s * 0.85, -PI * 0.15, PI * 1.55, 20, ink, 2.0, true)
				var tip_p := c + Vector2.from_angle(-PI * 0.15) * s * 0.85
				draw_colored_polygon(
					PackedVector2Array([tip_p + Vector2(-s * 0.45, -s * 0.15), tip_p + Vector2(s * 0.3, -s * 0.35), tip_p + Vector2(0, s * 0.4)]), ink
				)
			_:
				Icons.draw(self, icon, c, s, ink, face)


class SeasonDial:
	extends Control
	signal cast

	var world: World
	var cd_frac := 0.0
	var cd_text := ""

	func _init() -> void:
		custom_minimum_size = Vector2(176, 176)
		size = custom_minimum_size
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _gui_input(event: InputEvent) -> void:
		var mb := event as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.position.distance_to(size * 0.5) < 52.0:
				cast.emit()
				accept_event()
		var st := event as InputEventScreenTouch
		if st != null and st.pressed and st.position.distance_to(size * 0.5) < 52.0:
			cast.emit()
			accept_event()

	func _draw() -> void:
		if world == null:
			return
		var c := size * 0.5
		var radius := 84.0
		draw_circle(c + Vector2(4, 4), radius, Palette.SHADOW)
		draw_circle(c, radius, Palette.PAPER)
		draw_arc(c, radius, 0.0, TAU, 64, Palette.INK, 1.5, true)
		draw_arc(c, radius - 4.0, 0.0, TAU, 64, Color(Palette.INK, 0.5), 1.0, true)
		var start := -PI / 2.0
		for s in 5:
			var share := world.land_share(s)
			var col: Color = Palette.INK_VOID if s == 4 else Palette.INK_SEASON[s]
			var end := start + TAU * share
			if share > 0.003:
				draw_arc(c, radius - 12.0, start, end, maxi(4, int(64 * share)), col, 11.0)
			start = end
		for t in 12:
			var d := Vector2.from_angle(TAU * t / 12.0 - PI / 2.0)
			draw_line(c + d * (radius - 19.0), c + d * (radius - 23.0), Palette.INK, 1.0)
		var yearf := Calendar.progress(world.day)
		var nd := Vector2.from_angle(TAU * yearf - PI / 2.0)
		draw_line(c + nd * 54.0, c + nd * (radius - 2.0), Palette.INK, 2.0)
		draw_circle(c + nd * (radius - 2.0), 3.0, Palette.INK)
		var me := world.peoples[world.player]
		var faith := me.happiness / 100.0
		draw_arc(c, 58.0, -PI / 2.0, -PI / 2.0 + TAU * faith, 48, Palette.INK_SOFT, 4.0, true)
		var is_ready := cd_frac <= 0.0
		var face := Palette.INK if is_ready else Palette.PAPER_DARK
		var ink := Palette.PAPER if is_ready else Palette.INK
		draw_circle(c, 50.0, face)
		draw_arc(c, 50.0, 0.0, TAU, 48, Palette.INK, 1.5, true)
		if not is_ready:
			var pts := PackedVector2Array([c])
			for t in 33:
				pts.append(c + Vector2.from_angle(-PI / 2.0 + TAU * cd_frac * t / 32.0) * 50.0)
			if pts.size() >= 3:
				draw_colored_polygon(pts, Color(Palette.INK, 0.18))
		var season_col: Color = Palette.PEOPLE[world.player] if is_ready else Palette.INK_SEASON[world.player]
		UiKit.glyph(self, world.player, c + Vector2(0, -20), 11.0, season_col)
		var f := Palette.serif()
		draw_string(f, c + Vector2(-48, 8), Lang.t(World.ABILITIES[world.player]), HORIZONTAL_ALIGNMENT_CENTER, 96, 17, ink)
		draw_string(Palette.sans(), c + Vector2(-48, 26), Lang.t(cd_text), HORIZONTAL_ALIGNMENT_CENTER, 96, 12, Color(ink, 0.8))


static func hoverable(b: BaseButton) -> void:
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.mouse_entered.connect(b.queue_redraw)
	b.mouse_exited.connect(b.queue_redraw)


static func modal(owner: Control, width: float, title: String) -> VBoxContainer:
	owner.set_anchors_preset(Control.PRESET_FULL_RECT)
	owner.mouse_filter = Control.MOUSE_FILTER_STOP
	owner.visible = false
	owner.draw.connect(func() -> void: owner.draw_rect(Rect2(Vector2.ZERO, owner.size), Color(0, 0, 0.05, 0.55)))
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", PaperBox.new(18.0, Palette.GOLD))
	owner.add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	card.add_child(vb)
	if title != "":
		vb.add_child(label(title, 22, Palette.INK, true, width))
	return vb
