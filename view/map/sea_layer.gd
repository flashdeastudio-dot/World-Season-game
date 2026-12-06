class_name SeaLayer
extends Node2D

const CELL := 10.0
const HULL := [Color("7a5232"), Color("7a5232"), Color("3a3a48"), Color("3a3a48"), Color("6c7384")]

var world: World
var time := 0.0
var since := 0.0
var last := {}
var trails := {}
var whales := PackedVector2Array()
var view := Rect2()
var zoom := 1.0


func _process(delta: float) -> void:
	time += 0.0 if Global.paused else delta
	since += delta
	if since >= 1.0 / (30.0 if GfxLevel.q() == 0 else 60.0):
		since = 0.0
		queue_redraw()


func _scan() -> void:
	whales = PackedVector2Array()
	for i in range(0, World.N, 7):
		var cell := Vector2i(i % World.W, i / World.W)
		if world.terrain[i] == World.WATER and world.height[i] < MapGen.DEEP + 0.004 and People.cell_hash(cell) % 23 == 0:
			whales.append((Vector2(cell) + Vector2(0.5, 0.5)) * CELL)


func _draw() -> void:
	if world == null:
		return
	if whales.is_empty():
		_scan()
	view = (get_canvas_transform().affine_inverse() * get_viewport_rect()).grow(30.0)
	zoom = get_canvas_transform().get_scale().x * CameraRig.pixel
	if zoom >= 1.2:
		_piers()
		_whales()
	var seen := {}
	for s in world.plus.sea.ships:
		var at := Vector2(s["pos"]) * CELL
		seen[s["id"]] = true
		var prev: Vector2 = last.get(s["id"], at)
		var dir := (at - prev).normalized() if at.distance_to(prev) > 0.01 else Vector2.RIGHT
		last[s["id"]] = prev.lerp(at, 0.3)
		_trail(int(s["id"]), at)
		if view.has_point(at):
			_ship(s, at, dir)
	for id: int in last.keys():
		if not seen.has(id):
			last.erase(id)
			trails.erase(id)
	_flashes()


func _trail(id: int, at: Vector2) -> void:
	var list: PackedVector2Array = trails.get(id, PackedVector2Array())
	if list.is_empty() or list[list.size() - 1].distance_to(at) > 2.0:
		list.append(at)
		if list.size() > 14:
			list.remove_at(0)
	trails[id] = list
	for k in list.size():
		var a := float(k) / list.size()
		draw_rect(Rect2((list[k] + Vector2(-1, 2)).floor(), Vector2(2, 1)), Color(1, 1, 1, 0.35 * a))
		draw_rect(Rect2((list[k] + Vector2(-2, 3)).floor(), Vector2(1, 1)), Color(1, 1, 1, 0.2 * a))


func _ship(s: Dictionary, at: Vector2, dir: Vector2) -> void:
	var owner := int(s["o"])
	var era := world.peoples[owner].era if owner >= 0 else 0
	var face := 1.0 if dir.x >= 0.0 else -1.0
	var bob := roundf(sin(time * 3.0 + int(s["id"])) * 0.6)
	var p := (at + Vector2(0, bob)).floor()
	var hull: Color = Color("1a1416") if s["k"] == "pirate" else HULL[clampi(era / 2, 0, 4)]
	var big: bool = s["k"] != "trade"
	var length := 9.0 if big else 7.0
	draw_rect(Rect2(p + Vector2(-length * 0.5 - 1, 1), Vector2(length + 2, 1)), Color(1, 1, 1, 0.4))
	draw_rect(Rect2(p + Vector2(-length * 0.5, -1), Vector2(length, 2)), hull)
	draw_rect(Rect2(p + Vector2(length * 0.5 * face - (1 if face > 0.0 else 0), -2), Vector2(1, 2)), hull.darkened(0.2))
	draw_rect(Rect2(p + Vector2(-length * 0.5, -1), Vector2(length, 1)), hull.lightened(0.2))
	var flag: Color = Palette.PEOPLE[owner] if owner >= 0 else Color.BLACK
	if s["k"] == "pirate" or era < 2:
		var sail := Color("1a1a1a") if s["k"] == "pirate" else Color("f4eedc")
		draw_rect(Rect2(p + Vector2(-0.5, -8), Vector2(1, 7)), Palette.ART["bark"])
		draw_rect(Rect2(p + Vector2(-3, -7), Vector2(5, 5)), sail)
		draw_rect(Rect2(p + Vector2(-3, -7), Vector2(5, 1)), sail.lightened(0.2))
		if big:
			draw_rect(Rect2(p + Vector2(2.5 * face - 1, -5), Vector2(3, 3)), sail.darkened(0.05))
		if s["k"] == "pirate":
			draw_rect(Rect2(p + Vector2(-1, -6), Vector2(2, 2)), Color.WHITE)
			draw_rect(Rect2(p + Vector2(-0.5, -4), Vector2(1, 1)), Color.WHITE)
		draw_rect(Rect2(p + Vector2(0, -10), Vector2(3 * face, 2)), flag)
	else:
		draw_rect(Rect2(p + Vector2(-3, -4), Vector2(5, 3)), Color("d8d8d8") if era < 4 else Color("e4e8f2"))
		draw_rect(Rect2(p + Vector2(-2, -3), Vector2(3, 1)), Color("9fe3ff"))
		draw_rect(Rect2(p + Vector2(-0.5, -7), Vector2(2, 3)), flag.darkened(0.2))
		if era < 4:
			var ph := fmod(time * 0.8 + int(s["id"]) * 0.3, 1.0)
			var puff := floorf(2.0 + ph * 3.0)
			draw_rect(
				Rect2((p + Vector2(-ph * 6.0 * face, -8 - ph * 6.0)).floor() - Vector2(puff, puff) * 0.5, Vector2(puff, puff)),
				Color(0.6, 0.6, 0.62, 0.5 * (1.0 - ph))
			)
	if s["k"] == "war":
		for k in 3:
			draw_rect(Rect2(p + Vector2(-3 + k * 2, 0), Vector2(1, 1)), Color("1a1416"))
	if s["k"] == "trade" and zoom >= 1.6:
		draw_rect(Rect2(p + Vector2(-2, -2), Vector2(2, 1)), Palette.GOLD)


func _piers() -> void:
	for p in world.peoples:
		for st in Sea.ports(world, p):
			var hb := (Vector2(Sea.harbor_of(world, st)) + Vector2(0.5, 0.5)) * CELL
			if not view.has_point(hb):
				continue
			var city := (Vector2(st["pos"]) + Vector2(0.5, 0.5)) * CELL
			var dir := (city - hb).normalized()
			var base := hb + dir * 3.0
			draw_line(base, base - dir * 8.0, Palette.ART["wood"], 2.0)
			for k in 3:
				draw_rect(Rect2((base - dir * (2.0 + k * 3.0) + dir.orthogonal() * 1.5).floor(), Vector2(1, 2)), Palette.ART["bark"])
			var boat := (base - dir * 6.0 + dir.orthogonal() * 4.0).floor()
			draw_rect(Rect2(boat, Vector2(5, 2)), Palette.ART["wood_light"])
			draw_rect(Rect2(boat + Vector2(2, -4), Vector2(1, 4)), Palette.ART["bark"])
			draw_circle(hb, 1.0 + sin(time * 2.0) * 0.3, Color(1.0, 0.9, 0.5, 0.7))


func _whales() -> void:
	for k in whales.size():
		var c := whales[k]
		if not view.has_point(c):
			continue
		var cycle := fmod(time * 0.15 + k * 0.37, 1.0)
		if cycle > 0.35:
			continue
		var f := cycle / 0.35
		var back := c + Vector2(f * 14.0 - 7.0, 0)
		draw_rect(Rect2((back + Vector2(-4, -1)).floor(), Vector2(8, 2)), Color("2a3a5a"))
		draw_rect(Rect2((back + Vector2(-4, -1)).floor(), Vector2(8, 1)), Color("4a5a7a"))
		draw_rect(Rect2((back + Vector2(-6, -3)).floor(), Vector2(2, 2)), Color("2a3a5a"))
		if f > 0.3 and f < 0.6:
			for s in 4:
				draw_rect(Rect2((back + Vector2(2 + (s - 1.5) * 1.5, -4 - s % 2 * 2 - (f - 0.3) * 10.0)).floor(), Vector2(1, 1)), Color(0.9, 0.95, 1.0, 0.8))


func _flashes() -> void:
	for f in world.plus.sea.flashes:
		var age := world.day - int(f["day"])
		if age > 4:
			continue
		var c := Vector2(f["pos"]) * CELL
		if not view.has_point(c):
			continue
		var k := fmod(time * 2.0, 1.0)
		draw_circle(c, 3.0 + k * 6.0, Color(1.0, 0.7, 0.3, 0.5 * (1.0 - k)))
		for s in 5:
			var d := Vector2.from_angle(s * 1.3 + time * 3.0) * (2.0 + k * 5.0)
			draw_rect(Rect2((c + d).floor(), Vector2(1, 1)), Color(1, 1, 0.7, 1.0 - k))
		draw_circle(c + Vector2(2, -4 - k * 4.0), 2.0 + k * 2.0, Color(0.3, 0.3, 0.33, 0.5 * (1.0 - k)))
