@tool
class_name Claims
extends RefCounted

const RADIUS := 2.7
const NEAR := 3.0
const CLICKS := {"land": 6, "city": 10}
const KINDS := ["gold", "wood", "stone", "faith"]


static func kind_at(w: World, s: int, cell: Vector2i) -> String:
	if not w.inside(cell.x, cell.y):
		return ""
	var i := w.idx(cell.x, cell.y)
	if w.terrain[i] == WorldCore.WATER:
		return ""
	if w.season[i] == s:
		return "city" if w.can_settle(cell) else ""
	if w.season[i] == WorldCore.NONE and _touches(w, s, cell):
		return "land"
	return ""


static func city_cost(p: People) -> float:
	return Balance.CLAIM_CITY_COST * (1.0 + 0.25 * p.settlements.size())


static func block(p: People, kind: String) -> String:
	if kind != "city":
		return ""
	if p.settlements.size() >= Balance.MAX_SETTLEMENTS:
		return "больше поселений не прокормить"
	if p.gold < city_cost(p):
		return "нужно %d золота" % ceili(city_cost(p))
	return ""


static func claim(w: World, p: People, cell: Vector2i) -> bool:
	if kind_at(w, p.season, cell) != "land":
		return false
	for i in w.cells_in(Vector2(cell) + Vector2(0.5, 0.5), RADIUS):
		if w.terrain[i] != WorldCore.WATER and w.season[i] == WorldCore.NONE:
			w.set_season(i, p.season, 0.7)
	return true


static func found(w: World, p: People, cell: Vector2i) -> bool:
	if kind_at(w, p.season, cell) != "city" or block(p, "city") != "":
		return false
	if Migrants.pending(w, cell):
		return false
	p.gold -= city_cost(p)
	if Migrants.found(w, p, cell, 30.0):
		if p.season == w.player:
			w.log_event("Переселенцы вышли к новому месту: город поднимется, когда они дойдут")
		return true
	w.add_settlement(p, cell, 30.0)
	if p.season == w.player:
		w.log_event("Община основала новое поселение")
	return true


static func reward(p: People, kind: String) -> float:
	var era := float(p.era)
	match kind:
		"gold":
			return Balance.BUBBLE_GOLD * (1.0 + 0.35 * era)
		"wood":
			return Balance.BUBBLE_WOOD * (1.0 + 0.2 * era)
		"stone":
			return Balance.BUBBLE_STONE * (1.0 + 0.2 * era)
		"faith":
			return Balance.BUBBLE_FAITH * (1.0 + 0.2 * era)
	return 0.0


static func collect(p: People, kind: String) -> bool:
	var v := reward(p, kind)
	match kind:
		"gold":
			p.gold += v
		"wood":
			p.wood += v
		"stone":
			p.stone += v
		"faith":
			p.faith += v
		_:
			return false
	return true


static func _touches(w: World, s: int, cell: Vector2i) -> bool:
	for i in w.cells_in(Vector2(cell) + Vector2(0.5, 0.5), NEAR):
		if w.season[i] == s:
			return true
	return false
