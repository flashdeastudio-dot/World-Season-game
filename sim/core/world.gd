@tool
class_name World
extends WorldDiplomacy

const SAVE_VERSION := 7
const SAVE_MIN_VERSION := 6

var requests := PeopleRequests.new()
var choices := ChoiceEvents.new()
var luna := Luna.new()
var rivalry := Rivalry.new()
var threats := Threats.new()
var galaxy := Galaxy.new()
var cut := PackedByteArray()
var cut_list := PackedInt32Array()
var body := "earth"
var bodies := {}
var flights: Array[Dictionary] = []
var home: World


func _peaks() -> float:
	return 0.26 if options.get("map", "") == "highlands" else 0.42


func _head_start(era: int) -> void:
	if era <= 0:
		return
	for p in peoples:
		for id: String in TechTree.TECHS:
			if int(TechTree.TECHS[id][1]) < era and not (TechTree.RIVALS.has(id) and p.techs.has(TechTree.RIVALS[id])):
				p.techs[id] = true
		p.era = era
		p.gold += 500.0 * era
		p.wood += 120.0 * era
		p.stone += 60.0 * era
		for st in p.settlements:
			st.pop = st.pop * (1.0 + era * 0.6)


func generate(seed_value: int = 0) -> void:
	if seed_value == 0:
		rng.randomize()
	else:
		rng.seed = seed_value
	season.resize(N)
	strength.resize(N)
	terrain.resize(N)

	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 0.06
	MapGen.terrain(self, noise, _peaks())
	Relief.generate(self, noise)
	MapGen.depth(self)
	Biomes.generate(self, noise.seed)
	Deposits.generate(self)

	peoples.clear()
	_rebuild_caches()
	for s in 4:
		var p := People.new(s)
		peoples.append(p)
		var corner := MapGen.start(s)
		var placed := 0
		var tries := 0
		while placed < 3 and tries < 300:
			tries += 1
			var cell := Vector2i(corner + Vector2(rng.randf_range(-12, 12), rng.randf_range(-8, 8)))
			if can_settle(cell):
				add_settlement(p, cell, 50.0)
				placed += 1

	war = PackedByteArray()
	war.resize(16)
	tension = PackedFloat32Array()
	tension.resize(16)
	war_since = PackedInt32Array()
	war_since.resize(16)
	ally_until = PackedInt32Array()
	ally_until.resize(16)
	Borders.claim_start(self)

	void_spread = VoidSpread.new()
	void_spread.core = Vector2i(W / 2, H / 2)
	void_spread.core_hp = Balance.CORE_HP
	world_events = WorldEvents.new()
	world_events.next_day = 160
	weather = Weather.new()
	weather.wind_angle = rng.randf_range(-PI, PI)

	day = 0
	truce = false
	result = ""
	victory = false
	eclipse_until = 0
	seals.clear()
	recent_abilities.clear()
	fx.clear()
	cooldowns = PackedInt32Array([0, 0, 0, 0])
	missiles.clear()
	fallout.clear()
	winter_until = 0
	heart_broken = 0
	caravans.clear()
	fires.clear()
	climate = 0.0
	climate_mark = 0
	omen = {}
	omen_next = Omens.FIRST_DAY
	plus = WorldPlus.new()
	memory = PackedFloat32Array()
	memory.resize(16)
	replay.clear()
	requests = PeopleRequests.new()
	choices = ChoiceEvents.new()
	luna = Luna.new()
	rivalry = Rivalry.new()
	threats = Threats.new()
	galaxy = Galaxy.new()
	galaxy.generate(rng.seed)
	cut = PackedByteArray()
	cut.resize(N)
	cut_list = PackedInt32Array()
	glory = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	Leaders.generate(self)
	Rulers.init(self)
	Diplomacy.reset(self)
	victories = {}
	faith_days = 0
	notice = {}
	Deposits.update(self, false)
	events.clear()
	_head_start(int(options.get("era", 0)))
	for p in peoples:
		p.research = TechTree.auto_pick(p)
	Scenarios.apply(self)
	Annals.add(self, "dawn", -1, "Над пустой землёй встало первое солнце. Четыре народа разожгли костры.")
	scenes_seen = {}
	scene("intro")
	announce("Мир пробудился. Твоя стихия: %s." % NAMES[player])


func tick() -> void:
	if body != "earth":
		Bodies.tick_body(self)
		return
	if result != "":
		return
	day += 1
	for s in 4:
		if cooldowns[s] > 0:
			cooldowns[s] -= 1
	if banner_ttl > 0:
		banner_ttl -= 1
	Borders.update(self)
	Calendar.update(self)
	_apply_seals()
	void_spread.step(self)
	for p in peoples:
		p.grow(self)
	for p in peoples:
		p.update_units(self)
	Field.update(self)
	Nukes.update(self)
	void_spread.update_creatures(self)
	requests.update(self)
	choices.update(self)
	Diplomacy.update(self)
	luna.update(self)
	Fleet.update(self)
	for p in peoples:
		Timber.harvest(self, p)
	Timber.regrow(self)
	Fires.update(self)
	threats.update(self)
	galaxy.update(self)
	rivalry.update(self)
	Realm.update(self)
	Omens.update(self)
	plus.update(self)
	while not fights.is_empty() and day - int(fights[0]["day"]) > 25:
		fights.pop_front()
	Victory.update(self)
	if day % 10 == 0:
		Deposits.update(self, true)
		for p in peoples:
			p.update_happiness(self)
	if day % 20 == 0:
		Contact.update(self)
		_update_relations()
	_update_truce()
	world_events.update(self)
	weather.update(self)
	_update_fx()
	Bodies.update(self)
	_check_end()


func awake() -> bool:
	return peoples[player].era >= 2 or day >= Balance.VOID_WAKE_DAY


func resolve_battle(att: People, army: Army) -> bool:
	if threats.attack_camp(self, att, army):
		return false
	return super.resolve_battle(att, army)


func nearest_enemy_settlement(my_season: int, from: Vector2, max_dist: float) -> Variant:
	var city: Variant = super.nearest_enemy_settlement(my_season, from, max_dist)
	var camp: Variant = threats.nearest_camp(from, max_dist)
	if camp == null:
		return city
	if city == null or Vector2(camp).distance_to(from) < Vector2(city).distance_to(from):
		return camp
	return city


func in_seal(cell_center: Vector2) -> bool:
	for sl in seals:
		var sp: Vector2 = sl["pos"]
		var sr: float = sl["radius"]
		if sp.distance_to(cell_center) <= sr:
			return true
	return false


func _apply_seals() -> void:
	for k in range(seals.size() - 1, -1, -1):
		var sl: Dictionary = seals[k]
		var ttl: int = sl["ttl"]
		if ttl <= 0:
			seals.remove_at(k)
			continue
		sl["ttl"] = ttl - 1
		var sp: Vector2 = sl["pos"]
		var sr: float = sl["radius"]
		var a: int = sl["a"]
		var b: int = sl["b"]
		for t in 8:
			var ang := rng.randf() * TAU
			var rr := sqrt(rng.randf()) * sr
			var c := Vector2i((sp + Vector2.from_angle(ang) * rr).floor())
			if inside(c.x, c.y):
				var i := idx(c.x, c.y)
				if season[i] == VOID:
					set_season(i, a if (t % 2 == 0) else b, 0.6)
		if sp.distance_to(Vector2(void_spread.core) + Vector2(0.5, 0.5)) <= sr + 2.0:
			void_spread.damage_core(self, 1.5)


func _check_combo(s: int, pos: Vector2) -> void:
	for k in range(recent_abilities.size() - 1, -1, -1):
		var ra: Dictionary = recent_abilities[k]
		var rd: int = ra["day"]
		if day - rd > Balance.COMBO_WINDOW:
			recent_abilities.remove_at(k)
			continue
		var other: int = ra["season"]
		var opos: Vector2 = ra["pos"]
		if other != s and opos.distance_to(pos) <= Balance.COMBO_DIST:
			var mid := (opos + pos) * 0.5
			seals.append({"pos": mid, "radius": Balance.SEAL_RADIUS, "ttl": Balance.SEAL_TTL, "a": other, "b": s})
			recent_abilities.remove_at(k)
			fx_add("wave", mid, 20, s, Balance.SEAL_RADIUS)
			announce("Союз стихий: %s и %s создали Печать! Пустота не войдёт в неё." % [NAMES[other], NAMES[s]])
			return
	recent_abilities.append({"season": s, "pos": pos, "day": day})


func ability_cooldown(s: int) -> int:
	var faith := peoples[s].happiness / 100.0
	return roundi(Balance.ABILITY_COOLDOWN * (1.4 - 0.8 * faith) * Wonders.mult(peoples[s], "cooldown"))


func use_ability(s: int, at: Vector2) -> bool:
	if cooldowns[s] > 0 or result != "" or not Borders.reach(self, s, at, Balance.ABILITY_REACH):
		return false
	cooldowns[s] = ability_cooldown(s)
	var c := at
	var r := Balance.ABILITY_RADIUS
	var me := peoples[s]
	match s:
		SPRING:
			for i in cells_in(c, r):
				if season[i] == SPRING:
					set_strength(i, 1.0)
			for e in settlements_near(c, r):
				if e["people"] == me:
					var st: Settlement = e["st"]
					st.pop = minf(me.pop_cap(), st.pop * 1.4)
			me.blessing = 15.0
		SUMMER:
			for i in cells_in(c, r):
				if season[i] != SUMMER and season[i] != VOID:
					set_strength(i, strength[i] * 0.3)
			for e in settlements_near(c, r):
				if e["people"] != me:
					var st: Settlement = e["st"]
					st.pop = maxf(1.0, st.pop * 0.65)
		AUTUMN:
			for e in armies_near(c, r):
				if e["people"] != me:
					var a: Army = e["army"]
					a.size = a.size * 0.5
			for i in cells_in(c, r):
				if season[i] == VOID:
					set_season(i, AUTUMN, 0.5)
			if c.distance_to(Vector2(void_spread.core)) <= Balance.CORE_REACH:
				void_spread.damage_core(self, 40.0)
		WINTER:
			for i in cells_in(c, r * 1.5):
				if terrain[i] == WATER:
					set_season(i, WINTER, 1.0)
			for i in cells_in(c, r):
				if season[i] == NONE and terrain[i] != WATER:
					set_season(i, WINTER, 0.5)
			for e in armies_near(c, r):
				if e["people"] != me:
					var a: Army = e["army"]
					a.frozen = 20
	void_spread.ability_hits_creatures(self, s, c, r)
	weather.dissipate_near(self, c, r)
	fx_add("wave", c, 14, s, r)
	log_event("%s: сила «%s»!" % [NAMES[s], ABILITIES[s]])
	_check_combo(s, c)
	requests.on_ability(self, s, c)
	return true


func _check_end() -> void:
	if void_spread.core_hp <= 0.0 and void_spread.reborn_day < 0:
		void_spread.collapse(self)
		victory = true
		heart_broken += 1
		count_stat("heart_broken")
		announce("Сердце Безвременья разбито! Мир свободен, но пустота вернётся.")
	elif void_spread.reborn_day >= 0 and day >= void_spread.reborn_day:
		void_spread.revive(self)
	_rebirth_peoples()


func _rebirth_peoples() -> void:
	for p in peoples:
		if p.fallen or not p.settlements.is_empty() or not p.armies.is_empty():
			p.rebirth_day = -1
			continue
		if p.rebirth_day < 0:
			p.rebirth_day = day + Balance.REBIRTH_DAYS
			announce("%s исчез. Беженцы ищут новую землю." % PEOPLE[p.season])
		elif day >= p.rebirth_day:
			_resettle(p)


func _resettle(p: People) -> void:
	var spot := Vector2i(-1, -1)
	for t in 400:
		var cell := Vector2i((MapGen.start(p.season) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 40.0)).floor())
		if not can_settle(cell):
			continue
		if season[idx(cell.x, cell.y)] == p.season:
			spot = cell
			break
		if spot.x < 0:
			spot = cell
	if spot.x < 0:
		p.rebirth_day = day + 20
		return
	add_settlement(p, spot, Balance.REBIRTH_POP)
	p.happiness = 60.0
	p.rebirth_day = -1
	announce("%s возродился на новой земле!" % PEOPLE[p.season])
	count_stat("rebirths")


func to_dict() -> Dictionary:
	var ps := []
	for p in peoples:
		ps.append(p.to_dict())
	return {
		"v": SAVE_VERSION,
		"season": season,
		"strength": strength,
		"terrain": terrain,
		"peoples": ps,
		"biome": biome,
		"cooldowns": cooldowns,
		"war": war,
		"tension": tension,
		"war_since": war_since,
		"ally_until": ally_until,
		"player": player,
		"day": day,
		"truce": truce,
		"result": result,
		"eclipse_until": eclipse_until,
		"seals": seals,
		"events": events,
		"void": void_spread.to_dict(),
		"next_event": world_events.next_day,
		"weather": weather.to_dict(),
		"height": height,
		"missiles": missiles,
		"fallout": fallout,
		"advisor": advisor,
		"winter_until": winter_until,
		"heart_broken": heart_broken,
		"requests": requests.to_dict(),
		"choices": choices.to_dict(),
		"diplomacy": Diplomacy.to_dict(self),
		"deposits": deposits,
		"auto_choices": auto_choices,
		"auto_research": auto_research,
		"victories": victories,
		"faith_days": faith_days,
		"luna": luna.to_dict(),
		"rivalry": rivalry.to_dict(),
		"threats": threats.to_dict(),
		"galaxy": galaxy.to_dict(),
		"cut": cut,
		"humans": humans,
		"scenes_seen": scenes_seen,
		"caravans": caravans,
		"fires": fires,
		"climate": climate,
		"climate_mark": climate_mark,
		"omen": omen,
		"omen_next": omen_next,
		"plus": plus.to_dict(),
		"memory": memory,
		"options": options,
		"replay": replay,
		"net": net,
		"cut_list": cut_list,
		"glory": glory,
		"seed": rng.seed,
		"rng_state": rng.state,
		"body": body,
		"bodies": Bodies.save(self),
		"flights": flights,
	}


func from_dict(d: Dictionary) -> void:
	season = d["season"]
	strength = d["strength"]
	terrain = d["terrain"]
	cooldowns = d["cooldowns"]
	war = d["war"]
	tension = d["tension"]
	war_since = d["war_since"]
	ally_until = d["ally_until"]
	player = d["player"]
	day = d["day"]
	truce = d["truce"]
	result = ""
	eclipse_until = d["eclipse_until"]
	rng.seed = d["seed"]
	rng.state = d["rng_state"]
	seals.assign(d["seals"])
	events.assign(d["events"])
	void_spread = VoidSpread.new()
	void_spread.from_dict(d["void"])
	world_events = WorldEvents.new()
	world_events.next_day = d["next_event"]
	weather = Weather.new()
	weather.from_dict(d["weather"])
	peoples.clear()
	var ps: Array = d["peoples"]
	for s in ps.size():
		var p := People.new(s)
		p.from_dict(ps[s])
		peoples.append(p)
	if d.has("height"):
		height = d["height"]
	else:
		Relief.from_terrain(self)
	missiles.assign(d.get("missiles", []))
	fallout.assign(d.get("fallout", []))
	advisor = bool(d.get("advisor", true))
	winter_until = int(d.get("winter_until", 0))
	heart_broken = int(d.get("heart_broken", 0))
	requests = PeopleRequests.new()
	requests.from_dict(d.get("requests", {}))
	choices = ChoiceEvents.new()
	choices.from_dict(d.get("choices", {}))
	deposits.assign(d.get("deposits", []))
	auto_choices = bool(d.get("auto_choices", false))
	auto_research = bool(d.get("auto_research", false))
	victories = d.get("victories", {})
	faith_days = int(d.get("faith_days", 0))
	luna = Luna.new()
	luna.from_dict(d.get("luna", {}))
	rivalry = Rivalry.new()
	rivalry.from_dict(d.get("rivalry", {}))
	threats = Threats.new()
	threats.from_dict(d.get("threats", {}))
	galaxy = Galaxy.new()
	galaxy.from_dict(d.get("galaxy", {}), int(d["seed"]))
	galaxy.sync(self)
	cut = PackedByteArray(d.get("cut", PackedByteArray()))
	cut.resize(N)
	cut_list = PackedInt32Array(d.get("cut_list", PackedInt32Array()))
	humans = d.get("humans", [])
	scenes_seen = d.get("scenes_seen", {})
	caravans.assign(d.get("caravans", []))
	fires.assign(d.get("fires", []))
	climate = float(d.get("climate", 0.0))
	climate_mark = int(d.get("climate_mark", 0))
	omen = d.get("omen", {})
	omen_next = int(d.get("omen_next", Omens.FIRST_DAY))
	plus = WorldPlus.new()
	plus.from_dict(d.get("plus", {}))
	memory = PackedFloat32Array(d.get("memory", PackedFloat32Array()))
	memory.resize(16)
	options = d.get("options", {})
	replay.assign(d.get("replay", []))
	net = bool(d.get("net", false))
	glory = PackedFloat32Array(d.get("glory", [0.0, 0.0, 0.0, 0.0]))
	biome = PackedByteArray(d.get("biome", PackedByteArray()))
	_rebuild_caches()
	if biome.size() != N:
		_migrate_world(int(d["seed"]))
	Deposits.update(self, false)
	Diplomacy.from_dict(self, d.get("diplomacy", {}))
	body = String(d.get("body", "earth"))
	flights.assign(d.get("flights", []))
	Bodies.load(self, d.get("bodies", {}))


func _migrate_world(seed_value: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	Biomes.generate(self, r.randi())
	Borders.reset_owners(self)
	for p in peoples:
		for st in p.settlements:
			var pos: Vector2i = st.pos
			for i in cells_in(Vector2(pos) + Vector2(0.5, 0.5), Borders.radius(p, st)):
				if terrain[i] != WATER and season[i] == NONE:
					set_season(i, p.season, 0.6)
