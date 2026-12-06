@tool
class_name FirstCity
extends RefCounted

const KEY := "wait_city"
const GAP := 9.0
const HEART := 14.0
const VILLAGES := 2


static func begin(w: World, seats: Array) -> void:
	var wait: Array = []
	for s: int in seats:
		if s < 0 or s >= w.peoples.size() or wait.has(s):
			continue
		var p := w.peoples[s]
		for k in range(p.settlements.size() - 1, -1, -1):
			w.remove_settlement(p, k)
		for i in WorldCore.N:
			if w.season[i] == s:
				w.set_season(i, WorldCore.NONE, 0.5)
		wait.append(s)
	w._rebuild_caches()
	w.choices.flags[KEY] = wait


static func waiting(w: World) -> bool:
	return w != null and not (w.choices.flags.get(KEY, []) as Array).is_empty()


static func needs(w: World, s: int) -> bool:
	return w != null and (w.choices.flags.get(KEY, []) as Array).has(s)


static func left(w: World) -> Array:
	return w.choices.flags.get(KEY, []) if w != null else []


static func block(w: World, cell: Vector2i) -> String:
	if not w.inside(cell.x, cell.y):
		return "за краем мира"
	var i := w.idx(cell.x, cell.y)
	if w.terrain[i] == WorldCore.WATER:
		return "на воде город не построить"
	if w.terrain[i] == WorldCore.MOUNTAIN:
		return "в горах город не построить"
	if w.season[i] != WorldCore.NONE:
		return "эта земля уже занята"
	if Vector2(cell).distance_to(Vector2(w.void_spread.core)) < HEART:
		return "слишком близко к Сердцу Безвременья"
	for p in w.peoples:
		for st in p.settlements:
			if Vector2(st.pos).distance_to(Vector2(cell)) < GAP:
				return "слишком близко к чужому городу"
	return "" if w.can_settle(cell) else "здесь нельзя селиться"


static func place(w: World, p: People, cell: Vector2i) -> bool:
	if not needs(w, p.season) or block(w, cell) != "":
		return false
	w.add_settlement(p, cell, 60.0)
	var placed := 0
	var tries := 0
	while placed < VILLAGES and tries < 200:
		tries += 1
		var at := cell + Vector2i(w.rng.randi_range(-6, 6), w.rng.randi_range(-5, 5))
		if at != cell and w.can_settle(at) and w.season[w.idx(at.x, at.y)] == WorldCore.NONE:
			w.add_settlement(p, at, 35.0)
			placed += 1
	for st in p.settlements:
		for i in w.cells_in(Vector2(st.pos) + Vector2(0.5, 0.5), Borders.START_RADIUS):
			if w.terrain[i] != WorldCore.WATER and w.season[i] == WorldCore.NONE:
				w.set_season(i, p.season, 0.8)
	var wait: Array = w.choices.flags.get(KEY, [])
	wait.erase(p.season)
	w.choices.flags[KEY] = wait
	w.log_event("%s основал первый город" % World.PEOPLE[p.season])
	return true
