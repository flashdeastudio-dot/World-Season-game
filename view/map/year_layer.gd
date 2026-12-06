@tool
class_name YearLayer
extends Node2D

const CELL := 10.0
const MAX_PARTS := 140
const SNOW := Color("ffffff")
const LEAVES := [Color("e08a3a"), Color("c8502a"), Color("f4b13d")]
const PETALS := [Color("ffb7d5"), Color("fff1a0")]
const HAZE := Color(1.0, 0.95, 0.7, 0.35)
const DRIFT := [Vector2(6, 10), Vector2(2, -7), Vector2(14, 15), Vector2(4, 20)]

@export_range(10.0, 60.0, 1.0) var redraw_fps := 60.0

var world: World
var parts: Array[Dictionary] = []
var time := 0.0
var since := 0.0


static func make_cloud(seed_value: int, size: int) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 4.5 / size
	noise.fractal_octaves = 4
	var half := size / 2.0
	for y in size:
		for x in size:
			var d := Vector2(x - half, y - half).length() / half
			var fall := clampf(1.0 - d, 0.0, 1.0)
			var n := noise.get_noise_2d(x, y) * 0.5 + 0.5
			var a := smoothstep(0.40, 0.62, n * 0.5 + fall * 0.8) * smoothstep(0.0, 0.25, fall)
			var shade := 0.86 + 0.14 * n * (0.6 + 0.4 * (1.0 - fall))
			img.set_pixel(x, y, Color(shade, shade, shade, a))
	return ImageTexture.create_from_image(img)


func _process(delta: float) -> void:
	time += 0.0 if Global.paused else delta
	if world == null:
		return
	var view := get_canvas_transform().affine_inverse() * get_viewport_rect()
	var part := Calendar.part(world.day)
	for t in 3:
		if parts.size() >= MAX_PARTS:
			break
		var p := view.position + Vector2(randf(), randf()) * view.size
		var cell := Vector2i((p / CELL).floor())
		if not world.inside(cell.x, cell.y):
			continue
		var i := world.idx(cell.x, cell.y)
		var kind := _kind(i, SeasonTurn.part_at(i) if SeasonTurn.new_part >= 0 else part)
		if kind < 0:
			continue
		var vel: Vector2 = DRIFT[kind] * Vector2(randf_range(0.6, 1.4), randf_range(0.7, 1.3))
		var life := randf_range(1.4, 2.8)
		parts.append({"pos": p, "vel": vel, "life": life, "max": life, "s": kind, "rot": randf() * TAU, "c": randi() % 3})
	for k in range(parts.size() - 1, -1, -1):
		var pt: Dictionary = parts[k]
		var life: float = float(pt["life"]) - delta
		if life <= 0.0:
			parts.remove_at(k)
			continue
		pt["life"] = life
		var pos: Vector2 = pt["pos"]
		pos += Vector2(pt["vel"]) * delta + world.weather.wind() * 26.0 * delta + Vector2(sin(time * 3.0 + float(pt["rot"]) * 5.0) * 8.0 * delta, 0.0)
		pt["pos"] = pos
		pt["rot"] = float(pt["rot"]) + delta * 2.0
	since += delta
	if since >= 1.0 / redraw_fps:
		since = 0.0
		queue_redraw()


func _kind(i: int, part: int) -> int:
	if world.terrain[i] == World.WATER or world.season[i] == World.VOID:
		return -1
	var b := Biomes.of(world, i)
	if (part == Calendar.WINTER and not Biomes.hot(b)) or b == Biomes.GLACIER:
		return World.WINTER if randf() < (0.9 if Biomes.cold(b) or b == Biomes.GLACIER else 0.55) else -1
	if part == Calendar.AUTUMN and (b == Biomes.FOREST or b == Biomes.PLAINS or b == Biomes.SWAMP):
		return World.AUTUMN if randf() < 0.5 else -1
	if part == Calendar.SPRING and (b == Biomes.FOREST or b == Biomes.PLAINS or b == Biomes.JUNGLE):
		return World.SPRING if randf() < 0.35 else -1
	if part == Calendar.SUMMER and (b == Biomes.DESERT or b == Biomes.STEPPE or b == Biomes.SAVANNA):
		return World.SUMMER if randf() < 0.3 else -1
	return -1


func _draw() -> void:
	if world == null:
		return
	for pt in parts:
		var s: int = pt["s"]
		var pos: Vector2 = pt["pos"]
		var fade := clampf(float(pt["life"]) / float(pt["max"]), 0.0, 1.0)
		var rot: float = pt["rot"]
		match s:
			World.SPRING:
				var col: Color = PETALS[int(pt["c"]) % 2]
				col.a = fade * 0.9
				draw_set_transform(pos, rot, Vector2(1.0, 0.6))
				draw_rect(Rect2(-1, -1, 2, 2), col)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			World.SUMMER:
				var col := HAZE
				col.a *= fade * sin(fade * PI)
				draw_rect(Rect2(pos.floor(), Vector2(1, 1)), col)
				draw_rect(Rect2((pos + Vector2(2, -1)).floor(), Vector2(1, 1)), col)
			World.AUTUMN:
				var col: Color = LEAVES[int(pt["c"])]
				col.a = fade
				draw_set_transform(pos, rot, Vector2.ONE)
				draw_colored_polygon(PackedVector2Array([Vector2(0, -2), Vector2(1.5, 0), Vector2(0, 2), Vector2(-1.5, 0)]), col)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			World.WINTER:
				var col := SNOW
				col.a = fade * 0.9
				draw_rect(Rect2(pos.floor(), Vector2(1, 1) * (2.0 if int(pt["c"]) == 0 else 1.0)), col)
