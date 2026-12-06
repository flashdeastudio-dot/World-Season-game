@tool
class_name CityPlanner
extends RefCounted

const BASE := {
	"farm": 1.6,
	"walls": 0.7,
	"temple": 0.9,
	"market": 1.5,
	"workshop": 1.4,
	"barracks": 0.6,
	"hospital": 1.1,
	"university": 1.4,
	"aa": 0.5,
	"airfield": 0.6,
	"dronehub": 0.7,
	"silo": 0.5,
	"shield": 0.6,
	"qshield": 0.8,
	"spaceport": 2.5,
	"dome": 2.4,
	"he3_mine": 1.6,
	"observatory": 1.3,
	"moon_gun": 1.2,
	"terraformer": 1.8,
	"mars_gun": 1.2,
	"sat_array": 1.6,
	"orbital_shield": 0.9,
	"hangar_bay": 0.8,
}
const TASTE := {
	"warlike": ["walls", "barracks", "dronehub", "silo", "airfield"],
	"merchant": ["market", "farm"],
	"sage": ["university", "workshop"],
	"pious": ["temple", "hospital"],
	"cautious": ["walls", "shield", "qshield", "aa"],
}
const MAX_PER_TURN := 2


static func plan(w: World, p: People) -> void:
	if p.settlements.is_empty() or (w.day + p.season * 3) % Balance.AUTO_BUILD_EVERY != 0:
		return
	var reserve := 150.0 + Economy.upkeep(p) * 30.0 + Bodies.saving(w, p)
	var budget := maxf(0.0, p.gold - reserve) * 0.8
	var spent := 0.0
	var ctx := _context(w, p)
	for n in MAX_PER_TURN:
		var best: Array = []
		var best_score := 0.0
		for st in p.settlements:
			for id: String in Buildings.ORDER:
				var cost := Buildings.cost(st, id)
				if spent + cost > budget or Buildings.block_reason(p, st, id) != "":
					continue
				var score := _need(w, p, st, id, ctx) / sqrt(cost) * (1.0 + st.pop / 600.0)
				if score > best_score:
					best_score = score
					best = [st, id]
		if best.is_empty():
			return
		spent += Buildings.cost(best[0], best[1])
		Buildings.build(w, p, best[0], best[1])


static func advice(w: World, p: People, st: Settlement, count: int) -> Array[String]:
	var scored: Array = []
	for id: String in Buildings.ORDER:
		var reason := Buildings.block_reason(p, st, id)
		if reason == "" or reason.begins_with("казна"):
			scored.append([_need(w, p, st, id) / sqrt(Buildings.cost(st, id)), id])
	scored.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var out: Array[String] = []
	for k in mini(count, scored.size()):
		out.append(scored[k][1])
	return out


static func _context(w: World, p: People) -> Dictionary:
	return {"war": w.wars_of(p.season) > 0 or not w.threats.camps.is_empty(), "taste": TASTE.get(Leaders.trait_of(p), []), "near": {}}


static func _need(w: World, p: People, st: Settlement, id: String, ctx: Dictionary = {}) -> float:
	if ctx.is_empty():
		ctx = _context(w, p)
	var v: float = BASE[id]
	var war: bool = ctx["war"]
	var lv := Buildings.level_of(st, id)
	match id:
		"farm":
			v *= 2.0 if st.pop < p.pop_cap() * 0.7 else 0.5
		"walls", "barracks", "dronehub", "aa", "moon_gun", "mars_gun":
			v *= 3.0 if war else 1.0
			if id == "walls" and _enemy_near(w, p, st, ctx):
				v *= 2.0
		"temple":
			v *= 3.0 if p.happiness < Balance.HAPPY_UNREST + 15.0 else 1.0
		"hospital":
			v *= 2.5 if st.dmg > 0.15 else 1.0
		"qshield", "shield":
			v *= 2.5 if war or not w.threats.giants.is_empty() else 1.0
	if id in ctx["taste"]:
		v *= 1.6
	return v / (1.0 + 0.6 * lv)


static func _enemy_near(w: World, p: People, st: Settlement, ctx: Dictionary) -> bool:
	var near: Dictionary = ctx["near"]
	if not near.has(st.pos):
		near[st.pos] = w.nearest_enemy_settlement(p.season, Vector2(st.pos), 14.0) != null
	return near[st.pos]
