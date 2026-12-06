@tool
class_name DecorCut
extends RefCounted

const SHADOW := Color(0, 0, 0, 0.28)
const GRASS := [Color("5a8a3a"), Color("7aa84a"), Color("9cc860")]
const FROST := [Color("8aa8a0"), Color("c9dcef"), Color("f2f7ff")]


static func stump(d: DecorView, o: Vector2, key: String) -> void:
	var burnt := key == "burnt"
	var bark: Color = Color("2a2220") if burnt else Palette.ART["bark"]
	var top: Color = Color("4a3a34") if burnt else Palette.ART["wood_light"]
	if burnt:
		d._px(o, Rect2(-4, -0.5, 8, 1.5), Color(0.35, 0.33, 0.33, 0.7))
		d._px(o, Rect2(-3, -1, 2, 0.5), Color(0.55, 0.52, 0.5, 0.8))
	else:
		_tufts(d, o, GRASS)
	var pieces: Array = [[-0.5, 1.0]] if key != "stump_b" else [[-2.5, 0.8], [2.0, 0.6]]
	for piece: Array in pieces:
		_one(d, o + Vector2(float(piece[0]) * DecorView.PIX, 0), float(piece[1]), bark, top)
	if key == "stump":
		d._px(o, Rect2(2.5, -0.5, 5, 0.5), SHADOW)
		d._px(o, Rect2(2.5, -1.5, 5, 1), Palette.ART["wood"])
		d._px(o, Rect2(2.5, -1.5, 5, 0.5), Palette.ART["wood_light"])
		d._px(o, Rect2(7, -1.5, 0.5, 1), Color("c8a070"))
		d._px(o, Rect2(3.5, -1, 0.5, 0.5), Palette.ART["bark"])
		d._px(o, Rect2(-3.5, -0.5, 0.5, 0.5), Color("c8a070"))
		d._px(o, Rect2(1.5, 0.5, 0.5, 0.5), Color("c8a070"))
	if burnt:
		d._px(o, Rect2(-0.5, -2.5, 0.5, 0.5), Color("ff7a2a"))


static func _one(d: DecorView, o: Vector2, size: float, bark: Color, top: Color) -> void:
	var w := roundf(4.0 * size * 2.0) / 2.0
	var h := roundf(2.5 * size * 2.0) / 2.0
	d._px(o, Rect2(-w * 0.5 - 0.5, 0, w + 1, 0.5), SHADOW)
	d._px(o, Rect2(-w * 0.5 - 0.5, -0.5, 1, 0.5), bark)
	d._px(o, Rect2(w * 0.5 - 0.5, -0.5, 1, 0.5), bark)
	d._px(o, Rect2(-w * 0.5, -h, w, h), bark)
	d._px(o, Rect2(w * 0.5 - 1, -h, 1, h), bark.darkened(0.3))
	d._px(o, Rect2(-w * 0.5, -h, 0.5, h), bark.lightened(0.12))
	d._px(o, Rect2(-w * 0.5, -h - 1, w, 1), top)
	d._px(o, Rect2(-w * 0.5 + 0.5, -h - 1, w - 1, 0.5), top.lightened(0.15))
	d._px(o, Rect2(-w * 0.25, -h - 0.5, w * 0.5, 0.5), top.darkened(0.2))
	d._px(o, Rect2(-0.25, -h - 1, 0.5, 0.5), bark)


static func _tufts(d: DecorView, o: Vector2, cols: Array) -> void:
	for t: Array in [[-4.0, 1.5], [-3.0, 1.0], [3.5, 1.5], [4.5, 1.0], [-1.5, 1.0], [1.0, 0.5]]:
		d._px(o, Rect2(float(t[0]), 1.0 - float(t[1]), 0.5, float(t[1])), cols[0])
		d._px(o, Rect2(float(t[0]), 1.0 - float(t[1]), 0.5, 0.5), cols[1])


static func pit(d: DecorView, x: int, y: int) -> void:
	var p := d.painter
	var q: Dictionary = Palette.QUARRY
	var o := Vector2(x * DecorView.CELL, y * DecorView.CELL)
	var up := _quarry(d, x, y - 1)
	var down := _quarry(d, x, y + 1)
	var left := _quarry(d, x - 1, y)
	var right := _quarry(d, x + 1, y)
	var h := People.cell_hash(Vector2i(x, y))
	p.draw_rect(Rect2(o, Vector2(10, 10)), q["floor"])
	if not up:
		p.draw_rect(Rect2(o, Vector2(10, 2)), q["rim"])
		p.draw_rect(Rect2(o + Vector2(0, 2), Vector2(10, 2)), q["face"])
		p.draw_rect(Rect2(o + Vector2(0, 4), Vector2(10, 1)), q["shadow"])
	if not left:
		p.draw_rect(Rect2(o, Vector2(2, 10)), q["bench"])
		p.draw_rect(Rect2(o + Vector2(2, 0), Vector2(1, 10)), q["face"])
	if not right:
		p.draw_rect(Rect2(o + Vector2(8, 0), Vector2(2, 10)), Color(q["bench"]).darkened(0.2))
		p.draw_rect(Rect2(o + Vector2(7, 0), Vector2(1, 10)), Color(q["face"]).darkened(0.25))
	if not down:
		p.draw_rect(Rect2(o + Vector2(0, 7), Vector2(10, 1)), Color(q["face"]).lightened(0.15))
		p.draw_rect(Rect2(o + Vector2(0, 8), Vector2(10, 2)), q["bench"])
		if h % 3 == 0:
			p.draw_rect(Rect2(o + Vector2(4, 5), Vector2(2, 5)), q["dust"])
	for k in 3:
		var at := o + Vector2(3 + (h >> (k * 3)) % 4, 4 + (h >> (k * 3 + 2)) % 3)
		p.draw_rect(Rect2(at, Vector2(2, 1)), q["block"])
		p.draw_rect(Rect2(at + Vector2(0, 1), Vector2(2, 1)), Color(q["block"]).darkened(0.35))
	if h % 4 == 1:
		p.draw_rect(Rect2(o + Vector2(5, 5), Vector2(1, 2)), q["vest"])
		p.draw_rect(Rect2(o + Vector2(5, 4), Vector2(1, 1)), q["worker"])
	if not up and not left:
		_crane(d, o)


static func _crane(d: DecorView, o: Vector2) -> void:
	var p := d.painter
	var q: Dictionary = Palette.QUARRY
	var wood: Color = Palette.ART["wood"]
	p.draw_rect(Rect2(o + Vector2(1, -8), Vector2(1, 9)), wood)
	p.draw_rect(Rect2(o + Vector2(1, -8), Vector2(8, 1)), wood)
	p.draw_rect(Rect2(o + Vector2(2, -7), Vector2(1, 1)), Palette.ART["wood_light"])
	p.draw_rect(Rect2(o + Vector2(8, -7), Vector2(1, 9)), q["rope"])
	p.draw_rect(Rect2(o + Vector2(7, 2), Vector2(3, 2)), q["block"])
	p.draw_rect(Rect2(o + Vector2(7, 3), Vector2(3, 1)), Color(q["block"]).darkened(0.3))
	for s: Array in [[-5, 5, 4], [-6, 7, 6], [-4, 3, 2]]:
		p.draw_rect(Rect2(o + Vector2(s[0], s[1]), Vector2(s[2], 2)), q["block"] if s[1] != 7 else Color(q["block"]).darkened(0.2))
	p.draw_rect(Rect2(o + Vector2(-6, 9), Vector2(6, 1)), SHADOW)
	p.draw_rect(Rect2(o + Vector2(-3, -1), Vector2(3, 2)), Palette.ART["wood"])
	p.draw_rect(Rect2(o + Vector2(-3, 1), Vector2(1, 1)), Palette.OUTLINE)
	p.draw_rect(Rect2(o + Vector2(-1, 1), Vector2(1, 1)), Palette.OUTLINE)


static func _quarry(d: DecorView, x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < World.W and y < World.H and d.world.cut[y * World.W + x] == Timber.QUARRY


static func grass(d: DecorView, o: Vector2, winter: bool) -> void:
	var cols: Array = FROST if winter else GRASS
	for t: Array in [[-4.0, 1.5], [-2.5, 2.0], [-1.0, 1.0], [0.5, 2.0], [2.0, 1.5], [3.5, 1.0], [-3.0, 1.0], [1.5, 1.0]]:
		var x := float(t[0])
		var h := float(t[1])
		d._px(o, Rect2(x, -h, 0.5, h), cols[0])
		d._px(o, Rect2(x, -h, 0.5, 0.5), cols[2])
	d._px(o, Rect2(-4, 0, 8, 0.5), Color(cols[0]).darkened(0.25))
	if not winter:
		d._px(o, Rect2(-1.5, -1.5, 0.5, 0.5), Color("f8f0c0"))
		d._px(o, Rect2(2.5, -2, 0.5, 0.5), Color("ffd25e"))


static func sapling(d: DecorView, o: Vector2, winter: bool) -> void:
	d._px(o, Rect2(-2, 0, 4, 0.5), SHADOW)
	grass(d, o + Vector2(0, 1), winter)
	d._px(o, Rect2(-0.25, -3, 0.5, 3), Color("5a3a22"))
	if winter:
		var pal: Array = Palette.TREE["winter"]
		d._px(o, Rect2(-1.5, -3, 3, 1), pal[0])
		d._px(o, Rect2(-1, -4, 2, 1), pal[1])
		d._px(o, Rect2(-0.5, -5, 1, 1), pal[0])
		d._px(o, Rect2(-0.5, -5, 0.5, 0.5), pal[2])
		return
	d._px(o, Rect2(-1.5, -5, 3, 2), GRASS[0])
	d._px(o, Rect2(-1, -5.5, 2, 0.5), GRASS[1])
	d._px(o, Rect2(-1.5, -5, 1, 1), GRASS[2])
	d._px(o, Rect2(0.5, -3.5, 1, 0.5), GRASS[0].darkened(0.2))
