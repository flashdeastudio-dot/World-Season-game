@tool
class_name Space
extends RefCounted

const ORBIT := {
	"station": ["Станция", "orbital", 3000.0, 3, "основа орбиты, +жители в космосе"],
	"solar": ["Солнечные панели", "orbital", 2000.0, 3, "казна +15% за уровень"],
	"sat": ["Спутники связи", "orbital", 1500.0, 3, "довольство +%d за уровень" % roundi(Balance.SAT_HAPPY)],
	"lab": ["Лаборатория", "orbital", 3000.0, 3, "наука +20% за уровень"],
	"laser": ["Боевой лазер", "lasers", 5000.0, 3, "удар с орбиты по земле"],
	"shield": ["Орбитальный щит", "lasers", 4000.0, 2, "сбивает ракеты, смягчает удары из космоса"],
	"hangar": ["Ангар флота", "lasers", 6000.0, 3, "боевые корабли: до 4 за уровень"],
	"dock": ["Верфь", "moonbase", 6000.0, 1, "корабли на Луну"],
}
const MOON := {
	"base": ["Лунная база", "moonbase", 10000.0, 3, "основа Луны"],
	"mine": ["Шахта гелия-3", "helium3", 8000.0, 3, "казна +40% за уровень"],
	"observatory": ["Обсерватория", "moonbase", 8000.0, 2, "наука +30% за уровень"],
	"driver": ["Лунная катапульта", "massdriver", 16000.0, 2, "мощный удар с Луны"],
}
const MARS := {
	"fleet": ["Марсианский флот", "mars_ship", 15000.0, 2, "перелёт и снабжение колоний"],
	"colony": ["Колония", "mars_colony", 14000.0, 5, "казна +10% за уровень"],
	"farm": ["Купольные фермы", "mars_colony", 9000.0, 3, "рост на Земле +8% за уровень"],
	"terra": ["Оживление Марса", "mars_terra", 20000.0, 3, "наука +15% за уровень, Марс зеленеет"],
}
const LAYERS := ["orbit", "moon", "mars"]
const TITLES := {"orbit": "Орбита", "moon": "Луна", "mars": "Марс"}


static func store(p: People, layer: String) -> Dictionary:
	match layer:
		"orbit":
			return p.orbit
		"moon":
			return p.moon
	return p.mars


static func level(p: People, layer: String, id: String) -> int:
	return int(store(p, layer).get(id, 0))


static func defs(layer: String) -> Dictionary:
	match layer:
		"orbit":
			return ORBIT
		"moon":
			return MOON
	return MARS


static func modules(p: People) -> int:
	var n := 0
	for layer: String in LAYERS:
		for id: String in store(p, layer):
			n += int(store(p, layer)[id])
	return n


static func cost(p: People, layer: String, id: String) -> float:
	return float(defs(layer)[id][2]) * (1.0 + level(p, layer, id)) * (0.7 if p.techs.has("exodus") else 1.0)


static func block_reason(p: People, layer: String, id: String) -> String:
	var def: Array = defs(layer)[id]
	if level(p, layer, id) >= int(def[3]):
		return "предел"
	if not TechTree.knows(p, def[1]):
		return "нужно: %s" % TechTree.name_of(def[1])
	if layer == "orbit" and id != "station" and level(p, "orbit", "station") == 0:
		return "нужна Станция"
	if layer == "orbit" and p.spaceport_index() < 0:
		return "нужен Космодром"
	if layer == "moon" and level(p, "orbit", "dock") == 0:
		return "нужна Верфь"
	if layer == "moon" and id != "base" and level(p, "moon", "base") == 0:
		return "нужна Лунная база"
	if layer == "mars" and level(p, "moon", "base") == 0:
		return "нужна Лунная база"
	if layer == "mars" and id != "fleet" and level(p, "mars", "fleet") == 0:
		return "нужен Марсианский флот"
	if p.gold < cost(p, layer, id):
		return "казна %d" % roundi(cost(p, layer, id))
	return ""


static func build(w: World, p: People, layer: String, id: String) -> bool:
	if block_reason(p, layer, id) != "":
		return false
	p.gold -= cost(p, layer, id)
	var d := store(p, layer)
	d[id] = level(p, layer, id) + 1
	if p.season == w.player:
		w.cue("build")
	if p.season == w.player:
		w.log_event("%s: %s (ур. %d)" % [TITLES[layer], defs(layer)[id][0], d[id]])
	var first := {"station": "вышел на орбиту", "base": "основал базу на Луне", "colony": "основал колонию на Марсе"}
	if first.has(id) and d[id] == 1:
		w.announce("%s %s!" % [World.PEOPLE[p.season], first[id]])
	return true


static func gold_mult(p: People) -> float:
	var m := 1.0 + 0.15 * level(p, "orbit", "solar") + 0.4 * level(p, "moon", "mine") + 0.1 * level(p, "mars", "colony")
	return _blockade(p, m)


static func science_mult(p: People) -> float:
	var m := 1.0 + 0.2 * level(p, "orbit", "lab") + 0.3 * level(p, "moon", "observatory") + 0.15 * level(p, "mars", "terra")
	return _blockade(p, m)


static func _blockade(p: People, m: float) -> float:
	return 1.0 + (m - 1.0) * Balance.BLOCKADE_CUT if p.fleet.get("blocked", false) else m


static func growth_mult(p: People) -> float:
	return 1.0 + 0.08 * level(p, "mars", "farm")


static func shield_cut(p: People) -> float:
	return 1.0 - Balance.ORBIT_SHIELD_CUT * level(p, "orbit", "shield")


static func core_pos(w: World) -> Vector2:
	return Vector2(w.void_spread.core) + Vector2(0.5, 0.5)


static func charge(p: People, weapon: String) -> float:
	if weapon == "laser":
		return 1.0 - float(p.laser_cd) / Balance.LASER_CD
	return 1.0 - float(p.driver_cd) / driver_cd(p)


static func driver_cd(_p: People) -> int:
	return roundi(Balance.DRIVER_CD)


static func update(w: World, p: People) -> void:
	if p.laser_cd > 0:
		p.laser_cd -= 1
	if p.driver_cd > 0:
		p.driver_cd -= 1
	if not p.auto(w):
		return
	if p.laser_cd <= 0 and level(p, "orbit", "laser") > 0:
		var t: Variant = _auto_target(w, p, false)
		if t != null:
			fire(w, p, "laser", t)
	if p.driver_cd <= 0 and level(p, "moon", "driver") > 0:
		var t2: Variant = _auto_target(w, p, true)
		if t2 != null:
			fire(w, p, "driver", t2)


static func fire_block(p: People, weapon: String) -> String:
	if weapon == "laser":
		if level(p, "orbit", "laser") == 0:
			return "нет лазера"
		return "заряжается" if p.laser_cd > 0 else ""
	if level(p, "moon", "driver") == 0:
		return "нет катапульты"
	return "заряжается" if p.driver_cd > 0 else ""


static func fire(w: World, p: People, weapon: String, at: Vector2) -> bool:
	if fire_block(p, weapon) != "":
		return false
	var laser := weapon == "laser"
	var lv := level(p, "orbit", "laser") if laser else level(p, "moon", "driver")
	var r := (2.0 if laser else 4.0) + lv * 0.5
	if laser:
		p.laser_cd = Balance.LASER_CD
	else:
		p.driver_cd = driver_cd(p)
	w.fx_add("beam" if laser else "kinetic", at, 16, p.season, r)
	Blast.strike(w, "beam" if laser else "kinetic", at, r)
	w.count_stat("laser" if laser else "driver")
	var hit := 0.4 if laser else 0.75
	for e in w.armies_near(at, r):
		if e["people"] != p:
			e["army"]["size"] = float(e["army"]["size"]) * (1.0 - hit * shield_cut(e["people"]))
	for e in w.settlements_near(at, r):
		if e["people"] != p:
			var cut := Buildings.damage(w, e["st"], hit * 0.5) * shield_cut(e["people"])
			e["st"]["pop"] = maxf(1.0, float(e["st"]["pop"]) * (1.0 - hit * 0.5 * cut))
	w.threats.hit_near(w, at, r, 600.0 * lv if laser else 1500.0 * lv, p.season)
	w.void_spread.kill_near(w, at, r + 1.0)
	if core_pos(w).distance_to(at) <= r + 3.0:
		w.void_spread.damage_core(w, Balance.LASER_CORE_DMG * lv if laser else Balance.DRIVER_CORE_DMG * lv)
	if laser:
		_duel(w, p)
	return true


static func _duel(w: World, p: People) -> void:
	for other in w.peoples:
		if other == p or not w.at_war(p.season, other.season) or other.orbit.is_empty():
			continue
		if w.rng.randf() < Balance.ORBIT_DUEL_HIT:
			var keys: Array = other.orbit.keys()
			var id: String = keys[w.rng.randi() % keys.size()]
			other.orbit[id] = int(other.orbit[id]) - 1
			if int(other.orbit[id]) <= 0:
				other.orbit.erase(id)
			w.announce("Бой на орбите: %s повредил станцию %s" % [World.PEOPLE[p.season], World.PEOPLE_GEN[other.season]])
			return


static func _auto_target(w: World, p: People, heavy: bool) -> Variant:
	var core := core_pos(w)
	if w.void_spread.core_hp > 0.0 and (heavy or w.void_spread.core_hp < w.void_spread.max_hp * 0.6):
		return core
	var best: Variant = null
	var best_size := 40.0
	for other in w.peoples:
		if other == p or not w.at_war(p.season, other.season):
			continue
		for a in other.armies:
			if a.size > best_size:
				best_size = a.size
				best = a.pos
	if best != null:
		return best
	return w.void_spread.nearest_creature(core, 200.0) if not w.void_spread.creatures.is_empty() else null


static func _auto_build(w: World, p: People) -> void:
	for pair: Array in [
		["orbit", "station"],
		["orbit", "lab"],
		["orbit", "solar"],
		["orbit", "laser"],
		["orbit", "sat"],
		["orbit", "hangar"],
		["orbit", "shield"],
		["orbit", "dock"],
		["moon", "base"],
		["moon", "mine"],
		["moon", "observatory"],
		["moon", "driver"],
		["mars", "fleet"],
		["mars", "colony"],
		["mars", "farm"],
		["mars", "terra"],
	]:
		if build(w, p, pair[0], pair[1]):
			return
