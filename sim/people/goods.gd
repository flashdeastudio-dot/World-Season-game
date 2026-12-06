@tool
class_name Goods
extends RefCounted

const LIST := {
	"spice": ["Пряности", [Biomes.JUNGLE, Biomes.SAVANNA]],
	"fur": ["Меха", [Biomes.TAIGA, Biomes.TUNDRA]],
	"salt": ["Соль", [Biomes.DESERT]],
	"horse": ["Кони", [Biomes.STEPPE]],
	"wine": ["Вино", [Biomes.PLAINS, Biomes.FOREST]],
	"fish": ["Рыба", [Biomes.COLD_SEA]],
}
const EVERY := 30
const NEED := 6
const IMPORT_DAYS := 240
const GOLD := 0.04
const HAPPY := 3.0
const SCIENCE := 0.02

static var by_biome := {}


static func of(w: WorldCore, s: int) -> Dictionary:
	if w.plus.goods.size() <= s:
		return {}
	return w.plus.goods[s]


static func has(w: WorldCore, s: int, id: String) -> bool:
	var g := of(w, s)
	return g.has(id) and (int(g[id]) < 0 or int(g[id]) > w.day)


static func count(w: WorldCore, s: int) -> int:
	var n := 0
	for id: String in LIST:
		n += int(has(w, s, id))
	return n


static func gold_mult(w: WorldCore, p: People) -> float:
	return 1.0 + GOLD * count(w, p.season)


static func science_mult(w: WorldCore, p: People) -> float:
	return 1.0 + SCIENCE * count(w, p.season)


static func happy(w: WorldCore, p: People) -> float:
	return HAPPY * count(w, p.season)


static func _by_biome() -> Dictionary:
	if by_biome.is_empty():
		for id: String in LIST:
			for b: int in LIST[id][1]:
				if not by_biome.has(b):
					by_biome[b] = []
				by_biome[b].append(id)
	return by_biome


static func update(w: World) -> void:
	if w.day % EVERY != 0:
		return
	while w.plus.goods.size() < 4:
		w.plus.goods.append({})
	for p in w.peoples:
		var tally := {}
		for st in p.settlements:
			for i in w.cells_in(Vector2(st.pos) + Vector2(0.5, 0.5), 3.0):
				for id: String in _by_biome().get(Biomes.of(w, i), []):
					tally[id] = int(tally.get(id, 0)) + 1
		var g: Dictionary = w.plus.goods[p.season]
		for id: String in LIST:
			var own := int(tally.get(id, 0)) >= NEED
			if own:
				if not g.has(id) and p.season == w.player:
					w.log_event("Наши земли дают товар: %s" % LIST[id][0])
				g[id] = -1
			elif g.has(id) and int(g[id]) < 0:
				g.erase(id)
	for a in 4:
		for b in range(a + 1, 4):
			if Diplomacy.pact_of(w, a, b) != Diplomacy.NONE:
				share(w, a, b)
				share(w, b, a)


static func share(w: World, from: int, to: int) -> int:
	if w.plus.goods.size() < 4:
		return 0
	var src: Dictionary = w.plus.goods[from]
	var dst: Dictionary = w.plus.goods[to]
	var fresh := 0
	for id: String in src:
		if int(src[id]) >= 0:
			continue
		if not has(w, to, id):
			fresh += 1
			if to == w.player:
				w.log_event("Привезли товар: %s" % LIST[id][0])
		if int(dst.get(id, 0)) >= 0:
			dst[id] = maxi(int(dst.get(id, 0)), w.day + IMPORT_DAYS)
	return fresh


static func missing(w: WorldCore, s: int, from: int) -> int:
	var n := 0
	for id: String in of(w, from):
		if int(of(w, from)[id]) < 0 and not has(w, s, id):
			n += 1
	return n


static func summary(w: WorldCore, s: int) -> String:
	var own: Array[String] = []
	var bought: Array[String] = []
	for id: String in LIST:
		if has(w, s, id):
			(own if int(of(w, s)[id]) < 0 else bought).append(LIST[id][0])
	if own.is_empty() and bought.is_empty():
		return "товаров нет"
	var out := ", ".join(own)
	if not bought.is_empty():
		out += (", " if not own.is_empty() else "") + "привозные: " + ", ".join(bought)
	return out
