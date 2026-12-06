@tool
class_name Icons
extends RefCounted

const EFFECT := {
	"gold": ["coin", "gold"],
	"science": ["flask", "science"],
	"blessing": ["flame", "faith"],
	"faith": ["flame", "faith"],
	"grief": ["flame", "soft"],
	"pop": ["person", "good"],
	"army": ["sword", "danger"],
	"land": ["leaf", "good"],
	"purge": ["leaf", "good"],
	"crystals": ["crystal", "crystal"],
	"glory": ["laurel", "gold"],
	"war": ["sword", "danger"],
	"peace": ["dove", "ink"],
	"tension": ["sword", "warn"],
	"heart": ["skull", "void"],
	"creatures": ["skull", "danger"],
	"later": ["hourglass", "ink"],
	"cooldown": ["bolt", "gold"],
	"deposit": ["coin", "gold"],
	"flag": ["book", "soft"],
	"growth": ["person", "good"],
	"defense": ["sword", "ink"],
}


static func draw(ci: CanvasItem, icon: String, c: Vector2, s: float, ink: Color, face: Color) -> void:
	match icon:
		"laurel":
			for side: float in [-1.0, 1.0]:
				for k in 4:
					var a := PI * (0.55 + 0.16 * k) * side + (PI if side < 0 else 0.0)
					var p := c + Vector2(side * cos(PI * 0.5 - k * 0.38), sin(PI * 0.5 - k * 0.38)) * s * 0.9
					ci.draw_set_transform(p, a, Vector2(1.0, 0.5))
					ci.draw_circle(Vector2.ZERO, s * 0.3, ink)
					ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			ci.draw_circle(c + Vector2(0, -s * 0.15), s * 0.22, ink)
		"galaxy":
			for k in 14:
				var t := k * 0.45
				var p := c + Vector2(cos(t), sin(t) * 0.7) * s * (0.15 + k * 0.065)
				ci.draw_circle(p, s * 0.13, ink)
			ci.draw_circle(c, s * 0.25, ink)
		"chart":
			ci.draw_line(c + Vector2(-s, s), c + Vector2(s, s), ink, 1.5)
			ci.draw_line(c + Vector2(-s, s), c + Vector2(-s, -s), ink, 1.5)
			_poly(ci, c, s, [Vector2(-0.8, 0.5), Vector2(-0.2, -0.1), Vector2(0.2, 0.2), Vector2(1.0, -0.8)], ink, false)
		"mars":
			ci.draw_circle(c, s * 0.8, ink)
			ci.draw_circle(c + Vector2(-s * 0.3, -s * 0.1), s * 0.18, face)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.1, s * 0.2), Vector2(s * 0.6, s * 0.18)), face)
		"bolt":
			_poly(ci, c, s, [Vector2(0.2, -1), Vector2(-0.6, 0.15), Vector2(0, 0.15), Vector2(-0.2, 1), Vector2(0.6, -0.15), Vector2(0, -0.15)], ink, true)
		"coin":
			ci.draw_circle(c, s * 0.8, ink)
			ci.draw_circle(c, s * 0.5, face)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.1, -s * 0.35), Vector2(s * 0.2, s * 0.7)), ink)
		"flask":
			ci.draw_rect(Rect2(c + Vector2(-s * 0.2, -s), Vector2(s * 0.4, s * 0.7)), ink)
			_poly(ci, c, s, [Vector2(-0.2, -0.3), Vector2(0.2, -0.3), Vector2(0.8, 1), Vector2(-0.8, 1)], ink, true)
		"flame":
			_poly(ci, c, s, [Vector2(0, -1), Vector2(0.6, 0), Vector2(0.4, 0.8), Vector2(-0.4, 0.8), Vector2(-0.6, 0)], ink, true)
			ci.draw_circle(c + Vector2(0, s * 0.4), s * 0.25, face)
		"person":
			ci.draw_circle(c + Vector2(0, -s * 0.5), s * 0.35, ink)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.6, s), c + Vector2(s * 0.6, s), c + Vector2(0, -s * 0.1)]), ink)
		"sword":
			ci.draw_line(c + Vector2(-s * 0.8, s * 0.8), c + Vector2(s * 0.8, -s * 0.8), ink, 2.0)
			ci.draw_line(c + Vector2(-s * 0.6, s * 0.1), c + Vector2(-s * 0.1, s * 0.6), ink, 2.0)
		"leaf":
			ci.draw_set_transform(c, -0.7, Vector2(1.0, 0.55))
			ci.draw_circle(Vector2.ZERO, s * 0.85, ink)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			ci.draw_line(c + Vector2(-s * 0.6, s * 0.6), c + Vector2(s * 0.5, -s * 0.5), face, 1.0)
		"crystal":
			ci.draw_colored_polygon(
				PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.55, -s * 0.2), c + Vector2(0, s), c + Vector2(-s * 0.55, -s * 0.2)]), ink
			)
		"dove":
			ci.draw_circle(c + Vector2(s * 0.2, 0), s * 0.45, ink)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.9, -s * 0.6), c + Vector2(0, -s * 0.1), c + Vector2(-s * 0.2, s * 0.3)]), ink)
			ci.draw_rect(Rect2(c + Vector2(s * 0.6, -s * 0.15), Vector2(s * 0.35, s * 0.15)), ink)
		"skull":
			ci.draw_circle(c + Vector2(0, -s * 0.15), s * 0.7, ink)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.4, s * 0.3), Vector2(s * 0.8, s * 0.5)), ink)
			ci.draw_circle(c + Vector2(-s * 0.28, -s * 0.15), s * 0.18, face)
			ci.draw_circle(c + Vector2(s * 0.28, -s * 0.15), s * 0.18, face)
		"hourglass":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.6, -s), c + Vector2(s * 0.6, -s), c + Vector2(0, 0)]), ink)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.6, s), c + Vector2(s * 0.6, s), c + Vector2(0, 0)]), ink)
		"book":
			ci.draw_rect(Rect2(c + Vector2(-s * 0.8, -s * 0.7), Vector2(s * 1.6, s * 1.4)), ink, false, 1.5)
			ci.draw_line(c + Vector2(0, -s * 0.7), c + Vector2(0, s * 0.7), ink, 1.5)


static func _poly(ci: CanvasItem, c: Vector2, s: float, pts: Array, ink: Color, fill: bool) -> void:
	var out := PackedVector2Array()
	for v: Vector2 in pts:
		out.append(c + v * s)
	if fill:
		ci.draw_colored_polygon(out, ink)
	else:
		ci.draw_polyline(out, ink, 2.0)


static func tint(name: String) -> Color:
	match name:
		"gold":
			return Palette.GOLD
		"science":
			return Palette.SPACE["lab"]
		"faith":
			return Palette.FAITH
		"good":
			return Palette.GOOD
		"danger":
			return Palette.DANGER
		"crystal":
			return Palette.SPACE["crystal"]
		"warn":
			return Palette.INK_SEASON[2]
		"void":
			return Palette.INK_VOID
		"ink":
			return Palette.INK
	return Palette.INK_SOFT


static func chips(e: Dictionary) -> Array:
	var out: Array = []
	for key: String in e:
		if not EFFECT.has(key):
			continue
		var v: Variant = e[key]
		var good := true
		if v is float or v is int:
			var f := float(v)
			good = f >= (1.0 if key == "pop" else 0.0)
			if key in ["grief", "tension", "creatures"]:
				good = f <= 0.0
		elif key == "war":
			good = false
		out.append([EFFECT[key][0], tint(EFFECT[key][1]), good])
	return out
