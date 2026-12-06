@tool
class_name EmblemArt
extends RefCounted

const W := 15
const H := 19
const CHARGES := {
	"star": ["...#...", "...#...", "#######", ".#####.", "..###..", ".##.##.", "##...##"],
	"tower": ["#.#.#.#", "#######", ".#####.", ".##.##.", ".##.##.", ".#####.", "#######"],
	"tree": ["..###..", ".#####.", "#######", ".#####.", "...#...", "...#...", "..###.."],
	"moon": ["..###..", ".##....", "##.....", "##.....", "##.....", ".##....", "..###.."],
	"sun": ["#..#..#", ".#.#.#.", "..###..", "#######", "..###..", ".#.#.#.", "#..#..#"],
	"key": ["..###..", ".#...#.", "..###..", "...#...", "...##..", "...#...", "...##.."],
	"crown": ["#..#..#", "#.###.#", "#######", "#######", ".#####.", ".......", "#######"],
	"wave": [".......", ".##..##", "#..##..", ".......", ".##..##", "#..##..", "......."],
}


static func _edge(y: int) -> int:
	if y < 11:
		return 0
	var t := float(y - 10) / float(H - 10)
	return roundi(6.5 * t * t + 0.5 * t)


static func _inside(x: int, y: int) -> bool:
	return y >= 0 and y < H - 1 and x >= _edge(y) and x < W - _edge(y)


static func make(season: int, seed_value: int, capital: bool) -> Image:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var base: Color = Palette.PEOPLE[season]
	var second: Color = [Palette.INK, Palette.GOLD, Palette.DEEP_SEASON[season], Palette.OUTLINE][seed_value % 4]
	var split := (seed_value >> 2) % 5
	var rim: Color = Palette.GOLD if capital else Palette.SPACE["steel"][2]
	for y in H:
		for x in W:
			if not _inside(x, y):
				continue
			var border := not _inside(x - 1, y) or not _inside(x + 1, y) or not _inside(x, y - 1) or not _inside(x, y + 1)
			var inner := not _inside(x - 2, y) or not _inside(x + 2, y) or not _inside(x, y - 2) or not _inside(x, y + 2)
			if border:
				img.set_pixel(x, y, Palette.OUTLINE)
				continue
			if inner:
				img.set_pixel(x, y, rim.lightened(0.25) if x + y < 14 else rim.darkened(0.3))
				continue
			var other := false
			match split:
				1:
					other = x > W / 2
				2:
					other = y > 8
				3:
					other = (x > W / 2) != (y > 8)
				4:
					other = x - y > -2
			var col: Color = second if other else base
			var shade := float(x - 2) / W * 0.5 + float(y - 2) / H * 0.5
			col = col.lightened(0.18) if shade < 0.25 else (col.darkened(0.18) if shade > 0.72 else col)
			img.set_pixel(x, y, col)
	var ink := Palette.GOLD if second != Palette.GOLD else Palette.INK
	_charge(img, CHARGES.keys()[(seed_value >> 5) % CHARGES.size()], ink)
	for x in range(3, 7):
		img.set_pixel(x, 3, Color(1, 1, 1, 0.55))
	img.set_pixel(3, 4, Color(1, 1, 1, 0.45))
	return img


static func _charge(img: Image, kind: String, ink: Color) -> void:
	var rows: Array = CHARGES[kind]
	var ox := 4
	var oy := 5
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if row[x] != "#":
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := Vector2i(ox + x, oy + y) + d
				if _inside(q.x, q.y) and _blank(rows, x + d.x, y + d.y):
					img.set_pixel(q.x, q.y, Palette.OUTLINE)
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if row[x] == "#":
				img.set_pixel(ox + x, oy + y, ink.lightened(0.2) if y < 3 else ink)


static func _blank(rows: Array, x: int, y: int) -> bool:
	if y < 0 or y >= rows.size() or x < 0 or x >= String(rows[0]).length():
		return true
	return String(rows[y])[x] != "#"
