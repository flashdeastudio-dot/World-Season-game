@tool
class_name Tactics
extends RefCounted

const RETREAT := 0.45
const HEALED := 0.9
const CROWD := 18


static func update(w: World, p: People) -> void:
	for a in p.armies:
		if not (not is_nan(a.full)):
			a.full = a.size
	if w.day % 3 == (p.season % 3):
		for a in p.armies:
			if not a.ctrl:
				_think(w, p, a)
	if w.day % 5 == p.season:
		_merge(p)


static func healing(a: Army) -> bool:
	return a.heal


static func _think(w: World, p: People, a: Army) -> void:
	var size := a.size
	var full := a.full_size()
	if healing(a):
		if p.armies.size() > CROWD or (a.since >= 0 and w.day - a.since > 150):
			_disband(p, a)
			return
		_heal(w, p, a, size, full)
		return
	var threat := _threat(w, p, a)
	if size < full * RETREAT and threat > size * 0.8 and p.armies.size() <= CROWD:
		var home := _home(p, a.pos)
		if home != Vector2.ZERO:
			a.heal = true
			a.since = w.day
			a.target = Command.NO_TARGET
			a.dest = home
			w.count_stat("retreats")
		return
	if a.target != Command.NO_TARGET and w.day % 12 == p.season * 3:
		var better := _weakest(w, p, a)
		if better != Command.NO_TARGET:
			a.target = better


static func _heal(w: World, p: People, a: Army, size: float, full: float) -> void:
	var dest: Vector2 = a.goal()
	if Vector2(a.pos).distance_to(dest) > 1.2:
		return
	var st := _city_at(p, Vector2i(dest.floor()))
	var rate := 0.025 * (1.0 + Buildings.level_of(st, "hospital") if st != null else 1.0)
	a.size = minf(full, size + full * rate)
	if a.size >= full * HEALED:
		a.heal = false
		Strategy.on_raise(w, p, a)
		if a.hold:
			return
		var goal := _weakest(w, p, a)
		if goal == Command.NO_TARGET:
			_disband(p, a)
		else:
			a.target = goal


static func _disband(p: People, a: Army) -> void:
	var st := _city_at(p, Vector2i(Vector2(a.goal()).floor()))
	if st != null:
		st.pop = st.pop + a.size * 0.3
	a.size = 0.0
	a.heal = false


static func _threat(w: World, p: People, a: Army) -> float:
	var pos: Vector2 = a.pos
	var power := 0.0
	for q in w.peoples:
		if q == p or not w.at_war(p.season, q.season):
			continue
		for e in q.armies:
			if Vector2(e.pos).distance_to(pos) < 4.0:
				power += e.size
	return power


static func _home(p: People, pos: Vector2) -> Vector2:
	var best := Vector2.ZERO
	var best_d := 1e9
	for st in p.settlements:
		var c := Vector2(st.pos) + Vector2(0.5, 0.5)
		var d := c.distance_to(pos)
		if d < best_d:
			best_d = d
			best = c
	return best


static func _city_at(p: People, cell: Vector2i) -> Settlement:
	for st in p.settlements:
		if st.pos == cell:
			return st
	return null


static func _weakest(w: World, p: People, a: Army) -> Vector2i:
	var pos: Vector2 = a.pos
	var best := Command.NO_TARGET
	var best_score := -1.0
	for q in w.peoples:
		if q == p or q.fallen or not w.at_war(p.season, q.season):
			continue
		for st in q.settlements:
			var d := Vector2(st.pos).distance_to(pos)
			if d > 25.0:
				continue
			var guard := st.pop * (1.0 + 0.3 * Buildings.level_of(st, "walls"))
			var score := a.size / maxf(1.0, guard) / (1.0 + d * 0.08)
			if score > best_score:
				best_score = score
				best = st.pos
	return best


static func _merge(p: People) -> void:
	for i in range(p.armies.size() - 1, 0, -1):
		var a: Army = p.armies[i]
		if a.ctrl or healing(a):
			continue
		for j in i:
			var b: Army = p.armies[j]
			if b.ctrl or healing(b) or b.target != a.target:
				continue
			if Vector2(a.pos).distance_to(b.pos) < 1.5 and a.kind == b.kind:
				b.size = b.size + a.size
				b.full = float(b.full_size()) + float(a.full_size())
				p.armies.remove_at(i)
				break
