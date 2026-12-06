@tool
class_name Combat
extends RefCounted


static func attack_of(w: WorldCore, p: People, a: Army) -> float:
	var stats: Array = Balance.UNIT_STATS[a.kind]
	var pos: Vector2 = a.pos
	var c := Vector2i(pos.floor())
	var own := 1.0
	if w.inside(c.x, c.y) and w.season[w.idx(c.x, c.y)] == p.season:
		own = 1.25
	return a.size * float(stats[1]) * a.vet * own * Deposits.army_mult(p) * TechTree.bonus(p, "army") * March.landing_mult(w, a)


static func war_table(w: WorldDiplomacy) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(16)
	for x in 4:
		for y in 4:
			out[x * 4 + y] = 1 if x != y and w.at_war(x, y) else 0
	return out


static func field_battles(w: WorldDiplomacy) -> void:
	var all: Array[Array] = []
	for p in w.peoples:
		for a in p.armies:
			all.append([p, a])
	if all.size() < 2:
		return
	var hits := {}
	var war := war_table(w)
	for i in all.size():
		var pa: People = all[i][0]
		var aa: Army = all[i][1]
		var pos_a: Vector2 = aa.pos
		for j in range(i + 1, all.size()):
			var pb: People = all[j][0]
			if pb == pa or not war[pa.season * 4 + pb.season]:
				continue
			var ab: Army = all[j][1]
			var pos_b: Vector2 = ab.pos
			if pos_a.distance_squared_to(pos_b) > Balance.FIELD_RANGE * Balance.FIELD_RANGE:
				continue
			var hb := Relief.height_at(w, pos_b)
			var ha := Relief.height_at(w, pos_a)
			var dmg_to_b := attack_of(w, pa, aa) * Balance.FIELD_DAMAGE * (1.0 + maxf(0.0, ha - hb) * 2.0)
			var dmg_to_a := attack_of(w, pb, ab) * Balance.FIELD_DAMAGE * (1.0 + maxf(0.0, hb - ha) * 2.0)
			hits[i] = float(hits.get(i, 0.0)) + dmg_to_a
			hits[j] = float(hits.get(j, 0.0)) + dmg_to_b
			if w.day % 6 == 0:
				w.fx_add("shell", (pos_a + pos_b) * 0.5, 10, pa.season, 1.2)
			if w.day % 4 == 0:
				w.fx_add("clash", (pos_a + pos_b) * 0.5, 16, pa.season, 1.2, Vector2(pb.season, 0))
	for k: int in hits:
		var p: People = all[k][0]
		var a: Army = all[k][1]
		a.size = a.size - float(hits[k])
		a.fight = 2
		if a.size <= 1.0:
			p.armies.erase(a)
			if p.season == w.player:
				w.log_event("Наша армия разбита в поле")
