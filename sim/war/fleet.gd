@tool
class_name Fleet
extends RefCounted

const STANCES := {
	"guard": ["Охрана", "корабли защищают свою станцию"],
	"raid": ["Налёт", "атаковать флот и станцию врага"],
	"siege": ["Блокада", "перекрыть врагу доходы космоса"],
	"bombard": ["Бомбардировка", "бить с орбиты по крупнейшему городу врага"],
}


static func ships(p: People) -> int:
	return int(p.fleet.get("ships", 0))


static func cap(p: People) -> int:
	return Balance.FLEET_PER_HANGAR * Space.level(p, "orbit", "hangar")


static func stance(p: People) -> String:
	return str(p.fleet.get("stance", "guard"))


static func target(p: People) -> int:
	return int(p.fleet.get("target", -1))


static func power(p: People, defending: bool) -> float:
	var m := 1.0 + Balance.FLEET_LASER_BONUS * Space.level(p, "orbit", "laser")
	if defending:
		m *= 1.0 + Balance.FLEET_SHIELD_BONUS * Space.level(p, "orbit", "shield")
	return ships(p) * m


static func blockaded(w: WorldCore, p: People) -> bool:
	return w.day < int(p.fleet.get("blockaded", -1))


static func order_block(w: World, p: People, kind: String, t: int) -> String:
	if kind == "guard":
		return ""
	if ships(p) == 0:
		return "нет кораблей"
	if t < 0 or t == p.season or not w.at_war(p.season, t):
		return "нужна война"
	if kind in ["bombard", "drop"] and not p.techs.has("orbital_bombard"):
		return "нужна Орбитальная бомбардировка"
	if kind == "drop" and ships(p) < Balance.DROP_SHIPS:
		return "нужно %d корабля" % Balance.DROP_SHIPS
	return ""


static func order(w: World, p: People, kind: String, t: int) -> bool:
	if order_block(w, p, kind, t) != "":
		return false
	p.fleet["stance"] = kind
	p.fleet["target"] = t if kind != "guard" else -1
	if p.season == w.player:
		var whom: String = " на %s" % World.PEOPLE[t] if kind != "guard" else ""
		w.log_event("Флот: %s%s" % [STANCES[kind][0], whom])
	return true


static func update(w: World) -> void:
	for p in w.peoples:
		_build(w, p)
		p.fleet["blocked"] = blockaded(w, p)
	if w.day % Balance.FLEET_BATTLE_EVERY != 0:
		return
	for p in w.peoples:
		if not w.is_human(p.season):
			_ai(w, p)
	for p in w.peoples:
		var t := target(p)
		if stance(p) == "guard" or t < 0 or ships(p) == 0:
			continue
		if not w.at_war(p.season, t):
			p.fleet["stance"] = "guard"
			continue
		var enemy: People = w.peoples[t]
		match stance(p):
			"raid":
				_raid(w, p, enemy)
			"bombard":
				_bombard(w, p, enemy)
			_:
				_siege(w, p, enemy)


static func _build(w: World, p: People) -> void:
	var lv := Space.level(p, "orbit", "hangar")
	if lv == 0 or ships(p) >= cap(p):
		return
	var progress := int(p.fleet.get("build", 0)) + lv
	if progress >= Balance.FLEET_BUILD_DAYS and p.gold >= Balance.SHIP_COST:
		p.gold -= Balance.SHIP_COST
		p.fleet["ships"] = ships(p) + 1
		progress = 0
		if p.season == w.player:
			w.log_event("Верфь спустила боевой корабль: их %d" % ships(p))
	p.fleet["build"] = mini(progress, Balance.FLEET_BUILD_DAYS)


static func _raid(w: World, p: People, enemy: People) -> void:
	var atk := power(p, false)
	var def := power(enemy, true)
	var roll := 0.8 + 0.4 * w.rng.randf()
	var lost_def := mini(ships(enemy), ceili(atk * roll * Balance.FLEET_LOSS))
	var lost_atk := mini(ships(p), ceili(def * (2.0 - roll) * Balance.FLEET_LOSS))
	enemy.fleet["ships"] = ships(enemy) - lost_def
	p.fleet["ships"] = ships(p) - lost_atk
	var won := ships(p) > 0 and (ships(enemy) == 0 or atk * roll > def)
	w.fights.append({"a": p.season, "b": enemy.season, "kind": "raid", "won": won, "day": w.day})
	w.cue("space_battle")
	w.count_stat("space_battles")
	if won and not enemy.orbit.is_empty():
		var keys: Array = enemy.orbit.keys()
		var id: String = keys[w.rng.randi() % keys.size()]
		enemy.orbit[id] = int(enemy.orbit[id]) - 1
		if int(enemy.orbit[id]) <= 0:
			enemy.orbit.erase(id)
		w.add_glory(p.season, Balance.GLORY_CAPTURE)
	var text := "Бой на орбите: %s против %s, потери %d и %d" % [World.PEOPLE[p.season], World.PEOPLE_GEN[enemy.season], lost_atk, lost_def]
	if won:
		text += ". Станция врага повреждена!"
	if p.season == w.player or enemy.season == w.player:
		w.announce(text)
	else:
		w.log_event(text)


static func _biggest(enemy: People) -> Settlement:
	var best: Settlement = null
	for st in enemy.settlements:
		if best == null or st.pop > best.pop:
			best = st
	return best


static func _bombard(w: World, p: People, enemy: People) -> void:
	if power(p, false) < power(enemy, true):
		_raid(w, p, enemy)
		return
	var st := _biggest(enemy)
	if st == null:
		return
	var cut := Buildings.damage(w, st, 0.25)
	st.pop = maxf(1.0, st.pop * (1.0 - Balance.BOMBARD_HIT * cut))
	var at := Vector2(st.pos) + Vector2(0.5, 0.5)
	w.fx_add("beam", at, 14, p.season, 3.0)
	w.fights.append({"a": p.season, "b": enemy.season, "kind": "bombard", "won": true, "day": w.day})
	w.count_stat("bombard")
	enemy.grief = maxf(enemy.grief, 6.0)
	if enemy.season == w.player:
		w.announce("%s бомбит ваш город с орбиты!" % World.PEOPLE[p.season])


static func drop(w: World, p: People, t: int) -> bool:
	if order_block(w, p, "drop", t) != "":
		return false
	var st := _biggest(w.peoples[t])
	if st == null:
		return false
	p.fleet["ships"] = ships(p) - Balance.DROP_SHIPS
	var cell: Vector2i = st.pos
	var size := 160.0 * Balance.DROP_SHIPS * (1.0 + 0.15 * p.era)
	var pos := Vector2(cell) + Vector2(1.5, 0.5)
	var a := Army.make(pos, cell, size, "drop", 1.3)
	a.dest = pos
	a.ctrl = p.season == w.player
	p.armies.append(a)
	w.fx_add("beam", pos, 16, p.season, 2.0)
	w.cue("space_battle")
	w.announce("%s высадил орбитальный десант у города %s!" % [World.PEOPLE[p.season], World.PEOPLE_GEN[t]])
	return true


static func _siege(w: World, p: People, enemy: People) -> void:
	if power(p, false) <= power(enemy, true):
		_raid(w, p, enemy)
		return
	enemy.fleet["blockaded"] = w.day + Balance.FLEET_BATTLE_EVERY + 1
	w.count_stat("blockades")
	w.fights.append({"a": p.season, "b": enemy.season, "kind": "siege", "won": true, "day": w.day})
	if w.day % (Balance.FLEET_BATTLE_EVERY * 3) == 0 and (p.season == w.player or enemy.season == w.player):
		w.announce("%s держит блокаду орбиты %s" % [World.PEOPLE[p.season], World.PEOPLE_GEN[enemy.season]])


static func _ai(w: World, p: People) -> void:
	if ships(p) == 0:
		return
	var best := -1
	var best_ratio := 0.0
	for e in w.peoples:
		if e == p or e.fallen or not w.at_war(p.season, e.season) or e.orbit.is_empty():
			continue
		var ratio := power(p, false) / maxf(0.5, power(e, true))
		if ratio > best_ratio:
			best_ratio = ratio
			best = e.season
	if best < 0 or best_ratio < 1.1:
		p.fleet["stance"] = "guard"
		p.fleet["target"] = -1
		return
	p.fleet["stance"] = "siege" if best_ratio > 2.0 and floori(w.day / float(Balance.FLEET_BATTLE_EVERY)) % 2 == 1 else "raid"
	if p.techs.has("orbital_bombard") and best_ratio > 1.5:
		p.fleet["stance"] = "bombard"
		if ships(p) >= Balance.DROP_SHIPS + 2 and w.rng.randf() < 0.2:
			drop(w, p, best)
	p.fleet["target"] = best
