@tool
class_name CutsceneWake
extends RefCounted

const W := 160
const H := 90
const WALL := Color("dfe7ee")
const LINE := Color("1a1626")


static func play(a: EventArt.Art, t: float, season: int) -> void:
	if t < 3.5:
		_eyes(a, t)
	elif t < 9.0:
		_ward(a, t, season)
	elif t < 12.5:
		_face(a, t)
	else:
		_door(a, t, season)


static func _eyes(a: EventArt.Art, t: float) -> void:
	a.rect(0, 0, W, H, Color("c9d3dc"))
	for x in range(0, W, 20):
		a.rect(x, 0, 1, H, Color("b7c4cf"))
	for y in range(0, H, 20):
		a.rect(0, y, W, 1, Color("b7c4cf"))
	EraKit.glow(a, Vector2(80, 30), 34.0, Color(1, 1, 0.9, 0.5))
	a.rect(59, 27, 42, 6, Color("9aa6b2"))
	a.rect(60, 28, 40, 4, Color.WHITE)
	EraKit.rays(a, Vector2(80, 30), 9, 60.0, Color(1, 1, 0.9))
	var blink := absf(sin(t * 1.8))
	var lid := lerpf(H * 0.5, 6.0, CutsceneArt.smooth(t / 3.0) * blink)
	a.rect(0, 0, W, lid, Color.BLACK)
	a.rect(0, H - lid, W, lid, Color.BLACK)
	for x in range(0, W, 2):
		if EventArt.dith(x, int(lid)) > 0.4:
			a.rect(x, lid, 2, 1, Color.BLACK)
			a.rect(x, H - lid - 1, 2, 1, Color.BLACK)


static func _ward(a: EventArt.Art, t: float, season: int) -> void:
	CutsceneArt.sky(a, [Color("c8d2dc"), Color("d8e0e8"), WALL], 0, 44)
	a.rect(0, 43, W, 1, LINE)
	a.rect(0, 44, W, 18, Color("b7c4cf"))
	a.rect(0, 44, W, 1, Color("cfd9e2"))
	for x in range(0, W, 12):
		a.rect(x, 45, 1, 17, Color("a6b4c1"))
		a.rect(x + 1, 45, 1, 17, Color("c3cfd9"))
	a.rect(0, 62, W, 28, Color("8d9aa5"))
	a.rect(0, 62, W, 1, LINE)
	for x in range(0, W, 14):
		a.rect(x, 63, 1, 27, Color("7b8893"))
	for y in range(66, H, 6):
		a.rect(0, y, W, 1, Color(0, 0, 0, 0.05))
	_window(a, t, season)
	var sway := sin(t * 1.2) * 2.0
	a.rect(72, 0, 1, 12, LINE)
	EraKit.glow(a, Vector2(72 + sway, 16), 16.0, Color(1, 1, 0.85, 0.2))
	a.rect(67 + sway, 12, 11, 5, LINE)
	a.rect(68 + sway, 13, 9, 3, Color("f4f6ff"))
	a.rect(69 + sway, 16, 7, 1, Color(1, 1, 0.85))
	EraKit.shadow(a, Vector2(78, 77), 80.0)
	for x in [42, 112]:
		a.rect(x - 1, 63, 4, 14, LINE)
		a.rect(x, 63, 2, 14, Palette.SPACE["steel"][1])
	a.rect(39, 53, 78, 12, LINE)
	a.rect(40, 54, 76, 7, Color.WHITE)
	a.rect(40, 61, 76, 3, Color("9fb0bf"))
	a.rect(40, 54, 76, 1, Color("f8fbff"))
	a.rect(37, 44, 4, 21, LINE)
	a.rect(38, 45, 2, 19, Palette.SPACE["steel"][1])
	var sit := CutsceneArt.smooth((t - 6.5) / 1.5)
	a.rect(43, 49, 16, 7, LINE)
	a.rect(44, 50, 14, 5, Color("f4f6ff"))
	a.rect(44, 53, 14, 2, Color("d0d8e4"))
	var patient := HospitalFolk.patient()
	patient["sleep"] = t < 5.0
	if sit < 0.5:
		a.rect(57, 49, 30, 7, LINE)
		a.rect(58, 50, 28, 5, HospitalFolk.GOWN[1])
		Folk.head(a, 52, 1.0, 55, patient, t)
	else:
		patient["smile"] = false
		Folk.figure(a, 60, 64 + roundf((1.0 - sit) * 6.0), 1.0, patient, 0.0, "sit", t)
	a.rect(61, 54, 54, 8, LINE)
	a.rect(62, 55, 52, 6, Color("c8d8f0"))
	a.rect(62, 55, 52, 1, Color("e0ecff"))
	for k in 6:
		a.rect(66 + k * 8, 56, 1, 5, Color("a8bcd8"))
	if sit < 0.5:
		a.rect(64, 53, 20, 2, Color("c8d8f0"))
	_monitor(a, t, sit)


static func _window(a: EventArt.Art, t: float, season: int) -> void:
	a.rect(13, 9, 42, 30, LINE)
	a.rect(14, 10, 40, 28, Color.WHITE)
	a.rect(16, 12, 36, 8, Color("0b0d24"))
	a.rect(16, 20, 36, 8, Color("1a1e48"))
	a.rect(16, 28, 36, 8, Color("2a2a5a"))
	for x in range(16, 52, 2):
		a.rect(x, 20, 1, 1, Color("0b0d24"))
		a.rect(x + 1, 28, 1, 1, Color("1a1e48"))
	a.rect(13, 9, 42, 1, LINE)
	a.rect(13, 9, 1, 30, LINE)
	a.rect(54, 9, 1, 30, LINE)
	a.rect(14, 10, 2, 28, Color.WHITE)
	a.rect(52, 10, 2, 28, Color.WHITE)
	a.rect(14, 10, 40, 2, Color.WHITE)
	for k in 8:
		var on := sin(t * 2.0 + k * 1.3) > -0.3
		a.rect(18 + (k * 7) % 32, 14 + (k * 5) % 8, 1, 1, Color(1, 1, 1, 0.9 if on else 0.3))
	var style: Dictionary = Palette.CITY[season]
	for k in 6:
		var h := 6.0 + (k * 5) % 7
		EraKit.building(a, Rect2(17 + k * 6, 36 - h, 5, h), style["wall"][0].darkened(0.55), style["roof"].darkened(0.4), t * 0.3 + k)
	a.rect(33, 10, 2, 28, Color.WHITE)
	a.rect(14, 36, 40, 2, Color.WHITE)
	a.rect(12, 38, 44, 2, LINE)
	a.rect(12, 38, 44, 1, Color("f8fbff"))


static func _monitor(a: EventArt.Art, t: float, sit: float) -> void:
	EraKit.glow(a, Vector2(134, 23), 14.0, Color(Palette.GOOD, 0.12))
	a.rect(121, 13, 26, 20, LINE)
	a.rect(122, 14, 24, 18, Palette.SPACE["steel"][1])
	a.rect(123, 15, 22, 16, Color("0e1a14"))
	var beat := fmod(t * (1.1 + sit * 0.6), 1.0)
	for k in 20:
		var spike := absf(k / 20.0 - beat) < 0.05
		a.rect(124 + k, 24 - (5.0 if spike else 0.0), 1, 1 + (5 if spike else 0), Palette.GOOD)
	a.rect(124, 17, 6, 1, Color(Palette.GOOD, 0.6))
	a.rect(138, 17, 5, 1, Color(Palette.DANGER, 0.7))
	a.rect(131, 33, 4, 31, LINE)
	a.rect(132, 33, 2, 31, Palette.SPACE["steel"][2])
	a.rect(145, 10, 3, 54, LINE)
	a.rect(146, 10, 1, 54, Palette.SPACE["steel"][2])
	a.rect(141, 7, 11, 11, LINE)
	a.rect(142, 8, 9, 9, Color(Palette.SPACE["lab"], 0.6))
	a.rect(142, 8, 3, 9, Color(1, 1, 1, 0.3))
	var drop := fmod(t * 14.0, 16.0)
	a.rect(146, 18 + drop, 1, 1, Palette.SPACE["lab"])


static func _face(a: EventArt.Art, t: float) -> void:
	CutsceneArt.sky(a, [Color("c8d2dc"), WALL, Color("eef2f6")], 0, H)
	for x in range(0, W, 16):
		a.rect(x, 0, 1, H, Color("cfd9e2"))
	EraKit.glow(a, Vector2(30, 20), 40.0, Color(1, 1, 0.9, 0.15))
	var look := roundf(sin((t - 9.0) * 2.4) * 3.0)
	var c := Vector2(80, 48)
	var skin: Color = Palette.ART["skin"]
	a.rect(c.x - 16, c.y + 22, 32, 20, LINE)
	a.rect(c.x - 15, c.y + 23, 30, 20, HospitalFolk.GOWN[1])
	a.rect(c.x - 15, c.y + 23, 30, 2, HospitalFolk.GOWN[1].lightened(0.2))
	a.rect(c.x - 26, c.y - 12, 5, 12, LINE)
	a.rect(c.x + 21, c.y - 12, 5, 12, LINE)
	a.rect(c.x - 25, c.y - 10, 3, 8, skin.darkened(0.1))
	a.rect(c.x + 22, c.y - 10, 3, 8, skin.darkened(0.2))
	a.rect(c.x - 23, c.y - 25, 46, 50, LINE)
	a.rect(c.x - 22, c.y - 24, 44, 48, skin)
	a.rect(c.x + 10, c.y - 24, 12, 48, skin.darkened(0.08))
	a.rect(c.x - 22, c.y + 14, 44, 10, skin.darkened(0.1))
	a.rect(c.x - 20, c.y - 22, 3, 30, skin.lightened(0.08))
	a.rect(c.x - 25, c.y - 31, 50, 14, LINE)
	a.rect(c.x - 24, c.y - 30, 48, 12, HospitalFolk.HAIR)
	a.rect(c.x - 27, c.y - 23, 8, 18, LINE)
	a.rect(c.x - 26, c.y - 22, 6, 16, HospitalFolk.HAIR)
	a.rect(c.x - 6, c.y - 26, 8, 6, HospitalFolk.HAIR)
	for k in 6:
		a.rect(c.x - 20 + k * 7, c.y - 29 + (k % 2), 4, 1, HospitalFolk.HAIR.lightened(0.18))
	var blink := fmod(t, 1.7) < 0.12
	for side: float in [-1.0, 1.0]:
		var e := c + Vector2(side * 10.0, -4)
		if blink:
			a.rect(e.x - 5, e.y, 10, 2, LINE)
		else:
			a.rect(e.x - 6, e.y - 5, 12, 11, LINE)
			a.rect(e.x - 5, e.y - 4, 10, 9, Color.WHITE)
			a.rect(e.x - 5, e.y + 3, 10, 2, Color("dfe6f0"))
			a.rect(e.x - 2 + look, e.y - 2, 4, 6, Color("3a5a8a"))
			a.rect(e.x - 1 + look, e.y - 1, 2, 3, LINE)
			a.rect(e.x + look, e.y - 2, 1, 1, Color.WHITE)
		a.rect(e.x - 6, e.y - 8, 12, 2, HospitalFolk.HAIR)
	a.rect(c.x - 1, c.y + 2, 3, 5, skin.darkened(0.15))
	a.rect(c.x + 2, c.y + 4, 1, 3, skin.darkened(0.25))
	a.rect(c.x - 6, c.y + 11, 12, 3, LINE)
	a.rect(c.x - 5, c.y + 12, 10, 1, Color("b8706a"))
	a.rect(c.x - 18, c.y + 4, 6, 3, Color(1, 0.6, 0.6, 0.4))
	a.rect(c.x + 12, c.y + 4, 6, 3, Color(1, 0.6, 0.6, 0.4))
	var sweat := fmod((t - 9.0) * 8.0, 14.0)
	a.rect(c.x + 20, c.y - 14 + sweat, 2, 3, Palette.SPACE["lab"])
	a.rect(c.x + 20, c.y - 14 + sweat, 1, 1, Color.WHITE)
	if t > 10.5:
		PixelFont.write(a, "?", Vector2i(int(c.x) + 29, int(c.y) - 33), 2, LINE)
		PixelFont.write(a, "?", Vector2i(int(c.x) + 28, int(c.y) - 34), 2, Palette.INK)


static func _door(a: EventArt.Art, t: float, season: int) -> void:
	_ward(a, 9.0, season)
	var f := CutsceneArt.smooth((t - 12.5) / 1.2)
	a.rect(0, 0, W, H, Color(0, 0, 0, 0.15))
	var dx := 150.0
	a.rect(dx - 14, 16, 18, 46, LINE)
	a.rect(dx - 13, 17, 16, 45, Color(1, 0.96, 0.8, f))
	for y in range(62, 90, 2):
		var spread := (y - 62) * 0.8
		a.rect(dx - 13 - spread, y, 16 + spread, 2, Color(1, 0.96, 0.8, 0.35 * f))
	var walk := CutsceneArt.smooth((t - 13.2) / 2.0)
	if t > 13.0:
		HospitalFolk.nurse(a, dx - 5 - walk * 24.0, 62, t, -1.0, t * 9.0 if walk < 1.0 else 0.0)
