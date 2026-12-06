@tool
class_name Pioneers
extends RefCounted

const DAYS := 200
const SCIENCE := 1.2
const GOLD := 1.15
const CATCH_UP := 0.12
const CATCH_MAX := 3
const KEY := "pioneer_"


static func on_era(w: World, p: People, era: int) -> void:
	if w.choices.flags.has(KEY + str(era)):
		return
	w.choices.flags[KEY + str(era)] = p.season
	p.buffs["pioneer"] = DAYS
	w.add_glory(p.season, 10.0 + era * 2.0)
	Annals.add(w, "era", p.season, "%s первым в мире вступил в эпоху %s." % [World.PEOPLE[p.season], People.ERA_GEN[era]], str(era))
	w.announce("%s первым в мире вступил в эпоху %s: расцвет на %d дней!" % [World.PEOPLE[p.season], People.ERA_GEN[era], DAYS])
	if p.season == w.player:
		w.cue("achieve")


static func first_of(w: World, era: int) -> int:
	return int(w.choices.flags.get(KEY + str(era), -1))


static func lead(w: World) -> int:
	var best := 0
	for p in w.peoples:
		if not p.fallen:
			best = maxi(best, p.era)
	return best


static func science_mult(w: World, p: People) -> float:
	var m := SCIENCE if int(p.buffs.get("pioneer", 0)) > 0 else 1.0
	return m * (1.0 + CATCH_UP * mini(CATCH_MAX, maxi(0, lead(w) - p.era)))


static func gold_mult(p: People) -> float:
	return GOLD if int(p.buffs.get("pioneer", 0)) > 0 else 1.0


static func count(w: World, s: int) -> int:
	var n := 0
	for e in Balance.ERA_NAMES.size():
		if first_of(w, e) == s:
			n += 1
	return n
