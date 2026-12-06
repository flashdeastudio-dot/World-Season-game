@tool
class_name Landing
extends RefCounted

const RALLY_GAP := 30


static func fort(sys: Dictionary) -> int:
	if sys.has("fort"):
		return int(sys["fort"])
	var owner := int(sys["owner"])
	if owner == Galaxy.GUARDS:
		return 2 if float(sys["defense"]) >= Balance.CORE_DEFENSE else 1
	return 1 if StarRaces.is_race(owner) else 0


static func fortified(sys: Dictionary, base: float) -> float:
	var lv := fort(sys)
	return (base + Balance.FORT_FLAT * lv) * (1.0 + Balance.FORT_MULT * lv)


static func fort_cost(sys: Dictionary) -> float:
	return Balance.FORT_COST * (fort(sys) + 1)


static func fort_block(g: Galaxy, p: People, i: int) -> String:
	if i < 0 or i >= g.systems.size():
		return "выбери систему"
	var sys := g.systems[i]
	if int(sys["owner"]) != p.season:
		return "система не твоя"
	if fort(sys) >= Balance.FORT_MAX:
		return "станция на пределе"
	if sys.has("orbit"):
		return "орбита в осаде"
	if p.gold < fort_cost(sys):
		return "казна %d" % roundi(fort_cost(sys))
	return ""


static func fort_up(w: World, g: Galaxy, p: People, i: int) -> bool:
	if fort_block(g, p, i) != "":
		return false
	var sys := g.systems[i]
	p.gold -= fort_cost(sys)
	sys["fort"] = fort(sys) + 1
	if p.season == w.player:
		w.log_event("Галактика: станция у %s усилена до уровня %d" % [sys["name"], int(sys["fort"])])
	return true


static func captured(sys: Dictionary) -> void:
	sys["fort"] = maxi(0, fort(sys) - 1)
	for key: String in ["orbit", "bombed", "worn", "rally"]:
		sys.erase(key)


static func garrison(w: World, g: Galaxy, i: int) -> float:
	var sys := g.systems[i]
	var owner := int(sys["owner"])
	var planets: Array = sys["planets"]
	var dev := planets.size() * Balance.GARRISON_PLANET
	for planet: String in planets:
		if planet in Galaxy.LIVABLE:
			dev += Balance.GARRISON_LIVABLE
	if StarRaces.is_race(owner):
		dev += float(g.races[owner - StarRaces.BASE]["power"]) * Balance.GARRISON_RACE
	elif owner >= 0 and owner < 4:
		dev *= 1.0 + 0.12 * w.peoples[owner].era
	elif float(sys["defense"]) >= Balance.CORE_DEFENSE:
		dev *= 3.0
	dev *= 1.0 + 0.25 * fort(sys)
	return maxf(Balance.GARRISON_MIN, dev - float(sys.get("bombed", 0.0)))


static func kind_at(g: Galaxy, s: int, i: int, kind: String) -> float:
	var total := 0.0
	for f in g.fleets:
		if int(f["owner"]) == s and int(f["at"]) == i and f["kind"] == kind and f["path"].is_empty():
			total += float(f["power"])
	return total


static func heading(g: Galaxy, s: int, i: int, kind: String) -> bool:
	for f in g.fleets:
		if int(f["owner"]) == s and f["kind"] == kind:
			var route: Array = f["path"]
			if int(f["at"]) == i and route.is_empty() or not route.is_empty() and int(route[-1]) == i:
				return true
	return false


static func update(w: World, g: Galaxy) -> void:
	_strays(w, g)
	for i in g.systems.size():
		var sys := g.systems[i]
		if not sys.has("orbit"):
			continue
		var s := int(sys["orbit"])
		if int(sys["owner"]) == s or Siege.power_at(g, s, i) <= 0.0:
			sys.erase("orbit")
			if s == w.player or int(sys["owner"]) == w.player:
				w.announce("Осада %s снята: орбита снова у хозяев" % sys["name"])
			continue
		var bombs := kind_at(g, s, i, "bomber")
		if bombs > 0.0:
			sys["bombed"] = float(sys.get("bombed", 0.0)) + bombs * Balance.BOMB_RATE
			g.clashes.append({"i": i, "a": s, "b": int(sys["owner"]), "day": w.day, "bomb": true})
		var rise := garrison(w, g, i) * Balance.PLANET_RISE
		sys["worn"] = maxf(0.0, float(sys.get("worn", 0.0)) - rise)
		Siege.hurt(g, s, i, rise * Balance.RISE_HIT)
		if s == w.player and w.day % 30 == 0 and bombs <= 0.0:
			w.announce("С планет %s взлетают новые корабли: пришли бомбардировщики" % sys["name"])
		if kind_at(g, s, i, "troops") > 0.0:
			land(w, g, s, i)


static func _strays(w: World, g: Galaxy) -> void:
	for k in range(g.fleets.size() - 1, -1, -1):
		var f: Dictionary = g.fleets[k]
		var s := int(f["owner"])
		var i := int(f["at"])
		if f["kind"] != "troops" or not f["path"].is_empty() or int(g.systems[i].get("orbit", -1)) == s:
			continue
		if Siege.hostile(w, g, s, i) and Siege.power_at(g, s, i) <= 0.0:
			g.fleets.remove_at(k)
			if s == w.player:
				w.announce("Десант у %s сбит: без своей орбиты он беззащитен" % g.systems[i]["name"])


static func land(w: World, g: Galaxy, s: int, i: int) -> bool:
	var sys := g.systems[i]
	if int(sys.get("orbit", -1)) != s:
		return false
	var power := kind_at(g, s, i, "troops")
	var def := garrison(w, g, i)
	var roll := 0.85 + 0.3 * g.rng.randf()
	for k in range(g.fleets.size() - 1, -1, -1):
		var f: Dictionary = g.fleets[k]
		if int(f["owner"]) == s and int(f["at"]) == i and f["kind"] == "troops" and f["path"].is_empty():
			g.fleets.remove_at(k)
	var owner := int(sys["owner"])
	w.cue("space_battle")
	if power * roll > def:
		g.take(w, i, s)
		if owner == w.player:
			w.announce("Вражеский десант взял планеты %s" % sys["name"])
		return true
	sys["bombed"] = float(sys.get("bombed", 0.0)) + power * 0.6
	if s == w.player:
		w.announce("Десант у %s отбит: гарнизон %d против %d" % [sys["name"], roundi(def), roundi(power)])
	return false


static func rally(w: World, g: Galaxy, i: int) -> void:
	var sys := g.systems[i]
	var owner := int(sys["owner"])
	if owner < 0 or owner > 3 or w.day - int(sys.get("rally", -999)) < RALLY_GAP:
		return
	sys["rally"] = w.day
	if w.is_human(owner):
		w.announce("Враг осаждает %s: стяни туда свои флоты" % sys["name"])
		return
	var p := w.peoples[owner]
	var sent := 0
	for f in g.fleets:
		var at := int(f["at"])
		if int(f["owner"]) != owner or at == i or not Galaxy.POWER.has(f["kind"]) or f["kind"] == "crusher" or not f["path"].is_empty():
			continue
		if Siege.besieged(g, at):
			continue
		var route := g.path(at, i, Galaxy.core_open(p))
		if not route.is_empty():
			f["path"] = route
			f["leg"] = 0.0
			sent += 1
	if sent > 0 and Siege.power_at(g, w.player, i) > 0.0:
		w.announce("%s стягивает %d флотов к %s" % [World.PEOPLE[owner], sent, sys["name"]])
