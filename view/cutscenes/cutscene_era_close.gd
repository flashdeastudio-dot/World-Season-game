@tool
class_name CutsceneEraClose
extends RefCounted

const W := 160
const H := 90


static func draw(a: EventArt.Art, t: float, season: int, era: int) -> void:
	var col: Color = Palette.PEOPLE[season]
	match clampi(era, 0, 9):
		0:
			_cave(a, t, col)
		1:
			_throne(a, t, col)
		2:
			_forge(a, t, col)
		3:
			_cockpit(a, t, col)
		4:
			_control(a, t, col)
		5:
			_spacewalk(a, t, col)
		6:
			_flag(a, t, col)
		7:
			_sprout(a, t, col)
		8:
			_bridge(a, t, col)
		9:
			_ascend(a, t, col)


static func _wall(a: EventArt.Art, top: Color, bottom: Color) -> void:
	for y in H:
		a.rect(0, y, W, 1, top.lerp(bottom, float(y) / H))


static func _cave(a: EventArt.Art, t: float, _col: Color) -> void:
	_wall(a, Color("2a1a14"), Color("4a3022"))
	CutsceneEraDetail.cave(a, t)
	var flick := sin(t * 11.0) * 2.0 + sin(t * 7.0)
	EraKit.glow(a, Vector2(22, 40), 46.0 + flick, Color(1.0, 0.6, 0.25))
	a.rect(20, 44, 3, 22, Palette.ART["bark"])
	CutsceneScenes.dawn_fire(a, Vector2(21, 44), t)
	var ochre := Color("c8642a")
	var show := clampf(t / 3.0, 0.0, 1.0)
	if show > 0.1:
		for y in range(-4, 5):
			var half := sqrt(maxf(0.0, 1.0 - y * y / 20.0)) * 10.0
			a.rect(58 - half, 38 + y, half * 2.0, 1, ochre if y < 2 else ochre.darkened(0.15))
		a.rect(47, 35, 2, 2, ochre)
		a.line(Vector2(66, 35), Vector2(70, 28), ochre, 2.0)
		a.rect(69, 26, 5, 3, ochre)
		a.rect(73, 27, 2, 2, ochre.darkened(0.1))
		a.rect(71, 27, 1, 1, Color("2a1a14"))
	if show > 0.35:
		for leg: Array in [[52, 42, 50, 50], [55, 42, 56, 50], [62, 42, 61, 50], [65, 41, 67, 49]]:
			a.line(Vector2(leg[0], leg[1]), Vector2(leg[2], leg[3]), ochre.darkened(0.1), 1.0)
		for k in 6:
			a.rect(52 + k * 2, 36 + (k % 2), 1, 1, Color("2a1a14"))
	if show > 0.5:
		a.line(Vector2(70, 26), Vector2(68, 18), ochre, 1.0)
		a.line(Vector2(68, 21), Vector2(65, 19), ochre, 1.0)
		a.line(Vector2(72, 26), Vector2(75, 18), ochre, 1.0)
		a.line(Vector2(74, 21), Vector2(77, 19), ochre, 1.0)
	if show > 0.6:
		for k in 3:
			var hp := Vector2(36 + k * 14, 14 + (k % 2) * 4)
			var tint := Color("e8d0a0") if k != 1 else Color("c8642a")
			a.rect(hp.x, hp.y, 5, 4, tint)
			a.rect(hp.x, hp.y - 3, 1, 3, tint)
			a.rect(hp.x + 2, hp.y - 4, 1, 4, tint)
			a.rect(hp.x + 4, hp.y - 3, 1, 3, tint)
			a.rect(hp.x - 1, hp.y + 1, 1, 2, tint)
	var arm := -PI * 0.65 + sin(t * 3.0) * 0.15
	EraKit.figure(a, Vector2(104, 84), Color("8a5a32"), 3.0, Vector2(0.2, arm))
	var brush := EraKit.hand(Vector2(104, 84), 3.0, arm, 1)
	a.rect(brush.x - 3, brush.y - 1, 3, 1, Palette.ART["bark"])
	a.rect(brush.x - 4, brush.y - 1, 1, 1, ochre)
	EraKit.figure(a, Vector2(140, 86), Color("6a4a2a"), 2.0, Vector2(0.3, 0.3))
	a.rect(0, 80, W, 10, Color("1a100c"))
	CutsceneEraDetail.cave_floor(a, t)


static func _throne(a: EventArt.Art, t: float, col: Color) -> void:
	var stone: Color = Palette.CITY_COMMON["stone"]
	_wall(a, stone.darkened(0.45), stone.darkened(0.2))
	for x in range(0, W, 12):
		a.rect(x, 0, 1, 70, stone.darkened(0.55))
	for k in 3:
		var wx := 24 + k * 50
		a.rect(wx, 8, 12, 26, Color("bcd8ff"))
		a.disc(Vector2(wx + 6, 8), 6, Color("bcd8ff"))
		a.rect(wx + 5, 2, 2, 32, stone.darkened(0.5))
		EraKit.rays(a, Vector2(wx + 6, 20), 4, 70.0, Color("fff2c0"))
	for k in 2:
		var bx := 8 + k * 136
		for s in 9:
			a.rect(bx + roundi(sin(t * 2.0 + s * 0.6)), 6 + s * 4, 10, 4, col if s < 8 else col.darkened(0.3))
		a.rect(bx + 3, 16, 4, 4, Palette.GOLD)
	a.rect(0, 70, W, 20, stone.darkened(0.35))
	CutsceneEraDetail.throne(a, t, col)
	for k in 10:
		a.rect(70 - k * 3, 70 + k * 2, 20 + k * 6, 2, Color("9a1f2a").darkened(0.05 * (k % 2)))
	a.rect(64, 34, 32, 36, Palette.GOLD.darkened(0.35))
	a.rect(66, 36, 28, 32, Palette.GOLD.darkened(0.1))
	EraKit.figure(a, Vector2(80, 70), col.darkened(0.15), 3.0, Vector2(0.3, 1.3))
	for k in 3:
		a.rect(76 + k * 3, 29, 2, 3, Palette.GOLD)
	a.rect(75, 31, 10, 2, Palette.GOLD)
	var bow := clampf(t / 2.0, 0.0, 1.0)
	EraKit.figure(a, Vector2(122, 86 + bow * 4.0), Palette.SPACE["steel"][2], 3.0, Vector2(1.2, 0.2))
	var hilt := EraKit.hand(Vector2(80, 70), 3.0, 1.3, 1)
	a.line(hilt, Vector2(116, 54 + bow * 4.0), Color("e4e8f2"), 1.0)
	a.rect(hilt.x - 1, hilt.y - 1, 3, 1, Palette.GOLD)
	CutsceneEraDetail.throne_front(a, t, col)


static func _forge(a: EventArt.Art, t: float, col: Color) -> void:
	_wall(a, Color("1a1416"), Color("3a2420"))
	CutsceneEraDetail.forge(a, t)
	var gc := Vector2(40, 34)
	a.ring(gc, 22.0, Color("5a4a44"))
	a.ring(gc, 21.0, Color("4a3a34"))
	for k in 8:
		var ang := k * TAU / 8.0 + t * 0.6
		a.line(gc, gc + Vector2.from_angle(ang) * 22.0, Color("4a3a34"), 2.0)
		a.disc(gc + Vector2.from_angle(ang) * 24.0, 2, Color("5a4a44"))
	a.disc(gc, 4, Color("6a5a54"))
	a.rect(122, 22, 38, 52, Color("4a2a20"))
	EraKit.glow(a, Vector2(138, 54), 30.0 + sin(t * 8.0) * 2.0, Color(1.0, 0.5, 0.15))
	a.rect(128, 44, 20, 18, Color("ff8a2a"))
	a.rect(132, 48, 12, 12, Color("ffd25e"))
	EraKit.smoke(a, Vector2(140, 22), t, Color(0.6, 0.6, 0.62))
	a.rect(0, 74, W, 16, Color("2a2224"))
	a.rect(62, 62, 26, 6, Color("3a3a44"))
	a.rect(68, 68, 14, 8, Color("2a2a34"))
	a.rect(66, 60, 16, 2, Color("ff9a3a"))
	var swing := sin(t * 5.0)
	var arm := PI * 0.85 - (swing * 0.5 + 0.5) * 1.3
	EraKit.figure(a, Vector2(98, 84), col.darkened(0.35), 3.0, Vector2(arm, 0.3))
	var grip := EraKit.hand(Vector2(98, 84), 3.0, arm, 0)
	var out := Vector2(-sin(arm), cos(arm))
	a.line(grip, grip + out * 7.0, Palette.ART["wood"], 1.0)
	a.rect(grip.x + out.x * 7.0 - 2, grip.y + out.y * 7.0 - 2, 5, 4, Palette.SPACE["steel"][1])
	if swing > 0.85:
		EraKit.sparks(a, Vector2(74, 60), t * 3.0, 18, Palette.GOLD)
	EraKit.sparks(a, Vector2(74, 60), t, 6, Color("ff9a3a"))
	CutsceneEraDetail.forge_front(a, t)


static func _cockpit(a: EventArt.Art, t: float, col: Color) -> void:
	CutsceneArt.sky(a, Palette.ART["day"], 0, H)
	CutsceneEraDetail.fields(a, t)
	for k in 6:
		EraKit.cloud(a, Vector2(fmod(W + 30.0 - t * (60.0 + k * 20.0) + k * 40.0, W + 60.0) - 30.0, 14 + k * 11), 4.0 + k % 3, Color(1, 1, 1, 0.9))
	for k in 10:
		var y := (k * 13) % H
		var x := fmod(W - t * 140.0 - k * 37.0, W + 40.0)
		a.rect(x, y, 12, 1, Color(1, 1, 1, 0.35))
	EraKit.figure(a, Vector2(60, 90), Color("6a4a32"), 4.0, Vector2(0.4, -1.4))
	a.rect(0, 64, W, 26, col.darkened(0.25))
	a.rect(0, 62, W, 3, col.darkened(0.5))
	a.rect(20, 52, 80, 12, Color("5a3a22"))
	a.rect(22, 50, 76, 3, Color("7a5232"))
	a.rect(54, 38, 12, 4, Color("3a2418"))
	a.rect(55, 41, 4, 3, Color("9fe3ff"))
	a.rect(61, 41, 4, 3, Color("9fe3ff"))
	a.rect(56, 41, 1, 1, Color.WHITE)
	for k in 12:
		var wave := roundf(sin(t * 12.0 - k * 0.7) * 2.0)
		a.rect(52 - k * 3, 50 + wave, 3, 3, Palette.DANGER if k % 2 == 0 else Palette.DANGER.darkened(0.2))
	a.disc(Vector2(136, 46), 18, Color(0.85, 0.85, 0.9, 0.18))
	a.rect(134, 26, 4, 40, Color(0.3, 0.3, 0.35, 0.5) if int(t * 30.0) % 2 == 0 else Color(0.3, 0.3, 0.35, 0.2))
	a.disc(Vector2(136, 46), 3, Color("3a3a48"))
	CutsceneEraDetail.cockpit_front(a, t, col)


static func _control(a: EventArt.Art, t: float, col: Color) -> void:
	_wall(a, Color("0e1220"), Color("1a2030"))
	CutsceneEraDetail.control_wall(a, t)
	a.rect(40, 8, 80, 40, Palette.SPACE["steel"][0])
	CutsceneArt.sky(a, Palette.ART["dusk"], 10, 46)
	a.rect(0, 8, 40, 40, Color("141a28"))
	a.rect(120, 8, 40, 40, Color("141a28"))
	var fire := t > 3.3
	var lift := maxf(0.0, t - 3.3) * 10.0
	a.rect(60, 40, 40, 6, Color("2a2a30"))
	a.rect(70, 18, 2, 22, Palette.SPACE["steel"][1])
	a.rect(77, 18 - lift, 6, 20, Color.WHITE)
	a.rect(78, 14 - lift, 4, 4, col)
	if fire:
		EraKit.glow(a, Vector2(80, 40 - lift), 16.0, Color(1.0, 0.6, 0.2))
		a.rect(78, 38 - lift, 4, 6 + lift, Palette.GOLD)
	a.rect(58, 8, 2, 40, Palette.SPACE["steel"][1])
	a.rect(100, 8, 2, 40, Palette.SPACE["steel"][1])
	for side in 2:
		var px := 6 + side * 124
		a.rect(px, 12, 30, 24, Color("05070d"))
		a.rect(px, 12, 30, 1, Palette.SPACE["steel"][2])
		for k in 5:
			var h := 3.0 + absf(sin(t * 3.0 + k + side)) * 10.0
			a.rect(px + 3 + k * 5, 34 - h, 3, h, Palette.GOOD if side == 0 else Color("7fd6ff"))
	var count: String = ["3", "2", "1", "0"][clampi(int(t / 1.1), 0, 3)]
	a.rect(64, 50, 32, 20, Color("05070d"))
	PixelFont.write(a, count, Vector2i(80 - PixelFont.width(count, 3) / 2, 50), 3, Palette.GOLD if fire else Palette.DANGER)
	for k in 4:
		var at := Vector2(12 + k * 24 + (64 if k > 1 else 0), 86)
		a.rect(at.x - 7, at.y - 17, 14, 13, EraKit.LINE)
		a.rect(at.x - 6, at.y - 16, 12, 12, Color("2a3450"))
		a.rect(at.x + 2, at.y - 16, 4, 12, Color("1e2640"))
		a.rect(at.x - 5, at.y - 24, 10, 9, EraKit.LINE)
		a.rect(at.x - 4, at.y - 23, 8, 7, Palette.ART["bark"].darkened(0.2))
		a.rect(at.x - 5, at.y - 21, 1, 4, Color("3a3a48"))
		a.rect(at.x + 4, at.y - 21, 1, 4, Color("3a3a48"))
		a.rect(at.x - 4, at.y - 24, 9, 1, Color("3a3a48"))
	a.rect(0, 72, W, 18, Color("2a3040"))
	a.rect(0, 72, W, 1, Color("4a5468"))
	for k in 16:
		var on := int(t * 4.0 + k * 3) % 3 != 0
		a.rect(4 + k * 10, 75, 3, 2, (Palette.GOOD if k % 2 else Color("7fd6ff")) if on else Color("1a1a24"))
	CutsceneEraDetail.control_desk(a, t)
	if fire:
		a.rect(0, 0, W, H, Color(1.0, 0.7, 0.3, 0.08))


static func _spacewalk(a: EventArt.Art, t: float, col: Color) -> void:
	CutsceneArt.sky(a, Palette.SPACE["sky"], 0, H)
	CutsceneArt.stars(a, t, 50, H)
	CutsceneEraFar.earth(a, Vector2(80 - t * 2.0, 222), 156.0, t)
	EraProps.module(a, Rect2(0, 0, 24, 38), col)
	EraProps.panel(a, Rect2(26, 4, 22, 10))
	a.rect(24, 8, 2, 2, Palette.SPACE["steel"][1])
	a.rect(18, 30, 6, 6, col)
	var float_y := sin(t * 1.2) * 3.0
	var me := Vector2(84, 58 + float_y)
	a.line(Vector2(24, 32), me + Vector2(-6, -18), Color("e4e8f2"), 1.0)
	EraKit.figure(a, me, Color("eef1fb"), 3.0, Vector2(2.3, 1.0 + sin(t) * 0.3))
	CutsceneEraDetail.suit(a, me, 3.0, col)
	CutsceneEraDetail.helmet(a, me + Vector2(0, -33), t)
	a.rect(me.x + 14, me.y - 21, 3, 6, Color("c8ccd8"))


static func _flag(a: EventArt.Art, t: float, col: Color) -> void:
	CutsceneArt.sky(a, Palette.SPACE["sky"], 0, 60)
	CutsceneArt.stars(a, t, 40, 50)
	var rise := 46.0 - minf(t, 4.0) * 3.0
	CutsceneEraFar.earth(a, Vector2(118, rise), 13.0, t)
	a.rect(0, 52, W, 38, Palette.SPACE["moon"][2])
	EraKit.hills(a, 54, 3.0, 0.05, 0.0, Palette.SPACE["moon"][3])
	for k in 5:
		a.disc(Vector2(12 + k * 34, 70 + (k % 2) * 8), 4 + k % 3, Palette.SPACE["moon"][1])
	CutsceneEraDetail.lander(a, Vector2(30, 68))
	for k in 4:
		a.rect(26 + k * 4, 80, 3, 2, Palette.SPACE["moon"][0])
		a.rect(26 + k * 4, 83, 3, 1, Palette.SPACE["moon"][0])
	var drop := CutsceneArt.smooth(t / 1.5)
	var base := Vector2(66, 56 + drop * 18.0)
	a.rect(base.x, base.y - 34, 1, 34, Color("e4e8f2"))
	var open := CutsceneArt.smooth((t - 1.4) / 1.2)
	for k in roundi(16 * open):
		var wave := roundi(sin(k * 0.4) * 0.6)
		a.rect(base.x + 1 + k, base.y - 34 + wave, 1, 10, col if k < 15 else col.darkened(0.3))
		a.rect(base.x + 1 + k, base.y - 30 + wave, 1, 2, Color.WHITE)
		a.rect(base.x + 1 + k, base.y - 34 + wave, 1, 1, col.lightened(0.3))
	if open > 0.9:
		a.disc(Vector2(base.x + 5, base.y - 31), 2, Palette.GOLD)
	EraKit.figure(a, Vector2(92, 86), Color("eef1fb"), 3.0, Vector2(0.3, -1.3))
	CutsceneEraDetail.suit(a, Vector2(92, 86), 3.0, col)
	CutsceneEraDetail.helmet(a, Vector2(92, 53), t)


static func _sprout(a: EventArt.Art, t: float, col: Color) -> void:
	CutsceneArt.sky(a, Palette.ART["mars"], 0, H)
	for k in 18:
		var ph := fmod(t * 0.7 + k * 0.06, 1.0)
		a.rect(fmod(k * 41.0 + ph * 120.0, W), (k * 13) % 60, 4, 1, Color(0.95, 0.6, 0.4, 0.5))
	CutsceneEraDetail.greenhouse(a, t)
	for x in range(0, W, 32):
		a.rect(x, 0, 2, H, Palette.SPACE["steel"][1])
	a.rect(0, 20, W, 2, Palette.SPACE["steel"][1])
	a.rect(0, 0, W, H, Color(0.7, 0.95, 0.85, 0.1))
	a.rect(0, 70, W, 20, Color("3a2a1a"))
	a.rect(20, 66, 120, 6, Color("5a3a22"))
	for k in 8:
		a.rect(24 + k * 15, 64, 6, 2, Color("6a4a2a"))
	var grow := clampf(t / 3.5, 0.0, 1.0)
	var stem := 2.0 + grow * 16.0
	var root := Vector2(80, 66)
	a.rect(root.x, root.y - stem, 1, stem, Palette.TREE["spring"][1])
	if grow > 0.3:
		a.rect(root.x - 4, root.y - stem * 0.6, 4, 2, Palette.TREE["spring"][1])
		a.rect(root.x + 1, root.y - stem * 0.8, 4, 2, Palette.TREE["spring"][0])
	if grow > 0.8:
		a.disc(root + Vector2(0, -stem - 2), 2, Color("ff9fd0"))
		a.rect(root.x, root.y - stem - 2, 1, 1, Palette.GOLD)
	EraKit.figure(a, Vector2(112, 88), Color("e4e8f2"), 3.0, Vector2(0.2, -1.9))
	a.rect(98, 56, 8, 5, Palette.SPACE["steel"][2])
	a.rect(94, 57, 4, 1, Palette.SPACE["steel"][2])
	for k in 5:
		var fall := fmod(t * 3.0 + k * 0.2, 1.0)
		a.rect(93 - fall * 10.0, 58 + fall * 8.0, 1, 1, Color("9fe3ff"))
	a.rect(110, 70, 6, 2, col)


static func _bridge(a: EventArt.Art, t: float, col: Color) -> void:
	_wall(a, Color("0a0c18"), Color("141a2c"))
	var scr := Rect2(16, 6, 128, 50)
	a.rect(scr.position.x - 2, scr.position.y - 2, scr.size.x + 4, scr.size.y + 4, Palette.SPACE["steel"][0])
	a.rect(scr.position.x, scr.position.y, scr.size.x, scr.size.y, Color("05060f"))
	var c := scr.get_center()
	for k in 40:
		var ang := k * 2.399
		var ph := fmod(t * 0.8 + k * 0.025, 1.0)
		var d := Vector2(cos(ang) * 60.0, sin(ang) * 24.0)
		a.line(c + d * ph * ph, c + d * minf(1.0, ph * ph * 1.4 + 0.02), Color(0.8, 0.9, 1.0, ph), 1.0)
	EraKit.glow(a, c, 10.0, Color("9fb8ff"))
	CutsceneEraDetail.bridge(a, t)
	a.rect(0, 68, W, 22, Palette.SPACE["steel"][0])
	a.rect(0, 68, W, 1, Palette.SPACE["steel"][2])
	for k in 14:
		var on := int(t * 5.0 + k) % 4 != 0
		a.rect(6 + k * 11, 72, 4, 2, (Color("7fd6ff") if k % 3 else Palette.GOLD) if on else Color("1a1a24"))
	for side in 2:
		EraKit.figure(a, Vector2(26 + side * 108, 84), Color("2a3048"), 2.0, Vector2(0.5, -0.5))
	var hc := Vector2(80, 62)
	for k in 24:
		var ang := k * 0.5 + t * 0.8
		var r := k * 0.35
		a.rect(hc.x + cos(ang) * r, hc.y + sin(ang) * r * 0.4, 1, 1, Color(0.5, 0.8, 1.0, 0.8))
	EraKit.figure(a, Vector2(80, 98), col.darkened(0.4), 3.0, Vector2(0.15, -0.15))


static func _ascend(a: EventArt.Art, t: float, col: Color) -> void:
	for y in H:
		a.rect(0, y, W, 1, Color("2a1050").lerp(Color("ffe08a"), clampf(1.0 - float(y) / H, 0.0, 1.0) * 0.8))
	var c := Vector2(80, 10)
	EraKit.glow(a, c, 40.0, Color.WHITE)
	for k in 5:
		a.ring(c, 14.0 + k * 9.0 + fmod(t * 8.0, 9.0), Color(1.0, 0.95, 0.7, 0.3 - k * 0.05))
	EraKit.rays(a, c, 9, 100.0, Color(1.0, 0.95, 0.8))
	CutsceneEraDetail.temple(a, t)
	var lift := CutsceneArt.smooth(t / 4.5) * 22.0
	var me := Vector2(80, 82 - lift)
	EraKit.figure(a, me, col.lightened(0.35), 3.0, Vector2(2.2, 2.2))
	EraKit.glow(a, me + Vector2(0, -20), 16.0, Palette.GOLD)
	for k in 40:
		var ph := fmod(t * 0.5 + k * 0.025, 1.0)
		var p := me + Vector2(sin(k * 1.7) * 10.0 * (1.0 - ph), -ph * 70.0 + 4.0)
		a.rect(p.x, p.y, 1, 1, Color(1.0, 0.95, 0.7, 1.0 - ph))
	a.rect(0, 84, W, 6, Color(1.0, 0.9, 0.6, 0.5))
	for k in 8:
		EraKit.figure(a, Vector2(8 + k * 20 + (8 if k > 3 else 0), 94), col.darkened(0.3), 2.0, Vector2(2.0, 2.0))
