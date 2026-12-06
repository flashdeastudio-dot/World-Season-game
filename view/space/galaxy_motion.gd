@tool
class_name GalaxyMotion
extends RefCounted

const TRAIL := 16
const RATE := 5.0

var vis := {}
var clouds: Array[ImageTexture] = []


static func target(g: Galaxy, f: Dictionary, k: int, t: float) -> Vector2:
	var from: Vector2 = g.systems[int(f["at"])]["pos"]
	var route: Array = f["path"]
	if route.is_empty():
		var ang := t * 0.6 + k * 2.1
		var r := 11.0 + (k % 3) * 4.0
		return from + Vector2(cos(ang), sin(ang) * 0.55) * r
	return from.lerp(g.systems[int(route[0])]["pos"], float(f["leg"]))


func update(g: Galaxy, dt: float, t: float) -> void:
	var seen := {}
	for k in g.fleets.size():
		var f: Dictionary = g.fleets[k]
		var goal := target(g, f, k, t)
		var v: Dictionary = vis.get(k, {})
		if v.is_empty() or v["owner"] != f["owner"] or Vector2(v["p"]).distance_to(goal) > 90.0:
			v = {"p": goal, "ang": 0.0, "trail": PackedVector2Array(), "owner": f["owner"], "last": goal}
		var p: Vector2 = v["p"]
		var np := p.lerp(goal, 1.0 - exp(-dt * RATE))
		var move := np - p
		if move.length() > 0.01:
			v["ang"] = lerp_angle(float(v["ang"]), move.angle(), 1.0 - exp(-dt * 6.0))
		v["p"] = np
		var trail: PackedVector2Array = v["trail"]
		if np.distance_to(v["last"]) > 1.2:
			trail.append(np)
			v["last"] = np
			if trail.size() > TRAIL:
				trail.remove_at(0)
		elif trail.size() > 0 and int(t * 10.0) % 3 == 0:
			trail.remove_at(0)
		v["trail"] = trail
		vis[k] = v
		seen[k] = true
	for k: int in vis.keys():
		if not seen.has(k):
			vis.erase(k)


func pos(k: int) -> Vector2:
	return vis[k]["p"] if vis.has(k) else Vector2.ZERO


func draw_fleet(view: GalaxyView, g: Galaxy, k: int) -> void:
	if not vis.has(k):
		return
	var f: Dictionary = g.fleets[k]
	var v: Dictionary = vis[k]
	var ci := view.scene
	var col := GalaxyView.owner_color(int(f["owner"]))
	var trail: PackedVector2Array = v["trail"]
	for d in trail.size():
		var q := view.to_low(trail[d])
		var fade := float(d + 1) / trail.size()
		ci.draw_rect(Rect2(q, Vector2.ONE), Color(col.lightened(0.5), 0.45 * fade))
	var at := view.to_low(v["p"])
	var dir := Vector2.from_angle(float(v["ang"]))
	_warp(view, g, f)
	var count := 1
	if Galaxy.POWER.has(f["kind"]) and f["kind"] != "crusher":
		count = clampi(
			int(float(f.get("power", 0.0)) / maxf(1.0, g.war_power(view.world.peoples[int(f["owner"])]) * float(Galaxy.POWER[f["kind"]])) + 0.5), 1, 5
		)
	if f["kind"] == "corvette":
		count = maxi(count, 3)
	var side := dir.orthogonal()
	for n in count:
		var off := Vector2.ZERO
		if n > 0:
			off = -dir * (3.0 + n * 1.5) + side * (3.5 if n % 2 == 1 else -3.5) * (1 + (n - 1) / 2)
		GalaxyDraw.ship(ci, at + off * clampf(view.zoom * 0.5, 1.0, 2.0), dir, f["kind"], col, view.zoom, view.time + k + n)


func _warp(view: GalaxyView, g: Galaxy, f: Dictionary) -> void:
	var route: Array = f["path"]
	if route.is_empty():
		return
	var leg := float(f["leg"])
	var spot := -1
	var phase := 0.0
	if leg < 0.12:
		spot = int(f["at"])
		phase = leg / 0.12
	elif leg > 0.88:
		spot = int(route[0])
		phase = 1.0 - (leg - 0.88) / 0.12
	if spot < 0:
		return
	var at := view.to_low(g.systems[spot]["pos"])
	var r := (2.0 + phase * 10.0) * clampf(view.zoom * 0.6, 1.0, 3.0)
	var col := GalaxyView.owner_color(int(f["owner"]))
	view.scene.draw_arc(at, r, 0.0, TAU, 20, Color(col.lightened(0.5), 0.8 * (1.0 - phase)), 1.0, false)
	view.scene.draw_arc(at, r * 0.6, 0.0, TAU, 16, Color(1, 1, 1, 0.6 * (1.0 - phase)), 1.0, false)


func draw_battles(view: GalaxyView, g: Galaxy, day: int) -> void:
	var t := view.time
	for c in g.clashes:
		if day - int(c["day"]) > 20:
			continue
		var at := view.to_low(g.systems[int(c["i"])]["pos"])
		var spread := 6.0 + view.zoom * 3.0
		var ca := GalaxyView.owner_color(int(c["a"]))
		var cb := GalaxyView.owner_color(int(c["b"])) if int(c["b"]) != -1 else Palette.GOOD
		for k in 4:
			var p1 := at + Vector2(cos(k * 1.7 + t), sin(k * 2.3 + t)) * spread
			var p2 := at + Vector2(cos(k * 2.9 - t * 1.3), sin(k * 1.1 - t)) * spread * 0.6
			if int(t * 10.0 + k * 2) % 5 == 0:
				view.scene.draw_line(p1, p2, Color(ca if k % 2 == 0 else cb, 0.9), 1.0, false)
			var boom := fmod(t * 1.5 + k * 0.37, 1.0)
			view.scene.draw_circle(
				p2, 0.5 + boom * 2.5 * clampf(view.zoom * 0.5, 1.0, 3.0), Color(1.0, 0.75 - boom * 0.4, 0.3, 0.8 * (1.0 - boom)), true, -1.0, false
			)


func bake_clouds() -> void:
	if not clouds.is_empty():
		return
	for layer in 2:
		var noise := FastNoiseLite.new()
		noise.seed = 40 + layer
		noise.frequency = 0.02 + layer * 0.015
		noise.fractal_octaves = 4
		var gw := 220
		var gh := 140
		var img := Image.create(gw, gh, false, Image.FORMAT_RGBA8)
		var tint: Color = [Palette.SPACE["nebula"][2], Palette.ART["dusk"][1]][layer]
		for y in gh:
			for x in gw:
				var n := noise.get_noise_2d(x, y) * 0.5 + 0.5
				var edge := minf(minf(x, gw - x), minf(y, gh - y)) / 20.0
				n *= clampf(edge, 0.0, 1.0)
				var band := clampi(int((n - 0.5) * 8.0 + EventArt.dith(x, y)), 0, 3)
				if band > 0:
					img.set_pixel(x, y, Color(tint, 0.06 * band))
		clouds.append(ImageTexture.create_from_image(img))


func draw_clouds(view: GalaxyView) -> void:
	bake_clouds()
	for layer in clouds.size():
		var depth := 0.55 + layer * 0.6
		var drift := Vector2(view.time * (2.0 + layer * 3.0), sin(view.time * 0.05 + layer) * 10.0)
		var span := Galaxy.SIZE * 1.4
		var top := Vector2(GalaxyView.frame) * 0.5 + (-Galaxy.SIZE * 0.2 - view.center + drift) * GalaxyView.BASE * view.zoom * depth
		var fade := clampf(1.8 - view.zoom * 0.45, 0.0, 1.0)
		if fade > 0.0:
			view.scene.draw_texture_rect(clouds[layer], Rect2(top, span * GalaxyView.BASE * view.zoom * depth), false, Color(1, 1, 1, fade))


static func comets(view: GalaxyView) -> void:
	var low := Vector2(GalaxyView.frame)
	for k in 2:
		var period := 11.0 + k * 6.0
		var cycle := floorf((view.time + k * 4.0) / period)
		var f := fmod(view.time + k * 4.0, period) / period
		if f > 0.35:
			continue
		var s := f / 0.35
		var start := Vector2(fmod(cycle * 173.0 + k * 91.0, low.x), -10.0)
		var dir := Vector2(0.6 + fmod(cycle * 0.37, 0.5), 0.5).normalized()
		var head := start + dir * s * (low.x * 0.9)
		for d in 18:
			var q := head - dir * d * 1.5
			view.scene.draw_rect(Rect2(q.floor(), Vector2.ONE), Color(0.8, 0.9, 1.0, (1.0 - d / 18.0) * 0.8))
		view.scene.draw_rect(Rect2(head.floor() - Vector2.ONE, Vector2(2, 2)), Color.WHITE)
