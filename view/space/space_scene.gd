@tool
class_name SpaceScene
extends Node2D

const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
static var frame := Vector2i(320, 180)

var world: World
var layer := "solar"
var time := 0.0
var selected := -1
var back: ImageTexture
var smooth_day := -1.0


func _init(_data: Texture2D) -> void:
	pass


static func dither(x: int, y: int) -> float:
	return (BAYER[(y % 4) * 4 + (x % 4)] + 0.5) / 16.0


static func solar_pos(body: String, d: float) -> Vector2:
	return SolarDraw.pos(body, d)


func day() -> float:
	return smooth_day if smooth_day >= 0.0 else (float(world.day) if world != null else 0.0)


func set_layer(l: String) -> void:
	layer = l
	if back == null:
		back = ImageTexture.create_from_image(_bake())
	queue_redraw()


func _bake() -> Image:
	var img := Image.create(frame.x, frame.y, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 47
	noise.frequency = 0.018
	noise.fractal_octaves = 3
	var sky: Array = Palette.SPACE["sky"]
	var neb: Array = Palette.SPACE["nebula"]
	for y in frame.y:
		for x in frame.x:
			var g := clampi(int(float(y) / frame.y * 3.0 + dither(x, y) - 0.5), 0, 2)
			var col: Color = sky[2 - g]
			var n := noise.get_noise_2d(x, y) * 0.5 + 0.5
			if n > 0.58 + dither(x, y) * 0.12:
				col = neb[int(n * 7.0) % 3]
			img.set_pixel(x, y, col)
	var r := RandomNumberGenerator.new()
	r.seed = 99
	var stars: Array = Palette.SPACE["star"]
	for k in 170:
		img.set_pixel(r.randi() % frame.x, r.randi() % frame.y, stars[mini(3, int(r.randf() * r.randf() * 4.0))])
	return img


func tick(delta: float) -> void:
	time += delta
	if world != null:
		var goal := float(world.day)
		smooth_day = goal if smooth_day < 0.0 or absf(goal - smooth_day) > 4.0 else lerpf(smooth_day, goal, minf(1.0, delta * 5.0))
	queue_redraw()


func _draw() -> void:
	if back != null:
		draw_texture(back, Vector2.ZERO)
	var stars: Array = Palette.SPACE["star"]
	for k in 18:
		var p := Vector2((k * 97 + 13) % frame.x, (k * 53 + 29) % 110)
		if sin(time * (1.3 + k * 0.17) + k) > 0.55:
			draw_rect(Rect2(p, Vector2.ONE), stars[2])
			draw_rect(Rect2(p - Vector2(1, 0), Vector2(3, 1)), Color(stars[1], 0.5))
	if world != null:
		SolarDraw.paint(self, day(), time)
