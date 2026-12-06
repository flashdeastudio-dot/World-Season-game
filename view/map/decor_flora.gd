@tool
class_name DecorFlora
extends RefCounted

const TRUNK := Color("4a3322")
const SNOW := Color("f2f7ff")
const SNOW_SHADE := Color("c9dcef")
const SHADOW := Color(0, 0, 0, 0.25)
const PINE := [Color("1f4a36"), Color("2f6a46"), Color("4f8a56")]
const PALM := [Color("2f7a2a"), Color("4fa83a"), Color("8fd05a")]
const JUNGLE := [Color("14501e"), Color("1f7a2a"), Color("3fa03a"), Color("ff6a8a")]
const CACTUS := [Color("3f7a3a"), Color("5fa04a"), Color("8fc86a")]
const SAND := [Color("c8a060"), Color("e0bc7a"), Color("f4d89a")]
const ACACIA := [Color("5a6a22"), Color("7a8a2a"), Color("a0aa3a")]
const SHRUB := [Color("5a5a3a"), Color("7a7448"), Color("a08a5a"), Color("d06a8a")]
const REED := [Color("4a5a2a"), Color("7a7a3a"), Color("8a5a2a")]
const ICE := [Color("8ab8dc"), Color("c9e4f7"), Color("ffffff")]
const STEPPE := [Color("8a8a3a"), Color("b0a44a"), Color("d8c86a")]


static func draw(d: DecorView, o: Vector2, key: String) -> bool:
	match key:
		"bare":
			_bare(d, o)
		"pine_g":
			_pine(d, o)
		"palm":
			_palm(d, o)
		"jungle":
			_jungle(d, o)
		"cactus":
			_cactus(d, o)
		"dune":
			_dune(d, o)
		"acacia":
			_acacia(d, o)
		"shrub", "shrub_w":
			_shrub(d, o, key == "shrub_w")
		"reeds":
			_reeds(d, o)
		"ice":
			_ice(d, o)
		"steppe":
			_steppe(d, o)
		"rock_d":
			_rock(d, o)
		_:
			return false
	return true


static func _bare(d: DecorView, o: Vector2) -> void:
	d._px(o, Rect2(-2, 3.5, 4, 0.5), SHADOW)
	d._px(o, Rect2(-0.5, -2, 1, 6), TRUNK)
	d._px(o, Rect2(-2.5, -2, 2, 0.5), TRUNK)
	d._px(o, Rect2(0.5, -3, 2, 0.5), TRUNK)
	d._px(o, Rect2(-2.5, -3, 0.5, 1), TRUNK)
	d._px(o, Rect2(2, -4, 0.5, 1), TRUNK)
	d._px(o, Rect2(-1.5, -4, 0.5, 2), TRUNK)
	d._px(o, Rect2(-2.5, -3.5, 1, 0.5), SNOW)
	d._px(o, Rect2(1.5, -4.5, 1.5, 0.5), SNOW)
	d._px(o, Rect2(-0.5, -2.5, 1, 0.5), SNOW)
	d._px(o, Rect2(-2, 3, 4, 0.5), SNOW_SHADE)


static func _pine(d: DecorView, o: Vector2) -> void:
	d._px(o, Rect2(-2.5, 3.5, 5, 0.5), SHADOW)
	d._px(o, Rect2(-0.5, 2, 1, 2), Color("3b2a20"))
	d._px(o, Rect2(-3.5, 1, 7, 1), PINE[0])
	d._px(o, Rect2(-2.5, -1, 5, 2), PINE[1])
	d._px(o, Rect2(-1.5, -3, 3, 2), PINE[0])
	d._px(o, Rect2(-0.5, -4.5, 1, 1.5), PINE[1])
	d._px(o, Rect2(-2.5, -1, 1.5, 1), PINE[2])
	d._px(o, Rect2(-1.5, -3, 1, 1), PINE[2])
	d._px(o, Rect2(2.5, 1, 1, 1), PINE[0].darkened(0.3))


static func _palm(d: DecorView, o: Vector2) -> void:
	d._px(o, Rect2(-1.5, 3.5, 4, 0.5), SHADOW)
	d._px(o, Rect2(0, 0, 1, 4), Color("8a6a3a"))
	d._px(o, Rect2(-0.5, -2, 1, 2), Color("8a6a3a"))
	d._px(o, Rect2(0, 1, 1, 0.5), Color("6a4a2a"))
	d._px(o, Rect2(-0.5, -1, 1, 0.5), Color("6a4a2a"))
	d._px(o, Rect2(-3.5, -3, 3, 1), PALM[1])
	d._px(o, Rect2(0.5, -3, 3, 1), PALM[1])
	d._px(o, Rect2(-4, -2, 1, 1), PALM[0])
	d._px(o, Rect2(3, -2, 1, 1), PALM[0])
	d._px(o, Rect2(-1.5, -4, 3, 1), PALM[2])
	d._px(o, Rect2(-0.5, -4.5, 1, 0.5), PALM[2])
	d._px(o, Rect2(-0.5, -2.5, 1, 0.5), Color("6a4a20"))


static func _jungle(d: DecorView, o: Vector2) -> void:
	d._px(o, Rect2(-3, 3.5, 6, 0.5), SHADOW)
	d._px(o, Rect2(-0.5, 1, 1, 3), TRUNK)
	d._px(o, Rect2(-3.5, -2, 7, 3), JUNGLE[1])
	d._px(o, Rect2(-2.5, -3.5, 5, 1.5), JUNGLE[1])
	d._px(o, Rect2(-3.5, 0, 7, 1), JUNGLE[0])
	d._px(o, Rect2(-2.5, -3.5, 3, 1), JUNGLE[2])
	d._px(o, Rect2(-3.5, -2, 1, 1), JUNGLE[2])
	d._px(o, Rect2(1.5, -1, 1, 1), JUNGLE[3])
	d._px(o, Rect2(-1.5, 3, 1, 1), JUNGLE[0])
	d._px(o, Rect2(1, 3, 1.5, 1), JUNGLE[2])


static func _cactus(d: DecorView, o: Vector2) -> void:
	d._px(o, Rect2(-1, 3.5, 3, 0.5), SHADOW)
	d._px(o, Rect2(-0.5, -2, 1.5, 6), CACTUS[1])
	d._px(o, Rect2(0.5, -2, 0.5, 6), CACTUS[0])
	d._px(o, Rect2(-0.5, -2, 0.5, 5), CACTUS[2])
	d._px(o, Rect2(-2, 0, 1.5, 1), CACTUS[1])
	d._px(o, Rect2(-2, -1.5, 1, 1.5), CACTUS[1])
	d._px(o, Rect2(1, -0.5, 1.5, 1), CACTUS[1])
	d._px(o, Rect2(1.5, -2, 1, 1.5), CACTUS[0])
	d._px(o, Rect2(0, -2.5, 0.5, 0.5), Color("ff8ab0"))


static func _dune(d: DecorView, o: Vector2) -> void:
	d._px(o, Rect2(-5, 0, 10, 1), SAND[0])
	d._px(o, Rect2(-3.5, -1, 7, 1), SAND[1])
	d._px(o, Rect2(-1.5, -1.5, 3, 0.5), SAND[2])
	d._px(o, Rect2(1, -1, 3, 1), SAND[0])
	d._px(o, Rect2(-4.5, 0, 3, 0.5), SAND[2])


static func _acacia(d: DecorView, o: Vector2) -> void:
	d._px(o, Rect2(-3, 3.5, 6, 0.5), SHADOW)
	d._px(o, Rect2(-0.5, -1, 1, 5), TRUNK)
	d._px(o, Rect2(-1.5, -1.5, 1, 1), TRUNK)
	d._px(o, Rect2(0.5, -1.5, 1.5, 0.5), TRUNK)
	d._px(o, Rect2(-4.5, -3, 9, 1.5), ACACIA[1])
	d._px(o, Rect2(-3.5, -3.5, 7, 0.5), ACACIA[2])
	d._px(o, Rect2(-4.5, -1.5, 9, 0.5), ACACIA[0])


static func _shrub(d: DecorView, o: Vector2, winter: bool) -> void:
	d._px(o, Rect2(-2.5, 0.5, 5, 0.5), SHADOW)
	if winter:
		d._px(o, Rect2(-2.5, -1, 5, 1.5), SNOW_SHADE)
		d._px(o, Rect2(-1.5, -1.5, 3, 1), SNOW)
		d._px(o, Rect2(1.5, -0.5, 0.5, 0.5), SHRUB[0])
		return
	d._px(o, Rect2(-2.5, -1, 5, 1.5), SHRUB[0])
	d._px(o, Rect2(-1.5, -1.5, 3, 1), SHRUB[1])
	d._px(o, Rect2(-1, -1.5, 1, 0.5), SHRUB[2])
	d._px(o, Rect2(1, -1, 0.5, 0.5), SHRUB[3])


static func _reeds(d: DecorView, o: Vector2) -> void:
	d._px(o, Rect2(-3, 0.5, 6, 0.5), Color(0.2, 0.3, 0.35, 0.5))
	for t: Array in [[-2.5, 2.5], [-1.5, 3.5], [-0.5, 2.0], [0.5, 3.0], [1.5, 2.5], [2.5, 1.5]]:
		d._px(o, Rect2(float(t[0]), 0.5 - float(t[1]), 0.5, float(t[1])), REED[0])
		d._px(o, Rect2(float(t[0]), 0.5 - float(t[1]), 0.5, 0.5), REED[1])
	d._px(o, Rect2(-1.5, -3.5, 0.5, 1), REED[2])
	d._px(o, Rect2(0.5, -3, 0.5, 1), REED[2])


static func _ice(d: DecorView, o: Vector2) -> void:
	d._px(o, Rect2(-2, 0.5, 4, 0.5), Color(0.3, 0.45, 0.6, 0.4))
	d._px(o, Rect2(-1.5, -2, 1, 2.5), ICE[1])
	d._px(o, Rect2(-0.5, -3, 1, 3.5), ICE[0])
	d._px(o, Rect2(0.5, -1.5, 1, 2), ICE[1])
	d._px(o, Rect2(-0.5, -3, 0.5, 1), ICE[2])
	d._px(o, Rect2(-1.5, -2, 0.5, 0.5), ICE[2])


static func _steppe(d: DecorView, o: Vector2) -> void:
	for t: Array in [[-3.5, 1.5], [-2.5, 2.5], [-1.5, 1.5], [0.0, 2.5], [1.0, 1.5], [2.5, 2.0], [3.5, 1.0]]:
		var x := float(t[0])
		var h := float(t[1])
		d._px(o, Rect2(x, -h, 0.5, h), STEPPE[0])
		d._px(o, Rect2(x, -h, 0.5, 0.5), STEPPE[2])
	d._px(o, Rect2(-3.5, 0, 7, 0.5), STEPPE[1].darkened(0.3))


static func _rock(d: DecorView, o: Vector2) -> void:
	d._px(o, Rect2(-2.5, 0.5, 5, 0.5), SHADOW)
	d._px(o, Rect2(-2, -1, 4, 1.5), Color("a0784a"))
	d._px(o, Rect2(-1.5, -1.5, 2.5, 0.5), Color("c8a070"))
	d._px(o, Rect2(1, -0.5, 1, 1), Color("7a5a3a"))
	d._px(o, Rect2(2.5, 0, 1.5, 0.5), Color("a0784a"))
