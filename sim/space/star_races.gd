@tool
class_name StarRaces
extends RefCounted

const BASE := 10
const TRAITS := {
	"peaceful": ["Миролюбивые", "охотно подписывают договоры, не нападают первыми"],
	"trader": ["Торговцы", "продают договоры за золото, богатеют на торговле"],
	"aggressive": ["Захватчики", "нападают на слабых соседей"],
	"zealot": ["Фанатики", "воюют со всеми, кто не разделяет их взглядов"],
}
const SYL_A := ["Кх", "Зо", "Вел", "Тар", "Ну", "Ор", "Сил", "Мак", "Ир", "Дра", "Фе", "Ул"]
const SYL_B := ["ари", "окс", "ен", "ута", "ими", "ас", "ори", "эль", "унд", "ея"]
const STANDING := ["война", "мир", "договор"]


static func generate(g: Galaxy) -> void:
	g.races.clear()
	var keys := TRAITS.keys()
	var center := Galaxy.SIZE * 0.5
	var home0 := Vector2(g.systems[0]["pos"])
	for r in 6:
		var best := -1
		var best_score := -1.0
		for i in range(2, g.systems.size()):
			var sys: Dictionary = g.systems[i]
			if int(sys["owner"]) != -1:
				continue
			var pos := Vector2(sys["pos"])
			var score := pos.distance_to(home0) * 0.5 + minf(pos.distance_to(center), 260.0) + g.rng.randf() * 120.0
			for other in g.races:
				score = minf(score, pos.distance_to(Vector2(g.systems[int(other["home"])]["pos"])) * 1.5)
			if score > best_score:
				best_score = score
				best = i
		if best < 0:
			return
		var name: String = SYL_A[g.rng.randi() % SYL_A.size()] + SYL_B[g.rng.randi() % SYL_B.size()]
		var race := {
			"name": name,
			"trait": keys[r % keys.size()],
			"home": best,
			"power": 120.0 + g.rng.randf() * 120.0,
			"standing": [1, 1, 1, 1],
			"met": [false, false, false, false]
		}
		g.races.append(race)
		g.systems[best]["owner"] = BASE + r
		for n in g.neighbors(best).slice(0, 2):
			if int(g.systems[n]["owner"]) == -1 and n > 1:
				g.systems[n]["owner"] = BASE + r


static func is_race(owner: int) -> bool:
	return owner >= BASE


static func standing(g: Galaxy, r: int, s: int) -> int:
	return int(g.races[r]["standing"][s])


static func at_war(g: Galaxy, r: int, s: int) -> bool:
	return standing(g, r, s) == 0


static func defense(g: Galaxy, i: int) -> float:
	var r := int(g.systems[i]["owner"]) - BASE
	return float(g.races[r]["power"]) * (1.6 if int(g.races[r]["home"]) == i else 0.6)


static func pact_block(w: World, g: Galaxy, r: int, s: int) -> String:
	var race: Dictionary = g.races[r]
	if not race["met"][s]:
		return "ещё не встречены"
	if standing(g, r, s) == 2:
		return "договор уже есть"
	if race["trait"] in ["aggressive", "zealot"]:
		return "не идут на договор"
	var price := Balance.RACE_PACT_COST * (1.5 if race["trait"] == "trader" else 1.0)
	if w.peoples[s].gold < price:
		return "казна %d" % roundi(price)
	return ""


static func pact(w: World, g: Galaxy, r: int, s: int) -> bool:
	if pact_block(w, g, r, s) != "":
		return false
	var race: Dictionary = g.races[r]
	w.peoples[s].gold -= Balance.RACE_PACT_COST * (1.5 if race["trait"] == "trader" else 1.0)
	race["standing"][s] = 2
	sync(w, g)
	w.announce("%s и %s подписали звёздный договор" % [World.PEOPLE[s], race["name"]])
	return true


static func declare(w: World, g: Galaxy, r: int, s: int) -> void:
	g.races[r]["standing"][s] = 0
	sync(w, g)
	w.announce("%s объявил войну расе %s" % [World.PEOPLE[s], g.races[r]["name"]])


static func meet(w: World, g: Galaxy, i: int, s: int) -> void:
	var owner := int(g.systems[i]["owner"])
	if not is_race(owner):
		return
	var race: Dictionary = g.races[owner - BASE]
	if not race["met"][s]:
		race["met"][s] = true
		if race["trait"] in ["aggressive", "zealot"]:
			race["standing"][s] = 0
		if s == w.player:
			w.announce("Первый контакт: раса %s (%s). %s" % [race["name"], TRAITS[race["trait"]][0], TRAITS[race["trait"]][1]])
			w.scene("contact")


static func sync(w: World, g: Galaxy) -> void:
	for p in w.peoples:
		p.star_pacts = 0
		for race in g.races:
			if int(race["standing"][p.season]) == 2:
				p.star_pacts += 1


static func update(w: World, g: Galaxy) -> void:
	if w.day % 15 != 0:
		return
	for r in g.races.size():
		var race: Dictionary = g.races[r]
		var owned := _owned(g, r)
		if owned.is_empty():
			continue
		race["power"] = float(race["power"]) + Balance.RACE_GROWTH * owned.size()
		if g.rng.randf() < 0.25:
			_expand(g, r, owned)
		if race["trait"] in ["aggressive", "zealot"] and g.rng.randf() < 0.3:
			_raid(w, g, r, owned)


static func _owned(g: Galaxy, r: int) -> Array[int]:
	var out: Array[int] = []
	for i in g.systems.size():
		if int(g.systems[i]["owner"]) == BASE + r:
			out.append(i)
	return out


static func _expand(g: Galaxy, r: int, owned: Array[int]) -> void:
	for i in owned:
		for n in g.neighbors(i):
			if int(g.systems[n]["owner"]) == -1 and n > 1:
				g.systems[n]["owner"] = BASE + r
				return


static func _raid(w: World, g: Galaxy, r: int, owned: Array[int]) -> void:
	var race: Dictionary = g.races[r]
	for i in owned:
		for n in g.neighbors(i):
			var target := int(g.systems[n]["owner"])
			if target < 0 or target > 3 or not at_war(g, r, target):
				continue
			var def := g.defense_of(w, n) + Landing.garrison(w, g, n)
			if float(race["power"]) * 0.5 * (0.8 + g.rng.randf() * 0.4) > def:
				g.systems[n]["owner"] = BASE + r
				Landing.captured(g.systems[n])
				g.sync(w)
				w.cue("space_battle")
				w.announce("Раса %s захватила систему %s у %s!" % [race["name"], g.systems[n]["name"], World.PEOPLE_GEN[target]])
			else:
				race["power"] = float(race["power"]) * 0.85
				if target == w.player:
					w.announce("Налёт расы %s на систему %s отбит" % [race["name"], g.systems[n]["name"]])
			return


static func lose(w: World, g: Galaxy, r: int) -> void:
	if _owned(g, r).is_empty():
		w.announce("Раса %s исчезла из галактики" % g.races[r]["name"])
