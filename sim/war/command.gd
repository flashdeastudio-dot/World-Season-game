@tool
class_name Command
extends RefCounted

const NO_TARGET := Vector2i(-1, -1)


static func me(w: World) -> People:
	return w.peoples[w.player]


static func recruit_block(w: World, st: Settlement) -> String:
	if People.level(st.pop) < 1:
		return "нужна деревня"
	var cost := maxf(Balance.RECRUIT_COST, ArmyCost.raise(me(w), st.pop * Balance.RECRUIT_SHARE))
	if me(w).gold < cost:
		return "казна %d" % roundi(cost)
	return ""


static func recruit(w: World, st: Settlement) -> Army:
	if recruit_block(w, st) != "":
		return null
	var p := me(w)
	p.gold -= maxf(Balance.RECRUIT_COST, ArmyCost.raise(p, st.pop * Balance.RECRUIT_SHARE))
	var pop: float = st.pop
	var size := pop * Balance.RECRUIT_SHARE
	st.pop = pop - size
	var kind := Seasons.pick_kind(w, p)
	var vet := (1.0 + Balance.BARRACKS_VET * Buildings.level_of(st, "barracks")) * Seasons.vet_of(p, kind)
	var pos := Vector2(st.pos) + Vector2(0.5, 0.5)
	var a := Army.make(pos, NO_TARGET, size * vet, kind, vet)
	a.dest = pos
	a.ctrl = true
	p.armies.append(a)
	w.log_event("Собрана армия: %s, %d воинов" % [Balance.UNIT_NAMES[kind], CitySiege.men(size * vet)])
	return a


static func order(w: World, a: Army, at: Vector2) -> String:
	var p := me(w)
	var cell := Vector2i(at.floor())
	var victim := w.owner_of(cell)
	a.ctrl = true
	a.retry = 0
	if w.threats.camp_at(cell) >= 0:
		a.target = cell
		return "на пришельцев"
	if victim != null and victim != p:
		if w.truce:
			return "перемирие: войны запрещены"
		var one: Array[Army] = [a]
		var why := CitySiege.attack_block(one)
		if why == "" and CitySiege.doom(w, p, one, cell, 0.5):
			why = CitySiege.doom_text(w, p, one, cell)
		if why != "":
			a.target = NO_TARGET
			a.dest = a.pos
			return why
		if not Contact.met(w, p.season, victim.season):
			a.target = NO_TARGET
			a.dest = a.pos
			return "этот народ нам ещё неизвестен"
		if not w.at_war(p.season, victim.season):
			w.declare_war(p.season, victim.season)
			w.announce("%s объявил войну %s!" % [World.PEOPLE[p.season], World.PEOPLE_DAT[victim.season]])
		a.target = cell
		return "в бой"
	var stop := CitySiege.move_block(p, a, at)
	if stop != "":
		return stop
	a.target = NO_TARGET
	a.dest = at
	return "марш"


static func disband(w: World, a: Army) -> void:
	var p := me(w)
	var pos: Vector2 = a.pos
	var best: Settlement = null
	var best_d := 1e9
	for st in p.settlements:
		var d := (Vector2(st.pos) + Vector2(0.5, 0.5)).distance_to(pos)
		if d < best_d:
			best_d = d
			best = st
	if best != null:
		best.pop = minf(p.pop_cap(), best.pop + a.size * 0.8)
	p.armies.erase(a)


static func army_at(w: World, at: Vector2) -> Army:
	var best: Army = null
	var best_d := 1.6
	for a in me(w).armies:
		var d := Vector2(a["pos"]).distance_to(at)
		if d < best_d:
			best_d = d
			best = a
	return best


static func city_at(w: World, at: Vector2) -> Settlement:
	var best: Settlement = null
	var best_d := 1.6
	for st in me(w).settlements:
		var d := (Vector2(st.pos) + Vector2(0.5, 0.5)).distance_to(at)
		if d < best_d:
			best_d = d
			best = st
	return best


static func goal_of(a: Army) -> Vector2:
	var target: Vector2i = a.target
	if target != NO_TARGET:
		return Vector2(target) + Vector2(0.5, 0.5)
	return a.goal()
