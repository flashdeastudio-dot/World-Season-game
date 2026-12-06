@tool
class_name Folk
extends RefCounted

const LINE := Color("1a1626")
const SKIN := Color("e8c39e")
const LIPS := Color("b8706a")
const BLUSH := Color(1.0, 0.55, 0.55, 0.45)


static func look(hair: Color, style: String, top: Color, bottom: Color) -> Dictionary:
	return {"skin": SKIN, "hair": hair, "style": style, "top": top, "bottom": bottom, "shoes": Color("3a3040"), "legs": 9, "torso": 10}


static func r(a: EventArt.Art, x: float, face: float, dx: float, y: float, w: float, h: float, col: Color) -> void:
	a.rect(x + (dx if face > 0.0 else -dx - w), y, w, h, col)


static func box(a: EventArt.Art, x: float, face: float, dx: float, y: float, w: float, h: float, col: Color) -> void:
	r(a, x, face, dx - 1, y - 1, w + 2, h + 2, LINE)
	r(a, x, face, dx, y, w, h, col)
	r(a, x, face, dx, y, 1, h, col.darkened(0.2))
	if w > 2:
		r(a, x, face, dx + w - 1, y, 1, h, col.lightened(0.12))


static func shadow(a: EventArt.Art, x: float, feet: float, w: float) -> void:
	a.rect(x - w * 0.5, feet, w, 1, Color(0, 0, 0, 0.25))
	a.rect(x - w * 0.35, feet + 1, w * 0.7, 1, Color(0, 0, 0, 0.12))


static func figure(a: EventArt.Art, x: float, feet: float, face: float, k: Dictionary, step: float, pose: String, t: float) -> Dictionary:
	var legs: int = k.get("legs", 9)
	var torso: int = k.get("torso", 10)
	var walking := pose == "walk"
	var swing := roundf(sin(step) * 2.0) if walking else 0.0
	var bob := roundf(absf(sin(step))) if walking else 0.0
	var hip := feet - legs - bob
	var top := hip - torso
	var skin: Color = k.get("skin", SKIN)
	var shirt: Color = k["top"]
	shadow(a, x, feet, 12.0)
	if pose == "sit":
		_sit_legs(a, x, face, feet, hip, k)
	else:
		_leg(a, x, face, -3 + swing, hip, feet - (1 if swing > 0.0 else 0), k, 0.2)
	_arm(a, x, face, -1 - swing * 0.5, top + 1, torso - 1, shirt.darkened(0.25), skin.darkened(0.15), k)
	if pose != "sit":
		_leg(a, x, face, -swing, hip, feet - (1 if swing < 0.0 else 0), k, 0.0)
	_torso(a, x, face, top, hip, legs, k)
	var hand := _arm(a, x, face, 0 + swing * 0.5 + float(k.get("reach", 0)), top + 1, torso - 1, shirt.darkened(0.05), skin, k)
	r(a, x, face, -1, top - 1, 3, 1, skin.darkened(0.2))
	head(a, x, face, top - 1, k, t)
	return {"hand": hand, "head": Vector2(x, top - 1), "top": top, "hip": hip}


static func _leg(a: EventArt.Art, x: float, face: float, dx: float, hip: float, foot: float, k: Dictionary, dark: float) -> void:
	var col: Color = k["bottom"]
	box(a, x, face, dx, hip, 3, foot - hip - 1, col.darkened(dark))
	r(a, x, face, dx, foot - 2, 4, 2, Color(k["shoes"]).darkened(dark))
	r(a, x, face, dx + 3, foot - 2, 1, 1, LINE)


static func _sit_legs(a: EventArt.Art, x: float, face: float, feet: float, hip: float, k: Dictionary) -> void:
	var col: Color = k["bottom"]
	box(a, x, face, -3, hip, 9, 3, col)
	box(a, x, face, 4, hip + 3, 3, feet - hip - 5, col.darkened(0.1))
	r(a, x, face, 4, feet - 2, 4, 2, k["shoes"])


static func _arm(a: EventArt.Art, x: float, face: float, dx: float, y: float, h: float, col: Color, skin: Color, k: Dictionary) -> Vector2:
	var raise: float = k.get("raise", 0.0)
	if raise > 0.0:
		var side := -6.0 if dx < 0.0 else 4.0
		box(a, x, face, side, y - h * raise, 2, h, col)
		r(a, x, face, side, y - h * raise - 2, 2, 2, skin)
		return Vector2(x + side * face, y - h * raise - 2)
	box(a, x, face, dx, y, 2, h - 2, col)
	r(a, x, face, dx, y + h - 2, 2, 2, skin)
	return Vector2(x + (dx + 1) * face, y + h - 1)


static func _torso(a: EventArt.Art, x: float, face: float, top: float, hip: float, legs: int, k: Dictionary) -> void:
	var col: Color = k["top"]
	var low := hip
	var wide := 8.0
	match k.get("cut", ""):
		"dress":
			low = hip + legs * 0.5
		"coat":
			low = hip + legs * 0.4
		"gown":
			low = hip + 3
	box(a, x, face, -4, top, wide, low - top, col)
	r(a, x, face, -3, top, wide - 2, 1, col.lightened(0.2))
	if k.get("cut", "") == "dress":
		r(a, x, face, -5, low - 3, wide + 2, 3, col)
		r(a, x, face, -5, low - 1, wide + 2, 1, col.darkened(0.2))
		a.rect(x - 6, low - 3, 1, 3, LINE)
		a.rect(x + 5, low - 3, 1, 3, LINE)
	if k.get("cut", "") == "coat":
		r(a, x, face, 0, top, 2, hip - top, k.get("under", Color("4a7a5a")))
		r(a, x, face, 1, top + 1, 1, hip - top - 3, Color(k.get("under", Color("4a7a5a"))).darkened(0.3))
		r(a, x, face, -1, top + 1, 1, low - top - 1, col.darkened(0.15))
	if k.get("cut", "") == "gown":
		for yy in range(int(top) + 3, int(low), 3):
			r(a, x, face, -2, yy, 1, 1, col.darkened(0.2))
			r(a, x, face, 1, yy + 1, 1, 1, col.darkened(0.2))
	if k.get("cut", "") == "hoodie":
		r(a, x, face, -4, top - 1, 4, 3, col.darkened(0.15))
		r(a, x, face, 1, top + 2, 1, 4, Color.WHITE)
		r(a, x, face, -2, top + 5, 5, 2, col.darkened(0.12))
	if k.has("badge"):
		r(a, x, face, 1, top + 2, 2, 2, k["badge"])


static func head(a: EventArt.Art, x: float, face: float, base: float, k: Dictionary, t: float) -> void:
	var skin: Color = k.get("skin", SKIN)
	var hair: Color = k["hair"]
	var style: String = k.get("style", "short")
	var y := base - 8
	if style == "long":
		box(a, x, face, -5, y + 1, 3, 9, hair)
	if style == "tail":
		box(a, x, face, -6, y + 2, 2, 6, hair)
	r(a, x, face, -5, y - 1, 10, 10, LINE)
	r(a, x, face, -4, y, 8, 8, skin)
	r(a, x, face, -4, y + 6, 8, 2, skin.darkened(0.08))
	r(a, x, face, 3, y + 2, 1, 4, skin.lightened(0.06))
	match style:
		"bald":
			r(a, x, face, -4, y + 2, 2, 3, hair)
			r(a, x, face, -1, y, 4, 1, skin.lightened(0.15))
		"bun":
			a.disc(Vector2(x - 4 * face, y), 2.5, LINE)
			a.disc(Vector2(x - 4 * face, y), 1.5, hair)
			r(a, x, face, -4, y, 8, 2, hair)
			r(a, x, face, -4, y, 3, 4, hair)
		_:
			r(a, x, face, -4, y, 8, 2, hair)
			r(a, x, face, -4, y, 3, 5, hair)
			r(a, x, face, 2, y + 2, 1, 1, hair)
			r(a, x, face, -2, y, 3, 1, hair.lightened(0.2))
	r(a, x, face, -2, y + 3, 1, 2, skin.darkened(0.2))
	var blink: bool = k.get("sleep", false) or fmod(t + x * 0.37, 3.7) < 0.12
	if k.get("glasses", false):
		r(a, x, face, -1, y + 3, 5, 1, Color(1, 1, 1, 0.75))
		r(a, x, face, -1, y + 3, 1, 2, LINE)
	r(a, x, face, 0, y + 3 + (1 if blink else 0), 1, 1 if blink else 2, LINE)
	r(a, x, face, 2, y + 3 + (1 if blink else 0), 1, 1 if blink else 2, LINE)
	r(a, x, face, 3, y + 5, 1, 1, skin.darkened(0.18))
	r(a, x, face, 1, y + 6, 2, 1, LIPS if not k.get("smile", false) else LIPS.darkened(0.2))
	if k.get("smile", false):
		r(a, x, face, 0, y + 5, 1, 1, LIPS.darkened(0.2))
	r(a, x, face, 1, y + 5, 1, 1, BLUSH)
	if k.get("beard", false):
		r(a, x, face, -1, y + 6, 5, 2, hair)
	if style == "cap":
		box(a, x, face, -4, y - 2, 8, 2, Color.WHITE)
		r(a, x, face, 0, y - 2, 2, 2, Palette.CITY_COMMON["heal"])
		r(a, x, face, -4, y, 3, 5, hair)
		r(a, x, face, -4, y, 8, 1, hair)
