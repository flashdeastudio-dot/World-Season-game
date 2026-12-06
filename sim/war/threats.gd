@tool
class_name Threats
extends RefCounted

const ALIENS := "Пришельцы"
const ZONE := 8.0
const GUARDS := 2

var giants: Array[Dictionary] = []
var raiders: Array[Dictionary] = []
var camps: Array[Dictionary] = []
var next_giants := Balance.GIANTS_FIRST
var next_invasion := Balance.INVASION_FIRST
var invasions := 0


func active() -> bool:
	return not camps.is_empty() or not raiders.is_empty()


func strength() -> float:
	var s := 0.0
	for c in camps:
		s += float(c["hp"])
	return s


func update(w: World) -> void:
	if w.day >= next_giants and w.peoples[w.player].era < 2:
		next_giants = w.day + 100
	if w.day >= next_giants:
		next_giants = w.day + w.rng.randi_range(Balance.GIANTS_GAP_MIN, Balance.GIANTS_GAP_MAX)
		_spawn_giants(w)
	if not active() and w.day >= next_invasion and _max_era(w) >= Balance.INVASION_ERA:
		next_invasion = w.day + Balance.INVASION_GAP
		_invade(w)
	_tire(w)
	_walk(w, giants, Balance.GIANT_SPEED, true)
	_walk(w, raiders, Balance.RAIDER_SPEED, false)
	_brawl(w, giants)
	_brawl(w, raiders)
	for c in camps:
		c["hp"] = minf(float(c["max"]), float(c["hp"]) + 2.0)
		c["cd"] = int(c["cd"]) - 1
		if int(c["cd"]) <= 0:
			c["cd"] = Balance.CAMP_SPAWN_DAYS
			_send_raider(w, c)


func _max_era(w: World) -> int:
	var e := 0
	for p in w.peoples:
		e = maxi(e, p.era)
	return e


func _nearest_city(w: World, from: Vector2) -> Variant:
	var best: Variant = null
	var best_d := 1e9
	for p in w.peoples:
		for st in p.settlements:
			var d := (Vector2(st.pos) + Vector2(0.5, 0.5)).distance_to(from)
			if d < best_d:
				best_d = d
				best = st.pos
	return best


func _mean_era(w: World) -> float:
	var sum := 0.0
	var n := 0
	for p in w.peoples:
		if not p.settlements.is_empty():
			sum += p.era
			n += 1
	return sum / maxi(1, n)


func _spawn_giants(w: World) -> void:
	var n := 1 + mini(2, _max_era(w) / 3)
	var era := _mean_era(w)
	var spawned := 0
	for t in 200:
		if spawned >= n:
			break
		var cell := Vector2i(w.rng.randi() % World.W, w.rng.randi() % World.H)
		if w.terrain[w.idx(cell.x, cell.y)] != World.MOUNTAIN:
			continue
		var pos := Vector2(cell) + Vector2(0.5, 0.5)
		var target: Variant = _nearest_city(w, pos)
		if target == null:
			return
		var hp := Balance.GIANT_HP * (1.0 + Balance.GIANT_HP_ERA * era)
		var rage := Balance.GIANT_RAGE + int(era) / 4
		giants.append({"pos": pos, "target": target, "hp": hp, "max": hp, "home": cell, "rage": rage, "until": w.day + Balance.GIANT_DAYS})
		spawned += 1
	if spawned > 0:
		w.announce("С гор спустились великаны: %d. Они идут на города!" % spawned)
		w.scene("giants")
		w.cue("boom")


func _invade(w: World) -> void:
	invasions += 1
	var landed := 0
	for p in w.peoples:
		if p.settlements.is_empty() or landed >= 3:
			continue
		var st: Settlement = p.settlements[w.rng.randi() % p.settlements.size()]
		for t in 40:
			var cell: Vector2i = Vector2i(st.pos) + Vector2i(w.rng.randi_range(-4, 4), w.rng.randi_range(-4, 4))
			if w.inside(cell.x, cell.y) and w.terrain[w.idx(cell.x, cell.y)] != World.WATER and w.owner_of(cell) == null and camp_at(cell) < 0:
				_make_camp(cell, Balance.CAMP_HP * (1.0 + 0.3 * invasions))
				landed += 1
				break
	if landed > 0:
		w.announce("%s высадились: %d лагеря! Они заняли округу и стерегут её." % [ALIENS, landed])
		w.scene("aliens")
		w.cue("nuke")


func _make_camp(cell: Vector2i, hp: float) -> void:
	camps.append({"pos": cell, "hp": hp, "max": hp, "cd": Balance.CAMP_SPAWN_DAYS / 2})


func camp_at(cell: Vector2i) -> int:
	for k in camps.size():
		if camps[k]["pos"] == cell:
			return k
	return -1


func nearest_camp(from: Vector2, max_dist: float) -> Variant:
	var best: Variant = null
	var best_d := max_dist
	for c in camps:
		var d := Vector2(c["pos"]).distance_to(from)
		if d < best_d:
			best_d = d
			best = c["pos"]
	return best


func _send_raider(w: World, camp: Dictionary) -> void:
	var from := Vector2(camp["pos"]) + Vector2(0.5, 0.5)
	var out := raiders.filter(func(r: Dictionary) -> bool: return r.get("home", Vector2i(-1, -1)) == camp["pos"]).size()
	var target: Variant = _nearest_city(w, from)
	if out >= GUARDS or target == null or from.distance_to(Vector2(target)) > ZONE:
		return
	var hp := Balance.RAIDER_HP * (1.0 + 0.3 * invasions)
	raiders.append({"pos": from, "target": target, "hp": hp, "max": hp, "home": camp["pos"]})


func _walk(w: World, list: Array[Dictionary], speed: float, giant: bool) -> void:
	for k in range(list.size() - 1, -1, -1):
		var g: Dictionary = list[k]
		var target: Vector2i = g["target"]
		var goal := Vector2(target) + Vector2(0.5, 0.5)
		var pos: Vector2 = g["pos"]
		g["pos"] = pos.move_toward(goal, speed)
		if Vector2(g["pos"]).distance_to(goal) > 0.6:
			continue
		if giant and bool(g.get("going", false)):
			list.remove_at(k)
			w.fx_add("boom", goal, 10, 4, 2.0)
			w.log_event("Великан вернулся в горы и окаменел")
			continue
		var owner := w.owner_of(target)
		if owner != null:
			_smash(w, owner, target, g, giant)
		if giant and owner != null and float(g["hp"]) <= 0.0:
			_slain(w, owner, list, k)
			continue
		var next: Variant = _nearest_city(w, Vector2(g["pos"]))
		if giant and next != null:
			g["rage"] = int(g.get("rage", 1)) - 1
			g["target"] = next
		else:
			list.remove_at(k)


func _smash(w: World, owner: People, cell: Vector2i, g: Dictionary, giant: bool) -> void:
	var st := w.settlement_at(cell)
	if st == null:
		return
	var pop: float = st.pop
	w.fx_add("boom", Vector2(cell) + Vector2(0.5, 0.5), 14, 4, 3.0)
	owner.grief = maxf(owner.grief, 8.0)
	if giant:
		g["hp"] = float(g["hp"]) - pop * 0.6 - Balance.GIANT_WALLS * (1 + Buildings.level_of(st, "walls"))
	var hit := Buildings.damage(w, st, 0.4 if giant else 0.25)
	st.pop = maxf(1.0, pop * (1.0 - (0.3 if giant else 0.2) * hit))
	if owner.season == w.player:
		w.announce("%s разрушают ваш город!" % ("Великаны" if giant else ALIENS))


func _tire(w: World) -> void:
	for g in giants:
		if bool(g.get("going", false)):
			continue
		if int(g.get("rage", 1)) <= 0 or w.day >= int(g.get("until", w.day + 1)):
			g["going"] = true
			g["target"] = g.get("home", Vector2i(Vector2(g["pos"])))


func _brawl(w: World, list: Array[Dictionary]) -> void:
	for k in range(list.size() - 1, -1, -1):
		var g: Dictionary = list[k]
		var pos: Vector2 = g["pos"]
		for e in w.armies_near(pos, 1.6):
			var p: People = e["people"]
			var a: Army = e["army"]
			g["hp"] = float(g["hp"]) - Combat.attack_of(w, p, a) * 0.08
			a.size = maxf(1.0, a.size - float(g["hp"]) / float(g["max"]) * 6.0)
			a.fight = 2
			if float(g["hp"]) <= 0.0:
				_slain(w, p, list, k)
				break


func _slain(w: World, by: People, list: Array[Dictionary], k: int) -> void:
	var giant := list == giants
	w.fx_add("boom", Vector2(list[k]["pos"]), 16, by.season, 2.5)
	list.remove_at(k)
	w.add_glory(by.season, 1.0 if giant else 0.25)
	if giant:
		by.gold += Balance.GIANT_BOUNTY
	if giant or by.season == w.player:
		w.announce("%s %s" % [World.PEOPLE[by.season], "поверг великана!" if giant else "отбил налёт пришельцев"])


func hit_near(w: World, at: Vector2, r: float, dmg: float, by: int) -> void:
	for list: Array[Dictionary] in [giants, raiders]:
		for k in range(list.size() - 1, -1, -1):
			if Vector2(list[k]["pos"]).distance_to(at) <= r + 0.5:
				list[k]["hp"] = float(list[k]["hp"]) - dmg
				if float(list[k]["hp"]) <= 0.0 and by >= 0:
					_slain(w, w.peoples[by], list, k)
	for k in range(camps.size() - 1, -1, -1):
		if (Vector2(camps[k]["pos"]) + Vector2(0.5, 0.5)).distance_to(at) <= r + 0.5:
			camps[k]["hp"] = float(camps[k]["hp"]) - dmg
			if float(camps[k]["hp"]) <= 0.0 and by >= 0:
				_free(w, w.peoples[by], k)


func attack_camp(w: World, att: People, army: Army) -> bool:
	var k := camp_at(army.target)
	if k < 0:
		return false
	var atk := Combat.attack_of(w, att, army) * 1.5
	camps[k]["hp"] = float(camps[k]["hp"]) - atk
	w.fx_add("boom", Vector2(camps[k]["pos"]) + Vector2(0.5, 0.5), 10, att.season, 2.0)
	if float(camps[k]["hp"]) <= 0.0:
		_free(w, att, k)
	return true


func _free(w: World, by: People, k: int) -> void:
	var cell: Vector2i = camps[k]["pos"]
	camps.remove_at(k)
	w.add_glory(by.season, Balance.GLORY_FIRST)
	if w.owner_of(cell) == null and w.terrain[w.idx(cell.x, cell.y)] != World.WATER:
		w.add_settlement(by, cell, 30.0)
	w.announce("%s уничтожил лагерь пришельцев!" % World.PEOPLE[by.season])
	if camps.is_empty():
		raiders.clear()
		w.add_glory(by.season, Balance.GLORY_VICTORY)
		w.announce("%s изгнаны с планеты! Последний удар нанёс %s." % [ALIENS, World.PEOPLE[by.season]])
		w.cue("fanfare")


func to_dict() -> Dictionary:
	return {"giants": giants, "raiders": raiders, "camps": camps, "next_giants": next_giants, "next_invasion": next_invasion, "invasions": invasions}


func from_dict(d: Dictionary) -> void:
	giants.assign(d.get("giants", []))
	raiders.assign(d.get("raiders", []))
	camps.assign(d.get("camps", []))
	next_giants = int(d.get("next_giants", Balance.GIANTS_FIRST))
	next_invasion = int(d.get("next_invasion", Balance.INVASION_FIRST))
	invasions = int(d.get("invasions", 0))
