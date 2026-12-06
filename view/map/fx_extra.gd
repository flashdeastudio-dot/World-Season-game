@tool
class_name FxExtra
extends RefCounted

const CELL := 10.0


static func missile(ci: CanvasItem, m: Dictionary) -> void:
	var dur: int = m["dur"]
	var t: int = m["t"]
	var frac := float(t) / dur
	var p3 := Nukes.arc_point(m, frac)
	var ground := Vector2(p3.x, p3.y) * CELL
	var air := ground - Vector2(0, p3.z * CELL)
	ci.draw_circle(ground, 3.0, Color(0, 0, 0, 0.3))
	var prev := air
	for k in range(1, 8):
		var f := maxf(0.0, frac - k * 0.025)
		var q := Nukes.arc_point(m, f)
		var pt := Vector2(q.x, q.y - q.z) * CELL
		ci.draw_line(prev, pt, Color(0.9, 0.9, 0.95, 0.5 - k * 0.06), 3.0 - k * 0.3)
		prev = pt
	var ahead := Nukes.arc_point(m, minf(1.0, frac + 0.02))
	var dir := (Vector2(ahead.x, ahead.y - ahead.z) * CELL - air).normalized()
	ci.draw_line(air - dir * 6.0, air + dir * 4.0, Color("e8ecf4"), 3.0)
	ci.draw_circle(air + dir * 4.0, 1.6, Palette.DANGER)
	ci.draw_circle(air - dir * 7.0, 2.2, Color(1.0, 0.7, 0.2, 0.9))
	var target: Vector2 = m["to"]
	ci.draw_arc(target * CELL, Balance.NUKE_RADIUS * CELL, 0.0, TAU, 40, Color(Palette.DANGER, 0.35 + 0.25 * sin(t * 0.8)), 1.5, true)


static func core(ci: CanvasItem, c: Vector2, vs: VoidSpread, time: float) -> void:
	var alive := vs.core_hp > 0.0
	for g in 6:
		ci.draw_circle(c, 40.0 - g * 5.0, Color(0.08 + g * 0.01, 0.03, 0.12 + g * 0.02, 0.25 + g * 0.1 if alive else 0.12 + g * 0.05))
	ci.draw_arc(c, 36.0, 0.0, TAU, 48, Color(0.65, 0.3, 0.95, 0.5 if alive else 0.2), 2.0, true)
	for k in 10:
		var a := TAU * k / 10.0 + sin(time * 0.3 + k) * 0.1
		var pts := PackedVector2Array([c + Vector2.from_angle(a) * 18.0])
		var p := c + Vector2.from_angle(a) * 18.0
		for j in 4:
			p += Vector2.from_angle(a + sin(k * 3.1 + j * 1.7) * 0.6) * (9.0 + j * 3.0)
			pts.append(p)
		var glow := 0.5 + 0.5 * sin(time * 2.4 + k)
		ci.draw_polyline(pts, Color(0.75, 0.35, 1.0, (0.35 + 0.5 * glow) if alive else 0.15), 2.5 if alive else 1.0)
	if not alive:
		return
	var pulse := 1.0 + 0.06 * sin(time * 2.2)
	for g in 3:
		ci.draw_circle(c, (30.0 - g * 6.0) * pulse, Color(Palette.VOID, 0.10 + g * 0.05))
	var hit := vs.core_hit_ttl > 0
	HudWidgets.skull(ci, c + Vector2(0, -2), 13.0 * pulse, Color("ff6b9a") if hit else Color("cfa8ff"))
	var frac := vs.core_hp / vs.max_hp
	ci.draw_arc(c, 24.0, -PI / 2.0, -PI / 2.0 + TAU * frac, 48, Color("ff5ce1"), 3.0, true)
	ci.draw_arc(c, Balance.CORE_REACH * CELL, 0.0, TAU, 64, Color(Palette.VOID, 0.25), 1.5, true)


static func clash(ci: CanvasItem, c: Vector2, k: float, a: Color, b: Color, ttl: int) -> void:
	var lunge := sin((1.0 - k) * PI) * 3.0
	for n in 3:
		var y := c.y - 4.0 + n * 4.0
		_soldier(ci, Vector2(c.x - 9.0 + lunge + (n % 2), y), a, 1.0, ttl + n)
		_soldier(ci, Vector2(c.x + 8.0 - lunge - (n % 2), y), b, -1.0, ttl + n + 1)
	if ttl % 4 < 2:
		ci.draw_rect(Rect2(c + Vector2(-1, -6 + (ttl % 3) * 4), Vector2(3, 1)), Color(1, 1, 0.8, k))
		ci.draw_rect(Rect2(c + Vector2(0, -7 + (ttl % 3) * 4), Vector2(1, 3)), Color(1, 1, 0.8, k))
	for d in 4:
		var puff := c + Vector2(-6 + d * 4, 6 + sin(ttl + d) * 1.0)
		ci.draw_rect(Rect2(puff.floor(), Vector2(2, 1)), Color(0.75, 0.68, 0.55, 0.5 * k))


static func _soldier(ci: CanvasItem, at: Vector2, col: Color, face: float, frame: int) -> void:
	var p := at.floor()
	ci.draw_rect(Rect2(p + Vector2(-1, -3), Vector2(3, 3)), Palette.OUTLINE)
	ci.draw_rect(Rect2(p + Vector2(-1, -2), Vector2(2, 2)), col)
	ci.draw_rect(Rect2(p + Vector2(0, -4), Vector2(1, 1)), Palette.ART["skin"])
	var swing := 1.0 if frame % 2 == 0 else -1.0
	ci.draw_rect(Rect2(p + Vector2(face * 2.0, -3 + swing), Vector2(1, 2)), Color(0.9, 0.9, 1.0))
