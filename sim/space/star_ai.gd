@tool
class_name StarAi
extends RefCounted


static func war(w: World, g: Galaxy, p: People) -> void:
	if _land(w, g, p) or _fort(w, g, p):
		return
	var target := _target(w, g, p)
	if target < 0:
		return
	_gather(g, p, target)
	if p.gold < float(Galaxy.SHIPS["war"][1]) * 2.0:
		return
	var kind := "battleship" if p.gold > float(Galaxy.SHIPS["battleship"][1]) * 2.0 else ("war" if g.rng.randf() < 0.7 else "corvette")
	if Siege.power_at(g, p.season, target) + g.war_power(p) * float(Galaxy.POWER[kind]) > Siege.left(w, g, target) * 0.6:
		g.send(w, p, kind, target)


static func _land(w: World, g: Galaxy, p: People) -> bool:
	for i in g.systems.size():
		var sys := g.systems[i]
		if int(sys.get("orbit", -1)) != p.season:
			continue
		var gar := Landing.garrison(w, g, i)
		_reuse(g, p, i)
		var need := gar * 1.3 - Landing.kind_at(g, p.season, i, "troops")
		if gar > g.war_power(p) * 2.0 and not Landing.heading(g, p.season, i, "bomber"):
			if g.send(w, p, "bomber", i):
				return true
		if need > 0.0 and not Landing.heading(g, p.season, i, "troops"):
			for k in mini(4, ceili(need / (g.war_power(p) * Balance.TROOP_POWER))):
				if not g.send(w, p, "troops", i):
					break
			return true
	return false


static func _reuse(g: Galaxy, p: People, i: int) -> void:
	for f in g.fleets:
		if int(f["owner"]) == p.season and f["kind"] == "troops" and f["path"].is_empty() and int(f["at"]) != i:
			var route := g.path(int(f["at"]), i, Galaxy.core_open(p))
			if not route.is_empty():
				f["path"] = route
				f["leg"] = 0.0


static func _fort(w: World, g: Galaxy, p: People) -> bool:
	if p.gold < Balance.FORT_COST * 3.0:
		return false
	for i in g.systems.size():
		if int(g.systems[i]["owner"]) != p.season or Landing.fort_block(g, p, i) != "":
			continue
		for n in g.neighbors(i):
			if Siege.hostile(w, g, p.season, n):
				return Landing.fort_up(w, g, p, i)
	return false


static func _target(w: World, g: Galaxy, p: People) -> int:
	var best := -1
	var best_score := -1e9
	for i in g.systems.size():
		if not g.explored(i, p.season) or g.send_block(w, p, "war", i) != "":
			continue
		var here := Siege.power_at(g, p.season, i)
		var score := here * 2.0 - Siege.left(w, g, i) - Landing.garrison(w, g, i) * 0.5
		score -= Vector2(g.systems[i]["pos"]).distance_to(g.systems[0]["pos"]) * 0.3
		if i == Galaxy.CORE:
			score += 400.0
		if score > best_score:
			best_score = score
			best = i
	return best


static func _gather(g: Galaxy, p: People, target: int) -> void:
	var spare := 0
	for f in g.fleets:
		var at := int(f["at"])
		if int(f["owner"]) != p.season or at == target or not Galaxy.POWER.has(f["kind"]) or f["kind"] == "crusher":
			continue
		if not f["path"].is_empty() or Siege.besieged(g, at):
			continue
		spare += 1
		if spare % 3 == 0 and int(g.systems[at]["owner"]) == p.season:
			continue
		var route := g.path(at, target, Galaxy.core_open(p))
		if not route.is_empty():
			f["path"] = route
			f["leg"] = 0.0
