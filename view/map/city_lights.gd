class_name CityLights
extends Node2D

const CELL := 10.0
const PX := 2.0
const FIRE := Color(1.0, 0.5, 0.18)
const LAMP := Color(1.0, 0.78, 0.4)
const NEON := Color(0.78, 0.9, 1.0)
const BURN := Color(1.0, 0.3, 0.1)
const STEP := 12.0
const BANDS := [0.3, 0.55, 0.8, 1.0]
const GLOW := [0.8, 0.52, 0.3, 0.14]

static var halos := {}

var world: World
var power := 0.0
var time := 0.0
var since := 0.0
var lamps := PackedVector2Array()
var lamp_sig := ""
var lamp_col := PackedColorArray()


func _init() -> void:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	time += delta
	since += delta
	if power <= 0.01:
		if visible:
			visible = false
		return
	visible = true
	if since > 0.15:
		since = 0.0
		queue_redraw()


static func tint(era: int) -> Color:
	if era < 2:
		return FIRE
	return LAMP if era < 4 else NEON


static func halo(radius: int) -> ImageTexture:
	if halos.has(radius):
		return halos[radius]
	var side := radius * 2 + 1
	var img := Image.create(side, side, false, Image.FORMAT_RGBA8)
	for y in side:
		for x in side:
			var d := Vector2(x - radius, y - radius).length() / radius
			var band := BANDS.size()
			for k in BANDS.size():
				if d <= BANDS[k]:
					band = k
					break
			if band >= BANDS.size():
				continue
			var edge: bool = d > float(BANDS[band]) - 0.08 and (x + y) % 2 == 0
			var level: float = GLOW[mini(band + 1, GLOW.size() - 1)] if edge else GLOW[band]
			if band == GLOW.size() - 1 and edge:
				continue
			img.set_pixel(x, y, Color(1, 1, 1, level))
	var tex := ImageTexture.create_from_image(img)
	halos[radius] = tex
	return tex


func _draw() -> void:
	if world == null or power <= 0.01:
		return
	var view := (get_canvas_transform().affine_inverse() * get_viewport_rect()).grow(40.0)
	_roads(view)
	for p in world.peoples:
		var col := tint(p.era)
		var cap := p.capital_index()
		for k in p.settlements.size():
			var st := p.settlements[k]
			var at := (Vector2(st.pos) + Vector2(0.5, 0.5)) * CELL
			if view.has_point(at):
				_city(at, st, col, k == cap, p.era)


func _snap(p: Vector2) -> Vector2:
	return (p / PX).floor() * PX


func _city(at: Vector2, st: Settlement, col: Color, capital: bool, era: int) -> void:
	var r := int(clampf(5.0 + sqrt(st.pop) * 0.55 + (2.0 if capital else 0.0), 5.0, 20.0))
	var flick := 1.0
	if era < 2:
		flick = 0.82 + 0.18 * float(int(time * 6.0 + at.x) % 3) / 2.0
	if st.dmg > 0.05:
		col = col.lerp(BURN, clampf(st.dmg * 2.0, 0.0, 0.8))
		flick *= 0.75 + 0.25 * float(int(time * 9.0 + at.y) % 2)
	var tex := halo(r)
	var corner := _snap(at) - Vector2(r, r) * PX
	draw_texture_rect(tex, Rect2(corner, Vector2(r * 2 + 1, r * 2 + 1) * PX), false, Color(col, power * 0.85 * flick))
	var n := clampi(int(sqrt(st.pop) * 1.6), 4, 46)
	var seed_v := st.pos.x * 7919 + st.pos.y * 104729
	var lit := col.lerp(Color.WHITE, 0.2)
	for i in n:
		var h := absi((seed_v + i * 2654435) % 100003)
		if int(time * (0.4 + float(h % 7) * 0.1) + h) % 9 == 0:
			continue
		var ang := i * 2.39996 + float(h % 97) * 0.06
		var dist := sqrt((i + 0.5) / n) * r * 0.8
		var p := _snap(at + Vector2.from_angle(ang) * dist * PX)
		draw_rect(Rect2(p, Vector2(PX, PX)), Color(lit, power * flick))
		if h % 3 == 0:
			draw_rect(Rect2(p + Vector2(PX, 0), Vector2(PX, PX)), Color(lit, power * 0.7 * flick))


func _roads(view: Rect2) -> void:
	var sig := ""
	for p in world.peoples:
		if p.era >= 2:
			sig += "%d:%d:%d;" % [p.season, p.era, RoadNet.edges(world, p).size()]
	if sig != lamp_sig:
		_lay(sig)
	for k in lamps.size():
		var at := lamps[k]
		if not view.has_point(at):
			continue
		var c := lamp_col[k]
		draw_rect(Rect2(at, Vector2(PX, PX)), Color(c.lerp(Color.WHITE, 0.4), power))
		for d: Vector2 in [Vector2(-PX, 0), Vector2(PX, 0), Vector2(0, -PX), Vector2(0, PX)]:
			draw_rect(Rect2(at + d, Vector2(PX, PX)), Color(c, power * 0.35))


func _lay(sig: String) -> void:
	lamps = PackedVector2Array()
	lamp_col = PackedColorArray()
	var missing := false
	for p in world.peoples:
		if p.era < 2:
			continue
		var c := tint(p.era)
		for e: Array in RoadNet.edges(world, p):
			var pts := RoadNet.route(world, e[0], e[1])
			if pts.size() < 2:
				missing = true
				continue
			var left := STEP * 0.5
			for s in range(1, pts.size()):
				var seg := pts[s - 1].distance_to(pts[s])
				var t := left
				while t < seg:
					lamps.append(_snap(pts[s - 1].lerp(pts[s], t / seg)))
					lamp_col.append(c)
					t += STEP
				left = t - seg
	lamp_sig = "" if missing else sig
