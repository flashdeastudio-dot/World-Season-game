@tool
class_name FxLayer
extends Node2D

const CELL := 10.0
const MAX_PARTS := 260
const STREAKS := 46
const GRAVITY := 240.0
const PULL := {"earth": 1.0, "orbit": 0.12, "moon": 0.3, "mars": 0.45}
const SCARS := {"shell": "scorch", "boom": "scorch", "bomb": "scorch", "clash": "trample", "beam": "ash"}
const POWERS := {"boom": 1.0, "impact": 2.6, "nuke": 4.5, "kinetic": 3.2, "bomb": 1.6, "shell": 0.5, "splash": 0.7, "beam": 1.0}

@export_range(10.0, 60.0, 1.0) var redraw_fps := 60.0
var drawn_at := 0.0

var world: World
var cloud_tex: Texture2D
var drift := Vector2.ZERO
var time := 0.0
var last_fx := 0
var parts: Array[Dictionary] = []
var streaks: Array[Vector2] = []
var flash := 0.0
var since := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	for i in STREAKS:
		streaks.append(Vector2(randf(), randf()) * get_viewport_rect().size)


func _process(delta: float) -> void:
	time += delta
	if world == null:
		return
	var wind := world.weather.wind()
	var seen := (get_canvas_transform().affine_inverse() * get_viewport_rect()).grow(160.0)
	for f in world.fx:
		var id: int = f["id"]
		if id <= last_fx:
			continue
		last_fx = id
		var kind: String = f["kind"]
		var pos: Vector2 = f["pos"]
		var radius: float = f["radius"]
		var s: int = f["season"]
		if POWERS.has(kind):
			_explode(pos * CELL, radius * CELL, s, float(POWERS[kind]), kind)
		if SCARS.has(kind):
			ScarMap.stamp(world, pos, SCARS[kind], id)
		var near := seen.grow(radius * CELL * 2.0).has_point(pos * CELL)
		if kind == "nuke":
			flash = 1.0 if near else 0.25
		elif near and kind == "impact":
			flash = clampf(radius / 8.0, 0.25, 0.8)
		elif near and kind == "kinetic":
			flash = 0.6
	for k in range(parts.size() - 1, -1, -1):
		var pt: Dictionary = parts[k]
		var life: float = pt["life"] - delta
		if life <= 0.0:
			parts.remove_at(k)
			continue
		pt["life"] = life
		var vel: Vector2 = pt["vel"]
		var kind: String = pt["kind"]
		if kind == "smoke":
			vel = vel * (1.0 - 1.2 * delta) + wind * 14.0 * delta
			pt["size"] = float(pt["size"]) + delta * 6.0
		elif kind == "debris":
			vel *= 1.0 - 1.2 * delta
			if not _fall(pt, delta):
				parts.remove_at(k)
				continue
		else:
			vel *= 1.0 - 2.4 * delta
		pt["vel"] = vel
		pt["pos"] = Vector2(pt["pos"]) + vel * delta
		pt["rot"] = float(pt["rot"]) + delta * 6.0
	var vs := get_viewport_rect().size
	var drift := wind * 90.0 * delta / CameraRig.pixel
	for i in streaks.size():
		var p := streaks[i] + drift * (0.7 + 0.6 * float(i % 5) / 4.0)
		p.x = wrapf(p.x, -20.0, vs.x + 20.0)
		p.y = wrapf(p.y, -20.0, vs.y + 20.0)
		streaks[i] = p
	drift += (wind + Vector2(0.15, 0.05)) * CloudSky.SPEED * delta
	flash = maxf(0.0, flash - delta * 1.6)
	since += delta
	if since >= 1.0 / redraw_fps:
		since = 0.0
		queue_redraw()


func _fall(pt: Dictionary, delta: float) -> bool:
	var vz: float = float(pt["vz"]) - GRAVITY * float(PULL.get(world.body, 1.0)) * delta
	var z: float = float(pt["z"]) + vz * delta
	if z > 0.0:
		pt["z"] = z
		pt["vz"] = vz
		return true
	var hops: int = pt["hops"]
	var at: Vector2 = pt["pos"]
	if hops >= 1 or absf(vz) < 25.0:
		if not pt["wet"]:
			ScarMap.stamp(world, at / CELL, "chunk", int(at.x * 31.0 + at.y))
		return false
	pt["hops"] = hops + 1
	pt["z"] = 0.0
	pt["vz"] = -vz * 0.35
	pt["vel"] = Vector2(pt["vel"]) * 0.5
	return true


func _explode(at: Vector2, r: float, s: int, power: float, kind: String) -> void:
	var b: Dictionary = Palette.BLAST
	var wet := kind == "splash"
	var fire: Color = b["fire"] if s < 4 else Palette.VOID
	var spark: Color = b["spray"] if wet else (Palette.INK_VOID if s >= 4 and kind == "boom" else b["flame"])
	var chunk: Color = b["sea"] if wet else (b["dirt"] if kind in ["shell", "impact", "kinetic", "bomb"] else b["char"])
	var smoke: Color = b["dust"] if kind in ["shell", "impact", "kinetic"] else (b["smoke"] if s < 4 else Palette.DEEP_SEASON[0].lerp(Palette.VOID, 0.3))
	var cap: int = GfxLevel.pick(60, 150, MAX_PARTS)
	var budget := cap - parts.size()
	var n_spark := mini(int(6 * power), budget)
	for i in n_spark:
		var v := Vector2.from_angle(randf() * TAU) * randf_range(40, 120) * power
		parts.append({"pos": at, "vel": v, "life": randf_range(0.3, 0.7), "max": 0.7, "kind": "spark", "size": randf_range(0.8, 1.6), "col": spark, "rot": 0.0})
	for i in mini(int(4 * power), maxi(0, budget - n_spark)):
		var v := Vector2.from_angle(randf() * TAU) * randf_range(20, 70) * power
		parts.append(
			{
				"pos": at,
				"vel": v,
				"life": 3.0,
				"max": 3.0,
				"kind": "debris",
				"size": randf_range(1.0, 2.2),
				"col": chunk,
				"rot": randf() * TAU,
				"z": 0.0,
				"vz": randf_range(30.0, 80.0) * sqrt(power),
				"hops": 0,
				"wet": wet
			}
		)
	for i in mini(0 if wet else int(2 * power), maxi(0, cap - parts.size())):
		var v := Vector2.from_angle(randf() * TAU) * randf_range(6, 26) * power
		parts.append(
			{
				"pos": at + v * 0.1,
				"vel": v,
				"life": randf_range(1.4, 2.6) * power,
				"max": 2.6 * power,
				"kind": "smoke",
				"size": randf_range(2.5, 5.0) * power,
				"col": smoke,
				"rot": 0.0
			}
		)
	parts.append({"pos": at, "vel": Vector2.ZERO, "life": 0.5 * power, "max": 0.5 * power, "kind": "ring", "size": r * 1.6, "col": fire, "rot": 0.0})


func _draw() -> void:
	if world == null:
		return
	var inv := get_canvas_transform().affine_inverse()
	var view := (inv * get_viewport_rect()).grow(40.0)
	if world.body == "earth":
		_draw_wind(inv)
		CloudSky.draw(self, world, view, drift, get_canvas_transform().get_scale().x * CameraRig.pixel)
	SmogView.haze(self, world, view, time)
	var dt := time - drawn_at
	drawn_at = time
	FrontArt.draw(self, world, view, time, dt)
	StormArt.quakes(self, world, view)
	StormArt.waves(self, world, view, time)
	for st in world.weather.storms:
		_draw_storm(st, view, dt)
	BlastPix.coarse = clampf(1.2 / maxf(0.05, get_canvas_transform().get_scale().x), 1.0, 5.0) * GfxLevel.pick(2.0, 1.0, 1.0)
	var far := get_canvas_transform().get_scale().x * CameraRig.pixel < 1.3
	for f in world.fx:
		var reach := float(f["radius"]) * CELL * 4.0
		if not view.grow(reach).has_point(Vector2(f["pos"]) * CELL) and not f.get("strip", false):
			continue
		if far and BlastArt.SMALL.has(f["kind"]):
			BlastArt.tiny(self, f)
		elif not (far and f["kind"] == "clash"):
			_draw_fx(f)
	for m in world.weather.meteors:
		_draw_meteor(m)
	for m in world.missiles:
		FxExtra.missile(self, m)
	for pt in parts:
		_draw_part(pt)
	if flash > 0.0:
		draw_rect(view, Color(1.0, 0.95, 0.8, flash * 0.5))


func _draw_wind(inv: Transform2D) -> void:
	var w := world.weather.wind()
	var len := 14.0 + w.length() * 30.0
	var a := 0.05 + w.length() * 0.12
	for i in streaks.size():
		var sp := inv * streaks[i]
		var d := w.normalized() * len / maxf(1.0, get_canvas_transform().get_scale().x * CameraRig.pixel)
		var wob := Vector2(0, sin(time * 2.0 + i) * 1.5)
		draw_line(sp + wob, sp + d + wob, Color(1, 1, 1, a), 1.0)


func _draw_storm(st: Dictionary, view: Rect2, dt: float) -> void:
	var pos: Vector2 = Smooth.pos(st, dt)
	var c := pos * CELL
	var r: float = float(st["radius"]) * CELL
	if not view.grow(r).has_point(c):
		return
	var ttl: int = st["ttl"]
	var mx: int = st["max"]
	var fade := clampf(ttl / 20.0, 0.0, 1.0) * clampf((mx - ttl) / 15.0, 0.0, 1.0)
	StormArt.storm(self, c, r, time, st, fade)


func _draw_meteor(m: Dictionary) -> void:
	var target: Vector2 = m["target"]
	var t: int = m["t"]
	var fall: int = m["fall"]
	var size: float = m["size"]
	var tc := target * CELL
	var k := (float(t) + fmod(time * 4.0, 1.0)) / float(fall)
	k = clampf(k, 0.0, 1.0)
	var start := tc + Vector2(-260.0, -420.0) * (0.6 + size * 0.15)
	var head := start.lerp(tc, k * k)
	var dir := (tc - start).normalized()
	draw_circle(tc, size * CELL * (0.4 + 0.8 * k), Color(0, 0, 0, 0.25 * k))
	draw_arc(tc, size * CELL * 1.6, 0.0, TAU, 24, Color(1.0, 0.4, 0.2, 0.5 * k), 1.5, true)
	var tail := 70.0 + size * 30.0
	var w0 := size * 2.0 + 2.0
	for s in 10:
		var f0 := float(s) / 10.0
		var f1 := float(s + 1) / 10.0
		var a := 1.0 - f0
		draw_line(head - dir * tail * 1.6 * f0, head - dir * tail * 1.6 * f1, Color(0.55, 0.52, 0.5, 0.25 * a), w0 * 1.6 * a + 1.0)
	for s in 10:
		var f0 := float(s) / 10.0
		var f1 := float(s + 1) / 10.0
		var a := 1.0 - f0
		draw_line(head - dir * tail * f0, head - dir * tail * f1, Color(1.0, 0.45 + 0.4 * a, 0.12, 0.8 * a), w0 * a + 0.5)
	draw_circle(head, w0 * 0.9, Color(1.0, 0.8, 0.45, 0.6))
	draw_circle(head, w0 * 0.5, Color(1, 1, 0.92))


func _draw_fx(f: Dictionary) -> void:
	var kind: String = f["kind"]
	var pos: Vector2 = f["pos"]
	var ttl: int = f["ttl"]
	var mx: int = f["max"]
	var s: int = f["season"]
	var radius: float = f["radius"]
	var k := float(ttl) / float(mx)
	var col: Color = Palette.VOID if s >= 4 else Palette.PEOPLE[s]
	var c := pos * CELL
	match kind:
		"bolt":
			FrontArt.bolt(self, c, k, int(f["id"]))
		"wave":
			var r := radius * CELL * (1.15 - k * 0.5)
			draw_circle(c, r, Color(col, 0.2 * k))
			draw_arc(c, r, 0.0, TAU, 64, Color(col, 0.9 * k), 4.0, true)
			draw_arc(c, r * 0.8, 0.0, TAU, 64, Color(1, 1, 1, 0.4 * k), 1.5, true)
		"boom", "impact", "nuke", "kinetic", "beam", "shell", "bomb", "splash":
			BlastArt.draw(self, f, time)
		"shot":
			var p2: Vector2 = f["pos2"]
			draw_line(c, p2 * CELL, Color(1.0, 0.95, 0.5, k), 1.4)
			draw_circle(p2 * CELL, 1.8, Color(1.0, 0.9, 0.4, k))
		"clash":
			var other := int(f["pos2"].x)
			FxExtra.clash(self, c, k, col, Palette.PEOPLE[other] if other >= 0 and other < 4 else Palette.VOID, ttl)


func _draw_part(pt: Dictionary) -> void:
	var pos: Vector2 = pt["pos"]
	var life: float = pt["life"]
	var mx: float = pt["max"]
	var a := clampf(life / mx, 0.0, 1.0)
	var col: Color = pt["col"]
	var size: float = pt["size"]
	match pt["kind"]:
		"spark":
			var v: Vector2 = pt["vel"]
			draw_line(pos, pos - v * 0.03, Color(col, a), size)
		"debris":
			var z: float = pt.get("z", 0.0)
			draw_rect(Rect2((pos - Vector2(size, 0.5)).floor(), Vector2(size * 2.0, 1.0)), Color(0, 0, 0, 0.25 * a))
			pos -= Vector2(0, z)
			draw_set_transform(pos, float(pt["rot"]), Vector2.ONE)
			draw_rect(Rect2(Vector2(-size, -size * 0.6), Vector2(size * 2.0, size * 1.2)), Color(col, a))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"smoke":
			var p := (pos / 2.0).floor() * 2.0
			var s := floorf(minf(size, 10.0) * 0.5) * 2.0 + 2.0
			draw_rect(Rect2(p - Vector2(s, s * 0.5), Vector2(s * 2.0, s)), Color(col, 0.5 * a))
			draw_rect(Rect2(p - Vector2(s * 0.5, s), Vector2(s, s * 2.0)), Color(col, 0.5 * a))
			draw_rect(Rect2(p - Vector2(s * 0.5, s), Vector2(s * 0.5, s * 0.5)), Color(col.lightened(0.25), 0.5 * a))
		"ring":
			var r: float = size * (1.0 - a * 0.7)
			draw_arc(pos, r, 0.0, TAU, 40, Color(1, 1, 1, 0.8 * a), 2.5, true)
			draw_arc(pos, r * 0.92, 0.0, TAU, 40, Color(col, 0.6 * a), 1.5, true)
