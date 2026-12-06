@tool
class_name TechBranches
extends RefCounted

const LIFE := 0
const CRAFT := 1
const POWER := 2
const CITY := 3
const SHIPS := 4
const ROCKETS := 5
const MIND := 6
const WAR := 7
const NAMES := ["Земля и жизнь", "Ремесло и оружие", "Энергия", "Градостроение", "Кораблестроение", "Ракетостроение", "Знание и вера", "Военное дело"]
const HINTS := [
	"рост жителей и медицина",
	"инструменты, металлы и войска",
	"пар, ток, атом и звёзды",
	"дороги, мосты, казна и стены",
	"скорость и крепость кораблей с войсками",
	"ракеты, орбита, Луна, Марс и звёзды",
	"наука, единство и пути народа",
	"оружие, артиллерия, крепости, огонь по врагу",
]
const MEMBERS := [
	["agriculture", "medicine", "humanism", "genetics", "antibiotics", "biotech", "gene_craft", "terraform", "lunar_farms", "mars_terra", "uplift"],
	["masonry", "pottery", "weaving", "bronze", "chemistry", "steel", "nanotech", "star_forge", "matter_song"],
	["steam", "electricity", "nuclear", "fusion", "quantum", "helium3", "dark_matter", "dyson", "pocket_worlds"],
	[
		"caravans",
		"roads",
		"bridges",
		"currency",
		"banking",
		"architecture",
		"railways",
		"shields",
		"space_elevator",
		"earth_first",
		"mars_cities",
		"planet_shield",
		"arcology"
	],
	["fishing", "harbors", "piers", "sails", "navigation", "shipyards", "ironclads", "submarines", "carriers", "sea_domes"],
	[
		"flight",
		"radar",
		"rocketry",
		"spaceflight",
		"drones",
		"satellites",
		"orbital",
		"lasers",
		"orbital_bombard",
		"moonbase",
		"massdriver",
		"mars_ship",
		"mars_colony",
		"exodus",
		"warp",
		"hyperlanes",
		"core_path"
	],
	[],
	[
		"hunting",
		"palisade",
		"horses",
		"ballista",
		"tactics",
		"iron_will",
		"catapult",
		"gunpowder",
		"trebuchet",
		"bombard",
		"bastions",
		"total_war",
		"rifled_guns",
		"coast_guns",
		"rocket_arty",
		"cyborgs",
		"precision",
		"railgun",
		"rods",
		"relativistic",
		"star_lance"
	],
]
const SAIL_STEP := 0.4
const SAIL_CAP := 0.6
const ARMOR_STEP := 0.07

static var index := {}


static func of(id: String) -> int:
	if index.is_empty():
		for b in MEMBERS.size():
			for t: String in MEMBERS[b]:
				index[t] = b
	return int(index.get(id, MIND))


static func level(p: People, b: int) -> int:
	var n := 0
	for id: String in p.techs:
		if of(id) == b:
			n += 1
	return n


static func sail(p: People) -> float:
	return minf(SAIL_CAP, March.SAIL_SPEED * (1.0 + SAIL_STEP * level(p, SHIPS)))


static func armor(p: People, base: float) -> float:
	return clampf(base * 0.3 + ARMOR_STEP * level(p, SHIPS), 0.0, 0.85)


static func plan(p: People, goal: String) -> Array[String]:
	var out: Array[String] = []
	if goal == TechTree.FUTURE:
		out.append(goal)
		return out
	if not TechTree.TECHS.has(goal) or p.techs.has(goal):
		return out
	_visit(p, goal, out, {})
	for id in out:
		if TechTree.closed(p, id):
			out.clear()
			break
	return out


static func _visit(p: People, id: String, out: Array[String], seen: Dictionary) -> void:
	if seen.has(id) or p.techs.has(id):
		return
	seen[id] = true
	var reqs: Array = TechTree.TECHS[id][3].duplicate()
	reqs.sort_custom(func(a: String, b: String) -> bool: return TechTree.cost_of(p, a) < TechTree.cost_of(p, b))
	for r: String in reqs:
		_visit(p, r, out, seen)
	out.append(id)


static func order(p: People, goal: String) -> bool:
	var steps := plan(p, goal)
	if steps.is_empty():
		return false
	p.queue.assign(steps)
	p.research = ""
	next(p)
	return true


static func next(p: People) -> void:
	while p.research == "" and not p.queue.is_empty():
		var id: String = p.queue.pop_front()
		if id == TechTree.FUTURE or TechTree.available(p, id):
			p.research = id
		elif not p.techs.has(id):
			p.queue.clear()
