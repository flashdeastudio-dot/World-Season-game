@tool
class_name HudWidgets
extends RefCounted


static func skull(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	ci.draw_circle(c + Vector2(0, -r * 0.15), r * 0.8, col)
	ci.draw_rect(Rect2(c + Vector2(-r * 0.45, r * 0.3), Vector2(r * 0.9, r * 0.55)), col)
	var hole := Color(0.05, 0.02, 0.08)
	ci.draw_circle(c + Vector2(-r * 0.32, -r * 0.15), r * 0.22, hole)
	ci.draw_circle(c + Vector2(r * 0.32, -r * 0.15), r * 0.22, hole)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, r * 0.05), c + Vector2(-r * 0.1, r * 0.3), c + Vector2(r * 0.1, r * 0.3)]), hole)
	for t in 3:
		ci.draw_line(c + Vector2(-r * 0.25 + t * r * 0.25, r * 0.55), c + Vector2(-r * 0.25 + t * r * 0.25, r * 0.85), hole, maxf(1.0, r * 0.08))


static func bar(ci: CanvasItem, r: Rect2, frac: float, col: Color) -> void:
	var p := r.position.floor()
	var h := maxf(2.0, floorf(r.size.y))
	ci.draw_rect(Rect2(p - Vector2(1, 1), Vector2(floorf(r.size.x) + 2, h + 2)), Palette.OUTLINE)
	var block := 4.0 if h >= 4.0 else 3.0
	var n := maxi(1, int(r.size.x / block))
	var lit := roundi(n * clampf(frac, 0.0, 1.0))
	for k in n:
		var at := p + Vector2(k * block, 0)
		var on := k < lit
		ci.draw_rect(Rect2(at, Vector2(block - 1.0, h)), col if on else Color(col.darkened(0.7), 0.6))
		if on and h >= 4.0:
			ci.draw_rect(Rect2(at, Vector2(block - 1.0, 1)), col.lightened(0.35))


static func panel(ci: CanvasItem, r: Rect2, accent: Color) -> void:
	UiKit.pixel_frame(func(rr: Rect2, c: Color) -> void: ci.draw_rect(rr, c), r, Color(Palette.PAPER, 0.96), accent)


class TopBar:
	extends Control
	signal pick(id: String)
	var world: World
	var phone := false
	var chips: Array = []

	func _init() -> void:
		custom_minimum_size = Vector2(1280, 48)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _gui_input(event: InputEvent) -> void:
		var at := UiKit.press_point(event)
		if at.x < 0.0:
			return
		for c: Array in chips:
			if Rect2(c[0]).has_point(at) and String(c[1]) != "":
				pick.emit(c[1])
				accept_event()
				return

	func _get_tooltip(at: Vector2) -> String:
		for c: Array in chips:
			if Rect2(c[0]).has_point(at):
				return Lang.t(c[2])
		return ""

	func _chip(x: float, w: float, id: String, tip: String) -> float:
		chips.append([Rect2(Vector2(x, 4), Vector2(w, size.y - 10)), id, tip])
		if id != "" and Rect2(Vector2(x, 4), Vector2(w, size.y - 10)).has_point(get_local_mouse_position()):
			draw_rect(Rect2(Vector2(x, 6), Vector2(w, size.y - 14)), Color(1, 1, 1, 0.06))
		for y in range(10, int(size.y) - 10, 4):
			draw_rect(Rect2(Vector2(x + w + 4, y), Vector2(2, 2)), Palette.PANEL_EDGE)
		return x + w + 10.0

	func _value(x: float, icon: String, value: String, label: String, col: Color) -> void:
		var c := Vector2(x + 14, size.y * 0.5 - 2)
		if icon == "house":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-8, -1), c + Vector2(0, -9), c + Vector2(8, -1)]), Palette.GOLD)
			draw_rect(Rect2(c + Vector2(-6, -1), Vector2(12, 8)), Palette.GOLD)
			draw_rect(Rect2(c + Vector2(-2, 2), Vector2(4, 5)), Palette.PAPER_DARK)
		else:
			PixelIcons.draw(self, icon, c, 2.0, col, Palette.PAPER)
		draw_string(Palette.sans_bold(), Vector2(x + 30, 20), Lang.t(value), HORIZONTAL_ALIGNMENT_LEFT, 90, 15, Palette.INK)
		draw_string(Palette.sans(), Vector2(x + 30, 35), Lang.t(label), HORIZONTAL_ALIGNMENT_LEFT, 90, 11, Palette.INK_SOFT)

	func _draw() -> void:
		chips.clear()
		for y in int(size.y):
			var band := clampi(int(y / size.y * 3.0 + EventArt.dith(0, y) - 0.5), 0, 2)
			draw_rect(Rect2(Vector2(0, y), Vector2(size.x, 1)), [Palette.PAPER_DARK, Palette.PAPER, Palette.SPACE["sky"][2]][band])
		draw_rect(Rect2(Vector2(0, size.y - 4), Vector2(size.x, 2)), Palette.PANEL_EDGE)
		draw_rect(Rect2(Vector2(0, size.y - 2), Vector2(size.x, 2)), Palette.OUTLINE)
		if world == null:
			return
		var s := world.player
		var me := world.peoples[s]
		draw_rect(Rect2(Vector2(0, 0), Vector2(196, size.y - 4)), Color(Palette.PEOPLE[s], 0.14))
		PixelIcons.season(self, s, Vector2(24, 22), 16, Palette.INK_SEASON[s])
		draw_string(Palette.sans_bold(), Vector2(46, 21), Lang.t(World.PEOPLE[s]), HORIZONTAL_ALIGNMENT_LEFT, 146, 15, Palette.INK_SEASON[s])
		draw_string(Palette.sans(), Vector2(46, 37), Lang.t(Balance.ERA_NAMES[me.era]), HORIZONTAL_ALIGNMENT_LEFT, 146, 11, Palette.INK_SOFT)
		var x := _chip(0, 196, "people", "Твой народ: открыть панель народа (Q)")
		_value(x, "people", Hud.short_num(me.total_pop()), "жители", Palette.INK)
		x = _chip(x, 92, "", "Жители всех городов народа")
		_value(x, "house", str(me.settlements.size()), "города", Palette.INK)
		x = _chip(x, 76, "city", "Города народа. Нажми: к столице, Tab: к следующему")
		_value(x, "coin", Hud.short_num(me.gold), "золото", Palette.GOLD)
		x = _chip(x, 90, "", "Казна: на стройку, армии и праздники")
		_value(x, "flame", str(floori(me.faith)), "единство", Palette.FAITH)
		x = _chip(x, 80, "powers", "Единство: силы стихии. Нажми, чтобы открыть их")
		if not phone:
			_research(x, me)
			x = _chip(x, 190, "tech", "Исследование: нажми, чтобы открыть дерево технологий (T)")
			_rank(x)
			x = _chip(x, 128, "rivalry", "Место среди четырёх народов по земле. Нажми: соперники")
		if not phone and (world.awake() or world.share(World.VOID) > 0.01):
			_void(x)
			x = _chip(x, 122, "void", "Безвременье: доля мира и сила Сердца. Нажми, чтобы найти Сердце")
		var hx := size.x - 372.0
		PixelIcons.draw(self, "hourglass", Vector2(hx + 12, 22), 2.0, Palette.GOLD, Palette.PAPER)
		draw_string(Palette.sans_bold(), Vector2(hx + 30, 21), Lang.t("Год %d" % world.year()), HORIZONTAL_ALIGNMENT_LEFT, 110, 15, Palette.INK)
		var when := Lang.t(Calendar.NAMES[Calendar.part(world.day)]) + ", " + Lang.t(DayNight.label(world.day))
		draw_string(Palette.sans(), Vector2(hx + 30, 37), when, HORIZONTAL_ALIGNMENT_LEFT, 130, 11, Palette.INK_SOFT)

	func _research(x: float, me: People) -> void:
		PixelIcons.draw(self, "tech", Vector2(x + 14, 20), 2.0, Color("7fd6ff"), Palette.PAPER)
		var name := "выбрать исследование" if me.research == "" else TechTree.name_of(me.research)
		draw_string(
			Palette.sans_bold(), Vector2(x + 30, 19), Lang.t(name), HORIZONTAL_ALIGNMENT_LEFT, 156, 13, Palette.INK if me.research != "" else Palette.GOLD
		)
		var frac := 0.0 if me.research == "" else me.progress / maxf(1.0, TechTree.cost_of(me, me.research))
		HudWidgets.bar(self, Rect2(Vector2(x + 30, 28), Vector2(150, 6)), frac, Color("7fd6ff"))

	func _rank(x: float) -> void:
		var order := [0, 1, 2, 3]
		order.sort_custom(func(a: int, b: int) -> bool: return world.land_share(a) > world.land_share(b))
		var place := order.find(world.player) + 1
		PixelIcons.draw(self, "laurel", Vector2(x + 14, 20), 2.0, Palette.GOLD, Palette.PAPER)
		draw_string(Palette.sans_bold(), Vector2(x + 30, 19), Lang.t("%d-е место" % place), HORIZONTAL_ALIGNMENT_LEFT, 96, 13, Palette.INK)
		var top := maxf(0.01, world.land_share(order[0]))
		for k in 4:
			var s: int = order[k]
			var h := maxf(2.0, 10.0 * world.land_share(s) / top)
			draw_rect(Rect2(Vector2(x + 30 + k * 14, 38 - h), Vector2(10, h)), Palette.PEOPLE[s] if s == world.player else Color(Palette.PEOPLE[s], 0.55))
			if s == world.player:
				draw_rect(Rect2(Vector2(x + 29 + k * 14, 39), Vector2(12, 1)), Palette.INK)

	func _void(x: float) -> void:
		var vs := world.void_spread
		HudWidgets.skull(self, Vector2(x + 14, 20), 8, Palette.INK_VOID)
		draw_string(
			Palette.sans_bold(),
			Vector2(x + 30, 19),
			Lang.t("Пустота %d%%" % roundi(world.share(World.VOID) * 100.0)),
			HORIZONTAL_ALIGNMENT_LEFT,
			90,
			13,
			Palette.INK_VOID
		)
		HudWidgets.bar(self, Rect2(Vector2(x + 30, 28), Vector2(84, 6)), vs.core_hp / maxf(1.0, vs.max_hp), Color("ff5ce1"))


class NavButton:
	extends BaseButton
	var icon := ""
	var text := ""
	var lit := false
	var auto := false

	func _init(icon_name: String, label: String, tip: String, w: float = 112.0, h: float = 38.0) -> void:
		icon = icon_name
		text = label
		tooltip_text = tip
		auto = w <= 0.0
		custom_minimum_size = Vector2(maxf(w, 60.0), h)
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func set_lit(v: bool) -> void:
		lit = v
		queue_redraw()

	func _draw() -> void:
		if auto:
			var need := ceilf(Palette.sans_bold().get_string_size(Lang.t(text), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x) + size.y + 14.0
			if absf(need - custom_minimum_size.x) > 1.0:
				custom_minimum_size.x = need
		var rad := size.y * 0.5
		var r := Rect2(Vector2(rad, 2), Vector2(size.x - rad, size.y - 4))
		var face := Palette.PAPER_DARK if is_hovered() or lit else Palette.PAPER
		draw_rect(Rect2(r.position + Vector2(3, 3), r.size), Palette.SHADOW)
		draw_rect(r, face)
		draw_rect(r, Palette.GOLD if lit else Palette.PANEL_EDGE, false, 1.5)
		var c := Vector2(rad, rad)
		var disc := Palette.GOLD if lit else (Palette.INK if is_hovered() else Palette.INK_SOFT)
		draw_circle(c + Vector2(0, 2), rad, Palette.SHADOW)
		draw_circle(c, rad, Palette.OUTLINE)
		draw_circle(c, rad - 2.0, disc)
		PixelIcons.draw(self, icon, c, 2.25, Palette.OUTLINE, disc.darkened(0.35))
		draw_string(Palette.sans_bold(), Vector2(rad * 2.0 + 6, rad + 5), Lang.t(text), HORIZONTAL_ALIGNMENT_LEFT, size.x - rad * 2.0 - 8, 14, Palette.INK)


class EventFeed:
	extends Control
	var world: World

	func _init() -> void:
		custom_minimum_size = Vector2(214, 200)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if world == null:
			return
		HudWidgets.panel(self, Rect2(Vector2.ZERO, size), Palette.PANEL_EDGE)
		draw_string(Palette.sans_bold(), Vector2(12, 22), Lang.t("Летопись"), HORIZONTAL_ALIGNMENT_LEFT, 180, 15, Palette.INK)
		var y := 34.0
		for k in mini(world.events.size(), 5):
			var text: String = world.events[k]
			var cut := text.find(": ")
			var body := text.substr(cut + 2) if cut > 0 else text
			_icon(Vector2(20, y + 12), body)
			var lines := _wrap(Lang.t(body), 168, 12)
			for li in mini(lines.size(), 3):
				draw_string(
					Palette.sans(), Vector2(36, y + 12 + li * 13), lines[li], HORIZONTAL_ALIGNMENT_LEFT, 172, 12, Palette.INK if li == 0 else Palette.INK_SOFT
				)
			y += 14.0 + mini(lines.size(), 3) * 13.0
			if y > size.y - 20:
				break

	func _wrap(text: String, width: float, fs: int) -> PackedStringArray:
		var out := PackedStringArray()
		var cur := ""
		for word in text.split(" "):
			var trial := word if cur == "" else cur + " " + word
			if Palette.sans().get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width and cur != "":
				out.append(cur)
				cur = word
			else:
				cur = trial
		if cur != "":
			out.append(cur)
		return out

	func _icon(c: Vector2, text: String) -> void:
		var low := text.to_lower()
		if "войн" in low or "атак" in low or "захват" in low or "армия" in low:
			draw_line(c + Vector2(-6, -6), c + Vector2(6, 6), Palette.INK, 2.0)
			draw_line(c + Vector2(6, -6), c + Vector2(-6, 6), Palette.INK, 2.0)
		elif "ракет" in low or "ядерн" in low or "удар" in low:
			draw_circle(c, 6, Palette.DANGER)
			draw_circle(c, 2.5, Palette.GOLD)
		elif "безвремен" in low or "пуст" in low or "сердц" in low or "порожд" in low:
			HudWidgets.skull(self, c, 6, Palette.INK_VOID)
		elif "изучен" in low or "эпох" in low or "технолог" in low:
			draw_circle(c, 6, Color("7fd6ff"))
			draw_circle(c, 2.5, Palette.PAPER)
		elif "построен" in low or "вырос" in low or "орбит" in low or "луна" in low:
			draw_colored_polygon(PackedVector2Array([c + Vector2(-6, 0), c + Vector2(0, -6), c + Vector2(6, 0)]), Palette.GOOD)
			draw_rect(Rect2(c + Vector2(-4, 0), Vector2(8, 6)), Palette.GOOD)
		else:
			draw_rect(Rect2(c - Vector2(1.5, 6), Vector2(3, 8)), Palette.GOLD)
			draw_rect(Rect2(c + Vector2(-1.5, 4), Vector2(3, 3)), Palette.GOLD)


class Minimap:
	extends Control
	signal jump(cell: Vector2)
	var world: World
	var map: TextureRect
	var view_rect := Rect2()
	var top: Control

	func _init(data: Texture2D) -> void:
		custom_minimum_size = Vector2(214, 126)
		size = custom_minimum_size
		map = TextureRect.new()
		map.texture = data
		map.position = Vector2(6, 6)
		map.size = size - Vector2(12, 12)
		map.stretch_mode = TextureRect.STRETCH_SCALE
		map.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		map.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://view/hud/minimap.gdshader")
		map.material = mat
		add_child(map)
		top = Control.new()
		top.size = size
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.draw.connect(func() -> void: overlay_draw(top))
		add_child(top)

	func refresh_overlay() -> void:
		top.queue_redraw()

	func set_data(data: Texture2D) -> void:
		map.texture = data

	func _gui_input(event: InputEvent) -> void:
		var at := UiKit.press_point(event)
		if at.x >= 0.0:
			jump.emit((at - map.position) / map.size * Vector2(World.W, World.H))
			accept_event()

	func _draw() -> void:
		HudWidgets.panel(self, Rect2(Vector2.ZERO, size), Palette.PANEL_EDGE)

	func overlay_draw(ci: CanvasItem) -> void:
		var k := map.size / Vector2(World.W, World.H)
		ci.draw_rect(Rect2(map.position + view_rect.position * k, view_rect.size * k), Color(1, 1, 1, 0.9), false, 1.5)
