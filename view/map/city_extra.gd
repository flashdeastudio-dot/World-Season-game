@tool
class_name CityExtra
extends RefCounted


static func banner(ci: CanvasItem, at: Vector2, season: int) -> void:
	var col: Color = Palette.PEOPLE[season]
	ci.draw_line(at + Vector2(0, 4), at + Vector2(0, -9), Color("d8d0c0"), 0.8)
	var flag := PackedVector2Array([at + Vector2(0.4, -9), at + Vector2(6, -9), at + Vector2(6, -2.5), at + Vector2(3.2, -3.8), at + Vector2(0.4, -2.5)])
	ci.draw_colored_polygon(flag, col)
	ci.draw_polyline(flag, Palette.OUTLINE, 0.4)
	UiKit.glyph(ci, season, at + Vector2(3.2, -6.4), 1.7, Color(1, 1, 1, 0.95))


static func extras(ci: CanvasItem, st: Settlement, spread: float, col: Color) -> void:
	var silo := Buildings.level_of(st, "silo")
	if silo > 0:
		var at := Vector2(-spread - 4, spread * 0.4)
		ci.draw_circle(at, 2.6, Color("2f3238"))
		ci.draw_circle(at, 1.6, Color("15171b"))
		ci.draw_rect(Rect2(at + Vector2(-0.6, -2.4), Vector2(1.2, 2.4)), Color("e8ecf4"))
		ci.draw_rect(Rect2(at + Vector2(-0.6, -2.8), Vector2(1.2, 0.6)), Palette.DANGER)
	if Buildings.level_of(st, "barracks") > 0:
		var b := Vector2(spread * 0.5, spread * 0.7)
		ci.draw_rect(Rect2(b, Vector2(4.5, 2.6)), Color("6b5a48"))
		ci.draw_line(b + Vector2(5.2, 2.6), b + Vector2(5.2, -2.0), Color("d8d0c0"), 0.5)
		ci.draw_rect(Rect2(b + Vector2(5.3, -2.0), Vector2(2.0, 1.2)), col)
	if Buildings.level_of(st, "workshop") > 0:
		var w := Vector2(-spread * 0.7, spread * 0.6)
		ci.draw_rect(Rect2(w, Vector2(3.4, 2.6)), Color("8a7b6a"))
		ci.draw_circle(w + Vector2(1.7, -0.8), 1.0, Palette.GOLD)
	var wonder := Wonders.in_city(st)
	if wonder != "":
		monument(ci, Vector2(-spread * 0.2, -spread - 4.0), wonder)
	var temple := Buildings.level_of(st, "temple")
	if temple > 1:
		ci.draw_arc(Vector2(spread * 0.75, -spread * 0.55), 3.5, 0.0, TAU, 16, Color(col, 0.6), 0.6, true)


static func deposit(ci: CanvasItem, at: Vector2, kind: String, owner: People) -> void:
	var ring: Color = Palette.PEOPLE[owner.season] if owner != null else Color(1, 1, 1, 0.5)
	ci.draw_circle(at, 6.5, Color(0.05, 0.05, 0.1, 0.75))
	ci.draw_arc(at, 6.5, 0.0, TAU, 16, ring, 1.5, true)
	match kind:
		"iron":
			ci.draw_rect(Rect2(at + Vector2(-3.5, -1.5), Vector2(7, 3.5)), Color("b9bec8"))
			ci.draw_rect(Rect2(at + Vector2(-2.5, -2.5), Vector2(5, 1.2)), Color("e3e6ec"))
		"oil":
			ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -4), at + Vector2(3, 1), at + Vector2(-3, 1)]), Color("1a1a1a"))
			ci.draw_circle(at + Vector2(0, 1.2), 3.0, Color("1a1a1a"))
			ci.draw_circle(at + Vector2(-1, 0.5), 0.8, Color(1, 1, 1, 0.6))
		"uranium":
			ci.draw_circle(at, 3.6, Color("7cff6b"))
			for k in 3:
				var a := TAU * k / 3.0 - PI / 2.0
				ci.draw_line(at, at + Vector2.from_angle(a) * 3.0, Color("123d10"), 1.2)


static func monument(ci: CanvasItem, at: Vector2, id: String) -> void:
	var gold := Color("ffd25e")
	ci.draw_circle(at + Vector2(0, -2), 6.5, Color(1.0, 0.85, 0.4, 0.18))
	match id:
		"garden", "circle":
			for k in 5:
				var a := TAU * k / 5.0
				ci.draw_rect(Rect2(at + Vector2.from_angle(a) * 3.5 - Vector2(0.6, 2.5), Vector2(1.2, 2.5)), Color("c9c2b0"))
			ci.draw_circle(at, 1.6, Color("7fd06b") if id == "garden" else gold)
		"ring", "gate":
			ci.draw_arc(at + Vector2(0, -4), 4.0, 0.0, TAU, 20, gold, 1.4, true)
			ci.draw_circle(at + Vector2(0, -4), 2.0, Color(0.78, 0.5, 1.0, 0.6))
		"lighthouse", "radio":
			ci.draw_rect(Rect2(at + Vector2(-1, -9), Vector2(2.2, 9)), Color("c9c2b0"))
			ci.draw_circle(at + Vector2(0.1, -9.5), 1.6, gold)
		"wall", "ark":
			ci.draw_rect(Rect2(at + Vector2(-5, -2.5), Vector2(10, 3.5)), Color("8a8072") if id == "wall" else Color("6e6a62"))
			ci.draw_rect(Rect2(at + Vector2(-5, -3.5), Vector2(10, 1.0)), gold)
		_:
			ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-4, 1), at + Vector2(4, 1), at + Vector2(0, -8)]), gold)
			ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0, 1), at + Vector2(4, 1), at + Vector2(0, -8)]), Color("c99a2e"))
			ci.draw_circle(at + Vector2(0, -8.5), 1.2, Color(1, 1, 1, 0.9))
