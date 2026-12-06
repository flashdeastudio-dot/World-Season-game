@tool
class_name HospitalFolk
extends RefCounted

const GOWN := [Color("5f86b8"), Color("8fb4de"), Color("c4dcf2")]
const HAIR := Color("3b2618")
const LINE := Color("1a1626")
const WHITE := [Color("9aa6b8"), Color("d9e0ea"), Color("ffffff")]


static func patient() -> Dictionary:
	var k := Folk.look(HAIR, "short", GOWN[1], Folk.SKIN.darkened(0.05))
	k["cut"] = "gown"
	k["shoes"] = WHITE[1]
	return k


static func boy(a: EventArt.Art, x: float, feet: float, face: float, walk: float, sit: bool) -> void:
	Folk.figure(a, x, feet, face, patient(), walk, "sit" if sit else ("walk" if walk != 0.0 else "stand"), Time.get_ticks_msec() * 0.001)


static func nurse(a: EventArt.Art, x: float, feet: float, t: float, turn: float = 0.0, step: float = 0.0) -> void:
	var k := Folk.look(Color("c27a3a"), "cap", WHITE[2], WHITE[2])
	k["cut"] = "dress"
	k["shoes"] = WHITE[1]
	k["reach"] = 1
	k["badge"] = Palette.CITY_COMMON["heal"]
	var face := turn if turn != 0.0 else (-1.0 if fmod(t, 8.0) < 5.0 else 1.0)
	var out := Folk.figure(a, x, feet, face, k, step, "walk" if step != 0.0 else "stand", t)
	Folk.box(a, x, face, -6, out["top"] + 2, 2, 7, Color("c27a3a"))
	var hand: Vector2 = out["hand"]
	a.rect(hand.x - 2 + face * 2, hand.y - 6, 5, 7, LINE)
	a.rect(hand.x - 1 + face * 2, hand.y - 5, 3, 5, Color("f4efe0"))
	a.rect(hand.x - 1 + face * 2, hand.y - 6, 3, 1, Palette.SPACE["steel"][1])
	if int(t * 4.0) % 3 == 0:
		a.rect(hand.x + face * 2, hand.y - 3, 1, 1, Palette.INK_SOFT)


static func doctor(a: EventArt.Art, x: float, feet: float, t: float, happy: bool) -> void:
	var k := Folk.look(Color("9a9a9a"), "bald", WHITE[2], Color("2c3a4c"))
	k["cut"] = "coat"
	k["under"] = Color("4a7a5a")
	k["glasses"] = true
	k["beard"] = true
	k["smile"] = happy
	k["legs"] = 10
	var face := -1.0
	var out := Folk.figure(a, x, feet, face, k, 0.0, "stand", t)
	var top: float = out["top"]
	a.rect(x - 2, top + 1, 1, 5, Palette.SPACE["steel"][2])
	a.rect(x + 1, top + 1, 1, 5, Palette.SPACE["steel"][2])
	a.rect(x - 1, top + 6, 2, 1, Palette.SPACE["steel"][2])
	a.disc(Vector2(x, top + 7), 1.0, Palette.SPACE["steel"][1])
	var hand: Vector2 = out["hand"]
	if happy:
		a.rect(hand.x - 3, hand.y - 4, 5, 5, LINE)
		a.rect(hand.x - 2, hand.y - 3, 3, 3, Color.WHITE)
		a.rect(hand.x - 2, hand.y - 3, 3, 1, Palette.ART["wood"])
		var steam := fmod(t * 6.0, 6.0)
		a.rect(hand.x - 1 + sin(t * 3.0), hand.y - 6 - steam, 1, 2, Color(1, 1, 1, 0.5 * (1.0 - steam / 6.0)))
	else:
		a.rect(hand.x - 1, hand.y - 1 + roundf(sin(t * 4.0)), 3, 2, Palette.GOLD)


static func old_man(a: EventArt.Art, x: float, feet: float, t: float) -> void:
	var steel: Array = Palette.SPACE["steel"]
	Folk.shadow(a, x, feet, 22.0)
	a.rect(x - 9, feet - 24, 3, 15, LINE)
	a.rect(x - 8, feet - 23, 1, 14, steel[1])
	a.rect(x - 10, feet - 25, 3, 2, LINE)
	var k := Folk.look(WHITE[2], "bald", Color("6b4a8c"), Color("4a3a5a"))
	k["glasses"] = true
	k["beard"] = true
	k["skin"] = Folk.SKIN.darkened(0.08)
	k["legs"] = 7
	Folk.figure(a, x, feet - 2, 1.0, k, 0.0, "sit", t + 0.7)
	a.rect(x - 4, feet - 10, 11, 4, LINE)
	a.rect(x - 3, feet - 9, 9, 2, Color("c8604a"))
	for k2 in 3:
		a.rect(x - 2 + k2 * 3, feet - 9, 1, 2, Color("f0dfc4"))
	a.disc(Vector2(x + 7, feet - 2), 1.5, LINE)
	var c := Vector2(x - 3, feet - 7)
	a.ring(c, 6.5, LINE)
	a.ring(c, 5.5, steel[1])
	for s in 4:
		var d := Vector2.from_angle(s * PI * 0.25 + 0.3) * 5.0
		a.line(c - d, c + d, Color(steel[2], 0.8), 1.0)
	a.disc(c, 1.0, LINE)
	if fmod(t, 6.0) < 0.8:
		PixelFont.write(a, "z", Vector2i(int(x) + 4, int(feet) - 36 - int(fmod(t, 6.0) * 4.0)), 1, WHITE[0])


static func cat(a: EventArt.Art, x: float, feet: float, face: float, t: float, moving: bool) -> void:
	var leg := roundf(sin(t * 12.0)) if moving else 0.0
	var fur := Color("2a2236")
	var lite := Color("4a3e5a")
	Folk.shadow(a, x, feet, 12.0)
	Folk.r(a, x, face, -6, feet - 7, 11, 6, LINE)
	Folk.r(a, x, face, -5, feet - 6, 9, 4, fur)
	Folk.r(a, x, face, -5, feet - 6, 9, 1, lite)
	for d: float in [-4.0, -2.0, 2.0, 3.0]:
		var off := leg if int(d) % 2 == 0 else -leg
		Folk.r(a, x, face, d + off, feet - 2, 1, 2, fur)
	Folk.r(a, x, face, 3, feet - 11, 6, 6, LINE)
	Folk.r(a, x, face, 4, feet - 10, 4, 4, fur)
	Folk.r(a, x, face, 4, feet - 12, 1, 2, fur)
	Folk.r(a, x, face, 7, feet - 12, 1, 2, fur)
	Folk.r(a, x, face, 4, feet - 10, 4, 1, lite)
	var blink := fmod(t, 4.3) < 0.15
	Folk.r(a, x, face, 6, feet - 9, 1, 1, fur if blink else Palette.SPACE["crystal"])
	Folk.r(a, x, face, 4, feet - 9, 1, 1, fur if blink else Palette.SPACE["crystal"])
	Folk.r(a, x, face, 8, feet - 7, 1, 1, Color("e88aa0"))
	var sway := roundf(sin(t * 3.0) * 1.5)
	Folk.r(a, x, face, -7, feet - 9 + sway, 2, 4, LINE)
	Folk.r(a, x, face, -7, feet - 8 + sway, 1, 3, fur)
	Folk.r(a, x, face, -8, feet - 10 + sway * 2.0, 1, 2, fur)


static func kid(a: EventArt.Art, x: float, feet: float, t: float, col: Color) -> void:
	var hop := roundf(absf(sin(t * 3.0)) * 2.0)
	var girl := col == Palette.PEOPLE[0]
	var k := Folk.look(Color("7a4a2a") if girl else HAIR, "tail" if girl else "short", col, Color("3a4a6a") if not girl else col.darkened(0.2))
	k["legs"] = 5
	k["torso"] = 7
	k["smile"] = true
	k["raise"] = 0.6 if hop > 1.0 else 0.0
	Folk.figure(a, x, feet - hop, 1.0 if girl else -1.0, k, 0.0, "stand", t)
