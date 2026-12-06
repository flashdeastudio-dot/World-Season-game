@tool
class_name LifeMood
extends RefCounted

const CELL := 10.0
const ICONS := {
	"rain": ["..b..", ".bbb.", "bbbbb", ".bbb."],
	"feast": ["y.y.y", ".yyy.", "yy.yy", ".yyy."],
	"fair": [".ggg.", "g.g.g", ".ggg.", "..g.."],
	"mourn": [".kkk.", "kk.kk", ".kkk.", ".k.k."],
	"hide": ["r...r", ".r.r.", "..r..", ".r.r."],
	"hunger": [".www.", "w...w", "wwwww", ".www."],
	"plague": [".ggg.", "gg.gg", ".ggg.", "g.g.g"],
	"prayer": ["..y..", ".yyy.", "..y..", "..y.."],
	"fire": ["..r..", ".ryr.", "ryyyr", ".rrr."],
	"want_rain": ["..b..", ".b.b.", "b...b", ".bbb."],
	"attack": ["r...r", ".rrr.", ".rrr.", "r...r"],
	"riot": ["..r..", ".ryr.", ".kkk.", "k.k.k"],
	"fear": ["..k..", "..k..", "..k..", "....."],
	"protest": ["kkkkk", "k.w.k", "kkkkk", "..w.."],
}
const INK := {
	"b": Color("4f9fff"),
	"y": Color("ffd24a"),
	"g": Color("6fcf6a"),
	"k": Color("2a2a3a"),
	"r": Color("ff5a4a"),
	"w": Color("c89a6a"),
}


static func draw(layer: LifeLayer, p: People, st: Settlement, c: Vector2, spread: float) -> void:
	var mood := Moods.of(st)
	var t := layer.time
	var h := People.cell_hash(st.pos)
	if mood != "" and layer.zoom >= layer.caravan_zoom:
		match mood:
			"feast":
				_bunting(layer, c, spread, t)
				_dancers(layer, c, p, t, 5)
			"fair":
				_stalls(layer, c, spread, t)
			"mourn":
				_mourning(layer, c, spread, t)
			"hide":
				_shutters(layer, c, spread, t)
			"hunger":
				_queue(layer, c, p, t)
			"plague":
				_miasma(layer, c, spread, t)
			"prayer":
				_prayer(layer, c, t)
			"rain":
				_dancers(layer, c, p, t, 4)
				_puddles(layer, c, spread)
			"protest":
				LifeCrowd.protest(layer, c, Palette.PEOPLE[p.season], t)
			"riot":
				LifeCrowd.riot(layer, c, Palette.PEOPLE[p.season], t)
			"fear":
				LifeCrowd.fear(layer, c, spread, t)
			"attack":
				LifeCrowd.attack(layer, c, Palette.PEOPLE[p.season], spread, t)
	var icon := _thought(layer, p, st, mood)
	if icon != "" and layer.zoom >= layer.caravan_zoom and fmod(t * 0.35 + (h % 100) * 0.01, 1.0) < 0.55:
		_bubble(layer, c + Vector2(spread * 0.3, -spread - 10.0), icon)


static func _thought(layer: LifeLayer, p: People, st: Settlement, mood: String) -> String:
	if mood != "":
		return mood
	for f in layer.world.fires:
		if f["pos"] == st.pos:
			return "fire"
	var req := layer.world.requests
	if p.season == layer.world.player and not req.active.is_empty() and req.active.get("pos", Vector2i(-1, -1)) == st.pos:
		return "want_rain"
	return ""


static func _bubble(layer: LifeLayer, at: Vector2, icon: String) -> void:
	var o := at.floor()
	layer.draw_rect(Rect2(o + Vector2(-5, -6), Vector2(11, 8)), Color("1a1626"))
	layer.draw_rect(Rect2(o + Vector2(-4, -5), Vector2(9, 6)), Color.WHITE)
	layer.draw_rect(Rect2(o + Vector2(-2, 2), Vector2(2, 1)), Color.WHITE)
	layer.draw_rect(Rect2(o + Vector2(-3, 3), Vector2(1, 1)), Color.WHITE)
	var rows: Array = ICONS[icon]
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if row[x] != ".":
				layer.draw_rect(Rect2(o + Vector2(-2 + x, -5 + y + 0.5), Vector2.ONE), INK[row[x]])


static func _bunting(layer: LifeLayer, c: Vector2, spread: float, t: float) -> void:
	for line in 2:
		var y := c.y - spread * (0.3 + line * 0.35)
		for k in 9:
			var x := c.x - spread * 0.7 + k * spread * 0.16
			var sag := sin(float(k) / 8.0 * PI) * 2.0
			var col: Color = Palette.PEOPLE[(k + line) % 4]
			layer.draw_rect(Rect2(Vector2(x, y + sag).floor(), Vector2(2, 2)), col)
	if int(t * 2.0) % 6 == 0:
		var burst := c + Vector2(sin(t) * spread * 0.4, -spread - 6.0)
		for k in 8:
			var ang := k * TAU / 8.0
			layer.draw_rect(Rect2((burst + Vector2(cos(ang), sin(ang)) * 4.0).floor(), Vector2.ONE), Palette.PEOPLE[k % 4].lightened(0.3))


static func _dancers(layer: LifeLayer, c: Vector2, p: People, t: float, n: int) -> void:
	for k in n:
		var ang := t * 0.8 + k * TAU / n
		var at := c + Vector2(cos(ang) * 6.0, sin(ang) * 3.0 + 3.0)
		var hop := absf(sin(t * 7.0 + k)) * 2.0
		LifeWork.person(layer, at, Palette.PEOPLE[p.season].lightened(0.2), hop)
		layer.draw_rect(Rect2((at + Vector2(-2, -5 - hop)).floor(), Vector2(1, 2)), LifeWork.SKIN)
		layer.draw_rect(Rect2((at + Vector2(1, -5 - hop)).floor(), Vector2(1, 2)), LifeWork.SKIN)


static func _stalls(layer: LifeLayer, c: Vector2, _spread: float, t: float) -> void:
	var goods := ["y", "r", "l", "g"]
	for k in 4:
		var at := c + Vector2((k % 2) * 11.0 - 5.5 + (k / 2) * 3.0, (k / 2) * 7.0 - 1.0)
		var g: String = goods[k]
		var rows := ["CtCtCtC", "tCtCtCt", "w.....w", "w." + g + g + g + ".w", "wbbbbbw"]
		PixSprite.draw(layer, at, rows, ["stall" + g, Palette.PEOPLE[k % 4], k % 2 == 1])
	for k in 3:
		var walk := fmod(t * 0.25 + k * 0.33, 1.0)
		var at := c + Vector2(-8.0 + walk * 16.0, 2.5 + k * 1.5)
		LifeWork.person(layer, at, Palette.INK_SOFT if k % 2 == 0 else Palette.PEOPLE[k], absf(sin(t * 8.0 + k)))


static func _mourning(layer: LifeLayer, c: Vector2, spread: float, t: float) -> void:
	var pole := c + Vector2(-spread * 0.2, -spread * 0.6)
	layer.draw_rect(Rect2(pole.floor(), Vector2(1, 8)), Palette.SPACE["steel"][1])
	layer.draw_rect(Rect2((pole + Vector2(1, 3)).floor(), Vector2(4, 2)), Color("1a1626"))
	for k in 5:
		var at := c + Vector2(-8 + k * 3, 4) + Vector2(fmod(t * 1.5, 6.0), 0)
		LifeWork.person(layer, at, Color("2a2a3a"), 0.0)
		if int(t * 3.0 + k) % 4 == 0:
			layer.draw_rect(Rect2((at + Vector2(1, -4)).floor(), Vector2(1, 1)), Palette.GOLD)


static func _shutters(layer: LifeLayer, c: Vector2, spread: float, t: float) -> void:
	for k in 5:
		var ang := k * 1.3 + 0.4
		var run := fmod(t * 0.6 + k * 0.2, 1.0)
		var at := c + Vector2(cos(ang), sin(ang) * 0.7) * spread * (1.2 - run)
		LifeWork.person(layer, at, Palette.INK_SOFT, absf(sin(t * 14.0 + k)) * 1.2)
	for k in 6:
		var at := c + Vector2(sin(k * 2.1) * spread * 0.5, cos(k * 1.7) * spread * 0.3 - 3.0)
		layer.draw_rect(Rect2(at.floor(), Vector2(2, 2)), Color("3a2a1a"))


static func _queue(layer: LifeLayer, c: Vector2, p: People, t: float) -> void:
	var store := c + Vector2(8, 2)
	layer.draw_rect(Rect2(store + Vector2(-3, -5), Vector2(6, 5)), Palette.ART["wood"])
	layer.draw_rect(Rect2(store + Vector2(-4, -6), Vector2(8, 1)), Palette.ART["bark"])
	for k in 6:
		var at := store + Vector2(-6 - k * 3, 1)
		LifeWork.person(layer, at, Palette.PEOPLE[p.season].darkened(0.35), 0.0 if int(t * 2.0 + k) % 5 else 0.5)


static func _miasma(layer: LifeLayer, c: Vector2, spread: float, t: float) -> void:
	for k in 14:
		var ph := fmod(t * 0.3 + k * 0.07, 1.0)
		var at := c + Vector2(sin(k * 2.7 + t * 0.5) * spread * 0.7, -ph * spread)
		layer.draw_rect(Rect2(at.floor(), Vector2(2, 1)), Color(0.5, 0.8, 0.3, 0.55 * (1.0 - ph)))
	for k in 3:
		var at := c + Vector2(-6 + k * 6, 4)
		LifeWork.person(layer, at, Color("2a2a3a"), 0.0)
		layer.draw_rect(Rect2((at + Vector2(0, -4)).floor(), Vector2(2, 1)), Color.WHITE)


static func _prayer(layer: LifeLayer, c: Vector2, t: float) -> void:
	var glow := 0.25 + 0.15 * sin(t * 2.0)
	layer.draw_rect(Rect2(c + Vector2(-3, -60), Vector2(6, 60)), Color(1.0, 0.95, 0.7, glow * 0.5))
	layer.draw_rect(Rect2(c + Vector2(-1, -60), Vector2(2, 60)), Color(1.0, 1.0, 0.85, glow))
	for k in 6:
		var ang := k * TAU / 6.0
		var at := c + Vector2(cos(ang) * 9.0, sin(ang) * 4.0 + 3.0)
		layer.draw_rect(Rect2((at + Vector2(-1, -2)).floor(), Vector2(2, 2)), Palette.INK_SOFT)
		layer.draw_rect(Rect2((at + Vector2(-1, -3)).floor(), Vector2(2, 1)), LifeWork.SKIN)


static func _puddles(layer: LifeLayer, c: Vector2, spread: float) -> void:
	for k in 5:
		var at := c + Vector2(sin(k * 3.3) * spread * 0.6, cos(k * 2.1) * spread * 0.35)
		layer.draw_rect(Rect2(at.floor(), Vector2(4, 1)), Color(0.5, 0.75, 1.0, 0.5))
