class_name CityLabel
extends RefCounted

const LEFT := 5

static var cache := {}


static func texture(text: String, ink: Color, focus: String) -> ImageTexture:
	var shown := Lang.t_upper(text)
	var key := "%s|%s|%s" % [shown, ink.to_html(), focus]
	if cache.has(key):
		return cache[key]
	if cache.size() > 400:
		cache.clear()
	var w := shown.length() * 6
	var img := Image.create(w + LEFT + 3, 9, false, Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(LEFT - 2, 0, w + 4, 9), Color(0.05, 0.05, 0.1, 0.6))
	if focus != "":
		img.fill_rect(Rect2i(0, 1, 2, 7), _focus(focus))
	for k in shown.length():
		var rows: Array = PixelLatin.rows(shown[k])
		var x := LEFT + k * 6
		for r in rows.size():
			var row: String = rows[r]
			for c in row.length():
				if row[c] == "1":
					_put(img, x + c + 1, r + 2, Palette.OUTLINE)
		for r in rows.size():
			var row: String = rows[r]
			for c in row.length():
				if row[c] == "1":
					_put(img, x + c, r + 1, ink)
	var tex := ImageTexture.create_from_image(img)
	cache[key] = tex
	return tex


static func _put(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, col)


static func _focus(kind: String) -> Color:
	match kind:
		"trade":
			return Palette.GOLD
		"science":
			return Palette.SPACE["lab"]
		"war":
			return Palette.DANGER
		"faith":
			return Palette.FAITH
	return Palette.GOOD
