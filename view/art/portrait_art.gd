@tool
class_name PortraitArt
extends RefCounted

const SIZE := Vector2(24, 28)
const SKINS := [Color("f0d0b0"), Color("e0b48c"), Color("c08a60"), Color("8a5a3a")]
const HAIRS := [Color("2a1a14"), Color("5a3a22"), Color("c8a050"), Color("9a3a1a"), Color("e8e0d0")]
const LINE := Color("1a1626")


static func draw(a: EventArt.Art, at: Vector2, leader: Dictionary, season: int, era: int) -> void:
	var seed_value := absi(int(leader.get("face", 7)))
	var age := int(leader.get("age", 30))
	var deep: Color = Palette.DEEP_SEASON[season]
	var col: Color = Palette.PEOPLE[season]
	for y in int(SIZE.y):
		a.rect(at.x, at.y + y, SIZE.x, 1, deep.lerp(deep.lightened(0.25), float(y) / SIZE.y))
	var skin: Color = SKINS[seed_value % SKINS.size()]
	var hair: Color = HAIRS[(seed_value / 4) % (HAIRS.size() - 1)]
	if age >= 58:
		hair = HAIRS[4]
	elif age >= 48:
		hair = hair.lerp(HAIRS[4], 0.45)
	var style := (seed_value / 16) % 4
	_body(a, at, col, era)
	a.rect(at.x + 10, at.y + 18, 4, 3, skin.darkened(0.12))
	if style == 1:
		a.rect(at.x + 5, at.y + 7, 14, 13, hair.darkened(0.1))
	a.rect(at.x + 6, at.y + 6, 12, 14, LINE)
	a.rect(at.x + 7, at.y + 5, 10, 16, LINE)
	a.rect(at.x + 7, at.y + 6, 10, 14, skin)
	a.rect(at.x + 14, at.y + 6, 3, 14, skin.darkened(0.1))
	a.rect(at.x + 9, at.y + 12, 2, 1, LINE)
	a.rect(at.x + 13, at.y + 12, 2, 1, LINE)
	a.rect(at.x + 9, at.y + 12, 1, 1, Color.WHITE)
	a.rect(at.x + 13, at.y + 12, 1, 1, Color.WHITE)
	a.rect(at.x + 9, at.y + 10, 2, 1, hair.darkened(0.2))
	a.rect(at.x + 13, at.y + 10, 2, 1, hair.darkened(0.2))
	a.rect(at.x + 12, at.y + 13, 1, 3, skin.darkened(0.2))
	a.rect(at.x + 10, at.y + 17, 4, 1, skin.darkened(0.4))
	a.rect(at.x + 8, at.y + 15, 1, 1, Color("e8907a"))
	a.rect(at.x + 15, at.y + 15, 1, 1, Color("e8907a"))
	if age >= 45:
		a.rect(at.x + 9, at.y + 14, 2, 1, skin.darkened(0.18))
		a.rect(at.x + 13, at.y + 14, 2, 1, skin.darkened(0.18))
		a.rect(at.x + 10, at.y + 8, 4, 1, skin.darkened(0.1))
	_hair(a, at, hair, style)
	if seed_value % 3 == 0:
		a.rect(at.x + 8, at.y + 16, 8, 4, hair)
		a.rect(at.x + 10, at.y + 17, 4, 1, skin.darkened(0.4))
		a.rect(at.x + 9, at.y + 20, 6, 1, hair.darkened(0.2))
	_hat(a, at, era, col)
	a.rect(at.x, at.y, SIZE.x, 1, col)
	a.rect(at.x, at.y + SIZE.y - 1, SIZE.x, 1, col)
	a.rect(at.x, at.y, 1, SIZE.y, col)
	a.rect(at.x + SIZE.x - 1, at.y, 1, SIZE.y, col)


static func _body(a: EventArt.Art, at: Vector2, col: Color, era: int) -> void:
	a.rect(at.x + 2, at.y + 20, 20, 8, LINE)
	a.rect(at.x + 3, at.y + 21, 18, 7, col.darkened(0.25))
	a.rect(at.x + 14, at.y + 21, 7, 7, col.darkened(0.4))
	a.rect(at.x + 9, at.y + 21, 6, 2, Color("f4f0e0") if era < 5 else col.lightened(0.3))
	if era >= 1 and era < 5:
		a.rect(at.x + 4, at.y + 21, 4, 2, Palette.GOLD.darkened(0.2))
		a.rect(at.x + 16, at.y + 21, 4, 2, Palette.GOLD.darkened(0.2))
	if era >= 5:
		a.rect(at.x + 5, at.y + 24, 14, 1, Color("7fd6ff"))
	a.rect(at.x + 11, at.y + 24, 2, 2, Palette.GOLD)


static func _hair(a: EventArt.Art, at: Vector2, hair: Color, style: int) -> void:
	match style:
		0:
			a.rect(at.x + 7, at.y + 5, 10, 3, hair)
			a.rect(at.x + 7, at.y + 8, 2, 3, hair)
		1:
			a.rect(at.x + 6, at.y + 4, 12, 4, hair)
			a.rect(at.x + 6, at.y + 8, 2, 11, hair)
			a.rect(at.x + 16, at.y + 8, 2, 11, hair)
		2:
			a.rect(at.x + 8, at.y + 5, 8, 1, hair)
			a.rect(at.x + 7, at.y + 6, 1, 4, hair)
			a.rect(at.x + 16, at.y + 6, 1, 4, hair)
		_:
			a.rect(at.x + 7, at.y + 4, 10, 4, hair)
			a.rect(at.x + 17, at.y + 7, 2, 8, hair)
			a.rect(at.x + 18, at.y + 15, 1, 3, hair.darkened(0.2))
	a.rect(at.x + 9, at.y + 5, 3, 1, hair.lightened(0.25))


static func _hat(a: EventArt.Art, at: Vector2, era: int, col: Color) -> void:
	match clampi(era, 0, 9):
		0:
			a.rect(at.x + 6, at.y + 7, 12, 1, Color("c8642a"))
			a.rect(at.x + 17, at.y + 1, 1, 6, Color("f0ead8"))
			a.rect(at.x + 18, at.y + 2, 1, 3, col)
		1, 2:
			a.rect(at.x + 7, at.y + 3, 10, 3, Palette.GOLD.darkened(0.15))
			for k in 4:
				a.rect(at.x + 7 + k * 3, at.y + 1, 1, 2, Palette.GOLD)
			a.rect(at.x + 11, at.y + 4, 2, 1, Palette.DANGER)
		3, 4:
			a.rect(at.x + 6, at.y + 3, 12, 3, col.darkened(0.5))
			a.rect(at.x + 5, at.y + 6, 9, 1, LINE)
			a.rect(at.x + 11, at.y + 4, 2, 1, Palette.GOLD)
		5, 6, 7:
			a.rect(at.x + 6, at.y + 9, 1, 6, Color("4a5468"))
			a.rect(at.x + 4, at.y + 13, 3, 3, Color("4a5468"))
			a.rect(at.x + 7, at.y + 11, 10, 1, Color("7fd6ff"))
		8:
			a.rect(at.x + 7, at.y + 11, 10, 2, Color(0.5, 0.8, 1.0, 0.6))
			a.rect(at.x + 7, at.y + 11, 10, 1, Color.WHITE)
		9:
			a.rect(at.x + 7, at.y + 1, 10, 1, Palette.GOLD.lightened(0.3))
			a.rect(at.x + 6, at.y + 2, 1, 1, Palette.GOLD)
			a.rect(at.x + 17, at.y + 2, 1, 1, Palette.GOLD)
