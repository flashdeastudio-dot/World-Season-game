@tool
class_name Sea
extends RefCounted

const TRADE_EVERY := 24
const PIRATE_START := 450
const PIRATE_EVERY := 140
const SPEED := {"trade": 0.32, "war": 0.42, "pirate": 0.4}
const BOAT_HIT := 0.6
const MEET := 1.6
const SIGHT := 26.0
const NAVY_MAX := 3

var ships: Array[Dictionary] = []
var next_id := 1
var paths := {}
var grid: AStarGrid2D
var grid_sig := ""
var pirate_day := PIRATE_START
var flashes: Array[Dictionary] = []


static func harbor_of(w: WorldCore, st: Settlement) -> Vector2i:
	if st.hb.is_empty():
		var h := MapGen.harbor(w, st.pos)
		st.hb = [h.x, h.y]
	var hb: Array = st.hb
	return Vector2i(int(hb[0]), int(hb[1]))


static func ports(w: WorldCore, p: People) -> Array[Settlement]:
	var out: Array[Settlement] = []
	if not TechTree.knows(p, "harbors"):
		return out
	for st in p.settlements:
		if People.level(st.pop) >= 1 and harbor_of(w, st).x >= 0:
			out.append(st)
	return out


static func water(w: WorldCore, c: Vector2i) -> bool:
	return w.inside(c.x, c.y) and w.terrain[w.idx(c.x, c.y)] == WorldCore.WATER and w.season[w.idx(c.x, c.y)] != WorldCore.VOID


func count(owner: int, kind: String) -> int:
	var n := 0
	for s in ships:
		if int(s["o"]) == owner and s["k"] == kind:
			n += 1
	return n


func route(w: WorldCore, a: Vector2i, b: Vector2i) -> PackedVector2Array:
	var key := "%d_%d_%d_%d" % [a.x, a.y, b.x, b.y]
	if paths.has(key):
		return paths[key]
	var g := _grid(w)
	var out := PackedVector2Array()
	if w.inside(a.x, a.y) and w.inside(b.x, b.y) and a != b and not g.is_point_solid(b):
		var shut := g.is_point_solid(a)
		g.set_point_solid(a, false)
		var ids := g.get_id_path(a, b)
		g.set_point_solid(a, shut)
		for k in range(1, ids.size()):
			out.append(Vector2(ids[k]) + Vector2(0.5, 0.5))
	paths[key] = out
	return out


func _grid(w: WorldCore) -> AStarGrid2D:
	var sig := "%d_%d" % [w.terrain.count(WorldCore.WATER), w.season.count(WorldCore.VOID)]
	if grid != null and sig == grid_sig:
		return grid
	grid_sig = sig
	grid = AStarGrid2D.new()
	grid.region = Rect2i(0, 0, WorldCore.W, WorldCore.H)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	grid.update()
	var ter := w.terrain
	var sea := w.season
	for i in WorldCore.N:
		if ter[i] != WorldCore.WATER or sea[i] == WorldCore.VOID:
			grid.set_point_solid(Vector2i(i % WorldCore.W, i / WorldCore.W))
	return grid


func update(w: World) -> void:
	for p in w.peoples:
		if (w.day + p.season * TRADE_EVERY / 4) % TRADE_EVERY == 0 and not p.fallen and p.era >= 1:
			_trade(w, p)
	if w.day % 30 == 5:
		for p in w.peoples:
			if not p.fallen and p.era >= 2:
				_navy(w, p)
	if w.day >= pirate_day:
		pirate_day = w.day + PIRATE_EVERY + (PIRATE_EVERY if Council.has(w, "open_seas") else 0)
		_pirate(w)
	for k in range(ships.size() - 1, -1, -1):
		if k < ships.size():
			_move(w, ships[k])
	_meet(w)
	if w.day % 2 == 0:
		_boats(w)


func _boats(w: World) -> void:
	for s in ships:
		if s["k"] == "trade":
			continue
		for p in w.peoples:
			if p.season == int(s["o"]) or (s["k"] == "war" and not w.at_war(int(s["o"]), p.season)):
				continue
			for a in p.armies:
				if not a.boat or Vector2(a.pos).distance_to(s["pos"]) >= MEET * 2.0:
					continue
				var guard := escort_of(p.season, a.pos)
				if not guard.is_empty():
					guard["goal"] = s["pos"]
					continue
				var hit := (1.0 - BOAT_HIT) * (1.0 - Naval.armor(p, a)) * (0.5 if s["k"] == "pirate" else 1.0)
				a.size = a.size * (1.0 - hit)
				w.fx_add("splash", a.pos, 12, maxi(0, int(s["o"])), 1.0)
				w.count_stat("boats_sunk")
				if p.season == w.player and w.rng.randf() < 0.3:
					w.log_event("Враг топит наши корабли с войсками! Нужна охрана флота.")


func escort_of(owner: int, at: Vector2) -> Dictionary:
	for s in ships:
		if s["k"] == "war" and int(s["o"]) == owner and Vector2(s["pos"]).distance_to(at) < Balance.ESCORT_REACH:
			return s
	return {}


func _trade(w: World, p: People) -> void:
	var mine := ports(w, p)
	if mine.is_empty() or count(p.season, "trade") >= 2 + mine.size() / 2:
		return
	var from: Settlement = mine[w.rng.randi() % mine.size()]
	var dest: Array[Settlement] = []
	for q in w.peoples:
		if q.fallen or (q != p and w.at_war(p.season, q.season)):
			continue
		for st in ports(w, q):
			if st != from:
				dest.append(st)
	if dest.is_empty():
		return
	var to: Settlement = dest[w.rng.randi() % dest.size()]
	for st in dest:
		var q := w.owner_of(st["pos"])
		if q != null and q != p and Goods.missing(w, p.season, q.season) > 0 and w.rng.randf() < 0.3:
			to = st
			break
	var path := route(w, harbor_of(w, from), harbor_of(w, to))
	if path.size() < 6:
		return
	var foreign := -1
	for q in w.peoples:
		if q.settlements.has(to) and q != p:
			foreign = q.season
	_spawn(w, {"k": "trade", "o": p.season, "pos": path[0], "path": path, "i": 0, "to": foreign, "len": path.size()})


func _navy(w: World, p: People) -> void:
	var mine := ports(w, p)
	if mine.is_empty() or count(p.season, "war") >= mini(NAVY_MAX, 1 + mine.size() / 2):
		return
	var hb := harbor_of(w, mine[w.rng.randi() % mine.size()])
	_spawn(w, {"k": "war", "o": p.season, "pos": Vector2(hb) + Vector2(0.5, 0.5), "goal": Vector2(hb) + Vector2(0.5, 0.5), "hp": 3})
	if p.season == w.player and count(p.season, "war") == 1:
		w.log_event("Верфь спустила первый военный корабль. Он будет охранять торговые пути.")


func _pirate(w: World) -> void:
	var cap := 2 + (2 if String(w.options.get("map", "")) == "archipelago" or String(w.options.get("scenario", "")) == "sea" else 0)
	if count(-1, "pirate") >= cap - (1 if Council.has(w, "open_seas") else 0):
		return
	for t in 40:
		var c := Vector2i(w.rng.randi_range(2, WorldCore.W - 3), w.rng.randi_range(2, WorldCore.H - 3))
		if water(w, c) and w.height[w.idx(c.x, c.y)] < MapGen.SHALLOW * 0.4:
			_spawn(w, {"k": "pirate", "o": -1, "pos": Vector2(c) + Vector2(0.5, 0.5), "goal": Vector2(c), "hp": 2, "loot": 0})
			if w.day > PIRATE_START + 10:
				w.log_event("В море появились пираты. Торговым кораблям нужна охрана.")
			return


func _spawn(w: World, ship: Dictionary) -> void:
	ship["id"] = next_id
	next_id += 1
	ship["day"] = w.day
	ships.append(ship)


func _move(w: World, s: Dictionary) -> void:
	if s["k"] == "trade":
		var path: PackedVector2Array = s["path"]
		var i := int(s["i"])
		var pos: Vector2 = s["pos"]
		var next := pos.move_toward(path[mini(i + 1, path.size() - 1)], SPEED["trade"])
		s["pos"] = next
		if next.distance_to(path[mini(i + 1, path.size() - 1)]) < 0.05:
			s["i"] = i + 1
		if int(s["i"]) >= path.size() - 1:
			_arrive(w, s)
		return
	if s["k"] == "war":
		s["goal"] = _war_goal(w, s)
	else:
		s["goal"] = _pirate_goal(w, s)
	_steer(w, s)


func _steer(w: World, s: Dictionary) -> void:
	var pos: Vector2 = s["pos"]
	var goal: Vector2 = s["goal"]
	if pos.distance_to(goal) < 0.5:
		return
	var dir := (goal - pos).normalized()
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2, 2.0, -2.0]:
		var next := pos + dir.rotated(turn) * float(SPEED[s["k"]])
		if water(w, Vector2i(next.floor())):
			s["pos"] = next
			return


func _war_goal(w: World, s: Dictionary) -> Vector2:
	var me := int(s["o"])
	var pos: Vector2 = s["pos"]
	var prey := func(o: Dictionary) -> bool: return o["k"] == "pirate" or (int(o["o"]) >= 0 and int(o["o"]) != me and w.at_war(me, int(o["o"])))
	for a in w.peoples[me].armies:
		if a.boat and pos.distance_to(a.pos) < SIGHT:
			var near := _hunt(w, s, prey, 0.0)
			return near if near.distance_to(a.pos) < Balance.ESCORT_REACH * 2.0 else a.pos
	return _hunt(w, s, prey, 8.0)


func _hunt(w: World, s: Dictionary, prey: Callable, roam: float) -> Vector2:
	var pos: Vector2 = s["pos"]
	var best := Vector2(-1, -1)
	var best_d := SIGHT
	for o in ships:
		if prey.call(o) and pos.distance_to(o["pos"]) < best_d:
			best_d = pos.distance_to(o["pos"])
			best = o["pos"]
	if best.x >= 0.0:
		return best
	var goal: Vector2 = s["goal"]
	if pos.distance_to(goal) < 1.0:
		return pos + Vector2.from_angle(w.rng.randf() * TAU) * roam
	return goal


func _pirate_goal(w: World, s: Dictionary) -> Vector2:
	var pos: Vector2 = s["pos"]
	if int(s.get("loot", 0)) >= 2:
		var target := _coast_target(w, pos)
		if target.x >= 0.0:
			return target
	return _hunt(w, s, func(o: Dictionary) -> bool: return o["k"] == "trade", 10.0)


func _coast_target(w: World, pos: Vector2) -> Vector2:
	var best := Vector2(-1, -1)
	var best_d := 60.0
	for p in w.peoples:
		for st in ports(w, p):
			var hb := Vector2(harbor_of(w, st)) + Vector2(0.5, 0.5)
			if pos.distance_to(hb) < best_d:
				best_d = pos.distance_to(hb)
				best = hb
	return best


func _arrive(w: World, s: Dictionary) -> void:
	ships.erase(s)
	var p := w.peoples[int(s["o"])]
	var gold := (40.0 + 25.0 * p.era) * (1.25 if Council.has(w, "free_trade") else 1.0)
	gold *= 1.5 if String(w.options.get("scenario", "")) == "sea" else 1.0
	p.gold += gold
	w.count_stat("sea_trade")
	if int(s.get("to", -1)) >= 0:
		w.peoples[int(s["to"])].gold += gold * 0.35
		if Goods.share(w, int(s["to"]), p.season) > 0:
			p.gold += gold * 0.5
	if p.season == w.player and int(w.stats.get("sea_trade", 0)) == 1:
		Annals.add(w, "sea", p.season, "Первый торговый корабль %s вернулся с полными трюмами." % World.PEOPLE_GEN[p.season])


func _meet(w: World) -> void:
	for a in ships.duplicate():
		if not ships.has(a) or a["k"] == "trade":
			continue
		for b in ships.duplicate():
			if a == b or not ships.has(b) or not ships.has(a):
				continue
			if Vector2(a["pos"]).distance_to(b["pos"]) > MEET:
				continue
			if a["k"] == "pirate" and b["k"] == "trade":
				_rob(w, a, b)
			elif a["k"] == "war" and (b["k"] == "pirate" or (int(b["o"]) != int(a["o"]) and w.at_war(int(a["o"]), int(b["o"])))):
				_battle(w, a, b)
	for s in ships.duplicate():
		if s["k"] == "pirate" and int(s.get("loot", 0)) >= 2:
			_raid(w, s)


func _rob(w: World, pirate: Dictionary, trade: Dictionary) -> void:
	ships.erase(trade)
	pirate["loot"] = int(pirate.get("loot", 0)) + 1
	w.count_stat("robbed")
	_flash(w, trade["pos"])
	if int(trade["o"]) == w.player:
		w.log_event("Пираты захватили наш торговый корабль!")
		w.cue("horn")


func _battle(w: World, a: Dictionary, b: Dictionary) -> void:
	var pa := 1.0 + w.peoples[int(a["o"])].era * 0.15
	var pb := 1.0 + (w.peoples[int(b["o"])].era * 0.15 if int(b["o"]) >= 0 else 0.6)
	var loser := b if w.rng.randf() * (pa + pb) < pa else a
	loser["hp"] = int(loser.get("hp", 1)) - 1
	_flash(w, a["pos"])
	if int(loser["hp"]) > 0:
		return
	ships.erase(loser)
	w.count_stat("sunk")
	var winner := a if loser == b else b
	if loser["k"] == "pirate" and int(winner["o"]) >= 0:
		var p := w.peoples[int(winner["o"])]
		p.gold += 120.0 + int(loser.get("loot", 0)) * 80.0
		w.add_glory(p.season, 3.0)
		if p.season == w.player:
			w.log_event("Наш флот потопил пиратский корабль и вернул добычу.")
			if int(w.stats.get("sunk", 0)) <= 1:
				Annals.add(w, "sea", p.season, "Флот %s впервые разбил пиратов." % World.PEOPLE_GEN[p.season])
	elif int(loser["o"]) == w.player or int(winner["o"]) == w.player:
		w.log_event("Морской бой: %s потерял корабль." % (World.PEOPLE[int(loser["o"])] if int(loser["o"]) >= 0 else "Пираты"))
	w.cue("boom")


func _flash(w: World, pos: Vector2) -> void:
	flashes.append({"pos": pos, "day": w.day})
	if flashes.size() > 12:
		flashes.pop_front()


func _raid(w: World, s: Dictionary) -> void:
	for p in w.peoples:
		for st in ports(w, p):
			if Vector2(s["pos"]).distance_to(Vector2(harbor_of(w, st)) + Vector2(0.5, 0.5)) < 2.0:
				st["pop"] = maxf(1.0, float(st["pop"]) * 0.94)
				p.gold = maxf(0.0, p.gold - 60.0)
				s["loot"] = 0
				s["goal"] = Vector2(s["pos"]) + Vector2.from_angle(w.rng.randf() * TAU) * 14.0
				if p.season == w.player:
					w.log_event("Пираты разграбили гавань нашего города!")
					w.cue("horn")
				return


func to_dict() -> Dictionary:
	return {"ships": ships, "next_id": next_id, "pirate_day": pirate_day}


func from_dict(d: Dictionary) -> void:
	ships.assign(d.get("ships", []))
	next_id = int(d.get("next_id", 1))
	pirate_day = int(d.get("pirate_day", PIRATE_START))
