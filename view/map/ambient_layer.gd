class_name AmbientLayer
extends Node2D

const CELL := 10.0
const FLOCKS := 4

var world: World
var time := 0.0
var since := 0.0
var view := Rect2()
var zoom := 1.0
var cells := PackedInt32Array()
var scan_t := 0.0


func _process(delta: float) -> void:
	time += 0.0 if Global.paused else delta
	since += delta
	scan_t -= delta
	if world != null and scan_t <= 0.0:
		scan_t = 4.0
		_scan()
	if since >= 1.0 / (30.0 if GfxLevel.q() == 0 else 60.0):
		since = 0.0
		queue_redraw()


func _scan() -> void:
	cells = PackedInt32Array()
	for i in World.N:
		var cell := Vector2i(i % World.W, i / World.W)
		var h := People.cell_hash(cell)
		var t := world.terrain[i]
		if t == World.WATER and h % 2 == 0:
			cells.append(i)
		elif t == World.LAND and world.settle_grid[i] == -1 and (h % 7 == 0 or h % 31 == 0):
			cells.append(i)


func _draw() -> void:
	if world == null:
		return
	view = (get_canvas_transform().affine_inverse() * get_viewport_rect()).grow(20.0)
	zoom = get_canvas_transform().get_scale().x * CameraRig.pixel
	if zoom >= 1.3:
		for i in cells:
			var cell := Vector2i(i % World.W, i / World.W)
			if view.has_point((Vector2(cell) + Vector2(0.5, 0.5)) * CELL):
				_cell(cell)
	_birds()


func _cell(cell: Vector2i) -> void:
	var i := world.idx(cell.x, cell.y)
	var h := People.cell_hash(cell)
	var c := (Vector2(cell) + Vector2(0.5, 0.5)) * CELL
	var t := world.terrain[i]
	if t == World.WATER:
		_water(c, h)
		return
	if t != World.LAND or world.settle_grid[i] != -1:
		return
	var b := Biomes.of(world, i)
	if b == Biomes.WASTE:
		return
	var s := Calendar.part(world.day)
	if Calendar.snowy(world.day, b):
		s = World.WINTER
	elif s == World.WINTER or (s == World.SUMMER and not Biomes.dry(b)):
		s = World.SPRING
	if h % 7 == 0:
		_weather(c, s, h)
	if zoom >= 1.6 and h % 31 == 0 and Timber.forest(world, i):
		_animal(c, s, h)


func _water(c: Vector2, h: int) -> void:
	if zoom >= 1.6 and h % 53 == 0:
		var drift := sin(time * 0.3 + h) * 4.0
		var boat := c + Vector2(drift, 0)
		draw_rect(Rect2(boat.floor() + Vector2(-3, 0), Vector2(6, 2)), Palette.ART["wood"])
		draw_rect(Rect2(boat.floor() + Vector2(0, -5), Vector2(1, 5)), Palette.ART["bark"])
		draw_rect(Rect2(boat.floor() + Vector2(1, -5), Vector2(3, 4)), Color("f0ead8"))
		draw_rect(Rect2(boat.floor() + Vector2(-3, 2), Vector2(6, 1)), Color(1, 1, 1, 0.3))
	if zoom >= 2.0 and h % 41 == 0:
		var jump := fmod(time * 0.5 + h * 0.13, 3.0)
		if jump < 0.6:
			var arc := Vector2(jump * 8.0 - 2.4, -sin(jump / 0.6 * PI) * 5.0)
			draw_rect(Rect2((c + arc).floor(), Vector2(2, 1)), Color("b8d8f0"))


func _weather(c: Vector2, s: int, h: int) -> void:
	var ph := fmod(time * 0.25 + (h % 97) * 0.0103, 1.0)
	match s:
		World.WINTER:
			var p := c + Vector2(sin(time * 1.5 + h) * 3.0, -12.0 + ph * 20.0)
			draw_rect(Rect2(p.floor(), Vector2.ONE), Color(1, 1, 1, 0.85))
		World.AUTUMN:
			var p := c + Vector2(sin(time * 2.0 + h) * 5.0 + ph * 6.0, -10.0 + ph * 16.0)
			draw_rect(Rect2(p.floor(), Vector2(2, 1)), Color("e08a3a") if h % 2 == 0 else Color("c8502a"))
		World.SUMMER:
			if zoom >= 1.4:
				var y := c.y - 2.0 - ph * 6.0
				for k in 4:
					draw_rect(Rect2(Vector2(c.x - 3 + k * 2, y + sin(time * 6.0 + k) * 0.8).floor(), Vector2(1, 1)), Color(1, 0.95, 0.7, 0.18))
		World.SPRING:
			var p := c + Vector2(sin(time * 0.9 + h) * 6.0, -ph * 10.0)
			draw_rect(Rect2(p.floor(), Vector2.ONE), Color(1.0, 0.95, 0.6, 0.6 * sin(ph * PI)))


func _animal(c: Vector2, s: int, h: int) -> void:
	var graze := sin(time * 0.4 + h) > 0.3
	var walk := fmod(time * 0.08 + (h % 50) * 0.02, 1.0)
	var at := c + Vector2(sin(walk * TAU) * 6.0, cos(walk * TAU) * 2.0 + 3.0)
	var face := signf(cos(walk * TAU)) if not graze else 1.0
	var fur := Color.WHITE if s == World.WINTER else Color("8a5a32")
	if s == World.WINTER:
		var hop := absf(sin(time * 8.0 + h)) * 1.5
		draw_rect(Rect2((at + Vector2(-1, -2 - hop)).floor(), Vector2(3, 2)), fur)
		draw_rect(Rect2((at + Vector2(face, -4 - hop)).floor(), Vector2(1, 2)), fur)
		return
	draw_rect(Rect2((at + Vector2(-2, -3)).floor(), Vector2(4, 2)), fur)
	draw_rect(Rect2((at + Vector2(-2, -1)).floor(), Vector2(1, 1)), fur.darkened(0.3))
	draw_rect(Rect2((at + Vector2(1, -1)).floor(), Vector2(1, 1)), fur.darkened(0.3))
	var head := at + Vector2(face * 2.0, -2.0 if graze else -5.0)
	draw_rect(Rect2(head.floor(), Vector2(1, 2)), fur)
	if not graze:
		draw_rect(Rect2((head + Vector2(0, -1)).floor(), Vector2(1, 1)), Palette.ART["bark"])


func _birds() -> void:
	var size := Vector2(World.W, World.H) * CELL
	for f in FLOCKS:
		var ph := time * (0.006 + f * 0.0015) + f * 0.25
		var head := Vector2(fmod(ph * size.x + f * 300.0, size.x), size.y * (0.2 + 0.2 * f) + sin(ph * 6.0) * 60.0)
		if not view.has_point(head):
			continue
		for k in 7:
			var side := 1.0 if k % 2 == 0 else -1.0
			var row := float((k + 1) / 2)
			var at := head + Vector2(-row * 5.0, side * row * 3.5)
			var flap := int(time * 8.0 + k) % 2 == 0
			draw_rect(Rect2(at.floor(), Vector2(1, 1)), Color("2a2a3a"))
			draw_rect(Rect2((at + Vector2(-1, -1 if flap else 1)).floor(), Vector2(1, 1)), Color("2a2a3a"))
			draw_rect(Rect2((at + Vector2(1, -1 if flap else 1)).floor(), Vector2(1, 1)), Color("2a2a3a"))
