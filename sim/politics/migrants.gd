@tool
class_name Migrants
extends RefCounted

const LOW := 40.0
const RICH := 120.0
const REACH := 26.0
const SHARE := 0.08
const CART := 10.0


static func send(w: World, p: People) -> bool:
	var poor: Settlement = null
	for st in p.settlements:
		if st.pop < LOW and (poor == null or st.pop < poor.pop):
			poor = st
	if poor == null:
		return false
	var rich: Settlement = null
	for st in p.settlements:
		var d := Vector2(st.pos).distance_to(Vector2(poor.pos))
		var next := _nearest(p, st) == poor or _nearest(p, poor) == st
		if st != poor and next and st.pop > RICH and d < REACH and (rich == null or st.pop > rich.pop):
			rich = st
	if rich == null or not Roads.linked(w, rich.pos, poor.pos):
		return false
	var men := minf(rich.pop * SHARE, CART * (1.0 + 0.3 * p.era))
	rich.pop -= men
	var d := Vector2(rich.pos).distance_to(Vector2(poor.pos))
	var gold := d * Balance.CARAVAN_GOLD * 0.3 * (1.0 + 0.3 * p.era)
	w.caravans.append({"o": p.season, "a": rich.pos, "b": poor.pos, "t": 0.0, "v": 1.0 / maxf(4.0, d * 2.0), "g": gold, "p": -1, "m": men})
	return true


static func _nearest(p: People, st: Settlement) -> Settlement:
	var best: Settlement = null
	var best_d := 1e9
	for o in p.settlements:
		var d := Vector2(o.pos).distance_to(Vector2(st.pos))
		if o != st and d < best_d:
			best_d = d
			best = o
	return best


static func pending(w: WorldCore, cell: Vector2i) -> bool:
	for c in w.caravans:
		if c.get("f", false) and Vector2(c["b"]).distance_to(Vector2(cell)) < Balance.CITY_GAP:
			return true
	return false


static func found(w: World, p: People, cell: Vector2i, men: float, from: Settlement = null) -> bool:
	var src := from
	if src == null:
		var best := 1e9
		for st in p.settlements:
			var d := Vector2(st.pos).distance_to(Vector2(cell))
			if st.pop > men + 10.0 and d < best:
				best = d
				src = st
	if src == null or not Roads.linked(w, src.pos, cell):
		return false
	var dist := Vector2(src.pos).distance_to(Vector2(cell))
	src.pop -= men
	w.caravans.append({"o": p.season, "a": src.pos, "b": cell, "t": 0.0, "v": 1.0 / maxf(4.0, dist * 2.0), "g": 0.0, "p": -1, "m": men, "f": true})
	return true
