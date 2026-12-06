@tool
class_name CitySiege
extends RefCounted

const NEAR := 1.2
const ENGINES := ["cannon", "tank", "mech", "laser"]
const RANGED := ["archer", "leaf_archer", "rifle", "cannon", "infantry", "tank", "mech", "laser"]
const LOSS := 0.75
const PAUSE := 10
const BREACH := 0.15
const MEN := 10.0
const MIN_ATTACK := 100.0
const PER_ENGINE := 100.0
const MIN_MOVE := 50.0
const SPREAD := 2.5


static func garrison(defender: People, st: Settlement) -> Array[Army]:
	var out: Array[Army] = []
	var c := Vector2(st.pos) + Vector2(0.5, 0.5)
	for a in defender.armies:
		if not a.boat and a.size > 0.0 and a.pos.distance_to(c) < NEAR:
			out.append(a)
	return out


static func wall_mult(st: Settlement) -> float:
	var lvl := Buildings.level_of(st, "walls")
	var full := 2.0 if lvl == 0 else 3.0 * pow(1.5, lvl - 1)
	return lerpf(2.0, full, 1.0 - st.dmg)


static func guard(defender: People, st: Settlement, list: Array[Army]) -> float:
	var sum := 0.0
	for a in list:
		sum += a.size * float(Balance.UNIT_STATS[a.kind][1]) * a.vet
	return sum * TechTree.bonus(defender, "army") * wall_mult(st)


static func can_siege(att: People, a: Army) -> bool:
	return Strategy.arty(att) >= 1 or a.kind in ENGINES


static func ranged(defender: People, st: Settlement) -> bool:
	for a in garrison(defender, st):
		if a.kind in RANGED:
			return true
	return false


static func won(list: Array[Army]) -> void:
	for a in list:
		a.size = 0.0


static func lost(w: WorldCore, att: People, a: Army, st: Settlement, list: Array[Army], ratio: float) -> bool:
	for g in list:
		g.size *= maxf(0.3, 1.0 - ratio * 0.5)
	if not can_siege(att, a):
		return false
	a.size *= LOSS
	a.frozen = PAUSE
	a.fight = 2
	Buildings.damage(w, st, BREACH)
	return a.size > 5.0


static func men(size: float) -> int:
	return roundi(size * MEN)


static func engine_ok(p: People) -> bool:
	var troops := 0.0
	var engines := 0
	for a in p.armies:
		if a.kind == "cannon":
			engines += 1
		else:
			troops += a.size
	return troops >= PER_ENGINE * (engines + 1)


static func attack_block(list: Array[Army]) -> String:
	var troops := 0.0
	var engines := 0
	for a in list:
		if a.kind == "cannon":
			engines += 1
		else:
			troops += a.size
	if troops <= 0.0:
		return "осадные орудия не идут в бой без войска"
	if troops + engines * 0.0 < MIN_ATTACK:
		return "в бой идут от %d воинов, сейчас %d: объедините отряды" % [men(MIN_ATTACK), men(troops)]
	if engines > 0 and troops < PER_ENGINE * engines:
		return "одно орудие на %d воинов" % men(PER_ENGINE)
	return ""


static func city_near(p: People, at: Vector2) -> Settlement:
	for st in p.settlements:
		if (Vector2(st.pos) + Vector2(0.5, 0.5)).distance_to(at) < 0.9:
			return st
	return null


static func move_block(p: People, a: Army, goal: Vector2) -> String:
	if a.boat or a.size >= MIN_ATTACK or a.kind == "drop" or a.kind == "hover":
		return ""
	var home := city_near(p, a.pos)
	var there := city_near(p, goal)
	if home == null and there != null:
		return ""
	if a.size < MIN_MOVE:
		return "отряд меньше %d воинов стоит в городе: объедините отряды" % men(MIN_MOVE)
	if there == null:
		return "отряд меньше %d воинов ходит только между своими городами" % men(MIN_ATTACK)
	return ""


static func danger(w: World, cell: Vector2i) -> float:
	var k := w.threats.camp_at(cell)
	if k >= 0:
		var sum := float(w.threats.camps[k]["hp"]) * 1.2
		for r in w.threats.raiders:
			if Vector2(r["pos"]).distance_to(Vector2(cell)) < Threats.ZONE:
				sum += float(r["hp"])
		return sum
	var owner := w.owner_of(cell)
	var st := w.settlement_at(cell)
	if owner == null or st == null:
		return 0.0
	var lv := People.level(st.pop)
	var walls := 0.12 * lv + 0.1 * owner.era + Balance.WALLS_DEF * Buildings.level_of(st, "walls")
	return st.pop * 1.5 * (1.0 + walls) * Strategy.forts(owner) + guard(owner, st, garrison(owner, st))


static func power(p: People, list: Array[Army]) -> float:
	var sum := 0.0
	for a in list:
		sum += a.size * float(Balance.UNIT_STATS[a.kind][1]) * a.vet
	return sum * TechTree.bonus(p, "army") * Strategy.siege(p)


static func doom(w: World, p: People, list: Array[Army], cell: Vector2i, ratio: float = 0.6) -> bool:
	var d := danger(w, cell)
	return d > 0.0 and power(p, list) < d * ratio


static func doom_text(w: World, p: People, list: Array[Army], cell: Vector2i) -> String:
	return "верная смерть: у врага сила %d, у нас %d" % [men(danger(w, cell)), men(power(p, list))]
