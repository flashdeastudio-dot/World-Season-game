@tool
class_name Naval
extends RefCounted

const PIERS_MAX := 8
const RETRY := 8
const SEARCHES := 2
const BRIDGE_CHECKS := 6

const HALF := Vector2(0.5, 0.5)

static var search_key := ""
static var search_left := 0
static var walk_key := ""
static var walk_cache := PackedByteArray()
static var walk_mask := PackedByteArray()


static func update(w: World) -> void:
	var at := w.day % Balance.BRIDGE_EVERY
	if at == 7:
		_prune(w)
	for p in w.peoples:
		if at == 7 + p.season * Balance.BRIDGE_EVERY / 4 and not p.fallen and p.era >= 1:
			_bridge(w, p)


static func center(i: int) -> Vector2:
	return Vector2(i % WorldCore.W, i / WorldCore.W) + HALF


static func water(w: World, i: int) -> bool:
	return w.terrain[i] == WorldCore.WATER and not Calendar.frozen(w, i) and not w.plus.bridges.has(i)


static func ford(w: World, i: int) -> bool:
	var x := i % WorldCore.W
	var y := i / WorldCore.W
	return (_dry(w, x - 1, y) and _dry(w, x + 1, y)) or (_dry(w, x, y - 1) and _dry(w, x, y + 1))


static func _dry(w: World, x: int, y: int) -> bool:
	return w.inside(x, y) and w.terrain[w.idx(x, y)] != WorldCore.WATER


static func walkable(w: World, i: int) -> bool:
	return not water(w, i) or ford(w, i)


static func road_clear(w: World, a: Vector2, b: Vector2) -> bool:
	return _clear(w, a, b, true)


static func line_cells(w: World, a: Vector2, b: Vector2) -> Array[int]:
	var out: Array[int] = []
	var n := maxi(1, ceili(a.distance_to(b) * 2.0))
	for k in n + 1:
		var c := Vector2i(a.lerp(b, float(k) / n).floor())
		if w.inside(c.x, c.y) and (out.is_empty() or out[-1] != w.idx(c.x, c.y)):
			out.append(w.idx(c.x, c.y))
	return out


static func _clear(w: World, a: Vector2, b: Vector2, cars: bool) -> bool:
	for i in line_cells(w, a, b):
		if (water(w, i) if cars else not walkable(w, i)) or w.season[i] == WorldCore.VOID:
			return false
	return true


static func can_ship(w: World, p: People, a: Army) -> bool:
	return March.can_sail(p, a) and not Sea.ports(w, p).is_empty()


static func transport(era: int) -> String:
	if era >= 4:
		return "landing"
	if era == 3:
		return "steamer"
	return "galleon" if era == 2 else "ladya"


static func docks(w: World, p: People) -> Dictionary:
	var out := {}
	for pr in w.plus.piers:
		if int(pr["o"]) == p.season:
			var c: Vector2i = pr["c"]
			out[w.idx(c.x, c.y)] = pr["s"]
	for st in Sea.ports(w, p):
		out[w.idx(st.pos.x, st.pos.y)] = Sea.harbor_of(w, st)
	return out


static func waypoint(w: World, a: Army, goal: Vector2) -> Vector2:
	if a.via.is_empty():
		return goal
	if a.via_for != goal:
		a.via.clear()
		a.via_for = Vector2(NAN, NAN)
		return goal
	while a.via.size() > 1 and _clear(w, a.pos, center(a.via[1]), false):
		a.via.pop_front()
	var c := center(a.via[0])
	if a.pos.distance_to(c) < 0.35:
		a.via.pop_front()
		if a.via.is_empty():
			a.via_for = Vector2(NAN, NAN)
			return goal
		return center(a.via[0])
	return c


static func blocked(w: World, p: People, a: Army, goal: Vector2) -> bool:
	var cell := Vector2i(a.pos.floor())
	var ship := can_ship(w, p, a)
	var near := docks(w, p) if ship else {}
	for land: int in near:
		if center(land).distance_to(a.pos) <= Balance.PIER_REACH:
			_embark(w, p, a, near[land])
			return true
	if a.via_for != goal and w.inside(cell.x, cell.y) and _may_search(w):
		a.via_for = goal
		a.via.clear()
		var gcell := Vector2i(goal.floor())
		var gi := w.idx(clampi(gcell.x, 0, WorldCore.W - 1), clampi(gcell.y, 0, WorldCore.H - 1))
		var path: Array[int] = []
		if w.day >= a.retry:
			path = _path(w, w.idx(cell.x, cell.y), gi, {}, 0)
			if path.is_empty():
				a.retry = w.day + RETRY
		var limit := Vector2(cell).distance_to(Vector2(gcell)) * Balance.DETOUR_MULT + Balance.DETOUR_PLUS
		if not path.is_empty() and (not ship or path.size() <= limit):
			a.via.assign(path)
			return true
		if ship:
			path = _path(w, w.idx(cell.x, cell.y), -1, near, Balance.PIER_SEARCH)
			if not path.is_empty():
				a.via.assign(path)
				return true
			var sea := _shore(w, cell, goal)
			if sea.x >= 0 and w.terrain[w.idx(cell.x, cell.y)] != WorldCore.WATER and TechTree.knows(p, "piers"):
				_build_pier(w, p, a, cell, sea)
				return true
	var wait: int = a.wait
	a.wait = wait + 1
	return wait <= 60 or a.ctrl


static func _may_search(w: World) -> bool:
	var key := "%d_%d" % [w.get_instance_id(), w.day]
	if key != search_key:
		search_key = key
		search_left = SEARCHES
	if search_left <= 0:
		return false
	search_left -= 1
	return true


static func _walk(w: World, j: int) -> bool:
	var v := walk_cache[j]
	if v == 0:
		v = 2 if walkable(w, j) else 1
		walk_cache[j] = v
	return v == 2


static func _walk_reset(w: World) -> void:
	var key := "%d_%d_%d_%d" % [w.get_instance_id(), w.day, w.dirty_list.size(), w.plus.bridges.size()]
	if key == walk_key:
		return
	walk_key = key
	if Native.on():
		walk_mask = Native.run(
			"walk_mask",
			[
				w.terrain,
				w.season,
				w.biome,
				w.height,
				Native.keys(w.plus.bridges),
				Calendar.part(w.day) == Calendar.WINTER,
				WorldCore.W,
				WorldCore.H,
				PackedInt32Array([WorldCore.WATER, WorldCore.VOID, WorldCore.WINTER, Biomes.COLD_SEA]),
				MapGen.SHALLOW * 0.35
			]
		)
		return
	if walk_cache.size() != WorldCore.N:
		walk_cache.resize(WorldCore.N)
	walk_cache.fill(0)


static func _path(w: World, start: int, goal: int, targets: Dictionary, max_depth: int) -> Array[int]:
	_walk_reset(w)
	if Native.on():
		var found: Array[int] = []
		found.assign(Native.run("grid_path", [walk_mask, WorldCore.W, WorldCore.H, start, goal, Native.keys(targets), max_depth, Balance.PATH_LIMIT]))
		return found
	var came := PackedInt32Array()
	came.resize(WorldCore.N)
	came.fill(-1)
	var depth := PackedInt32Array()
	depth.resize(WorldCore.N)
	came[start] = start
	var queue := PackedInt32Array()
	queue.resize(WorldCore.N)
	queue[0] = start
	var tail := 1
	var head := 0
	var found := -1
	var wide := WorldCore.W
	var last := WorldCore.N - wide
	var ter := w.terrain
	var sea := w.season
	var step := PackedInt32Array([-1, 1, -wide, wide])
	while head < tail and head < Balance.PATH_LIMIT:
		var i := queue[head]
		head += 1
		if i != start and (i == goal if goal >= 0 else targets.has(i)):
			found = i
			break
		if max_depth > 0 and depth[i] >= max_depth:
			continue
		var x := i % wide
		for k in 4:
			if (k == 0 and x == 0) or (k == 1 and x == wide - 1) or (k == 2 and i < wide) or (k == 3 and i >= last):
				continue
			var j := i + step[k]
			if came[j] < 0 and sea[j] != WorldCore.VOID and (ter[j] != WorldCore.WATER or _walk(w, j)):
				came[j] = i
				depth[j] = depth[i] + 1
				queue[tail] = j
				tail += 1
	var out: Array[int] = []
	if found < 0:
		return out
	var k := found
	while k != start:
		out.append(k)
		k = came[k]
	out.reverse()
	return out


static func _shore(w: World, cell: Vector2i, goal: Vector2) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_d := 1e9
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var c := cell + Vector2i(dx, dy)
			if w.inside(c.x, c.y) and water(w, w.idx(c.x, c.y)) and not ford(w, w.idx(c.x, c.y)):
				var d := (Vector2(c) + HALF).distance_to(goal)
				if d < best_d:
					best_d = d
					best = c
	return best


static func _build_pier(w: World, p: People, a: Army, cell: Vector2i, sea: Vector2i) -> void:
	var slow := p.wood < Balance.PIER_WOOD
	if not slow:
		p.wood -= Balance.PIER_WOOD
	a.frozen = Balance.PIER_DAYS * (2 if slow else 1)
	w.plus.piers.append({"c": cell, "s": sea, "o": p.season, "day": w.day})
	var mine := w.plus.piers.filter(func(pr: Dictionary) -> bool: return int(pr["o"]) == p.season)
	if mine.size() > PIERS_MAX:
		w.plus.piers.erase(mine[0])
	if p.season == w.player:
		w.log_event("Армия строит причал, чтобы погрузиться на корабли")


static func _embark(w: World, p: People, a: Army, sea: Vector2i) -> void:
	a.boat = true
	a.ship = transport(p.era)
	a.pos = Vector2(sea) + HALF
	a.via.clear()
	a.via_for = Vector2(NAN, NAN)
	if p.season == w.player:
		w.cue("horn")
		w.log_event("Армия погрузилась на %s" % Balance.TRANSPORT_NAMES[a.ship])


static func sail_speed(p: People, a: Army) -> float:
	var stats: Array = Balance.TRANSPORTS.get(a.ship, Balance.TRANSPORTS["ladya"])
	return TechBranches.sail(p) * sqrt(float(stats[0]))


static func armor(p: People, a: Army) -> float:
	var stats: Array = Balance.TRANSPORTS.get(a.ship, Balance.TRANSPORTS["ladya"])
	return TechBranches.armor(p, float(stats[1]))


static func _bridge(w: World, p: People) -> void:
	if not TechTree.knows(p, "bridges") or p.wood < Balance.BRIDGE_WOOD or p.stone < Balance.BRIDGE_STONE:
		return
	var pairs: Array = []
	for k in p.settlements.size():
		for j in range(k + 1, p.settlements.size()):
			var a := Vector2(p.settlements[k].pos) + HALF
			var b := Vector2(p.settlements[j].pos) + HALF
			if a.distance_to(b) > Balance.BRIDGE_DIST:
				continue
			var wet := _wet(w, a, b)
			if wet.is_empty() or wet.size() > Balance.BRIDGE_MAX or _bridged_near(w, wet[0]):
				continue
			pairs.append([p.settlements[k].pos, p.settlements[j].pos, wet])
	if pairs.is_empty():
		return
	@warning_ignore("integer_division")
	var shift := (w.day / Balance.BRIDGE_EVERY) % pairs.size()
	var checks := 0
	for n in pairs.size():
		var pair: Array = pairs[(n + shift) % pairs.size()]
		var sa: Vector2i = pair[0]
		var sb: Vector2i = pair[1]
		if not Roads.apart(w, sa, sb):
			if checks >= BRIDGE_CHECKS:
				return
			checks += 1
			if Roads.linked(w, sa, sb):
				continue
		for i: int in pair[2]:
			w.plus.bridges[i] = p.season * 16 + mini(p.era, 15)
		p.wood -= Balance.BRIDGE_WOOD
		p.stone -= Balance.BRIDGE_STONE
		if p.season == w.player:
			w.log_event("Между нашими городами построен мост")
		return


static func _wet(w: World, a: Vector2, b: Vector2) -> Array[int]:
	var out: Array[int] = []
	var none: Array[int] = []
	var runs := 0
	var was_wet := false
	for i in line_cells(w, a, b):
		if w.season[i] == WorldCore.VOID or w.plus.bridges.has(i):
			return none
		var wet := w.terrain[i] == WorldCore.WATER
		if wet and not was_wet:
			runs += 1
		was_wet = wet
		if wet and not out.has(i):
			out.append(i)
	if runs != 1:
		return none
	return out


static func _bridged_near(w: World, i: int) -> bool:
	for j: int in w.plus.bridges:
		if center(j).distance_to(center(i)) < Balance.BRIDGE_GAP:
			return true
	return false


static func _prune(w: World) -> void:
	var keys: Array = w.plus.bridges.keys()
	keys.sort()
	var kept: Array[int] = []
	for i: int in keys:
		var lone := true
		for j in kept:
			var d := center(j).distance_to(center(i))
			if d < Balance.BRIDGE_GAP and d > 1.5:
				lone = false
		var crowd := 0
		for j in kept:
			crowd += int(center(j).distance_to(center(i)) <= 1.5)
		if lone and crowd < Balance.BRIDGE_MAX:
			kept.append(i)
		else:
			w.plus.bridges.erase(i)


static func wreck(w: World, at: Vector2, r: float, chance: float) -> int:
	var lost := 0
	for i: int in w.plus.bridges.keys():
		if center(i).distance_to(at) <= r and w.rng.randf() < chance:
			w.plus.bridges.erase(i)
			lost += 1
	for k in range(w.plus.piers.size() - 1, -1, -1):
		var c: Vector2i = w.plus.piers[k]["c"]
		if (Vector2(c) + HALF).distance_to(at) <= r and w.rng.randf() < chance:
			w.plus.piers.remove_at(k)
			lost += 1
	return lost


static func land_near(w: World, at: Vector2) -> Vector2:
	for r in range(1, 12):
		for i in w.cells_in(at, float(r)):
			if w.terrain[i] != WorldCore.WATER:
				return center(i)
	return at
