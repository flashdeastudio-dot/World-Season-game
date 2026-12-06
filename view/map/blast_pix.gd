@tool
class_name BlastPix
extends RefCounted

const LIGHT := Vector2(-0.6, -0.8)

static var coarse := 1.0

var ci: CanvasItem
var seed_value := 0
var alpha := 1.0
var flicker := 0
var mask := Callable()
var img: Image
var origin := Vector2.ZERO


func _init(canvas: CanvasItem, s: int, t: float) -> void:
	ci = canvas
	seed_value = s
	flicker = int(t * 12.0)


static func hash01(x: int, y: int, s: int) -> float:
	var v := sin(float(x) * 12.9898 + float(y) * 78.233 + float(s) * 37.719) * 43758.5453
	return v - floorf(v)


static func size_for(r: float) -> float:
	var p := 1.0 if r <= 22.0 else (2.0 if r <= 44.0 else ceilf(r / 22.0))
	return maxf(p, floorf(coarse))


func rect(r: Rect2, col: Color) -> void:
	if img == null:
		ci.draw_rect(r, col)
		return
	var x0 := maxi(0, int(r.position.x - origin.x))
	var y0 := maxi(0, int(r.position.y - origin.y))
	var x1 := mini(img.get_width(), int(ceilf(r.end.x - origin.x)))
	var y1 := mini(img.get_height(), int(ceilf(r.end.y - origin.y)))
	for y in range(y0, y1):
		for x in range(x0, x1):
			img.set_pixel(x, y, img.get_pixel(x, y).blend(col))


func ok(at: Vector2) -> bool:
	return not mask.is_valid() or bool(mask.call(at))


func dot(at: Vector2, p: float, col: Color) -> void:
	if not ok(at):
		return
	rect(Rect2((at / p).floor() * p, Vector2(p, p)), Color(col, col.a * alpha))


func blob(c: Vector2, r: float, heat: float, ramp: Array) -> void:
	if r < 1.0 or heat <= 0.0:
		return
	var p := size_for(r)
	var n := int(ceilf(r / p))
	var base := (c / p).floor()
	var s := seed_value + flicker
	for iy in range(-n, n + 1):
		for ix in range(-n, n + 1):
			var d := Vector2(ix, iy).length() * p / r
			var lumpy := hash01(floori(ix / 3.0), floori(iy / 3.0), s) - 0.5
			if d > 1.0 + lumpy * 0.35:
				continue
			var v := heat * (1.0 - d * 0.8) + lumpy * 0.3 + (hash01(ix, iy, s + 7) - 0.5) * 0.14
			if v <= 0.06:
				continue
			var idx := clampi(int((1.0 - v) * ramp.size()), 0, ramp.size() - 1)
			var col: Color = ramp[idx]
			var spot := (base + Vector2(ix, iy)) * p
			if ok(spot):
				rect(Rect2(spot, Vector2(p, p)), Color(col, alpha))


func puff(c: Vector2, r: float, ramp: Array, flip: bool) -> void:
	if r < 1.0:
		return
	var p := size_for(r)
	var n := int(ceilf(r / p))
	var base := (c / p).floor()
	var light := -LIGHT if flip else LIGHT
	for iy in range(-n, n + 1):
		for ix in range(-n, n + 1):
			var off := Vector2(ix, iy) * p / r
			var d := off.length()
			var edge := 1.0 + (hash01(floori(ix / 2.0), floori(iy / 2.0), seed_value) - 0.5) * 0.3
			if d > edge:
				continue
			var shade := off.dot(light) + (hash01(ix, iy, seed_value + 3) - 0.5) * 0.25
			var idx := 0 if shade > 0.35 else (1 if shade > -0.15 else 2)
			if d > edge - 1.6 * p / r:
				idx = ramp.size() - 1
			var col: Color = ramp[mini(idx, ramp.size() - 1)]
			var spot := (base + Vector2(ix, iy)) * p
			if ok(spot):
				rect(Rect2(spot, Vector2(p, p)), Color(col, alpha))


func ring(c: Vector2, r: float, col: Color, fade: float) -> void:
	var p := size_for(r * 0.5)
	var steps := maxi(12, int(TAU * r / p))
	for k in steps:
		if hash01(k, 3, seed_value) > fade:
			continue
		var at := c + Vector2.from_angle(TAU * k / steps) * r
		rect(Rect2((at / p).floor() * p, Vector2(p, p)), Color(col, alpha))


func spray(c: Vector2, r: float, age: float, ramp: Array) -> void:
	var count := 14
	for m in count:
		var ang := -PI * 0.5 + (hash01(m, 1, seed_value) - 0.5) * 1.6
		var speed := r * (0.8 + hash01(m, 2, seed_value) * 1.0)
		var at := c + Vector2.from_angle(ang) * speed * age + Vector2(0, r * 2.2 * age * age)
		var col: Color = ramp[m % ramp.size()]
		dot(at, 1.0 if m % 3 else 2.0, col)


func chunks(c: Vector2, r: float, age: float, ramp: Array) -> void:
	for m in 10:
		var ang := TAU * m / 10.0 + hash01(m, 5, seed_value) * 0.5
		var dist := r * (0.6 + hash01(m, 6, seed_value) * 1.2) * age
		var lift := sin(age * PI) * r * (0.3 + hash01(m, 7, seed_value) * 0.5)
		var at := c + Vector2.from_angle(ang) * dist - Vector2(0, lift)
		dot(at, 2.0, ramp[ramp.size() - 1])
		dot(at - Vector2(1, 1), 1.0, ramp[m % ramp.size()])


func sparks(c: Vector2, r: float, age: float, col: Color) -> void:
	for m in 12:
		var ang := TAU * hash01(m, 9, seed_value)
		var at := c + Vector2.from_angle(ang) * r * (0.4 + age * 1.6) * (0.6 + hash01(m, 4, seed_value) * 0.6)
		var tail := Vector2.from_angle(ang) * 2.0
		dot(at, 1.0, col)
		dot(at - tail, 1.0, Color(col, 0.5))


func column(from: Vector2, to: Vector2, width: float, ramp: Array) -> void:
	var len := from.distance_to(to)
	var steps := maxi(2, int(len / maxf(2.0, width * 0.6)))
	for k in steps:
		var f := float(k) / float(steps - 1)
		var at := from.lerp(to, f) + Vector2(sin(f * 9.0 + seed_value) * width * 0.25, 0)
		puff(at, width * (0.5 + 0.2 * hash01(k, 8, seed_value)), ramp, false)
