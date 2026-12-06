@tool
class_name Seasons
extends RefCounted

const TRAITS := [
	["Изобилие", "рост +25%, новые города чаще", "growth", 1.25],
	["Торговля", "казна +25%, дешевле подкуп и праздники", "gold", 1.25],
	["Мудрость", "наука +20%, кристаллы из экспедиций чаще", "science", 1.2],
	["Стойкость", "защита городов +25%, пустота медленнее ест землю", "defense", 1.25],
]
const UNIQUE := [
	["druid", "faith"],
	["chariot", "horses"],
	["leaf_archer", "hunting"],
	["frost_giant", "bronze"],
]


static func trait_of(s: int) -> Array:
	return TRAITS[s] if s >= 0 and s < 4 else ["", "", "", 1.0]


static func mult(p: People, kind: String) -> float:
	var t: Array = TRAITS[p.season]
	return float(t[3]) if t[2] == kind else 1.0


static func unique_kind(p: People) -> String:
	return UNIQUE[p.season][0]


static func has_unique(p: People) -> bool:
	return TechTree.knows(p, UNIQUE[p.season][1])


static func pick_kind(w: WorldCore, p: People) -> String:
	if has_unique(p) and w.rng.randf() < Balance.UNIQUE_CHANCE:
		return unique_kind(p)
	if p.techs.has("drones") and w.rng.randf() < Balance.DRONE_CHANCE * (2.0 if p.techs.has("cyborgs") else 1.0):
		return "drone"
	var kinds: Array = Balance.UNIT_KINDS[p.era]
	var kind: String = kinds[w.rng.randi() % kinds.size()]
	if kind == "cannon" and not CitySiege.engine_ok(p):
		return kinds[0]
	return kind


static func vet_of(p: People, kind: String) -> float:
	return 1.0 + Balance.UNIQUE_ERA_VET * p.era if kind == unique_kind(p) else 1.0
