@tool
class_name BlastArt
extends RefCounted

const CELL := 10.0
const STRIP_STEP := 1.6
const STRIP_MAX := 6
const SMALL := ["boom", "shell", "bomb", "splash"]


static func draw(ci: CanvasItem, f: Dictionary, t: float) -> void:
	var k := float(f["ttl"]) / float(f["max"])
	var c := Vector2(f["pos"]) * CELL
	var r := float(f["radius"]) * CELL
	var px := BlastPix.new(ci, int(f["id"]), t)
	var kind := String(f["kind"])
	if not f.get("strip", false):
		_one(px, kind, [c, r, k, int(f["season"])])
		return
	var to := Vector2(f["pos2"]) * CELL
	var n := clampi(int(c.distance_to(to) / (STRIP_STEP * CELL)) + 1, 2, STRIP_MAX)
	for i in n:
		var at := c.lerp(to, float(i) / float(n - 1))
		px.seed_value = int(f["id"]) * 13 + i
		_one(px, kind, [at, r * (0.8 + 0.1 * (i % 3)), fmod(k + float(i) * 0.37, 1.0), int(f["season"])])


static func _one(px: BlastPix, kind: String, a: Array) -> void:
	var c: Vector2 = a[0]
	var r: float = a[1]
	var k: float = a[2]
	match kind:
		"boom":
			if int(a[3]) >= 4:
				_void(px, c, r, k)
			else:
				_fireball(px, c, r, k)
		"shell":
			_shell(px, c, r, k)
		"bomb":
			_bomb(px, c, r, k)
		"splash":
			_splash(px, c, r, k)
		"impact":
			_impact(px, c, r, k)
		"kinetic":
			_kinetic(px, c, r, k)
		"nuke":
			_nuke(px, c, r, k)
		"beam":
			_beam(px, c, r, [k, Palette.PEOPLE[clampi(int(a[3]), 0, 3)]])


static func smoke(px: BlastPix, c: Vector2, r: float, age: float) -> void:
	var b: Dictionary = Palette.BLAST
	var keep := px.alpha
	px.alpha = keep * clampf(1.6 - age * 1.4, 0.0, 1.0)
	for n in 4:
		var side := (BlastPix.hash01(n, 11, px.seed_value) - 0.5) * r * 0.9
		var rise := age * r * (0.7 + n * 0.25)
		px.puff(c + Vector2(side, -rise), r * (0.22 + age * 0.3) * (1.0 - n * 0.12), b["smoke_ramp"], false)
	px.alpha = keep


static func _fireball(px: BlastPix, c: Vector2, r: float, k: float) -> void:
	var b: Dictionary = Palette.BLAST
	var age := 1.0 - k
	if age > 0.15:
		smoke(px, c, r, age)
	if age < 0.45:
		px.ring(c, r * (0.6 + age * 2.4), Color(b["core"], 0.8), 1.0 - age * 2.0)
	px.blob(c - Vector2(0, age * r * 0.35), r * (0.5 + age * 0.4), k * 1.15, b["fire_ramp"])
	px.chunks(c, r, age, b["char_ramp"])
	if age < 0.6:
		px.sparks(c, r, age, b["flame"])


static func _void(px: BlastPix, c: Vector2, r: float, k: float) -> void:
	var b: Dictionary = Palette.BLAST
	var age := 1.0 - k
	px.ring(c, r * (1.5 - age * 1.1), b["void"], k)
	px.ring(c, r * (1.1 - age * 0.8), Palette.INK_VOID, k * 0.7)
	var ramp: Array = b["void_ramp"].duplicate()
	ramp.reverse()
	px.blob(c, r * (0.35 + 0.45 * k), k * 1.1, ramp)
	for n in 10:
		var ang := TAU * n / 10.0 + age * 2.5
		for s in 3:
			px.dot(c + Vector2.from_angle(ang) * r * (1.4 - age - s * 0.12), 1.0, b["void_ramp"][s + 1])


static func _shell(px: BlastPix, c: Vector2, r: float, k: float) -> void:
	var b: Dictionary = Palette.BLAST
	var base := px.seed_value
	for n in 3:
		var local := clampf(k * 1.6 - n * 0.3, 0.0, 1.0)
		if local <= 0.0:
			continue
		var age := 1.0 - local
		var p := c + Vector2(BlastPix.hash01(n, 1, base) - 0.5, BlastPix.hash01(n, 2, base) - 0.5) * r * 1.4
		px.seed_value = base + n
		px.puff(p + Vector2(0, -age * r * 0.5), r * (0.18 + age * 0.3), b["dust_ramp"], false)
		px.spray(p, r * 0.9, age, b["dust_ramp"])
		if local > 0.75:
			px.blob(p, r * 0.3, 1.0, b["fire_ramp"])
	px.seed_value = base


static func _bomb(px: BlastPix, c: Vector2, r: float, k: float) -> void:
	var b: Dictionary = Palette.BLAST
	var base := px.seed_value
	var line := Vector2.from_angle(float(base % 12) * 0.5) * r * 0.55
	for n in 3:
		var local := clampf(k * 1.5 - n * 0.22, 0.0, 1.0)
		if local <= 0.0:
			continue
		var age := 1.0 - local
		var p := c + line * (n - 1)
		px.seed_value = base + n
		if age > 0.2:
			px.column(p, p - Vector2(0, age * r * 1.3), r * (0.18 + age * 0.12), b["smoke_ramp"])
		if age < 0.4:
			px.ring(p, r * (0.3 + age * 1.6), Color(b["core"], 0.7), 1.0 - age * 2.5)
		px.blob(p, r * (0.32 + age * 0.15), local * 1.15, b["fire_ramp"])
		px.chunks(p, r * 0.7, age, b["dust_ramp"])
	px.seed_value = base


static func _splash(px: BlastPix, c: Vector2, r: float, k: float) -> void:
	var b: Dictionary = Palette.BLAST
	var age := 1.0 - k
	var ramp: Array = b["water_ramp"]
	for m in 18:
		var x := (BlastPix.hash01(m, 1, px.seed_value) - 0.5) * r * 0.7
		var h := r * (1.2 + BlastPix.hash01(m, 2, px.seed_value) * 1.2) * sin(minf(1.0, age * 1.4) * PI)
		px.dot(c + Vector2(x * (1.0 + age), -h + age * age * r * 0.8), 2.0 if m % 4 == 0 else 1.0, ramp[m % ramp.size()])
	for n in 2:
		px.ring(c, r * (0.35 + age * (0.9 + n * 0.5)), ramp[1 + n], k)
	if k > 0.75:
		px.blob(c, r * 0.3, 1.0, b["fire_ramp"])


static func _impact(px: BlastPix, c: Vector2, r: float, k: float) -> void:
	var b: Dictionary = Palette.BLAST
	var age := 1.0 - k
	var dust: Array = b["dust_ramp"]
	for n in 3:
		px.ring(c, r * (0.6 + age * (1.8 + n * 0.25)), dust[n], k)
	for n in 14:
		var ang := TAU * n / 14.0 + BlastPix.hash01(n, 3, px.seed_value) * 0.3
		var len := r * (0.7 + BlastPix.hash01(n, 4, px.seed_value)) * (0.4 + age)
		for s in 4:
			px.dot(c + Vector2.from_angle(ang) * (r * 0.5 + len * s / 3.0), 2.0 if s < 2 else 1.0, dust[mini(s, 3)])
	smoke(px, c, r * 1.3, age)
	px.blob(c, r * 0.7, k * 1.2, b["magma_ramp"])
	px.chunks(c, r * 1.4, age, b["char_ramp"])
	if age < 0.2:
		px.blob(c, r * (0.9 - age * 3.0), 1.2, b["fire_ramp"])


static func _kinetic(px: BlastPix, c: Vector2, r: float, k: float) -> void:
	var b: Dictionary = Palette.BLAST
	var age := 1.0 - k
	if k > 0.7:
		var top := c + Vector2(60, -700) * (k - 0.7) * 3.3
		var steps := int(top.distance_to(c) / 3.0)
		for s in steps:
			var at := top.lerp(c, float(s) / maxf(1.0, steps))
			px.dot(at, 2.0, Palette.SPACE["lab"])
			px.dot(at, 1.0, b["core"])
	px.ring(c, r * (0.4 + age * 1.8), b["core"], k)
	px.ring(c, r * (0.3 + age * 1.2), b["dust_ramp"][1], k)
	var base := px.seed_value
	for n in 3:
		px.seed_value = base + n
		px.spray(c, r * 1.6, age, b["dust_ramp"])
	px.seed_value = base
	smoke(px, c, r, age)
	px.blob(c, r * 0.45, k * 1.3, b["fire_ramp"])


static func _nuke(px: BlastPix, c: Vector2, r: float, k: float) -> void:
	var b: Dictionary = Palette.BLAST
	var age := 1.0 - k
	px.ring(c, r * (0.4 + age * 2.6), b["core"], k)
	px.ring(c, r * (0.3 + age * 2.0), b["dust_ramp"][1], k)
	px.ring(c, r * (0.25 + age * 1.9), b["dust_ramp"][2], k)
	var rise := minf(1.0, age * 1.5) * r * 2.0
	var cap := c - Vector2(0, rise)
	var cw := r * (0.45 + age * 0.5)
	if rise > r * 0.3:
		px.column(c, cap + Vector2(0, cw * 0.4), r * 0.22, b["smoke_ramp"])
		px.column(c, cap + Vector2(0, cw * 0.6), r * 0.1, b["fire_ramp"].slice(2, 6))
		var ring_y := c.y - rise * 0.55
		for n in 24:
			var ang := TAU * n / 24.0
			px.dot(Vector2(c.x + cos(ang) * r * (0.5 + age * 0.6), ring_y + sin(ang) * r * 0.12), 2.0, Color(b["core"], 0.7 * k))
	px.puff(cap, cw, b["smoke_ramp"], false)
	for n in 6:
		var off := Vector2(cos(n * TAU / 6.0) * cw * 0.75, sin(n * TAU / 6.0) * cw * 0.25 + cw * 0.15)
		px.puff(cap + off, cw * 0.4, b["smoke_ramp"], false)
	px.blob(cap + Vector2(0, cw * 0.3), cw * 0.5, k * 0.95, b["fire_ramp"])
	px.blob(c, r * (0.6 - age * 0.3), k * 1.1, b["fire_ramp"])


static func _beam(px: BlastPix, c: Vector2, r: float, a: Array) -> void:
	var b: Dictionary = Palette.BLAST
	var k: float = a[0]
	var col: Color = a[1]
	var top := Vector2(c.x - 120.0, c.y - 900.0)
	var wide := 4.0 + 3.0 * BlastPix.hash01(px.flicker, 1, px.seed_value)
	for s in 60:
		var at := top.lerp(c, s / 59.0)
		px.ci.draw_rect(Rect2((at - Vector2(wide, 0)).floor(), Vector2(wide * 2.0, 15.0)), Color(col, 0.55 * k))
		px.ci.draw_rect(Rect2((at - Vector2(1, 0)).floor(), Vector2(2, 15.0)), Color(b["core"], k))
	px.blob(c, r * 0.8, k * 1.2, b["magma_ramp"])
	px.ring(c, r * (1.3 - k * 0.5), col, k)
	px.sparks(c, r, 1.0 - k, b["flame"])


static func tiny(ci: CanvasItem, f: Dictionary) -> void:
	var k := float(f["ttl"]) / float(f["max"])
	var b: Dictionary = Palette.BLAST
	var ends: Array = [Vector2(f["pos"]) * CELL]
	if f.get("strip", false):
		ends.append(Vector2(f["pos2"]) * CELL)
	var fire: Color = b["water_ramp"][1] if f["kind"] == "splash" else b["fire"]
	for at: Vector2 in ends:
		var p := at.floor()
		ci.draw_rect(Rect2(p - Vector2(3, 5) * (1.0 - k) - Vector2(2, 2), Vector2(5, 4)), Color(b["smoke"], 0.5 * k))
		ci.draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), Color(fire, k))
		ci.draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), Color(b["core"], k))
