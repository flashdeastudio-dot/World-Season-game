@tool
class_name Crusher
extends RefCounted

const COST := 60000.0
const BUILD_DAYS := 240
const CHARGE := 90
const NEED_SYSTEMS := 4
const POWER := 30.0


static func build_block(w: World, p: People) -> String:
	var g := w.galaxy
	if not Galaxy.open_for(p):
		return "нужен Варп-двигатель и космодром"
	if g.owned(p.season) < NEED_SYSTEMS:
		return "нужно %d звёздных систем" % NEED_SYSTEMS
	if g.forge.has(p.season):
		return "строится, готов через %d дн." % (int(g.forge[p.season]) - w.day)
	if own(g, p.season) >= 0:
		return "уже построен"
	if p.gold < COST:
		return "казна %d" % roundi(COST)
	return ""


static func build(w: World, p: People) -> bool:
	if build_block(w, p) != "":
		return false
	p.gold -= COST
	w.galaxy.forge[p.season] = w.day + BUILD_DAYS
	w.cue("horn")
	w.announce("%s заложил Сокрушитель миров. Звёзды затихли в страхе." % World.PEOPLE[p.season])
	for o in 4:
		Realm.hurt(w, o, p.season, 15.0)
	return true


static func own(g: Galaxy, s: int) -> int:
	for k in g.fleets.size():
		if int(g.fleets[k]["owner"]) == s and g.fleets[k]["kind"] == "crusher":
			return k
	return -1


static func update(w: World, g: Galaxy) -> void:
	for s: int in g.forge.keys():
		if w.day < int(g.forge[s]):
			continue
		g.forge.erase(s)
		var p: People = w.peoples[s]
		var home := 0
		for i in g.systems.size():
			if int(g.systems[i]["owner"]) == s:
				home = i
				break
		g.fleets.append({"owner": s, "kind": "crusher", "at": home, "path": [], "leg": 0.0, "power": g.war_power(p) * POWER, "charge": 0})
		w.announce("Сокрушитель миров %s готов у %s." % [World.PEOPLE_GEN[s], g.systems[home]["name"]])
		if s == w.player:
			w.scene("forge")
	for f in g.fleets:
		if f["kind"] == "crusher" and int(f.get("charge", 0)) > 0:
			f["charge"] = int(f["charge"]) - 1


static func fire_block(w: World, s: int, k: int) -> String:
	var g := w.galaxy
	if k < 0 or k >= g.fleets.size() or int(g.fleets[k]["owner"]) != s or g.fleets[k]["kind"] != "crusher":
		return "нет Сокрушителя"
	var f: Dictionary = g.fleets[k]
	var sys: Dictionary = g.systems[int(f["at"])]
	var reason := ""
	if not f["path"].is_empty():
		reason = "Сокрушитель в пути"
	elif int(f.get("charge", 0)) > 0:
		reason = "перезарядка %d дн." % int(f["charge"])
	elif int(sys["owner"]) == s:
		reason = "это твоя система"
	elif sys["planets"].is_empty():
		reason = "здесь больше нечего разрушать"
	elif int(f["at"]) <= 1:
		reason = "Солнце и Ядро не поддаются"
	return reason


static func target(sys: Dictionary) -> int:
	var list: Array = sys["planets"]
	for k in list.size():
		if Galaxy.LIVABLE.has(list[k]):
			return k
	return list.size() - 1


static func fire(w: World, s: int, k: int) -> bool:
	if fire_block(w, s, k) != "":
		return false
	var g := w.galaxy
	var f: Dictionary = g.fleets[k]
	var i := int(f["at"])
	var sys: Dictionary = g.systems[i]
	var victim := int(sys["owner"])
	var list: Array = sys["planets"]
	list.remove_at(target(sys))
	sys["ruins"] = int(sys.get("ruins", 0)) + 1
	f["charge"] = CHARGE
	w.cue("beam")
	w.cue("shatter")
	g.clashes.append({"i": i, "a": s, "b": victim, "day": w.day})
	if victim == Galaxy.GUARDS:
		sys["defense"] = float(sys["defense"]) * 0.3
	elif victim != -1:
		_wipe(w, g, i, victim, s)
	for o in 4:
		Realm.hurt(w, o, s, 30.0 if o == victim else 12.0)
	g.sync(w)
	w.count_stat("worlds_broken")
	Annals.add(w, "crusher", s, "Сокрушитель миров %s расколол планету у %s." % [World.PEOPLE_GEN[s], sys["name"]])
	w.announce("Сокрушитель миров %s расколол планету у %s!" % [World.PEOPLE_GEN[s], sys["name"]])
	if s == w.player:
		w.scene("crusher")
	elif victim == w.player:
		w.scene("crushed")
	return true


static func _wipe(w: World, g: Galaxy, i: int, victim: int, s: int) -> void:
	for n in range(g.fleets.size() - 1, -1, -1):
		if int(g.fleets[n]["owner"]) == victim and int(g.fleets[n]["at"]) == i and g.fleets[n]["path"].is_empty():
			g.fleets.remove_at(n)
	g.systems[i]["owner"] = -1
	if StarRaces.is_race(victim):
		StarRaces.declare(w, g, victim - StarRaces.BASE, s)


static func ai(w: World, g: Galaxy, p: People) -> void:
	var k := own(g, p.season)
	if k < 0:
		if p.era >= 7 and p.gold > COST * 1.4 and g.rng.randf() < 0.05:
			build(w, p)
		return
	var f: Dictionary = g.fleets[k]
	if fire_block(w, p.season, k) == "":
		var owner := int(g.systems[int(f["at"])]["owner"])
		if owner >= 0 and owner < 4 and w.at_war(p.season, owner):
			fire(w, p.season, k)
		return
	if not f["path"].is_empty() or int(f.get("charge", 0)) > 30:
		return
	for i in g.systems.size():
		var owner := int(g.systems[i]["owner"])
		if owner >= 0 and owner < 4 and owner != p.season and w.at_war(p.season, owner):
			g.order(w, p.season, k, i)
			return
