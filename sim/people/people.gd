@tool
class_name People
extends RefCounted

const LEVEL_NAMES := ["Шалаш", "Деревня", "Город", "Крупный город", "Мегаполис"]
const ERA_GEN := ["Племён", "Королевств", "Индустрии", "Авиации", "Космоса", "Орбиты", "Луны", "Марса", "Галактики", "Вечности"]

var bonus_cache := {}
var bonus_key := -1
var season: int
var settlements: Array[Settlement] = []
var armies: Array[Army] = []
var planes: Array[Dictionary] = []
var ships: Array[Dictionary] = []
var tech := 0.0
var era := 0
var happiness := 60.0
var blessing := 0.0
var grief := 0.0
var golden := false
var ship_cd := Balance.SHIP_COOLDOWN
var gold := 30.0
var nuke_cd := 0
var rebirth_day := -1
var res := {}
var fallen := false
var leader := {}
var techs := {}
var research := ""
var queue: Array[String] = []
var stance := "mass"
var weary := 0.0
var progress := 0.0
var future_level := 0
var orbit := {}
var moon := {}
var mars := {}
var faith := 0.0
var faith_total := 0.0
var earned := 0.0
var fleet := {}
var stars := 0
var star_pacts := 0
var wood := 60.0
var stone := 20.0
var greats: Array = []
var great_pts := 0.0
var great_need := 60.0
var buffs := {}
var spy_cd := 0
var laser_cd := 0
var driver_cd := 0
var body := "earth"


func _init(s: int) -> void:
	season = s


static func level(pop: float) -> int:
	var lv := 0
	for k in Balance.LEVEL_POP.size():
		if pop >= Balance.LEVEL_POP[k]:
			lv = k
	return lv


static func cell_hash(pos: Vector2i) -> int:
	return absi((pos.x * 73856093) ^ (pos.y * 19349663))


func pop_cap() -> float:
	return Balance.ERA_POP_CAP[era]


func has_temple(st: Settlement) -> bool:
	return Buildings.level_of(st, "temple") > 0


func has_aa(st: Settlement) -> bool:
	return Buildings.level_of(st, "aa") > 0


func has_airfield(st: Settlement) -> bool:
	return Buildings.level_of(st, "airfield") > 0


func auto(w: World) -> bool:
	return not w.is_human(season) or w.advisor


func buys(w: World) -> bool:
	return not w.is_human(season)


func capital_index() -> int:
	var best := -1
	var best_pop := -1.0
	for k in settlements.size():
		var pop: float = settlements[k]["pop"]
		if pop > best_pop:
			best_pop = pop
			best = k
	return best


func has_spaceport(k: int) -> bool:
	return era >= 4 and Buildings.level_of(settlements[k], "spaceport") > 0


func spaceport_index() -> int:
	for k in settlements.size():
		if has_spaceport(k):
			return k
	return -1


func total_pop() -> float:
	var t := 0.0
	for st in settlements:
		var pop: float = st["pop"]
		t += pop
	for a in armies:
		var size: float = a["size"]
		t += size
	return t


func cities() -> int:
	var n := 0
	for st in settlements:
		if level(st["pop"]) >= 2:
			n += 1
	return n


func grow(w: World) -> void:
	var gm := 0.6 + happiness / 125.0
	if w.day < w.winter_until and not Wonders.has(self, "ark"):
		gm *= Balance.NUKE_WINTER_GROWTH
	gm *= Wonders.mult(self, "growth") * TechTree.bonus(self, "growth") * Seasons.mult(self, "growth") * Space.growth_mult(self)
	gm *= Realm.growth_mult(w, self) * Bodies.growth(w)
	var raise_armies := auto(w)
	var income := 0.0
	var cap := pop_cap()
	var war_chance := 0.03 * (1.0 + 0.2 * era) * March.campaign(w, self)
	var can_fight := not w.truce and (w.wars_of(season) > 0 or not w.threats.camps.is_empty()) and happiness > Balance.HAPPY_UNREST
	for i in range(settlements.size() - 1, -1, -1):
		var st: Settlement = settlements[i]
		var c: Vector2i = st.pos
		var cs := w.season[w.idx(c.x, c.y)]
		var pop: float = st.pop
		var old_level := level(pop)

		var fm := (
			(
				1.0
				+ Balance.FARM_GROWTH * Buildings.level_of(st, "farm")
				+ 0.15 * Buildings.level_of(st, "hospital")
				+ Balance.DOME_GROWTH * Buildings.level_of(st, "dome")
			)
			* (1.0 - 0.5 * st.dmg)
		)
		Buildings.repair(st)
		income += pop
		if cs == season:
			fm *= Biomes.settled(w, self, st) * Calendar.growth(w.day, Biomes.of(w, w.idx(c.x, c.y))) * Pollute.growth(w, st)
			pop += Timber.grow_need(self, (1.0 + pop * Balance.GROWTH_OWN) * gm * fm)
		elif cs == World.VOID:
			pop -= Balance.VOID_STARVE
		else:
			pop += (0.2 + pop * Balance.GROWTH_FOREIGN) * gm * fm
		pop = minf(pop, cap)

		if pop <= 0.0:
			w.remove_settlement(self, i)
			grief = 10.0
			w.log_event("Безвременье поглотило поселение %s" % World.PEOPLE_GEN[season])
			continue
		st.pop = pop
		var lv := level(pop)
		if lv > old_level and lv >= 3 and season == w.player:
			w.log_event("Ваше поселение выросло: %s!" % LEVEL_NAMES[lv])

		if pop > minf(100.0, cap * 0.7) and settlements.size() < Balance.MAX_SETTLEMENTS and w.rng.randf() < (0.035 if season == World.SPRING else 0.025):
			for t in Balance.FOUND_TRIES:
				var dir := Vector2.from_angle(w.rng.randf() * TAU) * w.rng.randf_range(5.0, 10.0) * (1.0 + t * 0.15)
				var nc := c + Vector2i(dir.round())
				if w.can_settle(nc) and Biomes.livable(w, season, nc) and not Migrants.pending(w, nc):
					if Migrants.found(w, self, nc, 30.0, st):
						st.pop -= 5.0
					else:
						w.add_settlement(self, nc, 30.0)
						st.pop = pop - 35.0
					break
		elif raise_armies and can_fight and lv >= 2 and w.rng.randf() < war_chance:
			var target: Variant = w.nearest_enemy_settlement(season, Vector2(c), 45.0)
			if target != null and ArmyCost.pay(self, pop * 0.45):
				var size := pop * 0.45
				st.pop = pop - size
				var kind := Seasons.pick_kind(w, self)
				var vet := (1.0 + Balance.BARRACKS_VET * Buildings.level_of(st, "barracks")) * Seasons.vet_of(self, kind)
				armies.append(Army.make(Vector2(c) + Vector2(0.5, 0.5), target, size * vet, kind, vet))
				Strategy.on_raise(w, self, armies[-1])
				var victim := w.owner_of(target)
				if victim != null and victim.season == w.player and not armies[-1].hold:
					w.log_event("%s идёт на ваше поселение!" % World.PEOPLE[season])

	Economy.collect(
		w, self, income * Balance.GOLD_RATE * (Balance.GOLD_GOLDEN if golden else 1.0) * gold_mult() * Realm.diff_mult(w, self) * Goods.gold_mult(w, self)
	)
	if w.day % 2 == 0:
		_land_aura(w)
	_gain_tech(w)


func _land_aura(w: World) -> void:
	if era != 2 and era != 3:
		return
	for st in settlements:
		var lv := level(st["pop"])
		if lv < 2:
			continue
		for i in w.cells_in(Vector2(st["pos"]) + Vector2(0.5, 0.5), Balance.POLLUTION_RADIUS):
			if w.season[i] != World.VOID:
				w.set_strength(i, maxf(0.0, w.strength[i] - Balance.POLLUTION_DRAIN * lv))


func _gain_tech(w: World) -> void:
	if settlements.is_empty():
		return
	var rate := sqrt(total_pop()) * Balance.TECH_RATE * (0.5 + happiness / 100.0)
	rate *= 1.0 + Balance.WORKSHOP_TECH * Buildings.total(self, "workshop") / maxf(1.0, settlements.size())
	if golden:
		rate *= 1.25
	if techs.has("computers"):
		rate *= Balance.COMPUTERS_SCIENCE
	rate *= Space.science_mult(self) * (1.0 + Balance.FUTURE_BONUS * future_level) * Wonders.mult(self, "science")
	rate *= TechTree.bonus(self, "science") * Seasons.mult(self, "science") * (1.0 + 0.15 * Buildings.share(self, "university"))
	rate *= Galaxy.mult(self, "science") * Realm.science_mult(w, self) * Goods.science_mult(w, self)
	tech += rate
	TechTree.update(w, self, rate)


func gold_mult() -> float:
	var m := Space.gold_mult(self) * (1.0 + Balance.FUTURE_BONUS * future_level) * Wonders.mult(self, "gold")
	m *= TechTree.bonus(self, "gold") * Seasons.mult(self, "gold") * (1.0 + 0.1 * Buildings.share(self, "market"))
	m *= Galaxy.mult(self, "gold") * Pioneers.gold_mult(self) * CityFocus.mult(self, "gold") * Rulers.mult(self, "gold")
	if techs.has("banking"):
		m *= Balance.BANKING_GOLD
	return pow(m, Balance.GOLD_STACK)


func update_happiness(w: World) -> void:
	blessing *= 0.85
	grief *= 0.85
	if settlements.is_empty():
		happiness = 0.0
		return
	var own := 0
	var fear := 0
	for st in settlements:
		var pos: Vector2i = st["pos"]
		if w.season[w.idx(pos.x, pos.y)] == season:
			own += 1
		if w.find_nearby(pos, 4, World.VOID, false) != null:
			fear += 1
	var n := float(settlements.size())
	var target := Balance.HAPPY_BASE
	target += (own / n - 0.5) * 40.0
	target -= Balance.HAPPY_WAR * w.wars_of(season) + weary * WarWeary.HAPPY
	target -= Balance.HAPPY_VOID_FEAR * (fear / n)
	var dirty := 0.0
	for st in settlements:
		dirty += Pollute.smog_at(w, st.pos)
	target -= Balance.HAPPY_POLLUTION * 2.0 * dirty / n
	target -= 2.5 * era
	if w.truce:
		target += 5.0
	if w.day < w.eclipse_until:
		target -= 10.0
	target += Balance.TEMPLE_HAPPY * Buildings.total(self, "temple") / n
	if Wonders.has(self, "circle"):
		target += 8.0
	target += Balance.SAT_HAPPY * Space.level(self, "orbit", "sat")
	target += (TechTree.bonus(self, "happy") - 1.0) * 100.0
	target += blessing - grief + Goods.happy(w, self)
	target = clampf(target, 0.0, 100.0)
	happiness += (target - happiness) * 0.25

	var was_golden := golden
	golden = happiness > Balance.HAPPY_GOLDEN
	if golden and not was_golden:
		Moods.everywhere(w, self, "feast")
		w.announce("У %s начался золотой век!" % World.PEOPLE_GEN[season])

	if happiness < Balance.HAPPY_UNREST and settlements.size() > 1 and w.rng.randf() < 0.2:
		for k in settlements.size():
			var pos: Vector2i = settlements[k]["pos"]
			var cs := w.season[w.idx(pos.x, pos.y)]
			if cs < 4 and cs != season and not w.peoples[cs].settlements.is_empty():
				Moods.set_mood(w, season, settlements[k], "riot")
				w.transfer_settlement(self, k, w.peoples[cs])
				w.announce("Поселение %s потеряло доверие и ушло к %s" % [World.PEOPLE_GEN[season], World.PEOPLE_DAT[cs]])
				break


func update_units(w: World) -> void:
	if nuke_cd > 0:
		nuke_cd -= 1
	if auto(w):
		if buys(w):
			CityPlanner.plan(w, self)
			if (w.day + season * 7) % 30 == 0:
				Wonders.ai_build(w, self)
			Economy.ai(w, self)
		Nukes.ai_consider(w, self)
		Powers.ai(w, self)
	Space.update(w, self)
	_update_armies(w)
	PeopleAir.update(w, self)


func _update_armies(w: World) -> void:
	if auto(w):
		Tactics.update(w, self)
	Strategy.update(w, self)
	for i in range(armies.size() - 1, -1, -1):
		var a: Army = armies[i]
		if a.size <= 0.0:
			armies.remove_at(i)
			continue
		var frozen: int = a.frozen
		if frozen > 0:
			a.frozen = frozen - 1
			continue
		var fight: int = a.fight
		if fight > 0:
			a.fight = fight - 1
			continue
		if not _army_has_goal(w, a):
			armies.remove_at(i)
			continue
		if a.swimming(w):
			_swim(w, a)
			continue
		var here := Vector2i(a.pos.floor())
		if not a.boat and w.inside(here.x, here.y) and w.terrain[w.idx(here.x, here.y)] != World.WATER:
			a.shore = a.pos
		var chase := not is_nan(a.foe.x)
		var tp := a.foe if chase else Command.goal_of(a)
		var pos: Vector2 = a.pos
		var attacking: bool = a.target != Command.NO_TARGET and not chase
		if attacking and pos.distance_to(tp) < 0.8:
			if not w.resolve_battle(self, a):
				armies.remove_at(i)
			continue
		if pos.distance_to(tp) < 0.3 or CitySiege.move_block(self, a, tp) != "":
			continue
		if not _march(w, a, pos, tp if a.boat else Blast.detour(w, pos, Naval.waypoint(w, a, tp))):
			armies.remove_at(i)
			continue
		if a.size <= 0.0:
			armies.remove_at(i)


func _army_has_goal(w: World, a: Army) -> bool:
	var target: Vector2i = a.target
	var ctrl: bool = a.ctrl
	if target == Command.NO_TARGET:
		return ctrl or Tactics.healing(a) or a.post
	var victim := w.owner_of(target)
	if not w.truce and victim != null and victim != self and w.at_war(season, victim.season):
		return true
	if w.threats.camp_at(target) >= 0:
		return true
	if ctrl:
		a.target = Command.NO_TARGET
		a.dest = a.pos
		return true
	return false


func _swim(w: World, a: Army) -> void:
	var home := a.shore if not is_nan(a.shore.x) else Naval.land_near(w, a.pos)
	a.pos = a.pos.move_toward(home, Balance.SWIM_SPEED)
	a.size *= 1.0 - Balance.SWIM_LOSS
	a.foe = Vector2(NAN, NAN)


func _march(w: World, a: Army, pos: Vector2, tp: Vector2) -> bool:
	var stats: Array = Balance.UNIT_STATS[a.kind]
	var step := Balance.ARMY_SPEED * float(stats[0])
	var next := pos.move_toward(tp, step)
	var cell := Vector2i(next.floor())
	if w.inside(cell.x, cell.y):
		var ci := w.idx(cell.x, cell.y)
		var t := w.terrain[ci]
		var cs := w.season[ci]
		if not a.boat and a.kind != "hover" and not Naval.walkable(w, ci):
			return Naval.blocked(w, self, a, a.foe if not is_nan(a.foe.x) else Command.goal_of(a))
		step *= March.ground(w, self, a, ci)
		if a.kind != "hover" and not Naval.water(w, ci):
			step *= Relief.step_factor(w, pos, next)
			if t == World.MOUNTAIN:
				step *= Balance.MOUNTAIN_SLOW
		if cs == World.SPRING and season != World.SPRING:
			step = minf(step, 0.35)
		if cs == World.VOID:
			a.size = a.size - 2.0
		next = pos.move_toward(tp, step)
	a.wait = 0
	a.pos = next
	return true


func to_dict() -> Dictionary:
	return {
		"settlements": settlements.map(func(st: Settlement) -> Dictionary: return st.to_dict()),
		"armies": armies.map(func(a: Army) -> Dictionary: return a.to_dict()),
		"planes": planes,
		"ships": ships,
		"tech": tech,
		"era": era,
		"happiness": happiness,
		"blessing": blessing,
		"grief": grief,
		"golden": golden,
		"ship_cd": ship_cd,
		"gold": gold,
		"nuke_cd": nuke_cd,
		"body": body,
		"rebirth_day": rebirth_day,
		"fallen": fallen,
		"leader": leader,
		"techs": techs,
		"research": research,
		"queue": queue,
		"stance": stance,
		"weary": weary,
		"progress": progress,
		"future_level": future_level,
		"orbit": orbit,
		"moon": moon,
		"mars": mars,
		"faith": faith,
		"faith_total": faith_total,
		"earned": earned,
		"fleet": fleet,
		"wood": wood,
		"stone": stone,
		"greats": greats,
		"great_pts": great_pts,
		"great_need": great_need,
		"buffs": buffs,
		"spy_cd": spy_cd,
		"laser_cd": laser_cd,
		"driver_cd": driver_cd,
	}


func from_dict(d: Dictionary) -> void:
	var raw: Array = d["settlements"]
	var fresh_b: Array[bool] = []
	settlements.clear()
	for sd: Dictionary in raw:
		fresh_b.append(not sd.has("b"))
		settlements.append(Settlement.from_dict(sd))
	armies.clear()
	for ad: Dictionary in d["armies"]:
		armies.append(Army.from_dict(ad))
	planes.assign(d["planes"])
	ships.assign(d["ships"])
	tech = d["tech"]
	era = d["era"]
	happiness = d["happiness"]
	blessing = d["blessing"]
	grief = d["grief"]
	golden = d["golden"]
	ship_cd = d["ship_cd"]
	gold = float(d.get("gold", 30.0))
	nuke_cd = int(d.get("nuke_cd", 0))
	rebirth_day = int(d.get("rebirth_day", -1))
	fallen = bool(d.get("fallen", false))
	leader = d.get("leader", {})
	techs = d.get("techs", {})
	research = str(d.get("research", ""))
	queue.assign(d.get("queue", []))
	stance = str(d.get("stance", "mass"))
	weary = float(d.get("weary", 0.0))
	progress = float(d.get("progress", 0.0))
	future_level = int(d.get("future_level", 0))
	orbit = d.get("orbit", {})
	moon = d.get("moon", {})
	mars = d.get("mars", {})
	faith = float(d.get("faith", 0.0))
	faith_total = float(d.get("faith_total", 0.0))
	earned = float(d.get("earned", 0.0))
	fleet = d.get("fleet", {})
	wood = float(d.get("wood", 60.0))
	stone = float(d.get("stone", 20.0))
	greats = d.get("greats", [])
	great_pts = float(d.get("great_pts", 0.0))
	great_need = float(d.get("great_need", 60.0))
	buffs = d.get("buffs", {})
	spy_cd = int(d.get("spy_cd", 0))
	laser_cd = int(d.get("laser_cd", 0))
	driver_cd = int(d.get("driver_cd", 0))
	body = String(d.get("body", "earth"))
	TechTree.migrate(self)
	var cap := capital_index()
	for k in settlements.size():
		var fresh: bool = fresh_b[k]
		Buildings.migrate(self, k, fresh)
		if fresh and k == cap and era >= 4 and level(settlements[k]["pop"]) >= 3:
			settlements[k]["b"]["spaceport"] = 1
