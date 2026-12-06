@tool
class_name LifeWork
extends RefCounted

const CELL := 10.0
const SKIN := Color("e8c39e")


static func person(ci: CanvasItem, at: Vector2, col: Color, bob: float) -> void:
	var p := at.floor() + Vector2(0, -roundf(bob))
	ci.draw_rect(Rect2(p + Vector2(-1, -3), Vector2(2, 3)), col)
	ci.draw_rect(Rect2(p + Vector2(-1, -4), Vector2(2, 1)), SKIN)
	ci.draw_rect(Rect2(p + Vector2(-1, 0), Vector2(1, 1)), col.darkened(0.5))
	ci.draw_rect(Rect2(p + Vector2(0, 0), Vector2(1, 1)), col.darkened(0.5))


static func fires(layer: LifeLayer) -> void:
	var w := layer.world
	var t := layer.time
	for f in w.fires:
		var c := (Vector2(f["pos"]) + Vector2(0.5, 0.5)) * CELL
		if not layer.view.has_point(c):
			continue
		var heat := clampf(float(f["heat"]), 0.1, 1.6)
		for k in 6:
			var ox := sin(k * 2.3) * 4.0
			var h := (2.0 + absf(sin(t * 9.0 + k * 1.7)) * 4.0) * heat
			layer.draw_rect(Rect2(c + Vector2(ox - 1, -h), Vector2(2, h)), Color(1.0, 0.45, 0.1, 0.85))
			layer.draw_rect(Rect2(c + Vector2(ox - 0.5, -h * 0.6), Vector2(1, h * 0.6)), Color(1.0, 0.85, 0.3, 0.9))
		for k in 4:
			var ph := fmod(t * 0.4 + k * 0.25, 1.0)
			var sp := c + Vector2(sin(k * 3.0) * 3.0, -6.0 - ph * 18.0) + w.weather.wind() * ph * 14.0
			layer.draw_circle(sp, 1.5 + ph * 3.5, Color(0.25, 0.24, 0.26, 0.5 * (1.0 - ph)))
		if f["city"] and layer.zoom >= layer.people_zoom:
			_brigade(layer, f, c)
			_flee(layer, c, t, int(f["pos"].x))


static func _brigade(layer: LifeLayer, f: Dictionary, c: Vector2) -> void:
	var w := layer.world
	var water := Fires.water_near(w, f["pos"])
	var src := (Vector2(water) + Vector2(0.5, 0.5)) * CELL if water != Vector2i(-1, -1) else c + Vector2(14, 8)
	var owner := w.owner_of(f["pos"])
	var col: Color = Palette.PEOPLE[owner.season] if owner != null else Color.GRAY
	var n := 6
	for k in n:
		var at := src.lerp(c + Vector2(4, 2), float(k) / (n - 1))
		person(layer, at, col, absf(sin(layer.time * 6.0 + k)) * 0.8)
	var pass_t := fmod(layer.time * 0.9, 1.0)
	var bucket := src.lerp(c + Vector2(4, 2), pass_t) + Vector2(0, -4)
	layer.draw_rect(Rect2(bucket.floor(), Vector2(2, 2)), Palette.SPACE["lab"])
	if pass_t > 0.9:
		for k in 4:
			layer.draw_rect(Rect2((c + Vector2(k - 2, -3 - k % 2)).floor(), Vector2(1, 1)), Color(0.6, 0.85, 1.0, 0.9))


static func _flee(layer: LifeLayer, c: Vector2, t: float, seed_value: int) -> void:
	for k in 4:
		var ang := k * 1.6 + seed_value
		var run := fmod(t * 0.5 + k * 0.27, 1.0)
		var at := c + Vector2(cos(ang), sin(ang) * 0.7) * (4.0 + run * 16.0)
		person(layer, at, Palette.INK_SOFT, absf(sin(t * 14.0 + k)) * 1.2)
		layer.draw_rect(Rect2((at + Vector2(-2, -5)).floor(), Vector2(1, 2)), SKIN)
		layer.draw_rect(Rect2((at + Vector2(1, -5)).floor(), Vector2(1, 2)), SKIN)


static func lumber(layer: LifeLayer, p: People, st: Settlement, spots: Dictionary) -> void:
	if p.era >= 5 or layer.zoom < layer.people_zoom:
		return
	var w := layer.world
	var pos: Vector2i = st.pos
	var lv := st.shown()
	var memo: Array = spots.get(pos, [Vector2i(-1, -1), -99.0])
	var tree: Vector2i = memo[0]
	var stale := layer.time - float(memo[1]) > 3.0
	if stale or (tree != Vector2i(-1, -1) and not Timber.forest(w, w.idx(tree.x, tree.y))):
		tree = Vector2i(-1, -1)
		if stale:
			for i in w.cells_in(Vector2(pos) + Vector2(0.5, 0.5), 2.5 + lv * 0.8):
				if Timber.forest(w, i):
					tree = Vector2i(i % World.W, i / World.W)
					break
		spots[pos] = [tree, layer.time]
	if tree == Vector2i(-1, -1):
		return
	var home := (Vector2(pos) + Vector2(0.5, 0.5)) * CELL
	var wood := (Vector2(tree) + Vector2(0.5, 0.8)) * CELL
	var col: Color = Palette.PEOPLE[p.season].darkened(0.2)
	for k in mini(1 + lv / 2, 3):
		var ph := fmod(layer.time * 0.06 + k * 0.33 + (People.cell_hash(pos) % 100) * 0.01, 1.0)
		var at := home
		var carry := false
		if ph < 0.4:
			at = home.lerp(wood, ph / 0.4)
		elif ph < 0.6:
			at = wood + Vector2(-3 + k * 2, 0)
			var swing := sin(layer.time * 10.0 + k) > 0.0
			layer.draw_rect(Rect2((at + Vector2(1, -5 if swing else -3)).floor(), Vector2(1, 3 if swing else 1)), Palette.SPACE["steel"][2])
			if swing:
				layer.draw_rect(Rect2((wood + Vector2(1, -3)).floor(), Vector2(1, 1)), Palette.ART["wood_light"])
		else:
			at = wood.lerp(home, (ph - 0.6) / 0.4)
			carry = true
		person(layer, at, col, absf(sin(layer.time * 8.0 + k)) * 0.6 if ph < 0.4 or carry else 0.0)
		if carry:
			layer.draw_rect(Rect2((at + Vector2(-3, -5)).floor(), Vector2(6, 1)), Palette.ART["wood"])


static func medics(layer: LifeLayer, p: People) -> void:
	if layer.zoom < layer.people_zoom:
		return
	for a in p.armies:
		if not Tactics.healing(a):
			continue
		var dest: Vector2 = a.goal()
		var camp := dest * CELL + Vector2(9, 4)
		if layer.view.has_point(camp):
			layer.draw_rect(Rect2(camp + Vector2(-4, -4), Vector2(8, 4)), Color("e8e4d8"))
			layer.draw_rect(Rect2(camp + Vector2(-5, -1), Vector2(10, 1)), Color("b8b4a8"))
			layer.draw_rect(Rect2(camp + Vector2(-1, -4), Vector2(2, 3)), Palette.CITY_COMMON["heal"])
			layer.draw_rect(Rect2(camp + Vector2(-2, -3), Vector2(4, 1)), Palette.CITY_COMMON["heal"])
		var army := Vector2(a.pos) * CELL
		var ph := fmod(layer.time * 0.2 + (People.cell_hash(Vector2i(dest)) % 50) * 0.02, 1.0)
		var at := army.lerp(camp, ph)
		person(layer, at + Vector2(-3, 0), Color.WHITE, absf(sin(layer.time * 8.0)) * 0.6)
		person(layer, at + Vector2(3, 0), Color.WHITE, absf(sin(layer.time * 8.0 + 1.0)) * 0.6)
		layer.draw_rect(Rect2((at + Vector2(-3, -3)).floor(), Vector2(7, 1)), Palette.ART["wood_light"])
		layer.draw_rect(Rect2((at + Vector2(-1, -4)).floor(), Vector2(3, 1)), Palette.PEOPLE[p.season])
