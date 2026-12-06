@tool
class_name March
extends RefCounted

const SAIL_ERA := 1
const SAIL_SPEED := 0.11
const HEAT_LOSS := 0.15
const CAMPAIGN := [1.2, 1.3, 1.0, 0.4]


static func can_sail(p: People, a: Army) -> bool:
	return p.era >= SAIL_ERA or a.kind == "hover"


static func ground(w: World, p: People, a: Army, ci: int) -> float:
	if Naval.water(w, ci):
		if a.boat:
			return Naval.sail_speed(p, a)
		return 1.0 if a.kind == "hover" else Balance.FORD_SPEED
	if a.boat:
		a.boat = false
		a.ship = ""
		a.landed = w.day
	if a.kind == "hover":
		return 1.0
	var b := Biomes.of(w, ci)
	var f := Biomes.speed(b) * Calendar.speed(w.day, b)
	if Biomes.native(p.season, b):
		f = maxf(f, 1.0)
	elif b == Biomes.DESERT and Calendar.part(w.day) == Calendar.SUMMER:
		a.size = a.size - HEAT_LOSS
	return f


static func campaign(w: WorldCore, p: People) -> float:
	var part := Calendar.part(w.day)
	if p.season == WorldCore.WINTER:
		return 1.5 if part == Calendar.WINTER else 1.0
	return CAMPAIGN[part]


static func landing_mult(w: WorldCore, a: Army) -> float:
	if a.boat:
		return 0.6
	return 0.8 if w.day - a.landed < 6 else 1.0
