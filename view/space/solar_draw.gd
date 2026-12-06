@tool
class_name SolarDraw
extends RefCounted

const SUN := Vector2(126, 92)
const FLAT := 0.5
const BODIES := {
	"mercury": [20.0, 0.24, 1.5, Color("a59c94"), "Меркурий"],
	"venus": [31.0, 0.62, 2.5, Color("e6c27a"), "Венера"],
	"earth": [45.0, 1.0, 3.0, Color("3d7fbf"), "Земля"],
	"mars": [60.0, 1.88, 2.5, Color("c8643a"), "Марс"],
	"jupiter": [90.0, 11.9, 6.0, Color("d8b48a"), "Юпитер"],
	"saturn": [120.0, 29.5, 5.0, Color("e8d49a"), "Сатурн"],
}
const MOON_R := 6.0


static func pos(body: String, day: float) -> Vector2:
	if body == "moon":
		return pos("earth", day) + Vector2.from_angle(DayNight.moon_angle(day)) * Vector2(MOON_R, MOON_R * 0.8)
	var def: Array = BODIES[body]
	var a := float(def[0])
	var turn := day / (Calendar.YEAR * float(def[1])) * TAU + a * 0.05
	return SUN + Vector2(cos(turn) * a, sin(turn) * a * FLAT)


static func paint(ci: CanvasItem, day: float, time: float) -> void:
	for k in 4:
		var r := 16.0 - k * 2.5 + sin(time * 1.4 + k) * 0.6
		ci.draw_circle(SUN, r, Color(1.0, 0.72 - k * 0.08, 0.25, 0.18 + k * 0.2), true, -1.0, false)
	ci.draw_circle(SUN, 7.0, Color("fff2b0"), true, -1.0, false)
	for body: String in BODIES:
		_ring(ci, float(BODIES[body][0]))
	for body: String in BODIES:
		var def: Array = BODIES[body]
		var at := pos(body, day)
		var r := float(def[2])
		var col: Color = def[3]
		if body == "saturn":
			ci.draw_set_transform(at, -0.25, Vector2(1.0, 0.35))
			ci.draw_arc(Vector2.ZERO, r * 1.9, 0.0, TAU, 28, Color(col, 0.7), 2.0)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		ci.draw_circle(at, r + 1.0, Palette.OUTLINE, true, -1.0, false)
		ci.draw_circle(at, r, col, true, -1.0, false)
		ci.draw_circle(at + (at - SUN).normalized() * r * 0.45, r * 0.75, Color(0.0, 0.0, 0.05, 0.35), true, -1.0, false)
		if body == "earth":
			ci.draw_circle(at + Vector2(-1, -1), r * 0.45, Color("4f9a3a"), true, -1.0, false)
			ci.draw_set_transform(at, 0.0, Vector2(1.0, 0.8))
			ci.draw_arc(Vector2.ZERO, MOON_R, 0.0, TAU, 24, Color(1, 1, 1, 0.18), 1.0)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var moon := pos("moon", day)
	ci.draw_circle(moon, 1.8, Palette.OUTLINE, true, -1.0, false)
	ci.draw_circle(moon, 1.2, Palette.SPACE["moon"][4], true, -1.0, false)


static func _ring(ci: CanvasItem, a: float) -> void:
	var pts := PackedVector2Array()
	for k in 97:
		var t := k * TAU / 96.0
		pts.append(SUN + Vector2(cos(t) * a, sin(t) * a * FLAT))
	ci.draw_polyline(pts, Color(1, 1, 1, 0.12), 1.0)


static func status(w: World, body: String) -> String:
	match body:
		"earth":
			return "дом, станций на орбите %d" % Bodies.cities(w, "orbit", w.player)
		"moon":
			return "наших городов %d" % Bodies.cities(w, "moon", w.player)
		"mars":
			return "колоний %d" % Bodies.cities(w, "mars", w.player)
	return ""
