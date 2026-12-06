@tool
class_name RainLines
extends RefCounted

const STEP := 150.0
const LONG := 90.0
const WIDE := 2.0
const FALL := 900.0
const SLANT := Vector2(-0.28, 1.0)
const CAP := 140


static func draw(ci: CanvasItem, c: Vector2, r: float, t: float, fade: float, col: Color) -> void:
	if fade <= 0.01:
		return
	var view := ci.get_canvas_transform().affine_inverse() * ci.get_viewport_rect()
	var px := 1.0 / maxf(0.05, ci.get_canvas_transform().get_scale().x * CameraRig.pixel)
	var step := STEP * px
	var box := Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0).intersection(view)
	if box.size.x <= 0.0 or box.size.y <= 0.0:
		return
	var x0 := floori(box.position.x / step)
	var y0 := floori(box.position.y / step)
	var x1 := floori(box.end.x / step)
	var y1 := floori(box.end.y / step)
	var n := 0
	var dir := SLANT.normalized()
	for gy in range(y0, y1 + 1):
		for gx in range(x0, x1 + 1):
			n += 1
			if n > CAP:
				return
			var h := BlastPix.hash01(gx, gy, 31)
			if h < 0.35:
				continue
			var fall := fmod(t * FALL * (0.8 + 0.4 * h) + h * 997.0, STEP * 2.0) * px
			var at := Vector2((gx + BlastPix.hash01(gx, gy, 7)) * step, gy * step - step + fall)
			if at.distance_to(c) > r:
				continue
			var edge := clampf((r - at.distance_to(c)) / (r * 0.25), 0.0, 1.0)
			ci.draw_line(at, at + dir * LONG * px, Color(col, col.a * fade * edge * (0.5 + 0.5 * h)), WIDE * px)
