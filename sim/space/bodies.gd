@tool
class_name Bodies
extends RefCounted

const KINDS := ["moon", "mars"]
const ALL := ["orbit", "moon", "mars"]
const AI_ORDER := ["orbit", "relay", "moon", "mars"]
const TITLES := {"earth": "Земля", "orbit": "Орбита", "moon": "Луна", "mars": "Марс", "relay": "станция дозаправки у Луны"}
const TECH := {"orbit": "orbital", "moon": "moonbase", "mars": "mars_ship", "relay": "moonbase"}
const LAUNCH := {"orbit": 900.0, "moon": 2400.0, "mars": 5000.0, "relay": 1200.0}
const LIFT := {"earth": 1.0, "orbit": 0.25, "moon": 0.45, "mars": 0.6}
const TRAVEL := {
	"earth": {"orbit": 3, "moon": 14, "mars": 40, "relay": 12},
	"orbit": {"earth": 3, "moon": 11, "mars": 37},
	"moon": {"earth": 14, "orbit": 11, "mars": 30},
	"mars": {"earth": 40, "orbit": 37, "moon": 30},
}
const GROWTH := {"earth": 1.0, "orbit": 0.35, "moon": 0.45, "mars": 0.55}
const COLONISTS := 40.0
const GUNS := {"moon_gun": ["moon", 9.0, ["earth", "orbit"]], "mars_gun": ["mars", 12.0, ["moon", "earth", "orbit"]]}
const GUN_CD := 180
const AI_EVERY := 24
const AI_COLONIES := 3
const TERRA_EVERY := 30


static func world(w: World, kind: String) -> World:
	if kind == "earth" or kind == "orbit" or w.body != "earth":
		return w
	if not w.bodies.has(kind):
		var bw := World.new()
		BodyGen.generate(bw, kind, int(w.rng.seed) + ALL.find(kind) * 7919 + 101)
		bw.peoples.clear()
		for s in 4:
			var p := People.new(s)
			p.body = kind
			bw.peoples.append(p)
		bw.war.resize(16)
		bw.tension.resize(16)
		bw.war_since.resize(16)
		bw.ally_until.resize(16)
		bw.memory.resize(16)
		bw.home = w
		bw.galaxy.rng.seed = bw.rng.seed + 77
		bw.galaxy.rng.state = 0
		bw._rebuild_caches()
		w.bodies[kind] = bw
	return w.bodies[kind]


static func root(w: World) -> World:
	return w.home if w.home != null else w


static func growth(w: WorldCore) -> float:
	return float(GROWTH.get((w as World).body, 1.0)) if w is World else 1.0


static func update(w: World) -> void:
	for kind: String in KINDS:
		if w.bodies.has(kind):
			var bw: World = w.bodies[kind]
			_sync_in(w, bw)
			bw.tick()
			_sync_out(w, bw)
	_arrivals(w)
	if w.day % TERRA_EVERY == 0 and w.bodies.has("mars"):
		_terraform(w.bodies["mars"])
	if w.day % AI_EVERY == 0:
		_ai(w)
	_summarize(w)


static func tick_body(bw: World) -> void:
	bw.day += 1
	Borders.update(bw)
	for p in bw.peoples:
		if not p.settlements.is_empty():
			p.grow(bw)
	for p in bw.peoples:
		if not p.settlements.is_empty() or not p.armies.is_empty():
			p.update_units(bw)
	Field.update(bw)


static func _sync_in(w: World, bw: World) -> void:
	bw.day = w.day - 1
	bw.player = w.player
	bw.humans = w.humans
	bw.truce = w.truce
	bw.war = w.war
	bw.options = w.options
	bw.advisor = w.advisor
	for s in 4:
		var ep: People = w.peoples[s]
		var bp: People = bw.peoples[s]
		bp.era = ep.era
		bp.techs = ep.techs
		bp.gold = ep.gold
		bp.wood = ep.wood
		bp.stone = ep.stone
		bp.happiness = ep.happiness
		bp.leader = ep.leader
		bp.fallen = ep.fallen


static func _sync_out(w: World, bw: World) -> void:
	for s in 4:
		var ep: People = w.peoples[s]
		var bp: People = bw.peoples[s]
		ep.gold = bp.gold
		ep.wood = bp.wood
		ep.stone = bp.stone
	for e: String in bw.events:
		w.events.append(e)
	bw.events.clear()


static func cities(w: World, kind: String, s: int) -> int:
	if kind == "orbit":
		return 1 if w.plus.station.has(s) else 0
	if kind == "relay":
		return 1 if w.plus.relays[s] else 0
	return (w.bodies[kind] as World).peoples[s].settlements.size() if w.bodies.has(kind) else 0


static func launch_block(w: World, s: int, kind: String, from: String = "earth") -> String:
	var p: People = w.peoples[s]
	if not TechTree.knows(p, TECH[kind]):
		return "нужно: %s" % TechTree.name_of(TECH[kind])
	if kind == "relay" and w.plus.relays[s]:
		return "станция уже кружит у Луны"
	if kind == "moon" and not w.plus.relays[s] and cities(w, "moon", s) == 0:
		return "нужна станция дозаправки у Луны"
	if from != "earth" and cities(w, from, s) == 0:
		return "нет города: %s" % TITLES[from]
	if p.gold < cost(kind, from, p):
		return "казна %d" % roundi(cost(kind, from, p))
	return ""


static func cost(kind: String, from: String = "earth", p: People = null) -> float:
	var port := 0.6 if from == "earth" and p != null and _has_building(p, "spaceport") else 1.0
	var dock := 0.75 if kind != "orbit" and p != null and int(p.orbit.get("dock", 0)) > 0 else 1.0
	return float(LAUNCH[kind]) * float(LIFT[from]) * port * dock


static func launch(w: World, s: int, kind: String, cell: Vector2i, from: String = "earth") -> String:
	var why := launch_block(w, s, kind, from)
	if why != "":
		return why
	w.peoples[s].gold -= cost(kind, from, w.peoples[s])
	var days: int = TRAVEL[from][kind]
	w.flights.append({"k": "rocket", "s": s, "from": from, "to": kind, "cell": cell, "at": w.day + days, "start": w.day})
	if s == w.player:
		w.log_event("Ракета летит: %s, %d дн." % [TITLES[kind], days])
	return ""


static func gun_block(w: World, s: int, gun: String, to: String) -> String:
	var def: Array = GUNS[gun]
	if not (def[2] as Array).has(to):
		return "не достаёт"
	if not w.bodies.has(def[0]) or not _has_building((w.bodies[def[0]] as World).peoples[s], gun):
		return "нет пушки"
	if w.peoples[s].driver_cd > 0:
		return "перезарядка %d дн." % w.peoples[s].driver_cd
	return ""


static func fire(w: World, s: int, gun: String, to: String, at: Vector2) -> String:
	var why := gun_block(w, s, gun, to)
	if why != "":
		return why
	var def: Array = GUNS[gun]
	var from: String = def[0]
	var days: int = TRAVEL[from][to]
	w.peoples[s].driver_cd = GUN_CD
	w.flights.append({"k": "shell", "s": s, "from": from, "to": to, "cell": at, "at": w.day + days, "start": w.day, "r": def[1]})
	w.announce("%s: залп с %s, удар через %d дн." % [World.PEOPLE[s], "Луны" if from == "moon" else "Марса", days])
	return ""


static func _arrivals(w: World) -> void:
	for k in range(w.flights.size() - 1, -1, -1):
		var f: Dictionary = w.flights[k]
		if int(f["at"]) > w.day:
			continue
		w.flights.remove_at(k)
		var s: int = f["s"]
		var to: String = f["to"]
		if to == "orbit":
			_orbit_arrival(w, f)
			continue
		if to == "relay":
			w.plus.relays[s] = true
			w.announce("%s: станция дозаправки вышла на орбиту Луны" % World.PEOPLE[s])
			continue
		var tw := world(w, to)
		if f["k"] == "rocket":
			var cell := _free(tw, f["cell"])
			if cell.x < 0:
				continue
			tw.add_settlement(tw.peoples[s], cell, COLONISTS)
			w.announce("%s высадился: %s" % [World.PEOPLE[s], TITLES[to]])
		else:
			var at: Vector2 = f["cell"]
			var victim := w.owner_of(Vector2i(at.floor())) if to == "earth" else null
			if victim != null and victim.season != s and w.plus.station.intercept(w, victim.season):
				w.announce("Станция %s сбила снаряд из космоса" % World.PEOPLE_GEN[victim.season])
				continue
			Nukes.detonate(tw, s, at, float(f["r"]), "Удар из космоса: %s" % TITLES[to])
			if tw != w:
				w.announce("Снаряд упал: %s" % TITLES[to])


static func _orbit_arrival(w: World, f: Dictionary) -> void:
	var s: int = f["s"]
	var st: OrbitStation = w.plus.station
	if f["k"] == "rocket":
		var c: Vector2i = f["cell"]
		if st.found(w, s, c):
			w.announce("%s собрал ядро станции на орбите" % World.PEOPLE[s])
		return
	var at: Vector2 = f["cell"]
	var e := clampi(floori(at.x), 0, 3)
	if st.intercept(w, e):
		w.announce("Станция %s сбила снаряд" % World.PEOPLE_GEN[e])
		return
	st.strike(w, s, e, 40.0 + float(f["r"]) * 8.0)
	w.announce("Снаряд ударил по станции %s" % World.PEOPLE_GEN[e])


static func _free(bw: World, want: Vector2i) -> Vector2i:
	for r in 12:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var c := want + Vector2i(dx, dy)
				if bw.inside(c.x, c.y) and bw.can_settle(c):
					return c
	return Vector2i(-1, -1)


static func _has_building(p: People, id: String) -> bool:
	for st in p.settlements:
		if Buildings.level_of(st, id) > 0:
			return true
	return false


static func _ai(w: World) -> void:
	for s in 4:
		var p: People = w.peoples[s]
		if p.fallen or w.is_human(s):
			continue
		for kind: String in AI_ORDER:
			if cities(w, kind, s) >= (1 if kind in ["orbit", "relay"] else AI_COLONIES) or _flying(w, s, kind):
				continue
			if launch_block(w, s, kind) == "" and p.gold > cost(kind, "earth", p) * 1.1:
				var cell := _ai_cell(w, kind)
				launch(w, s, kind, cell)
				break
		for gun: String in GUNS:
			for to: String in GUNS[gun][2]:
				var target := _enemy_city(w, s, to)
				if target.x >= 0 and gun_block(w, s, gun, to) == "":
					fire(w, s, gun, to, Vector2(target) + Vector2(0.5, 0.5))
					break


static func _ai_cell(w: World, kind: String) -> Vector2i:
	if kind == "orbit":
		return Vector2i.ZERO
	return Vector2i(w.rng.randi_range(8, WorldCore.W - 9), w.rng.randi_range(6, WorldCore.H - 7))


static func saving(w: World, p: People) -> float:
	if w.body != "earth" or w.is_human(p.season):
		return 0.0
	for kind: String in AI_ORDER:
		if TechTree.knows(p, TECH[kind]) and cities(w, kind, p.season) < (1 if kind in ["orbit", "relay"] else AI_COLONIES):
			return cost(kind, "earth", p) * 1.1
	return 0.0


static func _flying(w: World, s: int, kind: String) -> bool:
	for f in w.flights:
		if int(f["s"]) == s and f["to"] == kind:
			return true
	return false


static func _enemy_city(w: World, s: int, to: String) -> Vector2i:
	if to == "orbit":
		for e in 4:
			if e != s and w.at_war(s, e) and w.plus.station.has(e):
				return Vector2i(e, 0)
		return Vector2i(-1, -1)
	if to != "earth" and not w.bodies.has(to):
		return Vector2i(-1, -1)
	var tw := world(w, to)
	for e in 4:
		if e != s and w.at_war(s, e) and not tw.peoples[e].settlements.is_empty():
			return tw.peoples[e].settlements[tw.peoples[e].capital_index()].pos
	return Vector2i(-1, -1)


static func _terraform(bw: World) -> void:
	for p in bw.peoples:
		for st in p.settlements:
			var lv := Buildings.level_of(st, "terraformer")
			if lv <= 0:
				continue
			for i in bw.cells_in(Vector2(st.pos) + Vector2(0.5, 0.5), 2.0 + lv * 1.5):
				if bw.biome[i] == Biomes.DUST and bw.terrain[i] == WorldCore.LAND:
					bw.biome[i] = Biomes.STEPPE if lv < 2 else Biomes.PLAINS
					bw.mark(i)


static func _summarize(w: World) -> void:
	for s in 4:
		var p: People = w.peoples[s]
		p.moon = _levels(w, "moon", s, {"base": "", "mine": "he3_mine", "observatory": "observatory"})
		p.mars = _levels(w, "mars", s, {"colony": "", "fleet": "", "farm": "dome", "terra": "terraformer"})


static func _levels(w: World, kind: String, s: int, ids: Dictionary) -> Dictionary:
	var out := {}
	if not w.bodies.has(kind):
		return out
	var p: People = (w.bodies[kind] as World).peoples[s]
	if p.settlements.is_empty():
		return out
	for id: String in ids:
		var b: String = ids[id]
		var n := 0
		for st in p.settlements:
			n += 1 if b == "" else Buildings.level_of(st, b)
		if n > 0:
			out[id] = mini(n, 5)
	return out


static func save(w: World) -> Dictionary:
	var out := {}
	for kind: String in w.bodies:
		out[kind] = (w.bodies[kind] as World).to_dict()
	return out


static func load(w: World, d: Dictionary) -> void:
	w.bodies.clear()
	for kind: String in d:
		if not kind in KINDS:
			continue
		var bw := World.new()
		bw.from_dict(d[kind])
		bw.body = kind
		bw.home = w
		if kind == "moon":
			BodyGen.fit_moon(bw)
		w.bodies[kind] = bw
