@tool
class_name SystemScene
extends RefCounted

const LINE := Color("1a1626")


static func bake(index: int, col: Color, sun: Vector2) -> Image:
	var size := SystemView.LOW
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var sky: Array = Palette.SPACE["sky"]
	var neb: Array = Palette.SPACE["nebula"]
	var noise := FastNoiseLite.new()
	noise.seed = index
	noise.frequency = 0.025
	noise.fractal_octaves = 3
	var tint: Color = neb[index % 3]
	for y in size.y:
		for x in size.x:
			var band := clampi(int(float(y) / size.y * 3.0 + EventArt.dith(x, y) - 0.5), 0, 2)
			var c: Color = sky[band]
			var n := noise.get_noise_2d(x, y) * 0.5 + 0.5
			var d := EventArt.dith(x, y) * 0.22
			if n + d > 0.66:
				c = tint
			if n + d > 0.8:
				c = tint.lightened(0.15)
			var glow := Vector2(x, y).distance_to(sun) / 120.0
			if EventArt.dith(x, y) > glow + 0.4:
				c = c.lerp(col, 0.14)
			img.set_pixel(x, y, c)
	var rs := RandomNumberGenerator.new()
	rs.seed = index * 31 + 1
	for k in 120:
		var p := Vector2i(rs.randi() % size.x, rs.randi() % size.y)
		img.set_pixel(p.x, p.y, Palette.SPACE["star"][rs.randi() % 3].darkened(rs.randf() * 0.5))
	return img


static func twinkle(a: EventArt.Art, t: float, index: int) -> void:
	for k in 24:
		var x := (k * 53 + index * 17) % SystemView.LOW.x
		var y := (k * 29 + index * 7) % SystemView.LOW.y
		var on := sin(t * (0.8 + k % 5 * 0.3) + k)
		if on > 0.6:
			a.rect(x - 1, y, 3, 1, Color(1, 1, 1, (on - 0.6) * 1.5))
			a.rect(x, y - 1, 1, 3, Color(1, 1, 1, (on - 0.6) * 1.5))


static func orbit(a: EventArt.Art, sun: Vector2, r: float, lit: bool) -> void:
	for s in 120:
		if s % 3 != 0:
			continue
		var ang := s * TAU / 120.0
		var p := sun + Vector2(cos(ang) * r, sin(ang) * r * 0.4)
		a.rect(p.x, p.y, 1, 1, Color(1, 1, 1, 0.3 if lit else 0.14))


static func belt(a: EventArt.Art, sun: Vector2, r: float, t: float) -> void:
	for k in 90:
		var ang := k * 0.0698 + t * 0.05 + sin(k * 7.3) * 0.05
		var rr := r + sin(k * 3.7) * 3.0
		var p := sun + Vector2(cos(ang) * rr, sin(ang) * rr * 0.4)
		var c: Color = Palette.ROCK[1 + k % 3] if k % 4 != 0 else Palette.ROCK[0]
		a.rect(p.x, p.y, 2 if k % 9 == 0 else 1, 1, c)


static func sun(ci: CanvasItem, a: EventArt.Art, at: Vector2, tex: Texture2D, col: Color, t: float) -> void:
	for k in 5:
		var rr := 15.0 + 12.0 - k * 2.6 + sin(t * 1.7 + k) * 0.8
		a.disc(at, rr, Color(col, 0.05 + k * 0.025))
	for k in 6:
		var ang := k * 1.05 + t * 0.12
		var reach := 18.0 + absf(sin(t * 0.9 + k * 1.7)) * 7.0
		for d in range(15, int(reach)):
			var p := at + Vector2(cos(ang), sin(ang)) * d + Vector2(sin(d * 0.4 + t * 2.0), 0) * 0.8
			a.rect(p.x, p.y, 1, 1, Color(col.lightened(0.3), 0.6 * (1.0 - (d - 15.0) / (reach - 14.0))))
	ci.draw_texture(tex, (at - Vector2(15, 15)).floor())


static func moon_behind(t: float, k: int, m: int) -> bool:
	return sin(t * (0.9 + m * 0.4) + k + m * 2.0) < 0.0


static func moon(a: EventArt.Art, at: Vector2, s: int, t: float, km: Vector2i) -> void:
	var ang := t * (0.9 + km.y * 0.4) + km.x + km.y * 2.0
	var r := s * 0.5 + 4.0 + km.y * 3.0
	var p := (at + Vector2(cos(ang) * r, sin(ang) * r * 0.45)).floor()
	a.rect(p.x - 1, p.y - 1, 3, 3, Palette.ROCK[2] if km.y == 0 else Palette.SPACE["moon"][3])
	a.rect(p.x - 1, p.y + 1, 3, 1, Palette.ROCK[0])


static func ring(a: EventArt.Art, at: Vector2, r: float, back: bool) -> void:
	for s in 80:
		var ang := s * TAU / 80.0
		if (sin(ang) < 0.0) != back:
			continue
		for w in 2:
			var rr := r * (1.55 + w * 0.25)
			var p := at + Vector2(cos(ang) * rr, sin(ang) * rr * 0.28)
			a.rect(p.x, p.y, 1, 1, Color("e8d0a0") if w == 0 else Color("b89a70"))


static func brackets(a: EventArt.Art, at: Vector2, r: float, c: Color) -> void:
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var p := at + corner * r
		a.rect(p.x - (2 if corner.x > 0 else 0), p.y, 3, 1, c)
		a.rect(p.x, p.y - (2 if corner.y > 0 else 0), 1, 3, c)


static func guards(a: EventArt.Art, sun: Vector2, defense: float, t: float) -> void:
	var n := clampi(int(defense / 2000.0) + 2, 2, 7)
	for k in n:
		var ang := t * 0.3 + k * TAU / n
		var p := (sun + Vector2(cos(ang) * 24.0, sin(ang) * 10.0)).floor()
		a.rect(p.x - 3, p.y - 1, 7, 3, Palette.GOOD.darkened(0.4))
		a.rect(p.x - 1, p.y - 2, 3, 5, Palette.GOOD.darkened(0.2))
		a.rect(p.x, p.y, 1, 1, Palette.GOOD if int(t * 3.0 + k) % 2 == 0 else Color.WHITE)
		if int(t * 2.0 + k) % 5 == 0:
			a.rect(p.x + 4, p.y, 6, 1, Color(Palette.GOOD, 0.6))


static func station(a: EventArt.Art, sun: Vector2, col: Color, t: float) -> Vector2:
	var ang := t * 0.25
	var st := (sun + Vector2(cos(ang) * 23.0, sin(ang) * 9.5)).floor()
	var spin := int(t * 4.0) % 4
	a.rect(st.x - 6, st.y - 1, 13, 3, Palette.SPACE["steel"][1])
	a.rect(st.x - 1, st.y - 5, 3, 11, Palette.SPACE["steel"][2])
	a.rect(st.x - 2, st.y - 2, 5, 5, Palette.SPACE["steel"][3])
	a.rect(st.x - 10, st.y - 1, 4, 3, Palette.SPACE["solar"][1])
	a.rect(st.x + 7, st.y - 1, 4, 3, Palette.SPACE["solar"][1])
	a.rect(st.x - 10 + spin, st.y, 1, 1, Palette.SPACE["solar"][2])
	a.rect(st.x, st.y - 7, 1, 2, col)
	a.rect(st.x + 1, st.y - 7, 3, 2, col)
	if int(t * 3.0) % 2 == 0:
		a.rect(st.x - 6, st.y + 2, 1, 1, Palette.DANGER)
		a.rect(st.x + 6, st.y + 2, 1, 1, Palette.GOOD)
	return st


static func traffic(ci: CanvasItem, ends: Array, col: Color, t: float) -> void:
	var from: Vector2 = ends[0]
	var to: Vector2 = ends[1]
	for k in 2:
		var f := fmod(t * 0.12 + k * 0.5, 1.0)
		var back := k % 2 == 1
		var a := to if back else from
		var b := from if back else to
		var arc := Vector2(0, -10.0 * sin(f * PI))
		var p := a.lerp(b, f) + arc
		var prev := a.lerp(b, maxf(0.0, f - 0.04)) + Vector2(0, -10.0 * sin(maxf(0.0, f - 0.04) * PI))
		for d in 5:
			var q := prev.lerp(p, d / 5.0)
			ci.draw_rect(Rect2(q.floor(), Vector2.ONE), Color(col.lightened(0.4), 0.15 + d * 0.1))
		ci.draw_rect(Rect2(p.floor() - Vector2(1, 0), Vector2(3, 1)), Palette.SPACE["steel"][3])
		ci.draw_rect(Rect2(p.floor(), Vector2(1, 1)), col)


static func fleets(ci: CanvasItem, w: World, index: int, sun: Vector2, t: float) -> void:
	var g := w.galaxy
	var n := 0
	var sides := {}
	for f in g.fleets:
		var route: Array = f["path"]
		if int(f["at"]) != index or not route.is_empty():
			continue
		var ang := t * 0.18 + n * 0.55
		var p := sun + Vector2(cos(ang) * 108.0, sin(ang) * 44.0)
		var dir := Vector2(-sin(ang) * 108.0, cos(ang) * 44.0)
		var col := GalaxyView.owner_color(int(f["owner"]))
		for d in 8:
			var back := sun + Vector2(cos(ang - d * 0.012) * 108.0, sin(ang - d * 0.012) * 44.0)
			ci.draw_rect(Rect2(back.floor(), Vector2.ONE), Color(col.lightened(0.4), 0.5 - d * 0.06))
		GalaxyDraw.ship(ci, p, dir, f["kind"], col, 3.0, t + n)
		sides[int(f["owner"])] = p
		n += 1
	var hot := g.clash_at(index, w.day)
	if hot.is_empty():
		return
	var owner := int(g.systems[index]["owner"])
	var target := sun + Vector2(cos(t * 0.25) * 23.0, sin(t * 0.25) * 9.5)
	var src: Vector2 = sides.get(int(hot["a"]), sun + Vector2(100, -30))
	for k in 3:
		if int(t * 9.0 + k * 3) % 4 == 0:
			var jitter := Vector2(sin(t * 7.0 + k) * 6.0, cos(t * 5.0 + k) * 4.0)
			ci.draw_line(src + jitter, target + jitter * 0.3, Color(GalaxyView.owner_color(int(hot["a"])), 0.9), 1.0, false)
	for k in 4:
		var boom := fmod(t * 1.7 + k * 0.6, 1.0)
		var p2 := target + Vector2(sin(k * 3.1) * 10.0, cos(k * 2.3) * 5.0)
		ci.draw_circle(p2, 1.0 + boom * 4.0, Color(1.0, 0.7 - boom * 0.4, 0.3, 0.8 * (1.0 - boom)), true, -1.0, false)
	if owner != -1:
		ci.draw_line(target, src + Vector2(4, 2), Color(GalaxyView.owner_color(owner), 0.5 if int(t * 6.0) % 3 == 0 else 0.0), 1.0, false)


static func fog(a: EventArt.Art, low: Vector2i) -> void:
	for y in range(0, low.y, 2):
		for x in range(0, low.x, 2):
			if EventArt.dith(x, y) < 0.45:
				a.rect(x, y, 2, 2, Color(0.02, 0.02, 0.06, 0.7))


static func ruins(a: EventArt.Art, sun: Vector2, r: float, t: float) -> void:
	var center := t * 0.04
	for k in 60:
		var ang := center + sin(k * 1.7) * 0.45 + k * 0.004
		var rr := r + sin(k * 5.3) * 5.0
		var p := sun + Vector2(cos(ang) * rr, sin(ang) * rr * 0.4)
		var c: Color = Color("ff7a2a") if k % 11 == 0 else Palette.ROCK[k % 3]
		a.rect(p.x, p.y, 2 if k % 6 == 0 else 1, 1, c)
	var core := sun + Vector2(cos(center), sin(center) * 0.4) * r
	a.disc(core, 4.0, Color(1.0, 0.5, 0.2, 0.18 + 0.08 * sin(t * 3.0)))
