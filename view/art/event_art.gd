@tool
class_name EventArt
extends RefCounted

const SIZE := Vector2i(72, 48)
const ART := {
	"first_harvest": "harvest",
	"golden_age_feast": "harvest",
	"stranger": "stranger",
	"stranger_truth": "stranger",
	"stranger_gift": "stranger",
	"refugees": "stranger",
	"oracle": "comet",
	"oracle_year": "comet",
	"comet_omen": "comet",
	"plague": "plague",
	"border_clash": "war",
	"war_weary": "war",
	"mercenaries": "war",
	"riots": "war",
	"iron_found": "treasure",
	"oil_found": "treasure",
	"treasure": "treasure",
	"void_whisper": "void",
	"heart_reborn_cult": "void",
	"scholars": "scholar",
	"spy": "spy",
	"nuclear_doctrine": "nuke",
	"orbit_debris": "orbit",
	"drought": "drought",
	"story:prologue": "saga",
	"story:towns": "temple",
	"story:scream": "void",
	"story:broken": "void",
	"story:reborn": "void",
	"story:sky": "orbit",
	"story:moon": "moon",
	"story:wonders": "temple",
	"story:finale": "saga",
	"luna:shadow": "void",
}


static func kind_of(e: Dictionary) -> String:
	var id: String = e.get("id", "")
	if e.has("art"):
		return e["art"]
	if ART.has(id):
		return ART[id]
	return "moon" if id.begins_with(Luna.PREFIX) else "saga"


static func paint(ci: CanvasItem, kind: String, origin: Vector2, px: float, t: float, season: int) -> void:
	var a := Art.new(ci, origin, px)
	var mood := "day"
	match kind:
		"spy", "comet", "mars", "moon", "orbit", "scholar":
			mood = "night"
		"void", "plague":
			mood = "void"
		"war", "nuke", "drought", "envoy", "stranger":
			mood = "dusk"
	a.sky(Palette.ART[mood])
	if mood == "night":
		a.stars(t)
	match kind:
		"mars":
			a.planet(Vector2(44, 30), 22, Palette.ART["mars"])
			a.rocket(Vector2(16, 18 + roundi(sin(t * 2.0))), Palette.PEOPLE[season])
			return
		"moon":
			a.planet(Vector2(36, 70), 36, Palette.SPACE["moon"].slice(1, 4))
			a.dome(Vector2(30, 36), Palette.PEOPLE[season])
			a.planet(Vector2(60, 10), 5, Palette.ART["earth"])
			return
		"orbit":
			a.planet(Vector2(36, 80), 44, Palette.ART["earth"])
			a.station(Vector2(36, 14), Palette.PEOPLE[season], t)
			return
	a.ground(season)
	match kind:
		"harvest":
			a.sun(Vector2(58, 10), t)
			for k in 7:
				a.sheaf(Vector2(6 + k * 9, 36))
		"forest":
			for k in 6:
				a.tree(Vector2(4 + k * 13, 38), 8 + (k * 5) % 7, season)
			a.tree(Vector2(36, 38), 26, season)
		"stranger", "envoy":
			a.person(Vector2(24, 36), Palette.PEOPLE[season])
			a.person(Vector2(46, 36), Palette.INK_VOID if kind == "stranger" else Palette.PEOPLE[(season + 1) % 4])
			a.banner(Vector2(58, 22), Palette.PEOPLE[(season + 1) % 4], t)
		"comet":
			a.comet(Vector2(50, 8), t)
			a.person(Vector2(20, 36), Palette.PEOPLE[season])
		"scholar":
			a.person(Vector2(26, 36), Palette.PEOPLE[season])
			a.telescope(Vector2(32, 26))
			a.books(Vector2(46, 32))
		"games":
			a.sun(Vector2(60, 9), t)
			for s in 4:
				a.banner(Vector2(10 + s * 16, 18), Palette.PEOPLE[s], t + s)
				a.person(Vector2(14 + s * 16 + roundi(sin(t * 4.0 + s) * 2.0), 36), Palette.PEOPLE[s])
		"spy":
			a.person(Vector2(30, 36), Palette.ART["cloak"])
			a.rect(33, 26, 6, 3, Palette.INK)
			a.rect(46, 30, 2, 6, Palette.GOLD if int(t * 3.0) % 2 == 0 else Palette.FAITH)
		"temple":
			a.temple(Vector2(36, 36), t)
		"war":
			a.fire(Vector2(20, 36), t)
			a.fire(Vector2(50, 36), t + 1.3)
			a.swords(Vector2(36, 20))
		"treasure":
			a.chest(Vector2(36, 36), t)
		"void", "plague":
			a.void_eye(Vector2(36, 20), t)
		"drought":
			a.sun(Vector2(36, 12), t)
			for k in 5:
				a.rect(8 + k * 13, 40, 6, 1, Palette.ART["dirt"])
		"nuke":
			a.mushroom(Vector2(36, 36), t)
		_:
			a.book(Vector2(36, 30), season)


class Art:
	var ci: CanvasItem
	var o: Vector2
	var px: float
	var clip := 1e6

	func _init(c: CanvasItem, origin: Vector2, scale: float) -> void:
		ci = c
		o = origin
		px = scale

	func rect(x: float, y: float, w: float, h: float, col: Color) -> void:
		ci.draw_rect(Rect2(o + Vector2(roundf(x), roundf(y)) * px, Vector2(w, h) * px), col)

	func line(from: Vector2, to: Vector2, col: Color, width: float) -> void:
		ci.draw_line(o + from * px, o + to * px, col, width * px, false)

	func ring(c: Vector2, r: float, col: Color) -> void:
		ci.draw_arc(o + c * px, r * px, 0.0, TAU, 48, col, px, false)

	func disc(c: Vector2, r: float, col: Color) -> void:
		for y in range(maxi(-int(r), int(-c.y) - 2), mini(int(r), int(clip - c.y)) + 1):
			var half := floorf(sqrt(maxf(0.0, r * r - y * y)))
			rect(c.x - half, c.y + y, half * 2.0 + 1.0, 1, col)

	func sky(cols: Array) -> void:
		for y in SIZE.y:
			var band := clampi(int(float(y) / SIZE.y * 3.0 + EventArt.dith(0, y) - 0.5), 0, 2)
			rect(0, y, SIZE.x, 1, cols[band])

	func stars(t: float) -> void:
		for k in 16:
			var on := sin(t * (1.0 + k * 0.3) + k) > -0.3
			rect((k * 37 + 5) % SIZE.x, (k * 23 + 3) % 30, 1, 1, Color(1, 1, 1, 0.9 if on else 0.35))

	func ground(season: int) -> void:
		var tree: Array = Palette.TREE[["spring", "summer", "autumn", "winter"][season]]
		rect(0, 38, SIZE.x, 10, tree[0])
		for x in range(0, SIZE.x, 2):
			rect(x, 38, 1, 1, tree[1])
		rect(0, 44, SIZE.x, 4, Color(tree[0]).darkened(0.35))

	func sun(c: Vector2, t: float) -> void:
		disc(c, 5, Palette.GOLD)
		for k in 8:
			var d := Vector2.from_angle(k * TAU / 8.0 + t * 0.3) * 8.0
			rect(c.x + d.x, c.y + d.y, 1, 1, Palette.GOLD)

	func person(feet: Vector2, col: Color) -> void:
		rect(feet.x - 2, feet.y - 9, 4, 6, col)
		rect(feet.x - 1, feet.y - 12, 3, 3, Palette.ART["skin"])
		rect(feet.x - 2, feet.y - 3, 1, 3, Palette.OUTLINE)
		rect(feet.x + 1, feet.y - 3, 1, 3, Palette.OUTLINE)

	func tree(base: Vector2, h: float, season: int) -> void:
		var tree: Array = Palette.TREE[["spring", "summer", "autumn", "winter"][season]]
		rect(base.x - 1, base.y - 3, 2, 3, Palette.ART["bark"])
		for k in int(h / 2.0):
			var w := maxf(1.0, (h - k * 2.0) * 0.45)
			rect(base.x - w, base.y - 3 - k * 2, w * 2.0, 2, tree[k % 2])

	func sheaf(base: Vector2) -> void:
		rect(base.x, base.y - 8, 1, 8, Palette.SPACE["helium"])
		rect(base.x - 1, base.y - 10, 3, 3, Palette.GOLD)

	func banner(top: Vector2, col: Color, t: float) -> void:
		rect(top.x, top.y, 1, 18, Palette.INK_SOFT)
		rect(top.x + 1, top.y + roundi(sin(t * 3.0)), 6, 4, col)

	func comet(c: Vector2, t: float) -> void:
		for k in 12:
			rect(c.x + k * 1.5, c.y - k * 0.6, 1, 1, Color(1, 1, 1, 1.0 - k / 12.0))
		disc(c, 1.5 + sin(t * 4.0) * 0.4, Palette.INK)

	func telescope(at: Vector2) -> void:
		for k in 8:
			rect(at.x + k, at.y - k * 0.6, 2, 2, Palette.SPACE["steel"][2])
		rect(at.x + 1, at.y, 1, 10, Palette.SPACE["steel"][1])

	func books(at: Vector2) -> void:
		for k in 3:
			rect(at.x, at.y - k * 2, 8, 2, [Palette.DANGER, Palette.GOOD, Palette.GOLD][k])

	func temple(base: Vector2, t: float) -> void:
		rect(base.x - 14, base.y - 2, 28, 2, Palette.SPACE["steel"][2])
		for k in 5:
			rect(base.x - 12 + k * 6, base.y - 14, 2, 12, Palette.SPACE["steel"][3])
		ci.draw_colored_polygon(
			PackedVector2Array([o + (base + Vector2(-16, -14)) * px, o + (base + Vector2(16, -14)) * px, o + (base + Vector2(0, -22)) * px]),
			Palette.SPACE["steel"][2]
		)
		disc(base + Vector2(0, -26 + sin(t * 5.0)), 2, Palette.FAITH)

	func fire(base: Vector2, t: float) -> void:
		for k in 5:
			var h := 6.0 + sin(t * 6.0 + k) * 2.0
			rect(base.x - 4 + k * 2, base.y - h, 2, h, Palette.FAITH if k % 2 == 0 else Palette.DANGER)

	func swords(c: Vector2) -> void:
		for k in 10:
			rect(c.x - 8 + k * 1.6, c.y - 8 + k * 1.6, 2, 2, Palette.INK)
			rect(c.x + 8 - k * 1.6, c.y - 8 + k * 1.6, 2, 2, Palette.INK)

	func chest(base: Vector2, t: float) -> void:
		rect(base.x - 9, base.y - 8, 18, 8, Palette.ART["wood"])
		rect(base.x - 9, base.y - 11, 18, 3, Palette.ART["wood_light"])
		for k in 6:
			rect(base.x - 7 + k * 3, base.y - 13 - (k % 2) - roundi(sin(t * 3.0 + k)), 2, 2, Palette.GOLD)

	func void_eye(c: Vector2, t: float) -> void:
		disc(c, 12, Palette.SPACE["dark"])
		disc(c, 8, Palette.VOID)
		disc(c + Vector2(roundi(sin(t) * 2.0), 0), 4, Palette.ART["pupil"])
		for k in 6:
			var d := Vector2.from_angle(k * TAU / 6.0 + t * 0.5) * (14.0 + sin(t * 2.0 + k) * 2.0)
			rect(c.x + d.x, c.y + d.y, 2, 2, Palette.INK_VOID)

	func mushroom(base: Vector2, t: float) -> void:
		rect(base.x - 3, base.y - 18, 6, 18, Palette.ART["stem"])
		disc(base + Vector2(0, -22 - sin(t) * 1.0), 10, Palette.FAITH)
		disc(base + Vector2(0, -22 - sin(t) * 1.0), 6, Palette.GOLD)

	func book(c: Vector2, season: int) -> void:
		rect(c.x - 18, c.y - 10, 36, 20, Palette.INK)
		rect(c.x - 1, c.y - 10, 2, 20, Palette.INK_SOFT)
		for k in 4:
			rect(c.x - 15, c.y - 6 + k * 4, 12, 1, Palette.RULE)
		disc(c + Vector2(9, 0), 4, Palette.PEOPLE[season])

	func planet(c: Vector2, r: float, cols: Array) -> void:
		for y in range(-int(r), int(r) + 1):
			var half := floorf(sqrt(maxf(0.0, r * r - y * y)))
			for x in range(-int(half), int(half) + 1):
				var light := (float(-x - y) / r) * 1.2 + 1.0 + EventArt.dith(x + 64, y + 64) - 0.5
				rect(c.x + x, c.y + y, 1, 1, cols[clampi(int(light), 0, cols.size() - 1)])

	func rocket(c: Vector2, col: Color) -> void:
		rect(c.x - 1, c.y - 6, 3, 8, Palette.INK)
		rect(c.x, c.y - 8, 1, 2, col)
		rect(c.x - 2, c.y, 1, 3, col)
		rect(c.x + 2, c.y, 1, 3, col)
		rect(c.x, c.y + 3, 1, 2, Palette.FAITH)

	func dome(c: Vector2, col: Color) -> void:
		disc(c, 6, Palette.SPACE["glass"])
		rect(c.x - 7, c.y, 15, 3, Palette.SPACE["steel"][1])
		rect(c.x + 8, c.y - 9, 1, 9, Palette.INK)
		rect(c.x + 9, c.y - 9, 4, 2, col)

	func station(c: Vector2, col: Color, t: float) -> void:
		for sx: float in [-1.0, 1.0]:
			rect(c.x + sx * 9 - 3, c.y - 1, 6, 3, Palette.SPACE["solar"][1])
		rect(c.x - 6, c.y, 12, 1, Palette.SPACE["steel"][2])
		rect(c.x - 2, c.y - 2, 5, 5, Palette.SPACE["steel"][3])
		rect(c.x - 1, c.y - 1, 3, 3, col)
		rect(c.x + roundi(cos(t) * 6.0), c.y + roundi(sin(t) * 3.0) + 6, 1, 1, Palette.DANGER)


static func dith(x: int, y: int) -> float:
	return (SpaceScene.BAYER[(absi(y) % 4) * 4 + (absi(x) % 4)] + 0.5) / 16.0
