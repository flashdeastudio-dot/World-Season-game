@tool
class_name NavalArt
extends RefCounted

const CELL := 10.0


static func bridges(l: LifeLayer) -> void:
	var w := l.world
	var n: Dictionary = Palette.BRIDGE
	for i: int in w.plus.bridges:
		var c := Naval.center(i) * CELL
		if not l.view.has_point(c):
			continue
		var era: int = int(w.plus.bridges[i]) % 16
		var x := i % World.W
		var y := i / World.W
		var flat := _deck(w, x - 1, y) or _deck(w, x + 1, y)
		var along := Vector2(1, 0) if flat else Vector2(0, 1)
		var side := along.orthogonal()
		var deck: Color = n["wood"] if era <= 1 else (n["stone"] if era <= 3 else n["steel"])
		var a := (c - along * 5.5).floor()
		var e := (c + along * 5.5).floor()
		l.draw_line(a + Vector2(1, 3), e + Vector2(1, 3), Color(0, 0, 0, 0.3), 6.0)
		for k in [0.3, 0.7]:
			var at: Vector2 = a.lerp(e, k)
			l.draw_rect(Rect2(at + side * 2.0 - Vector2(1, 0), Vector2(2, 4)), deck.darkened(0.5))
		for end: Vector2 in [a, e]:
			l.draw_rect(
				Rect2(end - side * 4.0 - Vector2(1.5, 1.5), Vector2(3, 3)) if flat else Rect2(end - Vector2(4, 1.5), Vector2(8, 3)),
				Palette.CITY_COMMON["stone"].darkened(0.2)
			)
		l.draw_line(a, e, deck.darkened(0.45), 6.0)
		l.draw_line(a, e, deck, 4.4)
		var steps := int(a.distance_to(e) / 2.0)
		for k in steps:
			var at := a.lerp(e, float(k) / steps)
			if era <= 1:
				l.draw_line(at - side * 2.0, at + side * 2.0, deck.darkened(0.25), 0.8)
			elif era <= 3 and k % 2 == 0:
				l.draw_rect(Rect2(at - side * 2.0, Vector2(1, 1)), deck.lightened(0.2))
		l.draw_line(a - side * 2.6, e - side * 2.6, n["rail"], 0.8)
		l.draw_line(a + side * 2.6, e + side * 2.6, n["rail"], 0.8)
		if era >= 4:
			for k in 4:
				var p0 := a.lerp(e, k / 4.0) - side * 2.6
				var p1 := a.lerp(e, (k + 1) / 4.0) - side * 2.6
				l.draw_line(p0, p1 + Vector2(0, -3), n["steel"].darkened(0.3), 0.7)
				l.draw_line(p0 + Vector2(0, -3), p1, n["steel"].darkened(0.3), 0.7)
			l.draw_circle(c - side * 2.6 + Vector2(0, -2), 0.8, n["lamp"])
		elif era >= 2:
			for k in [0.3, 0.7]:
				var at: Vector2 = a.lerp(e, k) + side * 2.8
				l.draw_arc(at + Vector2(0, 1.5), 1.6, PI, TAU, 6, deck.darkened(0.5), 0.8)


static func _deck(w: World, x: int, y: int) -> bool:
	if not w.inside(x, y):
		return false
	var i := w.idx(x, y)
	return w.terrain[i] != World.WATER or w.plus.bridges.has(i)


static func piers(l: LifeLayer) -> void:
	var n: Dictionary = Palette.BRIDGE
	for pr in l.world.plus.piers:
		var a := (Vector2(pr["c"]) + Vector2(0.5, 0.5)) * CELL
		var b := (Vector2(pr["s"]) + Vector2(0.5, 0.5)) * CELL
		if not l.view.has_point(a):
			continue
		var dir := (b - a).normalized()
		var side := dir.orthogonal()
		var end := a + dir * 9.0
		l.draw_line(a + Vector2(0, 2), end + Vector2(0, 2), Color(0, 0, 0, 0.25), 4.0)
		l.draw_line(a, end, Color(n["wood"]).darkened(0.3), 4.5)
		l.draw_line(a, end, n["wood"], 3.4)
		for k in 4:
			var at := a + dir * (2.0 + k * 2.2)
			l.draw_line(at - side * 1.6, at + side * 1.6, Color(n["wood"]).darkened(0.2), 0.6)
		for s: float in [-2.2, 2.2]:
			l.draw_line(end + side * s, end + side * s + Vector2(0, 3), Palette.ART["bark"], 1.0)
		var col: Color = Palette.PEOPLE[int(pr["o"])]
		l.draw_line(a - side * 2.5, a - side * 2.5 + Vector2(0, -7), Palette.OUTLINE, 0.8)
		l.draw_colored_polygon(PackedVector2Array([a - side * 2.5 + Vector2(0, -7), a - side * 2.5 + Vector2(4, -5.8), a - side * 2.5 + Vector2(0, -4.6)]), col)


static func transport(l: LifeLayer, c: Vector2, a: Army, col: Color, facing: float) -> void:
	var bob := sin(l.time * 3.0 + c.x) * 0.8
	var b := c + Vector2(0, bob)
	var f := facing
	var n: Dictionary = Palette.BRIDGE
	var men := clampi(int(a.size / 20.0), 2, 7)
	_wake(l, b, f)
	match a.ship:
		"galleon":
			_hull(l, b, 11.0, 4.5, Palette.ART["bark"], Palette.ART["wood_light"], f)
			for m: float in [-3.5, 3.0]:
				l.draw_line(b + Vector2(m, 0), b + Vector2(m, -14), Palette.OUTLINE, 1.0)
				l.draw_rect(Rect2(b + Vector2(m - 3.5, -13), Vector2(7, 6)), n["sail"])
				l.draw_line(b + Vector2(m - 3.5, -10), b + Vector2(m + 3.5, -10), col, 1.2)
				l.draw_line(b + Vector2(m, -13), b + Vector2(m, -7), col, 1.2)
			l.draw_colored_polygon(PackedVector2Array([b + Vector2(3.0, -14), b + Vector2(3.0 + 5 * f, -13), b + Vector2(3.0, -12)]), col)
		"steamer":
			_hull(l, b, 11.0, 4.0, n["hull"], n["steel"], f)
			l.draw_rect(Rect2(b + Vector2(-6, -4), Vector2(9, 4)), n["sail"])
			l.draw_rect(Rect2(b + Vector2(-5, -3), Vector2(7, 1)), n["window"])
			l.draw_rect(Rect2(b + Vector2(-2 * f - 1, -9), Vector2(2.5, 5)), Palette.OUTLINE)
			l.draw_rect(Rect2(b + Vector2(-2 * f - 1, -9), Vector2(2.5, 1.2)), col)
			for k in 4:
				var ph := fmod(l.time * 0.6 + k * 0.25, 1.0)
				var puff := floorf(2.0 + ph * 4.0)
				l.draw_rect(
					Rect2((b + Vector2(-2 * f - ph * 8.0 * f, -10 - ph * 8.0)).floor() - Vector2(puff, puff) * 0.5, Vector2(puff, puff)),
					Color(n["smoke"], 0.55 * (1.0 - ph))
				)
		"landing":
			_hull(l, b, 12.0, 3.0, n["steel"], Color(n["steel"]).lightened(0.25), f)
			l.draw_rect(Rect2(b + Vector2(10 * f - 1.5, -4), Vector2(3, 4)), Color(n["steel"]).darkened(0.25))
			l.draw_rect(Rect2(b + Vector2(-9 * f - 2, -6), Vector2(4, 6)), Color(n["steel"]).darkened(0.1))
			l.draw_rect(Rect2(b + Vector2(-9 * f - 1.5, -5), Vector2(3, 1)), n["window"])
			l.draw_line(b + Vector2(-9 * f, -6), b + Vector2(-9 * f, -11), Palette.OUTLINE, 0.8)
			l.draw_rect(Rect2(b + Vector2(-9 * f, -11), Vector2(3.5 * f, 2.2)), col)
		_:
			_hull(l, b, 9.0, 4.0, Palette.ART["bark"], Palette.ART["wood_light"], f)
			for k in 5:
				var ox := -6.0 + k * 3.0
				l.draw_line(b + Vector2(ox, 2), b + Vector2(ox - 2.0 * f + sin(l.time * 5.0 + k) * 1.2, 6), Palette.ART["wood"], 0.7)
			l.draw_line(b, b + Vector2(0, -12), Palette.OUTLINE, 1.0)
			l.draw_rect(Rect2(b + Vector2(-4, -11), Vector2(8, 7)), n["sail"])
			for k in 3:
				l.draw_rect(Rect2(b + Vector2(-4, -11 + k * 2.4), Vector2(8, 1.2)), col)
			l.draw_colored_polygon(PackedVector2Array([b + Vector2(8 * f, -1), b + Vector2(11 * f, -4), b + Vector2(9 * f, 0)]), Palette.ART["wood_light"])
	for k in men:
		var x := -6.0 + k * 2.2
		l.draw_rect(Rect2((b + Vector2(x, -2)).floor(), Vector2(1, 2)), col)
		l.draw_rect(Rect2((b + Vector2(x, -3)).floor(), Vector2(1, 1)), Palette.ART["skin"])


static func _hull(l: LifeLayer, b: Vector2, half: float, depth: float, body: Color, rim: Color, f: float) -> void:
	var bow := b + Vector2((half + 3.0) * f, -1)
	l.draw_colored_polygon(
		PackedVector2Array([b + Vector2(-half * f, 0), bow, b + Vector2((half - 2.0) * f, depth), b + Vector2(-(half - 2.0) * f, depth)]), body
	)
	l.draw_line(b + Vector2(-half * f, 0), bow, rim, 1.2)
	l.draw_line(b + Vector2(-(half - 2.0) * f, depth), b + Vector2((half - 2.0) * f, depth), body.darkened(0.35), 1.0)


static func _wake(l: LifeLayer, b: Vector2, f: float) -> void:
	var foam: Color = Palette.BRIDGE["foam"]
	for k in 3:
		var ph := fmod(l.time * 0.8 + k * 0.33, 1.0)
		var at := b + Vector2(-(9.0 + ph * 10.0) * f, 4.5)
		l.draw_line(at + Vector2(0, -ph * 2.0), at + Vector2(-3.0 * f, -ph * 3.0), Color(foam, 0.6 * (1.0 - ph)), 1.0)
		l.draw_line(at + Vector2(0, ph * 2.0), at + Vector2(-3.0 * f, ph * 3.0), Color(foam, 0.6 * (1.0 - ph)), 1.0)
	l.draw_line(b + Vector2(-11, 5), b + Vector2(11, 5), Color(foam, 0.35), 1.0)
