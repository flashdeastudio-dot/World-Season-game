@tool
class_name PixSprite
extends RefCounted

static var cache := {}


static func _color(ch: String, col: Color) -> Color:
	match ch:
		"o":
			return Palette.OUTLINE
		"c":
			return col
		"C":
			return col.lightened(0.35)
		"d":
			return col.darkened(0.4)
		"s":
			return Palette.ART["skin"]
		"h":
			return Palette.SPACE["steel"][1]
		"m":
			return Palette.SPACE["steel"][3]
		"M":
			return Palette.SPACE["steel"][0]
		"w":
			return Palette.ART["wood"]
		"W":
			return Palette.ART["wood_light"]
		"b":
			return Palette.ART["bark"]
		"H":
			return Color("8a5a32")
		"g":
			return Palette.SPACE["lab"]
		"r":
			return Palette.DANGER
		"G":
			return Color("5a6a2a")
		"l":
			return Color("4f9a3a")
		"y":
			return Palette.GOLD
		"t":
			return Color("e8e0cc")
		"e":
			return Palette.BLAST["flame"]
	return Color(0, 0, 0, 0)


static func tex(name: String, rows: Array, col: Color, flip: bool = false) -> ImageTexture:
	var key := name + col.to_html() + ("f" if flip else "")
	if cache.has(key):
		return cache[key]
	if cache.size() > 600:
		cache.clear()
	var w := 0
	for row: String in rows:
		w = maxi(w, row.length())
	var img := Image.create(w, rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			img.set_pixel(w - 1 - x if flip else x, y, _color(row[x], col))
	var t := ImageTexture.create_from_image(img)
	cache[key] = t
	return t


static func draw(ci: CanvasItem, foot: Vector2, sprite: Array, a: Array) -> void:
	var name: String = a[0]
	var col: Color = a[1]
	var flip: bool = a[2]
	var scale: float = a[3] if a.size() > 3 else 1.0
	var t := tex(name, sprite, col, flip)
	var size := Vector2(t.get_width(), t.get_height())
	if scale == 1.0:
		ci.draw_texture(t, foot.floor() - Vector2(floorf(size.x * 0.5), size.y))
		return
	ci.draw_set_transform(foot.floor(), 0.0, Vector2(scale, scale))
	ci.draw_texture(t, Vector2(-floorf(size.x * 0.5), -size.y))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
