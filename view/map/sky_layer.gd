class_name SkyLayer
extends Node2D

const CELL := 10.0
const EARTH_R := 9.0
const ORBIT := Vector2(76.0, 40.0)
const COLS := {
	0: Color(0.08, 0.20, 0.44),
	1: Color(0.10, 0.26, 0.40),
	2: Color(0.45, 0.70, 0.30),
	3: Color(0.22, 0.50, 0.22),
	4: Color(0.18, 0.34, 0.28),
	5: Color(0.56, 0.58, 0.46),
	6: Color(0.90, 0.95, 1.0),
	7: Color(0.72, 0.70, 0.36),
	8: Color(0.92, 0.78, 0.50),
	9: Color(0.80, 0.70, 0.36),
	10: Color(0.12, 0.44, 0.16),
	11: Color(0.36, 0.44, 0.28),
	12: Color(0.36, 0.32, 0.36),
}

var world: World
var earth: TextureRect
var img: Image
var tex: ImageTexture
var time := 0.0
var since := 99.0


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	earth = TextureRect.new()
	earth.stretch_mode = TextureRect.STRETCH_SCALE
	earth.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	earth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://view/space/sphere.gdshader")
	earth.material = mat
	earth.size = Vector2.ONE * EARTH_R * 2.0 * CELL
	add_child(earth)


func _process(delta: float) -> void:
	visible = world != null and world.body == "moon"
	if not visible:
		return
	time += delta
	since += delta
	if since > 20.0:
		since = 0.0
		_paint_earth()
	var phase := DayNight.moon_angle(float(world.day)) + time * 0.01
	var c := Vector2(WorldCore.W, WorldCore.H) * 0.5 + Vector2(cos(phase), sin(phase)) * ORBIT
	earth.position = (c - Vector2.ONE * EARTH_R) * CELL
	var mat := earth.material as ShaderMaterial
	mat.set_shader_parameter("spin", fmod(time * 0.01 + world.day * 0.02, 1.0))
	mat.set_shader_parameter("sun", Vector2.from_angle(phase + PI))
	queue_redraw()


func _paint_earth() -> void:
	var home := Bodies.root(world)
	if home == world or home.terrain.size() != WorldCore.N:
		return
	if img == null:
		img = Image.create(WorldCore.W, WorldCore.H, false, Image.FORMAT_RGBA8)
	for i in WorldCore.N:
		var col: Color = COLS.get(Biomes.of(home, i), COLS[2])
		if home.terrain[i] == WorldCore.WATER:
			col = COLS[1] if Biomes.of(home, i) == Biomes.COLD_SEA else COLS[0]
		elif home.terrain[i] == WorldCore.MOUNTAIN:
			col = col.lerp(Color(0.6, 0.58, 0.6), 0.5)
		var s := home.season[i]
		if s < 4 and home.terrain[i] != WorldCore.WATER:
			col = col.lerp(Palette.PEOPLE[s], 0.25)
		elif s == 4:
			col = Color(0.2, 0.08, 0.3)
		img.set_pixel(i % WorldCore.W, i / WorldCore.W, col)
	if tex == null:
		tex = ImageTexture.create_from_image(img)
		earth.texture = tex
		(earth.material as ShaderMaterial).set_shader_parameter("map", tex)
	else:
		tex.update(img)


func _draw() -> void:
	if world == null or world.body != "moon":
		return
	var full := Rect2(Vector2(-600, -600), Vector2(WorldCore.W, WorldCore.H) * CELL + Vector2(1200, 1200))
	draw_rect(full, Color(0.008, 0.01, 0.03))
	for k in 420:
		var p := full.position + Vector2(fmod(k * 173.3, full.size.x), fmod(k * 97.1, full.size.y))
		var tw := 0.45 + 0.55 * absf(sin(time * (0.3 + float(k % 5) * 0.2) + k))
		var big := k % 17 == 0
		draw_rect(Rect2(p.floor(), Vector2.ONE * (2.0 if big else 1.0)), Color(0.85, 0.9, 1.0, tw * (0.9 if big else 0.6)))
	var mid := Vector2(WorldCore.W, WorldCore.H) * 0.5 * CELL
	for k in 6:
		draw_circle(mid, (BodyGen.DISC + 0.6 + k * 1.1) * CELL, Color(0.7, 0.75, 0.9, 0.05 - k * 0.007), true, -1.0, false)
	_relays(mid)


func _relays(mid: Vector2) -> void:
	var home := Bodies.root(world)
	if home == world:
		return
	for s in 4:
		if not home.plus.relays[s]:
			continue
		var a := time * (0.05 + s * 0.012) + s * 1.6
		var r := (BodyGen.DISC + 6.0 + s * 2.5) * CELL
		var at := mid + Vector2(cos(a) * r, sin(a) * r * 0.55)
		var col: Color = Palette.PEOPLE[s]
		draw_arc(mid, r, 0.0, TAU, 96, Color(col, 0.08), 1.0)
		draw_rect(Rect2(at - Vector2(7, 4), Vector2(14, 8)), col.darkened(0.4))
		draw_rect(Rect2(at - Vector2(7, 4), Vector2(14, 8)), col, false, 1.5)
		draw_rect(Rect2(at - Vector2(19, 1.5), Vector2(10, 3)), Color(0.4, 0.6, 1.0))
		draw_rect(Rect2(at + Vector2(9, -1.5), Vector2(10, 3)), Color(0.4, 0.6, 1.0))
		if sin(time * 5.0 + s) > 0.4:
			draw_rect(Rect2(at - Vector2(1, 6), Vector2(2, 2)), Color(1, 0.4, 0.3))
