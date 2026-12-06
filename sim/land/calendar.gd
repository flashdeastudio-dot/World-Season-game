@tool
class_name Calendar
extends RefCounted

const YEAR := 48
const SEASON_YEARS := 10
const PART := YEAR * SEASON_YEARS
const CYCLE := PART * 4
const SPRING := 0
const SUMMER := 1
const AUTUMN := 2
const WINTER := 3
const NAMES := ["Весна", "Лето", "Осень", "Зима"]
const HARVEST := 0.012
const RENEW := 0.08
const RENEW_CAP := 0.85


static func part(day: int) -> int:
	return (day % CYCLE) / PART


static func year(day: int) -> int:
	return day / YEAR + 1


static func day_of_year(day: int) -> int:
	return day % YEAR + 1


static func progress(day: int) -> float:
	return float(day % CYCLE) / float(CYCLE)


static func label(day: int) -> String:
	return "%s, год %d" % [NAMES[part(day)], year(day)]


static func growth(day: int, b: int) -> float:
	match part(day):
		SPRING:
			return 1.15
		SUMMER:
			return 0.85 if Biomes.dry(b) and Biomes.hot(b) else 1.05
		WINTER:
			if Biomes.cold(b):
				return 0.55
			return 1.05 if Biomes.hot(b) else 0.8
	return 1.0


static func speed(day: int, b: int) -> float:
	match part(day):
		WINTER:
			if not Biomes.hot(b):
				return 0.72 if Biomes.cold(b) else 0.85
		SPRING:
			if b == Biomes.SWAMP or b == Biomes.PLAINS or b == Biomes.FOREST:
				return 0.85
		SUMMER:
			if b == Biomes.DESERT:
				return 0.8
	return 1.0


static func snowy(day: int, b: int) -> bool:
	return part(day) == WINTER and not Biomes.hot(b) or b == Biomes.GLACIER


static func frozen(w: WorldCore, i: int) -> bool:
	if w.terrain[i] != WorldCore.WATER:
		return false
	if w.season[i] == WorldCore.WINTER:
		return true
	return part(w.day) == WINTER and Biomes.of(w, i) == Biomes.COLD_SEA and w.height[i] > MapGen.SHALLOW * 0.35


static func heat(w: WorldCore, i: int) -> float:
	var b := Biomes.of(w, i)
	var p := part(w.day)
	if p == WINTER:
		return -0.12 if not Biomes.hot(b) else 0.0
	if p == SUMMER and Biomes.dry(b):
		return 0.05
	return 0.0


static func update(w: World) -> void:
	if w.day % PART != 0:
		return
	var p := part(w.day)
	if p == SPRING:
		_thaw(w)
	elif p == AUTUMN:
		_harvest(w)


static func _thaw(w: World) -> void:
	for i in WorldCore.N:
		var s := w.season[i]
		if w.terrain[i] == WorldCore.WATER and s == WorldCore.WINTER:
			w.set_season(i, WorldCore.NONE, 0.5)
		elif s == WorldCore.NONE and w.strength[i] < RENEW_CAP:
			w.set_strength(i, minf(RENEW_CAP, w.strength[i] + RENEW))


static func _harvest(w: World) -> void:
	for p in w.peoples:
		var gold := 0.0
		for st in p.settlements:
			var fields := 1.0 + 0.5 * Buildings.level_of(st, "farm")
			gold += st.pop * HARVEST * fields * Biomes.city_mult(w, p, st.pos)
		gold *= Realm.diff_mult(w, p)
		p.gold += gold
