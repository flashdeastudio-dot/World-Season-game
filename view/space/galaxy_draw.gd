@tool
class_name GalaxyDraw
extends RefCounted

const STARS := [Color("fff2c0"), Color("ffd27a"), Color("9fc8ff"), Color("ff9a7a")]
const CELL := 4.0
const PLANET_COL := {
	"rocky": Color("9a8070"),
	"ocean": Color("3d7fbf"),
	"desert": Color("d8a860"),
	"ice": Color("bfe8ff"),
	"gas": Color("d89a6a"),
	"garden": Color("5fbf6a"),
	"toxic": Color("a8c040"),
}


static func bake_disk() -> Image:
	var gw := int(Galaxy.SIZE.x / 2.0)
	var gh := int(Galaxy.SIZE.y / 2.0)
	var img := Image.create(gw, gh, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 3
	noise.frequency = 0.012
	var c := Vector2(gw, gh) * 0.5
	var cols: Array = [
		Color(0, 0, 0, 0), Color(Palette.SPACE["nebula"][0], 0.7), Palette.SPACE["nebula"][1], Palette.SPACE["nebula"][2], Palette.ART["dusk"][1]
	]
	for y in gh:
		for x in gw:
			var d := Vector2(x, y) - c
			var ang := atan2(d.y / 0.6, d.x)
			var r := d.length()
			var arm := sin(ang * 3.0 - r * 0.035) * 0.5 + 0.5
			var n := noise.get_noise_2d(x, y) * 0.5 + 0.5
			var glow := clampf(1.0 - r / 240.0, 0.0, 1.0) * (0.35 + 0.65 * arm) * n * 1.9 + clampf(1.0 - r / 40.0, 0.0, 1.0) * 1.4
			var band := clampi(int(glow * 4.0 + EventArt.dith(x, y) - 0.4), 0, 4)
			img.set_pixel(x, y, cols[band])
	return img


static func far_stars() -> PackedVector3Array:
	var out := PackedVector3Array()
	var rs := RandomNumberGenerator.new()
	rs.seed = 11
	for k in 420:
		out.append(Vector3(rs.randf_range(-300, 1300), rs.randf_range(-200, 800), rs.randf_range(0.05, 0.4)))
	return out


static func owners_grid(g: Galaxy) -> Dictionary:
	var gw := int(Galaxy.SIZE.x / CELL)
	var gh := int(Galaxy.SIZE.y / CELL)
	var own := PackedInt32Array()
	own.resize(gw * gh)
	own.fill(-1)
	var reach := 64.0
	for y in gh:
		for x in gw:
			var p := Vector2(x + 0.5, y + 0.5) * CELL
			var best_d := reach
			for sys in g.systems:
				if int(sys["owner"]) == -1:
					continue
				var sp: Vector2 = sys["pos"]
				if absf(sp.x - p.x) > best_d or absf(sp.y - p.y) > best_d:
					continue
				var d := sp.distance_to(p)
				if d < best_d:
					best_d = d
					own[y * gw + x] = int(sys["owner"])
	var img := Image.create(gw, gh, false, Image.FORMAT_RGBA8)
	var edges: Array = []
	for y in gh:
		for x in gw:
			var o := own[y * gw + x]
			if o != -1:
				img.set_pixel(x, y, Color(GalaxyView.owner_color(o), 0.1))
			if x + 1 < gw and own[y * gw + x + 1] != o:
				edges.append([Vector2(x + 1, y) * CELL, Vector2(x + 1, y + 1) * CELL, _edge_col(o, own[y * gw + x + 1])])
			if y + 1 < gh and own[(y + 1) * gw + x] != o:
				edges.append([Vector2(x, y + 1) * CELL, Vector2(x + 1, y + 1) * CELL, _edge_col(o, own[(y + 1) * gw + x])])
	return {"fill": ImageTexture.create_from_image(img), "edges": edges}


static func _edge_col(a: int, b: int) -> Color:
	return GalaxyView.owner_color(a if a != -1 else b)


static func star(ci: CanvasItem, at: Vector2, kind: int, z: float, t: float, seen: bool) -> void:
	var col: Color = STARS[kind] if seen else Color("5a5f78")
	var r := 1.0 + z * 0.7
	var tw := 0.5 + 0.5 * sin(t * 2.0 + at.x)
	ci.draw_circle(at, r * 3.2, Color(col, 0.06 + 0.03 * tw), true, -1.0, false)
	ci.draw_circle(at, r * 2.0, Color(col, 0.16), true, -1.0, false)
	ci.draw_circle(at, r, col, true, -1.0, false)
	ci.draw_circle(at, maxf(0.6, r * 0.45), Color.WHITE, true, -1.0, false)
	var spike := r * 3.0 + tw * 2.0
	ci.draw_rect(Rect2(at - Vector2(spike, 0.5), Vector2(spike * 2.0, 1)), Color(col, 0.35))
	ci.draw_rect(Rect2(at - Vector2(0.5, spike), Vector2(1, spike * 2.0)), Color(col, 0.35))


static func planets(ci: CanvasItem, at: Vector2, sys: Dictionary, z: float, t: float) -> void:
	var list: Array = sys["planets"]
	for k in list.size():
		var orbit := (5.0 + k * 3.5) * (z / 3.0) + 2.0
		ci.draw_arc(at, orbit, 0.0, TAU, 32, Color(1, 1, 1, 0.07), 1.0, false)
		var ang := t * (0.5 / (k + 1.0)) + k * 2.1 + at.x
		var p := (at + Vector2(cos(ang), sin(ang) * 0.6) * orbit).floor()
		var c: Color = PLANET_COL.get(list[k], Color.GRAY)
		var pr := 1.0 if z < 4.0 else 2.0
		ci.draw_rect(Rect2(p - Vector2(pr, pr) * 0.5, Vector2(pr, pr) + Vector2.ONE), c)


static func core(ci: CanvasItem, at: Vector2, z: float, t: float) -> void:
	var r := 6.0 + z * 3.0
	for k in 3:
		ci.draw_circle(at, r + 6.0 - k * 3.0, Color(Palette.VOID, 0.12 + k * 0.08), true, -1.0, false)
	for k in 40:
		var a := t * 1.2 + k * 0.45
		var d := r * (0.5 + float(k % 10) / 10.0)
		var p := at + Vector2(cos(a + d * 0.1), sin(a + d * 0.1) * 0.5) * d
		ci.draw_rect(Rect2(p.floor(), Vector2.ONE), Palette.GOLD if k % 3 == 0 else Palette.SPACE["crystal"])
	ci.draw_circle(at, r * 0.35, Color.BLACK, true, -1.0, false)
	ci.draw_arc(at, r * 0.38, 0.0, TAU, 24, Palette.GOLD, 1.0, false)


static func ship(ci: CanvasItem, at: Vector2, dir: Vector2, kind: String, col: Color, z: float, t: float) -> void:
	var f := dir.normalized() if dir.length() > 0.01 else Vector2.RIGHT
	if ShipArt.has(kind):
		ShipArt.draw(ci, at, f, kind, col, clampf(z / 3.0, 0.55, 1.3), t)
		return
	var s := clampf(0.7 + z * 0.35, 1.0, 2.6)
	var side := Vector2(-f.y, f.x)
	var pts := PackedVector2Array([at + f * 4.0 * s, at - f * 3.0 * s + side * 2.5 * s, at - f * 1.5 * s, at - f * 3.0 * s - side * 2.5 * s])
	if kind == "scout":
		pts = PackedVector2Array([at + f * 3.0 * s, at - f * 2.0 * s + side * 1.5 * s, at - f * 2.0 * s - side * 1.5 * s])
	elif kind == "colony":
		pts = PackedVector2Array(
			[at + f * 3.0 * s + side * s, at + f * 3.0 * s - side * s, at - f * 3.0 * s - side * 2.0 * s, at - f * 3.0 * s + side * 2.0 * s]
		)
	var flame := (2.0 + absf(sin(t * 23.0)) * 2.5) * s * 0.6
	var tail := at - f * 3.0 * s
	ci.draw_line(tail, tail - f * flame, Color(1.0, 0.85, 0.4, 0.9), maxf(1.0, s * 0.8), false)
	ci.draw_line(tail, tail - f * flame * 0.5, Color.WHITE, 1.0, false)
	ci.draw_colored_polygon(pts, col.darkened(0.15))
	ci.draw_polyline(pts + PackedVector2Array([pts[0]]), col.darkened(0.6), 1.0, false)
	ci.draw_rect(Rect2((at + f * 1.0 * s).floor(), Vector2.ONE), col.lightened(0.6))
	if s >= 1.8:
		ci.draw_rect(Rect2((at - side * 1.5 * s).floor(), Vector2.ONE), Palette.DANGER if int(t * 3.0) % 2 == 0 else col)
		ci.draw_rect(Rect2((at + side * 1.5 * s).floor(), Vector2.ONE), Palette.GOOD if int(t * 3.0) % 2 == 1 else col)


static func station(ci: CanvasItem, at: Vector2, lv: int, col: Color, t: float) -> void:
	if lv <= 0:
		return
	var p := at.floor()
	var steel: Array = Palette.SPACE["steel"]
	ci.draw_rect(Rect2(p + Vector2(-1, -1), Vector2(3, 3)), steel[1])
	ci.draw_rect(Rect2(p, Vector2(1, 1)), col.lightened(0.4))
	for k in lv:
		var arm := Vector2.from_angle(k * TAU / 3.0 + t * 0.2) * 3.0
		ci.draw_line(p + Vector2(0.5, 0.5), p + Vector2(0.5, 0.5) + arm, steel[2], 1.0, false)
		ci.draw_rect(Rect2((p + arm).floor(), Vector2(1, 1)), Palette.SPACE["lab"])
	for k in lv:
		ci.draw_rect(Rect2(p + Vector2(-1 + k * 2, 3), Vector2(1, 1)), Palette.GOLD)


static func bombs(ci: CanvasItem, at: Vector2, r: float, on: bool, t: float) -> void:
	if not on:
		return
	for k in 4:
		var ph := fmod(t * 0.9 + k * 0.25, 1.0)
		var p := at + Vector2.from_angle(k * 2.1 + floor(t * 0.9 + k * 0.25) * 1.7) * r * 0.7
		ci.draw_circle(p, 0.5 + ph * 2.5, Color(1.0, 0.6, 0.2, 0.8 * (1.0 - ph)), true, -1.0, false)
		ci.draw_rect(Rect2(p.floor(), Vector2.ONE), Color(1, 1, 0.8, 1.0 - ph))
