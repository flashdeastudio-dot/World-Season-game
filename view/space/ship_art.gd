@tool
class_name ShipArt
extends RefCounted

const SPRITES := {
	"scout": ["..dd....", "edShdd..", "eHHHHHcd", "edShdd..", "..dd...."],
	"corvette": ["dd.......", "ehhdd....", "eHHHHHHcd", "ehhdd....", "dd......."],
	"war": ["...dddd.....", "..dhhhhdd...", "edShHHHhhdd.", "eSSHHwHHHcdd", "edShHHHhhdd.", "..dhhhhdd...", "...dddd....."],
	"colony": ["....ddd.....", "...dcccd....", "edhhcwchhdd.", "eShHHHHHHhdd", "edhhhhhhhdd.", "..dssssd....", "...dddd....."],
	"battleship":
	[
		"....ddddddd.....",
		"...dhhghhhhdd...",
		"edddShhhhhHhhdd.",
		"eSSShHHwHwHHHgdd",
		"eSSShHHHHHHHHHcd",
		"eSSShHHwHwHHHgdd",
		"edddShhhhhHhhdd.",
		"...dhhghhhhdd...",
		"....ddddddd.....",
	],
	"bomber":
	[
		"..ddd.......",
		"..dhhd......",
		"..dhhhdd....",
		"edhSgShhdd..",
		"eSSHHHHHHcd.",
		"edhSgShhdd..",
		"..dhhhdd....",
		"..dhhd......",
		"..ddd.......",
	],
	"troops":
	[
		"..dddddd....",
		".dsdsdsdd...",
		"edhhhhhhhdd.",
		"eShHwHwHHHcd",
		"edhhhhhhhdd.",
		".dsdsdsdd...",
		"..dddddd....",
	],
	"carrier":
	[
		"..ddddddddddd..",
		".dhhhhhhhhhhhd.",
		"edSSSSSSSSSSSdd",
		"eSwSwSwSwSwSShd",
		"eShhhhhhhhhhHcd",
		"eSwSwSwSwSwSShd",
		"edSSSSSSSSSSSdd",
		".dhhhhhhhhhhhd.",
		"..ddddddddddd..",
	],
}


static func has(kind: String) -> bool:
	return SPRITES.has(kind) or kind == "crusher"


static func _color(ch: String, col: Color, t: float) -> Color:
	match ch:
		"d":
			return col.darkened(0.7)
		"h":
			return col.darkened(0.15)
		"H":
			return col.lightened(0.25)
		"s":
			return Palette.SPACE["steel"][1]
		"S":
			return Palette.SPACE["steel"][2]
		"w":
			return Palette.CITY_COMMON["lit"] if int(t * 2.0) % 5 != 0 else col
		"c":
			return Palette.SPACE["lab"]
		"g":
			return Palette.SPACE["steel"][0]
		"e":
			return Palette.GOLD.lightened(0.3 * absf(sin(t * 20.0)))
	return col


static func draw(ci: CanvasItem, at: Vector2, dir: Vector2, kind: String, col: Color, scale: float, t: float) -> void:
	if kind == "crusher":
		crusher(ci, at, scale, col, t)
		return
	var rows: Array = SPRITES[kind]
	var w := float(String(rows[0]).length())
	var h := float(rows.size())
	ci.draw_set_transform(at.floor(), dir.angle(), Vector2(scale, scale))
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var ch := row[x]
			if ch == ".":
				continue
			ci.draw_rect(Rect2(x - w * 0.5, y - h * 0.5, 1, 1), _color(ch, col, t + x * 0.1))
			if ch == "e" and x == 0:
				var flame := 1.0 + absf(sin(t * 23.0 + y)) * 3.0
				ci.draw_rect(Rect2(-w * 0.5 - flame, y - h * 0.5, flame, 1), Color(1.0, 0.7, 0.3, 0.8))
				ci.draw_rect(Rect2(-w * 0.5 - flame * 0.4, y - h * 0.5, flame * 0.4, 1), Color.WHITE)
	if kind == "carrier":
		for k in 3:
			var ang := t * 2.2 + k * TAU / 3.0
			var p := Vector2(cos(ang) * (w * 0.8), sin(ang) * (h * 0.9))
			ci.draw_rect(Rect2(p, Vector2(2, 1)), col.lightened(0.4))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func crusher(ci: CanvasItem, at: Vector2, scale: float, col: Color, t: float) -> void:
	var r := 9.0 * scale
	var spin := t * 0.6
	ci.draw_circle(at, r + 2.0 * scale, Color(col, 0.12), true, -1.0, false)
	ci.draw_arc(at, r, 0.0, TAU, 32, Palette.SPACE["steel"][0], 3.0 * scale, false)
	ci.draw_arc(at, r, 0.0, TAU, 32, Palette.SPACE["steel"][1], 1.5 * scale, false)
	for k in 8:
		var ang := spin + k * TAU / 8.0
		var a := at + Vector2(cos(ang), sin(ang)) * r * 0.45
		var b := at + Vector2(cos(ang), sin(ang)) * r
		ci.draw_line(a, b, Palette.SPACE["steel"][2] if k % 2 == 0 else col.darkened(0.3), maxf(1.0, scale), false)
		if int(t * 4.0 + k) % 4 == 0:
			ci.draw_rect(Rect2(b.floor(), Vector2.ONE * maxf(1.0, scale)), Palette.DANGER)
	var pulse := 0.6 + 0.4 * sin(t * 3.0)
	ci.draw_circle(at, r * 0.42, Palette.SPACE["dark"], true, -1.0, false)
	ci.draw_circle(at, r * 0.3 * (0.85 + 0.15 * pulse), Color(Palette.SPACE["crystal"], 0.95), true, -1.0, false)
	ci.draw_circle(at - Vector2(r * 0.08, r * 0.1), r * 0.12, Color.WHITE, true, -1.0, false)
	ci.draw_arc(at, r * 1.3, spin * -1.5, spin * -1.5 + 1.2, 10, Color(Palette.SPACE["crystal"], 0.5 * pulse), maxf(1.0, scale), false)
