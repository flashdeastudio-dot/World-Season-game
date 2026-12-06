@tool
class_name Strategy
extends RefCounted

const KINDS := ["mass", "free", "land", "cities"]
const NAMES := {"mass": "Сбор и удар", "free": "Натиск", "land": "Оборона земель", "cities": "Оборона городов"}
const HINTS := {
	"mass": "копить войска в городе у врага, идти всей силой",
	"free": "каждый отряд сразу идёт на врага",
	"land": "бить тех, кто вошёл на наши земли, на чужие не ходить",
	"cities": "держать войска в городах, не нападать",
}
const ARTY := [
	"palisade",
	"ballista",
	"catapult",
	"trebuchet",
	"bombard",
	"bastions",
	"rifled_guns",
	"coast_guns",
	"rocket_arty",
	"precision",
	"railgun",
	"rods",
	"relativistic",
	"star_lance"
]
const EVERY := 4
const GATHER := 4.5
const NEED := 1.6
const BAND_MAX := 8
const SUPPLY_LOSS := 0.025
const SUPPLY_REACH := 8.0
const SUPPLY_GOLD := 60.0
const POCKET_LOSS := 0.02
const POCKET_SHARE := 0.7
const JOIN := 1.6

static var land_id := PackedInt32Array()
static var land_key := -1


static func of(p: People) -> String:
	return p.stance if p.stance in KINDS else "mass"


static func arty(p: People) -> int:
	var n := 0
	for id: String in ARTY:
		if p.techs.has(id):
			n += 1
	return n


static func siege(p: People) -> float:
	return 1.0 + 0.1 * arty(p)


static func forts(p: People) -> float:
	return 1.0 + (0.15 if p.techs.has("palisade") else 0.0) + (0.3 if p.techs.has("bastions") else 0.0)


static func set_stance(w: World, p: People, kind: String) -> bool:
	if not kind in KINDS:
		return false
	p.stance = kind
	for a in p.armies:
		if a.hold and kind == "free":
			_release(w, p, a)
	_steer(w, p)
	return true


static func on_raise(w: World, p: People, a: Army) -> void:
	var small := a.size < CitySiege.MIN_ATTACK or a.kind == "cannon"
	if (of(p) == "free" and not small) or (of(p) == "mass" and not small and p.armies.filter(func(x: Army) -> bool: return x.hold).size() >= BAND_MAX * 2):
		return
	a.target = Command.NO_TARGET
	a.post = true
	a.hold = true
	a.dest = _home_for(w, p, a)


static func update(w: World, p: People) -> void:
	WarWeary.update(w, p)
	_enforce(w, p)
	_garrisons(p)
	if (w.day + p.season) % EVERY != 0:
		return
	if p.auto(w):
		_steer(w, p)
		if of(p) == "mass" or of(p) == "free":
			_strike(w, p)
	_fire(w, p)
	_supply(w, p)
	_poison(w, p)
	_join(p)
	if (w.day + p.season) % (EVERY * 2) == 0:
		_pockets(w, p)


static func _steer(w: World, p: People) -> void:
	var kind := of(p)
	var engines := 0
	if kind == "land" or kind == "cities":
		for a in p.armies:
			if not a.ctrl and not a.heal and not a.boat and a.target != Command.NO_TARGET:
				on_raise(w, p, a)
	for a in p.armies:
		if not a.hold or a.ctrl or a.heal:
			continue
		a.dest = _home_for(w, p, a)
		if a.kind == "cannon":
			a.dest += Vector2.from_angle(engines * 2.4) * CitySiege.SPREAD
			engines += 1
		a.foe = Vector2(NAN, NAN)
		if kind == "land" or kind == "cities":
			var reach := 10.0 if kind == "land" else 4.0
			var foe := _intruder(w, p, a.dest, reach)
			if not is_nan(foe.x):
				a.foe = foe


static func _home_for(w: World, p: People, a: Army) -> Vector2:
	if a.size < CitySiege.MIN_ATTACK and a.kind != "cannon":
		return Tactics._home(p, a.pos)
	var front := _front(w, p)
	if of(p) == "cities" or front.is_empty():
		return Tactics._home(p, a.pos)
	var st: Settlement = front[0]
	var c := Vector2(st.pos) + Vector2(0.5, 0.5)
	if of(p) == "land":
		var foe: Vector2 = front[1]
		var ahead := c + (foe - c).normalized() * 2.0
		var cell := Vector2i(ahead.floor())
		if w.inside(cell.x, cell.y) and w.season[w.idx(cell.x, cell.y)] == p.season and w.terrain[w.idx(cell.x, cell.y)] == WorldCore.LAND:
			return ahead
	return c


static func _front(w: World, p: People) -> Array:
	var best: Settlement = null
	var foe: Settlement = null
	var best_d := 1e9
	for o in w.peoples:
		if o == p or not w.at_war(p.season, o.season):
			continue
		for st in p.settlements:
			for os in o.settlements:
				var d := Vector2(st.pos).distance_to(Vector2(os.pos))
				if d < best_d:
					best_d = d
					best = st
					foe = os
	return [] if best == null else [best, Vector2(foe.pos) + Vector2(0.5, 0.5), foe]


static func _intruder(w: World, p: People, at: Vector2, reach: float) -> Vector2:
	for o in w.peoples:
		if o == p or not w.at_war(p.season, o.season):
			continue
		for e in o.armies:
			var c := Vector2i(e.pos.floor())
			if e.boat or not w.inside(c.x, c.y) or w.season[w.idx(c.x, c.y)] != p.season:
				continue
			if Vector2(e.pos).distance_to(at) < reach:
				return e.pos
	return Vector2(NAN, NAN)


static func _release(w: World, p: People, a: Army) -> void:
	var target: Variant = w.nearest_enemy_settlement(p.season, a.pos, 999.0)
	if target == null or a.size < CitySiege.MIN_ATTACK or a.kind == "cannon":
		return
	a.hold = false
	a.post = false
	a.target = target


static func _strike(w: World, p: People) -> void:
	var front := _front(w, p)
	if front.is_empty():
		return
	var st: Settlement = front[0]
	var foe: Settlement = front[2]
	var c := Vector2(st.pos) + Vector2(0.5, 0.5)
	var band: Array[Army] = []
	var power := 0.0
	for a in p.armies:
		if a.hold and not a.ctrl and not a.heal and not a.boat:
			if Vector2(a.pos).distance_to(c) < GATHER + CitySiege.SPREAD:
				band.append(a)
				power += 0.0 if a.kind == "cannon" else a.size
	var risk := CitySiege.danger(w, foe.pos)
	var need := maxf(CitySiege.MIN_ATTACK, risk * (NEED if of(p) == "mass" else 0.8))
	if band.is_empty() or CitySiege.power(p, band) < need or CitySiege.attack_block(band) != "":
		return
	var lead: Army = null
	for a in band:
		if a.kind != "cannon" and (lead == null or a.size > lead.size):
			lead = a
	for a in band:
		if a != lead and a.kind != "cannon":
			lead.vet = (lead.vet * lead.size + a.vet * a.size) / maxf(1.0, lead.size + a.size)
			lead.full = float(lead.full_size()) + float(a.full_size())
			lead.size += a.size
			a.size = 0.0
			p.armies.erase(a)
	for a in band:
		if a.size <= 0.0:
			continue
		a.hold = false
		a.post = false
		a.target = foe.pos
	var victim := w.owner_of(foe.pos)
	if p.season == w.player:
		w.log_event("Войска собраны (%d), идём на врага всей силой" % roundi(power))
	elif victim != null and victim.season == w.player:
		w.log_event("%s собрал большое войско (%d) и идёт на ваш город!" % [World.PEOPLE[p.season], roundi(power)])


static func _fire(w: World, p: People) -> void:
	var lvl := arty(p)
	if lvl == 0:
		return
	var coast := p.techs.has("coast_guns")
	var reach := 2.5 + 0.6 * lvl
	var dmg := (0.6 + 0.5 * lvl) * EVERY * (1.5 if of(p) in ["land", "cities"] else 1.0)
	for o in w.peoples:
		if o == p or not w.at_war(p.season, o.season):
			continue
		for e in o.armies:
			var c := Vector2i(e.pos.floor())
			if not w.inside(c.x, c.y):
				continue
			var mine := w.season[w.idx(c.x, c.y)] == p.season
			if not mine and not (e.boat and coast):
				continue
			for st in p.settlements:
				if Buildings.level_of(st, "walls") < 1 and not CitySiege.ranged(p, st):
					continue
				var d := Vector2(st.pos).distance_to(e.pos)
				if d < reach + (2.0 if e.boat else 0.0):
					e.size = maxf(0.0, e.size - dmg * (3.0 if e.boat else 1.0))
					if Buildings.level_of(st, "walls") >= 1 and (w.day / EVERY + p.season) % 3 == 0:
						w.fx_add("shell", e.pos, 10, p.season, 0.8)
					elif (w.day / EVERY) % 2 == 0:
						w.fx_add("shot", Vector2(st.pos) + Vector2(0.5, 0.5), 6, p.season, 0.0, e.pos)
					break
	if coast:
		_coast(w, p, reach + 2.0)


static func _coast(w: World, p: People, reach: float) -> void:
	for s: Dictionary in w.plus.sea.ships.duplicate():
		var o := int(s["o"])
		if o == p.season or (o >= 0 and not w.at_war(p.season, o)) or s["k"] == "trade":
			continue
		for st in p.settlements:
			if Vector2(st.pos).distance_to(s["pos"]) < reach and w.rng.randf() < 0.35:
				s["hp"] = int(s.get("hp", 1)) - 1
				w.fx_add("shell", s["pos"], 10, p.season, 1.0)
				if int(s["hp"]) <= 0:
					w.plus.sea.ships.erase(s)
					w.count_stat("sunk")
					if p.season == w.player:
						w.log_event("Береговая батарея потопила вражеский корабль")
				break


static func _lands(w: World) -> PackedInt32Array:
	var key := w.day / 240
	if land_key == key and land_id.size() == WorldCore.N:
		return land_id
	land_key = key
	land_id.resize(WorldCore.N)
	land_id.fill(-1)
	var next := 0
	for i in WorldCore.N:
		if land_id[i] >= 0 or w.terrain[i] == WorldCore.WATER:
			continue
		var todo := PackedInt32Array([i])
		land_id[i] = next
		while not todo.is_empty():
			var j := todo[todo.size() - 1]
			todo.resize(todo.size() - 1)
			var x := j % WorldCore.W
			var y := j / WorldCore.W
			for n in [Vector2i(x + 1, y), Vector2i(x - 1, y), Vector2i(x, y + 1), Vector2i(x, y - 1)]:
				if w.inside(n.x, n.y):
					var k := w.idx(n.x, n.y)
					if land_id[k] < 0 and w.terrain[k] != WorldCore.WATER:
						land_id[k] = next
						todo.append(k)
		next += 1
	return land_id


static func _supply(w: World, p: People) -> void:
	if p.armies.is_empty() or w.body != "earth":
		return
	var lands := _lands(w)
	var homes := {}
	for st in p.settlements:
		homes[lands[w.idx(st.pos.x, st.pos.y)]] = true
	for a in p.armies:
		var c := Vector2i(a.pos.floor())
		if a.boat or a.kind == "hover" or a.kind == "drop" or not w.inside(c.x, c.y):
			continue
		var i := w.idx(c.x, c.y)
		if w.terrain[i] == WorldCore.WATER or w.season[i] == p.season or homes.has(lands[i]) or _pier_near(w, p, a.pos):
			continue
		if p.gold >= SUPPLY_GOLD and _coast_cell(w, c).x >= 0:
			p.gold -= SUPPLY_GOLD
			w.plus.piers.append({"c": c, "s": _coast_cell(w, c), "o": p.season, "day": w.day})
			a.frozen = maxi(a.frozen, 3)
			if p.season == w.player:
				w.log_event("Армия на чужом берегу строит пристань снабжения (%d золота)" % roundi(SUPPLY_GOLD))
			continue
		a.size *= 1.0 - SUPPLY_LOSS * EVERY
		if p.season == w.player and w.rng.randf() < 0.15:
			w.log_event("Армии нет снабжения: нужен свой город, порт или пристань рядом")


static func _pier_near(w: World, p: People, at: Vector2) -> bool:
	for pr: Dictionary in w.plus.piers:
		if int(pr["o"]) == p.season and Vector2(pr["c"]).distance_to(at) < SUPPLY_REACH:
			return true
	return false


static func _coast_cell(w: World, c: Vector2i) -> Vector2i:
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var n: Vector2i = c + d
		if w.inside(n.x, n.y) and w.terrain[w.idx(n.x, n.y)] == WorldCore.WATER:
			return n
	return Vector2i(-1, -1)


static func encircled(w: World, p: People, st: Settlement) -> bool:
	var c := Vector2(st.pos) + Vector2(0.5, 0.5)
	var land := 0
	var foe := 0
	for i in w.cells_in(c, 6.0):
		var q := Vector2(i % WorldCore.W, i / WorldCore.W) + Vector2(0.5, 0.5)
		if q.distance_to(c) < 3.5 or w.terrain[i] == WorldCore.WATER:
			continue
		land += 1
		var s := w.season[i]
		if s < 4 and s != p.season and w.at_war(p.season, s):
			foe += 1
	return land >= 10 and float(foe) / land >= POCKET_SHARE


static func _pockets(w: World, p: People) -> void:
	if w.body != "earth" or p.settlements.size() < 2:
		return
	var unity := clampf(p.faith / 50.0, 0.0, 1.0)
	for st in p.settlements:
		if not encircled(w, p, st):
			continue
		var c := Vector2(st.pos) + Vector2(0.5, 0.5)
		for a in p.armies:
			if a.boat or Vector2(a.pos).distance_to(c) > 4.0:
				continue
			if unity < 0.2 and w.rng.randf() < 0.3:
				a.size = 0.0
				if p.season == w.player:
					w.log_event("Армия в окружении сдалась: единства не хватило")
				continue
			a.size *= 1.0 - POCKET_LOSS * EVERY * 2.0 * (1.2 - unity)


static func idle(a: Army) -> bool:
	return a.target == Command.NO_TARGET and not a.boat and not a.heal and a.fight <= 0 and is_nan(a.foe.x) and a.pos.distance_to(a.goal()) < 0.6


static func _join(p: People) -> void:
	for i in range(p.armies.size() - 1, 0, -1):
		var a: Army = p.armies[i]
		if not idle(a) or a.size <= 0.0:
			continue
		for j in i:
			var b: Army = p.armies[j]
			if not idle(b) or b.size <= 0.0 or a.pos.distance_to(b.pos) > JOIN or a.kind == "cannon" or b.kind == "cannon":
				continue
			var big := b if b.size >= a.size else a
			b.vet = (a.vet * a.size + b.vet * b.size) / maxf(1.0, a.size + b.size)
			b.kind = big.kind
			b.full = float(b.full_size()) + float(a.full_size())
			b.size += a.size
			b.pos = big.pos
			b.dest = big.dest
			b.post = a.post or b.post
			b.hold = a.hold or b.hold
			b.ctrl = a.ctrl or b.ctrl
			p.armies.remove_at(i)
			break


static func _poison(w: World, p: People) -> void:
	if w.plus.craters.is_empty():
		return
	for a in p.armies:
		if not a.boat and Blast.toxic(w, a.pos):
			a.size *= 1.0 - 0.02 * EVERY


static func _enforce(w: World, p: People) -> void:
	var led := {}
	for a in p.armies:
		if a.kind != "cannon" and a.size >= CitySiege.MIN_ATTACK and a.target != Command.NO_TARGET:
			led[a.target] = true
	for a in p.armies:
		if a.ctrl or a.heal or a.kind == "drop" or a.target == Command.NO_TARGET:
			continue
		if a.kind == "cannon" and led.has(a.target):
			continue
		var one: Array[Army] = [a]
		var scared := a.kind != "cannon" and CitySiege.doom(w, p, one, a.target, 0.6)
		var camp := w.threats.camp_at(a.target) >= 0
		if scared or not camp and (a.size < CitySiege.MIN_ATTACK or a.kind == "cannon"):
			var keep := a.target
			on_raise(w, p, a)
			if not a.hold:
				a.target = keep


static func _garrisons(p: People) -> void:
	for st in p.settlements:
		var c := Vector2(st.pos) + Vector2(0.5, 0.5)
		var lead: Army = null
		for a in p.armies:
			if a.boat or a.kind == "cannon" or a.size <= 0.0 or a.pos.distance_to(c) > 0.9 or a.target != Command.NO_TARGET:
				continue
			if lead == null:
				lead = a
				continue
			var big := a if a.size > lead.size else lead
			lead.vet = (lead.vet * lead.size + a.vet * a.size) / maxf(1.0, lead.size + a.size)
			lead.kind = big.kind
			lead.full = float(lead.full_size()) + float(a.full_size())
			lead.size += a.size
			lead.post = lead.post or a.post
			lead.hold = lead.hold or a.hold
			lead.ctrl = lead.ctrl or a.ctrl
			a.size = 0.0
	for k in range(p.armies.size() - 1, -1, -1):
		if p.armies[k].size <= 0.0:
			p.armies.remove_at(k)
