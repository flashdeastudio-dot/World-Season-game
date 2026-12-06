@tool
class_name Siege
extends RefCounted

const EVERY := 10
const WEAR := 0.6
const WIN_LOSS := 0.5
const LOSE_LOSS := 0.25
const HEAL := 0.9


static func left(w: World, g: Galaxy, i: int) -> float:
	return maxf(0.0, g.defense_of(w, i) - float(g.systems[i].get("worn", 0.0)))


static func power_at(g: Galaxy, s: int, i: int) -> float:
	var total := 0.0
	for f in g.fleets:
		if int(f["owner"]) == s and int(f["at"]) == i and Galaxy.POWER.has(f["kind"]) and f["path"].is_empty():
			total += float(f["power"])
	return total


static func update(w: World, g: Galaxy) -> void:
	if w.day % EVERY != 0:
		return
	var seen := {}
	for f in g.fleets.duplicate():
		var i := int(f["at"])
		var s := int(f["owner"])
		var key := i * 16 + s
		if seen.has(key) or not Galaxy.POWER.has(f["kind"]) or not f["path"].is_empty():
			continue
		seen[key] = true
		if hostile(w, g, s, i):
			fight(w, g, s, i)
	Landing.update(w, g)
	for k in g.systems.size():
		var sys := g.systems[k]
		if sys.has("worn") and not besieged(g, k):
			sys["worn"] = float(sys["worn"]) * HEAL
			if float(sys["worn"]) < 1.0:
				sys.erase("worn")


static func hostile(w: World, g: Galaxy, s: int, i: int) -> bool:
	var owner := int(g.systems[i]["owner"])
	if owner == s or owner == -1:
		return false
	if owner == Galaxy.GUARDS:
		return true
	if StarRaces.is_race(owner):
		return StarRaces.at_war(g, owner - StarRaces.BASE, s)
	return owner < 4 and w.at_war(s, owner)


static func besieged(g: Galaxy, i: int) -> bool:
	var owner := int(g.systems[i]["owner"])
	for f in g.fleets:
		if int(f["at"]) == i and int(f["owner"]) != owner and Galaxy.POWER.has(f["kind"]) and f["path"].is_empty():
			return true
	return false


static func fight(w: World, g: Galaxy, s: int, i: int) -> void:
	var sys := g.systems[i]
	var owner := int(sys["owner"])
	var total := power_at(g, s, i)
	if total <= 0.0 or owner == s or owner == -1:
		return
	var def := left(w, g, i)
	var held := int(sys.get("orbit", -1)) == s
	if held and def <= 0.0:
		return
	Landing.rally(w, g, i)
	var roll := 0.85 + 0.3 * g.rng.randf()
	w.cue("space_battle")
	g.clashes.append({"i": i, "a": s, "b": owner, "day": w.day})
	if g.clashes.size() > 16:
		g.clashes.pop_front()
	if total * roll > def:
		if owner >= 0 and owner < 4:
			g.lose_fleets(i, owner)
		sys["worn"] = g.defense_of(w, i)
		sys["orbit"] = s
		hurt(g, s, i, def * WIN_LOSS)
		if not held and (s == w.player or owner == w.player):
			var tail := "шлите десант на планеты" if s == w.player else "враг готовит десант"
			w.announce("Орбита %s у %s: %s" % [sys["name"], World.PEOPLE_GEN[s], tail])
		g.sync(w)
		return
	if held:
		sys.erase("orbit")
		g.sync(w)
	sys["worn"] = float(sys.get("worn", 0.0)) + total * WEAR
	hurt(g, s, i, def * LOSE_LOSS)
	if s == w.player:
		var full := maxf(1.0, g.defense_of(w, i))
		w.announce("Осада %s: защита ослаблена до %d%%" % [sys["name"], roundi(100.0 * left(w, g, i) / full)])


static func hurt(g: Galaxy, s: int, i: int, amount: float) -> void:
	var total := power_at(g, s, i)
	if total <= 0.0:
		return
	for k in range(g.fleets.size() - 1, -1, -1):
		var f: Dictionary = g.fleets[k]
		if int(f["owner"]) == s and int(f["at"]) == i and Galaxy.POWER.has(f["kind"]) and f["path"].is_empty():
			f["power"] = float(f["power"]) - amount * float(f["power"]) / total
			if float(f["power"]) <= 1.0:
				g.fleets.remove_at(k)
