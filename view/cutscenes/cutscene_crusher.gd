@tool
class_name CutsceneCrusher
extends RefCounted

const W := 160
const H := 90
const PLANET := Vector2(112, 46)
const STATION := Vector2(34, 44)


static func _space(a: EventArt.Art, t: float) -> void:
	CutsceneArt.sky(a, Palette.SPACE["nebula"], 0, H)
	CutsceneArt.stars(a, t, 50, H)


static func _planet(a: EventArt.Art, r: float, mine: bool, t: float) -> void:
	var sea := Color("2f6fb8") if not mine else Color("3d7fbf")
	a.disc(PLANET, r + 2.0, Color(0.6, 0.8, 1.0, 0.15))
	a.disc(PLANET, r, sea)
	for k in 7:
		var x := fmod(t * 3.0 + k * 9.0, r * 2.0) - r
		var y := sin(k * 2.3) * r * 0.6
		if Vector2(x, y).length() < r - 2.0:
			a.disc(PLANET + Vector2(x, y), 2.0 + k % 3, Color("4f9a5a"))
	for y in range(-int(r), int(r) + 1):
		for x in range(-int(r), int(r) + 1):
			if x * x + y * y > r * r:
				continue
			var shade := (x + y * 0.4) / r
			if shade > 0.25 and EventArt.dith(x, y) < shade - 0.1:
				a.rect(PLANET.x + x, PLANET.y + y, 1, 1, Color(0, 0, 0.05, 0.55))
				if mine and (x * 3 + y * 7) % 9 == 0:
					a.rect(PLANET.x + x, PLANET.y + y, 1, 1, Palette.CITY_COMMON["lit"])


static func strike(a: EventArt.Art, t: float, mine: bool, enemy: Color) -> void:
	_space(a, t)
	var r := 20.0
	var boom := CutsceneArt.smooth((t - 6.2) / 0.6)
	if t < 6.4:
		_planet(a, r, mine, t)
	var crack := CutsceneArt.smooth((t - 4.8) / 1.4)
	if crack > 0.0 and t < 6.4:
		for k in 9:
			var ang := k * 0.7 + 0.3
			var len := r * crack * (0.5 + 0.5 * sin(k * 3.1))
			for d in int(len):
				var p := PLANET + Vector2(cos(ang + sin(d * 0.6) * 0.2), sin(ang + sin(d * 0.6) * 0.2)) * d
				a.rect(p.x, p.y, 1, 1, Color("ff7a2a") if d % 3 else Palette.GOLD)
	var come := CutsceneArt.smooth(t / 2.2)
	var st := STATION.lerp(STATION + Vector2(6, 0), come) - Vector2((1.0 - come) * 40.0, 0)
	ShipArt.crusher(a.ci, st, 2.6, enemy, t)
	var charge := CutsceneArt.smooth((t - 2.2) / 1.8)
	if charge > 0.0 and t < 6.2:
		for k in 10:
			var ang := k * TAU / 10.0 + t * 2.0
			var from := st + Vector2(cos(ang), sin(ang)) * (30.0 * (1.0 - charge) + 8.0)
			a.rect(from.x, from.y, 1, 1, Palette.SPACE["crystal"])
		a.disc(st, 3.0 + charge * 5.0, Color(Palette.SPACE["crystal"], 0.5))
	if t > 4.0 and t < 6.3:
		var wob := sin(t * 40.0)
		a.ci.draw_line(st, PLANET, Color(Palette.SPACE["crystal"], 0.9), 5.0 + wob, false)
		a.ci.draw_line(st, PLANET, Color.WHITE, 2.0, false)
		a.disc(PLANET + (st - PLANET).normalized() * r, 4.0 + wob, Color.WHITE)
	if t >= 6.2:
		_explode(a, t - 6.2, r, boom)


static func _explode(a: EventArt.Art, e: float, r: float, boom: float) -> void:
	if e < 0.35:
		a.rect(0, 0, W, H, Color(1, 1, 1, 1.0 - e / 0.35))
	var ring := e * 70.0
	a.ci.draw_arc(PLANET, ring, 0.0, TAU, 48, Color(1.0, 0.8, 0.5, maxf(0.0, 0.8 - e * 0.35)), 2.0, false)
	a.ci.draw_arc(PLANET, ring * 0.7, 0.0, TAU, 40, Color(Palette.SPACE["crystal"], maxf(0.0, 0.6 - e * 0.3)), 1.0, false)
	a.disc(PLANET, maxf(0.0, r * 0.6 * (1.0 - e * 0.5)), Color(1.0, 0.55, 0.2, maxf(0.0, 1.0 - e * 0.4)))
	for k in 34:
		var ang := k * 0.73 + sin(k) * 0.3
		var speed := 10.0 + (k * 13) % 23
		var p := PLANET + Vector2(cos(ang), sin(ang)) * (r * 0.5 + speed * e * boom)
		var size := 1 + k % 3
		var col := Color("4f9a5a") if k % 4 == 0 else (Color("6a5a52") if k % 3 else Color("ff7a2a"))
		a.rect(p.x, p.y, size, size, col)


static func forge(a: EventArt.Art, t: float, col: Color) -> void:
	_space(a, t)
	var at := Vector2(80, 44)
	var build := CutsceneArt.smooth(t / 5.0)
	for k in 6:
		var ang := k * TAU / 6.0
		var p := at + Vector2(cos(ang), sin(ang)) * 34.0
		a.rect(p.x - 2, p.y - 2, 5, 5, Palette.SPACE["steel"][0])
		a.ci.draw_line(p, at + Vector2(cos(ang), sin(ang)) * 24.0, Color(Palette.SPACE["steel"][1], 1.0 - build), 1.0, false)
	var arc := build * TAU
	a.ci.draw_arc(at, 23.0, -PI * 0.5, -PI * 0.5 + arc, 48, Palette.SPACE["steel"][1], 6.0, false)
	a.ci.draw_arc(at, 23.0, -PI * 0.5, -PI * 0.5 + arc, 48, Palette.SPACE["steel"][2], 2.0, false)
	for k in 6:
		var spark := at + Vector2(cos(-PI * 0.5 + arc), sin(-PI * 0.5 + arc)) * 23.0
		var fly := Vector2(sin(t * 17.0 + k * 2.0), cos(t * 13.0 + k)) * (2.0 + k)
		a.rect(spark.x + fly.x, spark.y + fly.y, 1, 1, Palette.GOLD)
	if t > 5.0:
		ShipArt.crusher(a.ci, at, 2.6, col, t)
		var glow := CutsceneArt.smooth((t - 5.0) / 1.0)
		a.disc(at, 12.0 * glow, Color(Palette.SPACE["crystal"], 0.25 * glow))
