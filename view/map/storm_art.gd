@tool
class_name StormArt
extends RefCounted

const CELL := 10.0


static func storm(ci: CanvasItem, c: Vector2, r: float, t: float, st: Dictionary, fade: float) -> void:
	var kind := String(st["kind"])
	var spin := float(st["spin"])
	var tex := StormPix.frame(kind, spin, t + c.x * 0.01)
	var size := Vector2(r, r) * 2.1
	ci.draw_texture_rect(tex, Rect2(c - size * 0.5 + Vector2(r * 0.22, r * 0.3), size), false, Color(0, 0, 0, 0.22 * fade))
	_rain(ci, c, r, t, fade)
	ci.draw_texture_rect(tex, Rect2(c - size * 0.5, size), false, Color(1, 1, 1, 0.72 * fade))
	if kind != "hurricane" and fmod(t * 0.9 + c.x * 0.013, 1.0) < 0.08:
		_bolt(ci, c + Vector2.from_angle(t * 5.0) * r * 0.35, r * 0.3, fade)
	_debris(ci, c, r, t, spin, fade)


static func _rain(ci: CanvasItem, c: Vector2, r: float, t: float, fade: float) -> void:
	RainLines.draw(ci, c, r * 0.9, t, fade, Color(Palette.STORM["rain"], 0.7))


static func _bolt(ci: CanvasItem, from: Vector2, len: float, fade: float) -> void:
	var pts := PackedVector2Array([from])
	var at := from
	for s in 6:
		at += Vector2(4.0 if s % 2 == 0 else -3.0, len / 6.0)
		pts.append(at)
	ci.draw_polyline(pts, Color(Palette.STORM["bolt"], fade), 1.6)
	ci.draw_circle(from, len * 0.4, Color(Palette.STORM["bolt"], 0.12 * fade))


static func _debris(ci: CanvasItem, c: Vector2, r: float, t: float, spin: float, fade: float) -> void:
	var cols: Array = Palette.STORM["debris"]
	for k in 12:
		var ang := t * spin * (2.4 + k * 0.1) + k * 0.52
		var p := c + Vector2.from_angle(ang) * r * (0.25 + 0.05 * (k % 6))
		var tilt := Vector2.from_angle(t * 6.0 + k).abs() * 1.6 + Vector2(0.6, 0.6)
		ci.draw_rect(Rect2(p, tilt), Color(cols[k % cols.size()], 0.85 * fade))


static func quakes(ci: CanvasItem, w: World, view: Rect2) -> void:
	var dust: Color = Palette.STORM["dust"]
	var crack: Color = Palette.STORM["crack"]
	for q in w.weather.quakes:
		var c := Vector2(q["pos"]) * CELL
		var r := float(q["r"]) * CELL
		if not view.grow(r).has_point(c):
			continue
		var age := float(w.day - int(q["day"]))
		var fade := clampf(1.0 - age / float(Disasters.QUAKE_SHOW), 0.0, 1.0)
		var h := int(c.x * 7.0 + c.y * 13.0)
		for k in 7:
			var ang := k * TAU / 7.0 + float(h % 50) * 0.02
			var pts := PackedVector2Array([c])
			var at := c
			for s in 5:
				at += Vector2.from_angle(ang + sin(float(h + k * 31 + s * 17)) * 0.6) * r * 0.13
				pts.append(at)
			ci.draw_polyline(pts, Color(crack, 0.8 * fade), 1.4)
			ci.draw_polyline(pts, Color(dust, 0.35 * fade), 3.0)
		if age < 6.0:
			for k in 3:
				var rr := r * (age / 6.0 + k * 0.18)
				ci.draw_arc(c, rr, 0.0, TAU, 40, Color(dust, 0.5 * (1.0 - age / 6.0)), 2.0)


static func waves(ci: CanvasItem, w: World, view: Rect2, t: float) -> void:
	var foam: Color = Palette.BRIDGE["foam"]
	var deep: Color = Palette.STORM["wave"]
	for wave in w.weather.waves:
		var c := Vector2(wave["pos"]) * CELL
		var r := float(wave["r"]) * CELL
		if not view.grow(r).has_point(c):
			continue
		var fade := 1.0 - float(wave["r"]) / float(wave["max"])
		var force := float(wave["s"]) * fade
		var n := maxi(24, int(r * 0.6))
		for k in n:
			var a0 := TAU * k / n
			var p := c + Vector2.from_angle(a0) * r
			var cell := Vector2i((p / CELL).floor())
			if not w.inside(cell.x, cell.y):
				continue
			var wet := w.terrain[w.idx(cell.x, cell.y)] == World.WATER
			if not wet and not Disasters.flooded(w, cell, force):
				continue
			var q := p.floor()
			var out := Vector2.from_angle(a0)
			var crest := 2.0 + 3.0 * fade
			ci.draw_rect(Rect2(q - Vector2(1, 1), Vector2(3, 3)), Color(deep, 0.75 * fade))
			ci.draw_rect(Rect2((q + out * crest).floor(), Vector2(2, 1)), Color(foam, 0.95 * fade))
			ci.draw_rect(Rect2((q - out * 2.0).floor(), Vector2(2, 2)), Color(deep.darkened(0.3), 0.5 * fade))
			if not wet and (k + int(t * 8.0)) % 2 == 0:
				ci.draw_rect(Rect2((q + Vector2(0, -2 - (k % 3))).floor(), Vector2(1, 1)), Color(foam, 0.8 * fade))
