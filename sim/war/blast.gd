@tool
class_name Blast
extends RefCounted

const TOXIC_DAYS := Calendar.YEAR * 5


static func strike(w: World, kind: String, at: Vector2, r: float) -> void:
	var k: Array = Balance.BLASTS[kind]
	if r <= 0.0:
		return
	Naval.wreck(w, at, r, float(k[1]))
	for i in w.cells_in(at, r):
		var c := Vector2(i % World.W, i / World.W) + Naval.HALF
		var near := 1.0 - clampf(c.distance_to(at) / r, 0.0, 1.0)
		if Timber.forest(w, i) and w.rng.randf() < float(k[2]) * (0.4 + 0.6 * near):
			w.cut[i] = Timber.STUMP
			w.cut_list.append(i)
			w.mark(i)
	if k.size() > 4 and float(k[4]) > 0.0:
		_raze(w, at, r * float(k[4]))
	if float(k[3]) > 0.0:
		for e in w.settlements_near(at, r):
			var st: Settlement = e["st"]
			var d := (Vector2(st.pos) + Naval.HALF).distance_to(at)
			Buildings.damage(w, st, float(k[3]) * (1.0 - clampf(d / r, 0.0, 1.0)))
	var cell := Vector2i(at.floor())
	if float(k[0]) <= 0.0 or not w.inside(cell.x, cell.y) or w.terrain[w.idx(cell.x, cell.y)] == World.WATER:
		return
	w.plus.craters.append({"p": at, "r": r * float(k[0]), "day": w.day, "k": kind, "days": TOXIC_DAYS if kind == "nuke" else Balance.CRATER_DAYS})
	if w.plus.craters.size() > Balance.CRATER_MAX:
		w.plus.craters.pop_front()


static func update(w: World) -> void:
	if w.day % 30 != 0:
		return
	for k in range(w.plus.craters.size() - 1, -1, -1):
		if w.day - int(w.plus.craters[k]["day"]) > int(w.plus.craters[k].get("days", Balance.CRATER_DAYS)):
			w.plus.craters.remove_at(k)


static func scarred(w: WorldCore, cell: Vector2i) -> bool:
	var c := Vector2(cell) + Vector2(0.5, 0.5)
	for cr in w.plus.craters:
		if Vector2(cr["p"]).distance_to(c) <= float(cr["r"]) * (1.0 if cr.get("k", "") == "nuke" else 0.8):
			return true
	return false


static func _raze(w: World, at: Vector2, r: float) -> void:
	for e in w.settlements_near(at, r):
		var p: People = e["people"]
		var k := p.settlements.find(e["st"]) if p.settlements.size() > 1 else -1
		if k < 0:
			continue
		w.remove_settlement(p, k)
		p.grief = maxf(p.grief, 15.0)
		if p.season == w.player:
			w.announce("Удар с неба стёр наш город с лица земли")


static func toxic(w: WorldCore, at: Vector2) -> bool:
	for cr in w.plus.craters:
		if cr.get("k", "") == "nuke" and Vector2(cr["p"]).distance_to(at) <= float(cr["r"]):
			return true
	return false


static func detour(w: WorldCore, pos: Vector2, goal: Vector2) -> Vector2:
	for cr in w.plus.craters:
		if cr.get("k", "") != "nuke":
			continue
		var c: Vector2 = cr["p"]
		var r := float(cr["r"]) + 1.0
		if goal.distance_to(c) <= r or pos.distance_to(c) <= r - 1.0:
			continue
		var near := Geometry2D.get_closest_point_to_segment(c, pos, goal)
		if near.distance_to(c) >= r:
			continue
		var dir := (goal - pos).normalized()
		var side := signf(dir.cross(c - pos))
		var around := c + Vector2(dir.y, -dir.x) * (side if side != 0.0 else 1.0) * (r + 1.0)
		return around
	return goal
