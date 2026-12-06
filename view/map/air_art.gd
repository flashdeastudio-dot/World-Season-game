@tool
class_name AirArt
extends RefCounted

const CELL := 10.0
const SIZE := 1.7
const SPRITES := {
	"biplane":
	[
		"....wwd.....",
		"....wWd.....",
		"....wWd.....",
		"dd..wWd.....",
		"dhhhhhhhHHep",
		"dd..wWd.....",
		"....wWd.....",
		"....wWd.....",
		"....wwd.....",
	],
	"fighter":
	[
		"......dd.....",
		".....dhd.....",
		"....dhhd.....",
		"dd.dhhhd.....",
		"dhhhhhhhHHgHd",
		"dd.dhhhd.....",
		"....dhhd.....",
		".....dhd.....",
		"......dd.....",
	],
	"jet":
	[
		"...dd.........",
		"...dhd........",
		"...dhhd.......",
		"d..dhhhd......",
		"dSShhhhhhHHgHd",
		"d..dhhhd......",
		"...dhhd.......",
		"...dhd........",
		"...dd.........",
	],
	"drone":
	[
		"rr.....rr",
		"rrd...drr",
		"..dhhhd..",
		"..hHgHh..",
		"..dhhhd..",
		"rrd...drr",
		"rr.....rr",
	],
}

static var cache := {}


static func model(era: int) -> String:
	if era >= 7:
		return "drone"
	if era >= 6:
		return "jet"
	return "fighter" if era >= 4 else "biplane"


static func _color(ch: String, col: Color, t: float) -> Color:
	match ch:
		"d":
			return Palette.OUTLINE
		"h":
			return col.darkened(0.1)
		"H":
			return col.lightened(0.35)
		"w":
			return Palette.BIOME_HOMES["steppe"]["wall"]
		"W":
			return Color(Palette.BIOME_HOMES["steppe"]["wall"]).darkened(0.15)
		"g":
			return Palette.SPACE["glass"]
		"S":
			return Palette.SPACE["steel"][1]
		"e":
			return Palette.SPACE["steel"][0]
		"p":
			return Palette.SPACE["steel"][3] if int(t * 30.0) % 2 == 0 else Color(0, 0, 0, 0)
		"r":
			return Color(Palette.SPACE["steel"][2], 0.35 + 0.3 * absf(sin(t * 40.0)))
	return col


static func plane(ci: CanvasItem, c: Vector2, dir: Vector2, a: Array) -> void:
	var kind: String = a[0]
	var col: Color = a[1]
	var t: float = a[2]
	var rows: Array = SPRITES[kind]
	var w := float(String(rows[0]).length())
	var h := float(rows.size())
	var angle := dir.angle()
	for k in 6:
		var back := c - dir * (6.0 + k * 3.0)
		ci.draw_rect(Rect2(back.floor(), Vector2.ONE), Color(1, 1, 1, 0.35 - k * 0.05))
	var key := kind + col.to_html() + str(int(t * 20.0) % 2)
	if not cache.has(key):
		if cache.size() > 64:
			cache.clear()
		var img := Image.create(int(w), int(h), false, Image.FORMAT_RGBA8)
		var shade := Image.create(int(w), int(h), false, Image.FORMAT_RGBA8)
		for y in rows.size():
			var row: String = rows[y]
			for x in row.length():
				if row[x] != ".":
					img.set_pixel(x, y, _color(row[x], col, t))
					shade.set_pixel(x, y, Color(0, 0, 0, 0.2))
		cache[key] = [ImageTexture.create_from_image(img), ImageTexture.create_from_image(shade)]
	var baked: Array = cache[key]
	for pass_shadow in [true, false]:
		var at: Vector2 = c + (Vector2(5, 9) if pass_shadow else Vector2.ZERO)
		ci.draw_set_transform(at.floor(), angle, Vector2(SIZE, SIZE))
		ci.draw_texture(baked[0 if not pass_shadow else 1], Vector2(-w * 0.5, -h * 0.5))
		if not pass_shadow and kind == "jet":
			var flame := 1.0 + absf(sin(t * 25.0)) * 2.5
			ci.draw_rect(Rect2(-w * 0.5 - flame, -0.5, flame, 1), Palette.BLAST["flame"])
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
