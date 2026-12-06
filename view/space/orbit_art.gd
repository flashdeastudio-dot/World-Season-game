class_name OrbitArt
extends RefCounted

const HULL := Color("d9dde6")
const HULL_DARK := Color("8c93a6")
const SEAM := Color("6b7286")
const TRUSS := Color("aeb4c2")
const CELL_A := Color("23345e")
const CELL_B := Color("caa04a")
const RAD := Color("eef1f6")
const STRIPE := {3: Color("5fbf6a"), 5: Color("5fa8ff"), 9: Color("e0564a"), 1: Color("ffd25e"), 2: Color("b8bfd0"), 10: Color("c9b8ff")}
const LONG := 1.45
const WIDE := 1.05


static func station(ci: CanvasItem, st: OrbitStation, s: int, o: Vector2, u: float, t: float, mine: bool, sel: int) -> void:
	if st.at(s, OrbitStation.TRUSS) != 0:
		_truss(ci, o, u)
	for i in OrbitStation.N:
		var k := st.at(s, i)
		var p: Vector2 = o + OrbitStation.SLOTS[i][1] * u
		if k == 0:
			if mine and st.open(s, i):
				_ghost(ci, i, p, u, i == sel)
			continue
		_link(ci, st, s, i, o, u)
	for i in OrbitStation.N:
		var k := st.at(s, i)
		if k == 0:
			continue
		var p: Vector2 = o + OrbitStation.SLOTS[i][1] * u
		_module(ci, k, i, p, u, t, s, st.life(s, i))
		if i == sel:
			ci.draw_arc(p, u * 1.05, 0.0, TAU, 40, Palette.GOLD, 2.0)


static func _truss(ci: CanvasItem, o: Vector2, u: float) -> void:
	var y := o.y + OrbitStation.SLOTS[OrbitStation.TRUSS][1].y * u
	var x0 := o.x - 8.4 * u
	var x1 := o.x + 8.4 * u
	var h := 0.22 * u
	ci.draw_rect(Rect2(Vector2(x0, y - h - 1.0), Vector2(x1 - x0, 2.0)), TRUSS)
	ci.draw_rect(Rect2(Vector2(x0, y + h - 1.0), Vector2(x1 - x0, 2.0)), TRUSS)
	var step := 0.45 * u
	var n := int((x1 - x0) / step)
	for k in n:
		var a := x0 + k * step
		ci.draw_line(Vector2(a, y - h), Vector2(a + step, y + h), Color(TRUSS, 0.75), 1.0)
		ci.draw_line(Vector2(a, y - h), Vector2(a, y + h), Color(TRUSS, 0.55), 1.0)
	for side in [-1.0, 1.0]:
		ci.draw_rect(Rect2(Vector2(o.x + side * 0.9 * u - 3.0, y - h - 3.0), Vector2(6.0, h * 2.0 + 6.0)), HULL_DARK)


static func _link(ci: CanvasItem, st: OrbitStation, s: int, i: int, o: Vector2, u: float) -> void:
	var parent: int = OrbitStation.SLOTS[i][2]
	var kind: String = OrbitStation.SLOTS[i][0]
	if parent < 0 or kind in ["wing", "rad", "hard", "sat"] and parent == OrbitStation.TRUSS:
		return
	if kind == "sat":
		return
	var a: Vector2 = o + OrbitStation.SLOTS[parent][1] * u
	var b: Vector2 = o + OrbitStation.SLOTS[i][1] * u
	ci.draw_line(a, b, HULL_DARK, maxf(3.0, u * 0.32))
	ci.draw_line(a, b, HULL, maxf(1.0, u * 0.16))
	if st.at(s, parent) == 0:
		return


static func _ghost(ci: CanvasItem, i: int, p: Vector2, u: float, on: bool) -> void:
	var r := _shape(i, u)
	var col := Color(Palette.GOLD, 0.9 if on else 0.35)
	var box := Rect2(p - r * 0.5, r)
	var dash := 6.0
	for side in 4:
		var a: Vector2 = [box.position, box.position + Vector2(box.size.x, 0), box.end, box.position + Vector2(0, box.size.y)][side]
		var b: Vector2 = [box.position + Vector2(box.size.x, 0), box.end, box.position + Vector2(0, box.size.y), box.position][side]
		var n := int(a.distance_to(b) / dash)
		for k in range(0, n, 2):
			ci.draw_line(a.lerp(b, float(k) / n), a.lerp(b, float(k + 1) / n), col, 1.5)
	ci.draw_line(p - Vector2(4, 0), p + Vector2(4, 0), col, 2.0)
	ci.draw_line(p - Vector2(0, 4), p + Vector2(0, 4), col, 2.0)


static func _shape(i: int, u: float) -> Vector2:
	var kind: String = OrbitStation.SLOTS[i][0]
	var side := absf(OrbitStation.SLOTS[i][1].x) > 0.5
	match kind:
		"wing":
			return Vector2(0.9, 6.6) * u
		"rad":
			return Vector2(0.7, 2.2) * u
		"hard":
			return Vector2(0.9, 0.9) * u
		"sat":
			return Vector2(1.6, 0.7) * u
		"node":
			return Vector2(1.0, 1.0) * u
		"port":
			return Vector2(0.8, 1.0) * u
	return (Vector2(LONG, WIDE) if side else Vector2(WIDE, LONG)) * u


static func _module(ci: CanvasItem, k: int, i: int, p: Vector2, u: float, t: float, s: int, hp: float) -> void:
	var tint := Color(1, 1, 1).lerp(Color(0.45, 0.3, 0.3), 1.0 - hp)
	match OrbitStation.SLOTS[i][0]:
		"wing":
			_wing(ci, p, u, t, tint)
		"rad":
			_radiator(ci, p, u, tint)
		"hard":
			_mount(ci, k, p, u, t, s)
		"sat":
			_sat(ci, k, p, u, t, s)
		"node":
			_node(ci, p, u, tint)
		"port":
			_port(ci, p, u, tint, OrbitStation.SLOTS[i][1].y > 0.0)
		_:
			_can(ci, k, i, p, u, tint, s)
	if hp < 0.5 and fmod(t * 3.0 + i, 1.0) < 0.3:
		ci.draw_circle(p + Vector2(sin(t * 7.0 + i), cos(t * 5.0 + i)) * u * 0.3, 2.0, Color(1.0, 0.6, 0.2))


static func _can(ci: CanvasItem, k: int, i: int, p: Vector2, u: float, tint: Color, s: int) -> void:
	var side := absf(OrbitStation.SLOTS[i][1].x) > 0.5
	var big := 1.25 if k == OrbitStation.CORE else 1.0
	var size := (Vector2(LONG, WIDE) if side else Vector2(WIDE, LONG)) * u * big
	var r := Rect2(p - size * 0.5, size)
	ci.draw_rect(r.grow(1.5), Palette.OUTLINE)
	var bands := 6
	for b in bands:
		var f := float(b) / (bands - 1)
		var shade := HULL.lerp(HULL_DARK, absf(f - 0.35) * 1.3) * tint
		if side:
			ci.draw_rect(Rect2(Vector2(r.position.x, r.position.y + r.size.y * b / bands), Vector2(r.size.x, r.size.y / bands + 1.0)), shade)
		else:
			ci.draw_rect(Rect2(Vector2(r.position.x + r.size.x * b / bands, r.position.y), Vector2(r.size.x / bands + 1.0, r.size.y)), shade)
	var rings := 4
	for n in range(1, rings):
		if side:
			var x := r.position.x + r.size.x * n / rings
			ci.draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), SEAM, 1.0)
		else:
			var y := r.position.y + r.size.y * n / rings
			ci.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), SEAM, 1.0)
	var band: Color = STRIPE.get(k, Color("9aa3b8"))
	if side:
		ci.draw_rect(Rect2(Vector2(r.position.x, p.y - 1.5), Vector2(r.size.x, 3.0)), band)
	else:
		ci.draw_rect(Rect2(Vector2(p.x - 1.5, r.position.y), Vector2(3.0, r.size.y)), band)
	if k == 3:
		for n in 3:
			var off := (Vector2(n - 1, 0) if side else Vector2(0, n - 1)) * u * 0.3
			ci.draw_rect(Rect2(p + off - Vector2(2, 2) + (Vector2(0, -u * 0.25) if side else Vector2(-u * 0.25, 0)), Vector2(4, 4)), Color("ffe9a0"))
	if k == OrbitStation.CORE:
		for sgn in [-1.0, 1.0]:
			var panel := Rect2(p + Vector2(sgn * (size.x * 0.5 + u * 0.1) - (u * 1.2 if sgn < 0.0 else 0.0), -u * 0.18), Vector2(u * 1.2, u * 0.36))
			ci.draw_rect(panel, CELL_A)
			ci.draw_rect(panel, CELL_B, false, 1.0)
		PixelIcons.draw(ci, "crown", p, maxf(1.0, floorf(u / 16.0)), Palette.OUTLINE, Palette.PEOPLE[s])


static func _node(ci: CanvasItem, p: Vector2, u: float, tint: Color) -> void:
	ci.draw_circle(p, u * 0.5 + 1.5, Palette.OUTLINE)
	ci.draw_circle(p, u * 0.5, HULL_DARK * tint)
	ci.draw_circle(p - Vector2(u, u) * 0.12, u * 0.34, HULL * tint)
	for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		ci.draw_rect(Rect2(p + d * u * 0.5 - Vector2(3, 3), Vector2(6, 6)), SEAM)


static func _port(ci: CanvasItem, p: Vector2, u: float, tint: Color, aft: bool) -> void:
	var dir := 1.0 if aft else -1.0
	ci.draw_rect(Rect2(p - Vector2(u * 0.3, u * 0.35), Vector2(u * 0.6, u * 0.7)), HULL_DARK * tint)
	var ship := p + Vector2(0, dir * u * 0.75)
	ci.draw_circle(ship, u * 0.32, Color("c9c2a8") * tint)
	ci.draw_rect(Rect2(ship + Vector2(-u * 0.25, dir * u * 0.15), Vector2(u * 0.5, u * 0.35 * dir)), Color("9aa08a") * tint)
	for sgn in [-1.0, 1.0]:
		ci.draw_rect(Rect2(ship + Vector2(sgn * u * 0.35 - (u * 0.7 if sgn < 0.0 else 0.0), -u * 0.08), Vector2(u * 0.7, u * 0.16)), CELL_A)


static func _wing(ci: CanvasItem, p: Vector2, u: float, t: float, tint: Color) -> void:
	ci.draw_line(p + Vector2(0, -3.3 * u), p + Vector2(0, 3.3 * u), HULL_DARK, 2.0)
	var glint := 0.5 + 0.5 * sin(t * 0.6 + p.x * 0.01)
	for sgn in [-1.0, 1.0]:
		var top: float = p.y + (-3.3 * u if sgn < 0.0 else 0.35 * u)
		var r := Rect2(Vector2(p.x - 0.45 * u, top), Vector2(0.9 * u, 2.95 * u))
		ci.draw_rect(r.grow(1.0), Palette.OUTLINE)
		var rows := 10
		for row in rows:
			for col in 2:
				var cell := Rect2(
					r.position + Vector2(col * r.size.x * 0.5 + 1.0, row * r.size.y / rows + 1.0), Vector2(r.size.x * 0.5 - 2.0, r.size.y / rows - 2.0)
				)
				var c := CELL_A.lerp(CELL_B, 0.18 + 0.12 * glint * float((row + col) % 2)) * tint
				ci.draw_rect(cell, c)


static func _radiator(ci: CanvasItem, p: Vector2, u: float, tint: Color) -> void:
	var r := Rect2(p + Vector2(-0.35 * u, 0.3 * u), Vector2(0.7 * u, 1.9 * u))
	ci.draw_rect(r.grow(1.0), Palette.OUTLINE)
	ci.draw_rect(r, RAD * tint)
	for n in range(1, 6):
		var y := r.position.y + r.size.y * n / 6.0
		ci.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(SEAM, 0.6), 1.0)
	ci.draw_line(p, p + Vector2(0, 0.3 * u), HULL_DARK, 2.0)


static func _mount(ci: CanvasItem, k: int, p: Vector2, u: float, t: float, s: int) -> void:
	ci.draw_rect(Rect2(p - Vector2(0.3, 0.3) * u, Vector2(0.6, 0.6) * u), HULL_DARK)
	ci.draw_rect(Rect2(p - Vector2(0.3, 0.3) * u, Vector2(0.6, 0.6) * u), Palette.PEOPLE[s], false, 1.5)
	match k:
		7:
			var a := -PI * 0.5 + sin(t * 0.8 + p.x) * 0.9
			ci.draw_line(p, p + Vector2.from_angle(a) * u * 0.75, Color("ffb0a0"), 3.0)
			ci.draw_circle(p, u * 0.18, Color("e0564a"))
		8:
			var pulse := 0.5 + 0.5 * sin(t * 2.0 + p.x)
			ci.draw_arc(p, u * (0.55 + 0.08 * pulse), 0.0, TAU, 32, Color(0.5, 0.85, 1.0, 0.5 + 0.3 * pulse), 2.0)
			ci.draw_circle(p, u * 0.16, Color(0.6, 0.9, 1.0))
		6:
			var a2 := t * 1.5 + p.x
			ci.draw_arc(p + Vector2(0, -u * 0.1), u * 0.4, a2, a2 + PI * 0.8, 12, HULL, 3.0)
			ci.draw_line(p, p + Vector2.from_angle(a2 + PI * 0.4) * u * 0.4, HULL_DARK, 1.5)


static func _sat(ci: CanvasItem, k: int, p: Vector2, u: float, t: float, s: int) -> void:
	var bob := Vector2(0, sin(t * 0.7 + p.x) * u * 0.15)
	var c := p + bob
	ci.draw_rect(Rect2(c - Vector2(0.22, 0.22) * u, Vector2(0.44, 0.44) * u), Color("caa04a") if k == 11 else Color("7a8090"))
	for sgn in [-1.0, 1.0]:
		ci.draw_rect(Rect2(c + Vector2(sgn * 0.3 * u - (0.5 * u if sgn < 0.0 else 0.0), -0.12 * u), Vector2(0.5, 0.24) * u), CELL_A)
	if sin(t * 4.0 + p.x) > 0.5:
		ci.draw_rect(Rect2(c - Vector2(1, 1), Vector2(2, 2)), Palette.PEOPLE[s])
	if k == 12:
		ci.draw_arc(c, u * 0.35, -PI * 0.2, PI * 0.2, 8, Color(1, 0.4, 0.4, 0.7), 1.5)


static func hits(ci: CanvasItem, st: OrbitStation, s: int, o: Vector2, u: float, day: int, t: float, edge: Vector2) -> void:
	for e: Dictionary in st.events:
		if int(e["s"]) != s:
			continue
		var age := day - int(e["day"])
		if age > 2:
			continue
		var p: Vector2 = o + OrbitStation.SLOTS[int(e["slot"])][1] * u
		var a := 1.0 - age / 3.0
		var by := int(e["by"])
		if by >= 0:
			var from := Vector2(edge.x * (0.1 + 0.27 * by), 0.0)
			ci.draw_line(from, p if not e.get("miss", false) else p + Vector2(u * 2.0, -u), Color(Palette.PEOPLE[by], 0.7 * a), 2.0)
		if not e.get("miss", false):
			ci.draw_circle(p, u * (0.5 + 0.25 * sin(t * 12.0)), Color(1.0, 0.55, 0.2, 0.55 * a))
