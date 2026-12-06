@tool
class_name FrontArt
extends RefCounted

const CELL := 10.0
const CLOUD_AREA := 11000.0


static func draw(ci: CanvasItem, w: World, view: Rect2, t: float, dt: float = 0.016) -> void:
	for f in w.weather.fronts:
		var c := Smooth.pos(f, dt) * CELL
		var r := float(f["r"]) * CELL
		var box := Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)
		if not view.grow(120.0).intersects(box):
			continue
		var ttl := float(f["ttl"])
		var fade := clampf(ttl / 25.0, 0.0, 1.0) * clampf((float(f["max"]) - ttl) / 25.0, 0.0, 1.0)
		var s := int(float(f["ang"]) * 1000.0)
		RainLines.draw(ci, c, r * 0.85, t, fade * (1.0 if f["k"] == "thunder" else 0.7), Color(Palette.SKY["rain"], 0.6))
		if ci.get_canvas_transform().get_scale().x * CameraRig.pixel <= CloudSky.CLOSE:
			_cover(ci, [c, r, view, s], t, fade * (1.15 if f["k"] == "thunder" else 1.0))


static func _inside(p: Vector2, c: Vector2, r: float, s: int) -> float:
	var q := p - c
	var ang := atan2(q.y, q.x)
	var edge := r * (0.85 + 0.15 * sin(ang * 3.0 + s) + 0.08 * sin(ang * 7.0 - s))
	return 1.0 - q.length() / edge


static func _cover(ci: CanvasItem, a: Array, t: float, fade: float) -> void:
	var c: Vector2 = a[0]
	var r: float = a[1]
	var view: Rect2 = a[2]
	var s: int = a[3]
	var n := clampi(int(r * r / CLOUD_AREA * GfxLevel.pick(0.4, 0.7, 1.0)), 5, 60)
	for k in n:
		var ang := TAU * BlastPix.hash01(k, 1, s)
		var dist := sqrt(BlastPix.hash01(k, 2, s)) * r * 0.9
		var swirl := Vector2(sin(t * 0.05 + k), cos(t * 0.04 + k * 1.3)) * 18.0
		var at := c + Vector2.from_angle(ang) * dist + swirl
		var scale := 1.3 + BlastPix.hash01(k, 3, s) * 0.9
		var edge := clampf(_inside(at, c, r, s) * 3.0, 0.0, 1.0)
		if edge <= 0.0:
			continue
		CloudSky.morph(ci, [at, scale, k + s, k % 3 != 0], view, t, 0.4 * fade * edge)


static func bolt(ci: CanvasItem, c: Vector2, k: float, seed_value: int) -> void:
	var pts := [c - Vector2(30, 320)]
	var at: Vector2 = pts[0]
	for n in 10:
		at += Vector2((BlastPix.hash01(n, 1, seed_value) - 0.45) * 26.0, 32.0)
		pts.append(at)
	pts[-1] = c
	var col: Color = Palette.STORM["bolt"]
	for n in pts.size() - 1:
		var from: Vector2 = pts[n]
		var to: Vector2 = pts[n + 1]
		var steps := int(from.distance_to(to) / 2.0)
		for q in steps:
			var p := from.lerp(to, float(q) / maxf(1.0, steps)).floor()
			ci.draw_rect(Rect2(p - Vector2(1, 0), Vector2(3, 2)), Color(Palette.SKY["rain"], 0.5 * k))
			ci.draw_rect(Rect2(p, Vector2(1, 2)), Color(col, k))
		if n == 4 or n == 7:
			var branch := to + Vector2((BlastPix.hash01(n, 2, seed_value) - 0.5) * 60.0, 40.0)
			for q in 12:
				ci.draw_rect(Rect2(to.lerp(branch, q / 11.0).floor(), Vector2(1, 2)), Color(col, 0.7 * k))
	var glow := BlastPix.new(ci, seed_value, 0.0)
	glow.alpha = k
	glow.ring(c, 8.0 + (1.0 - k) * 14.0, col, k)
