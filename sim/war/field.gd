@tool
class_name Field
extends RefCounted

const POSTS := 2
const POST_EVERY := 30
const ARTILLERY := ["cannon", "tank", "mech", "laser", "drone"]


static func update(w: World) -> void:
	var all: Array[Array] = []
	for p in w.peoples:
		for a in p.armies:
			a.foe = Vector2(NAN, NAN)
			if not a.boat and a.size > 0.0:
				all.append([p, a])
	if all.size() >= 2:
		var near := _nearest(w, all)
		_ranged(w, all, near)
		_engage(w, all, near)
	Combat.field_battles(w)
	for p in w.peoples:
		_join(p)
	if w.day % POST_EVERY == 0:
		for p in w.peoples:
			if p.auto(w):
				_post(w, p)


static func reach(a: Army) -> float:
	return float(Balance.RANGES.get(a.kind, 0.0))


static func _nearest(w: World, all: Array[Array]) -> Dictionary:
	var near := {}
	var lim := Balance.ENGAGE_RANGE * Balance.ENGAGE_RANGE
	var war := Combat.war_table(w)
	for i in all.size():
		var pa: People = all[i][0]
		var pos_a: Vector2 = (all[i][1] as Army).pos
		for j in range(i + 1, all.size()):
			var pb: People = all[j][0]
			if pb == pa or not war[pa.season * 4 + pb.season]:
				continue
			var d2 := pos_a.distance_squared_to((all[j][1] as Army).pos)
			if d2 > lim:
				continue
			if not near.has(i) or d2 < float(near[i][1]):
				near[i] = [j, d2]
			if not near.has(j) or d2 < float(near[j][1]):
				near[j] = [i, d2]
	return near


static func _ranged(w: World, all: Array[Array], near: Dictionary) -> void:
	for i: int in near:
		var p: People = all[i][0]
		var a: Army = all[i][1]
		var d := sqrt(float(near[i][1]))
		if d <= Balance.FIELD_RANGE or d > reach(a) or a.size <= 0.0 or (w.day + i) % 2 != 0:
			continue
		var b: Army = all[int(near[i][0])][1]
		var victim: People = all[int(near[i][0])][0]
		b.size = maxf(0.0, b.size - Combat.attack_of(w, p, a) * Balance.RANGED_DAMAGE)
		a.fight = maxi(a.fight, 1)
		if a.kind in ARTILLERY:
			w.fx_add("shell", b.pos, 10, p.season, 1.0)
		elif (w.day + i) % 4 == 0:
			w.fx_add("shot", a.pos, 6, p.season, 0.0, b.pos)
		if b.size <= 0.0 and victim.season == w.player:
			w.log_event("Нашу армию расстреляли издалека")


static func _engage(w: World, all: Array[Array], near: Dictionary) -> void:
	for i: int in near:
		var p: People = all[i][0]
		var a: Army = all[i][1]
		if a.heal or a.fight > 0 or a.size <= 0.0 or not TechTree.knows(p, "tactics"):
			continue
		if a.ctrl and a.has_dest() and a.pos.distance_to(a.dest) > 0.5:
			continue
		var j := int(near[i][0])
		var b: Army = all[j][1]
		var d := sqrt(float(near[i][1]))
		if d <= reach(a) and reach(a) > Balance.FIELD_RANGE:
			continue
		if Combat.attack_of(w, p, a) < Combat.attack_of(w, all[j][0], b) * Balance.ENGAGE_ODDS:
			continue
		if a.kind != "hover" and not Naval.road_clear(w, a.pos, b.pos):
			continue
		a.foe = b.pos


static func _post(w: World, p: People) -> void:
	if p.settlements.is_empty():
		return
	var posts := 0
	for a in p.armies:
		posts += int(a.post)
	var war := w.wars_of(p.season) > 0
	if posts >= (POSTS if war else 1):
		return
	var pair := _border(w, p)
	if pair.is_empty():
		return
	var best: Settlement = pair[0]
	var foe: Vector2 = pair[1]
	var edge := Vector2(best.pos) + Vector2(0.5, 0.5)
	var spot := edge
	for ahead in [Balance.POST_AHEAD, Balance.POST_AHEAD * 0.6, 1.5]:
		var at: Vector2 = edge + (foe - edge).normalized() * ahead
		var cell := Vector2i(at.floor())
		if w.inside(cell.x, cell.y) and w.terrain[w.idx(cell.x, cell.y)] == World.LAND:
			spot = at
			break
	var pick: Army = null
	if war:
		for a in p.armies:
			if not a.post and not a.heal and not a.boat and a.size >= 15.0 and (pick == null or a.size < pick.size):
				pick = a
	if pick == null:
		pick = _garrison(w, p, best)
	if pick == null:
		return
	pick.post = true
	pick.target = Command.NO_TARGET
	pick.dest = spot
	if war and w.at_war(p.season, w.player):
		w.log_event("%s ставит заставу на границе" % World.PEOPLE[p.season])


static func _border(w: World, p: People) -> Array:
	var best: Settlement = null
	var foe := Vector2.ZERO
	var best_d := Balance.POST_NEIGHBOUR
	for o in w.peoples:
		if o == p or o.settlements.is_empty() or w.ally_until[w.pair(p.season, o.season)] > w.day:
			continue
		var weight := 0.2 if w.at_war(p.season, o.season) else 1.0
		for st in p.settlements:
			for os in o.settlements:
				var d := Vector2(st.pos).distance_to(Vector2(os.pos)) * weight
				if d < best_d:
					best_d = d
					best = st
					foe = Vector2(os.pos) + Vector2(0.5, 0.5)
	return [] if best == null else [best, foe]


static func _garrison(w: World, p: People, st: Settlement) -> Army:
	if st.pop < Balance.POST_MIN_POP or p.era < 1 or not ArmyCost.pay(p, st.pop * Balance.POST_SHARE):
		return null
	var size := st.pop * Balance.POST_SHARE
	st.pop -= size
	var kind := Seasons.pick_kind(w, p)
	var vet := Seasons.vet_of(p, kind)
	var a := Army.make(Vector2(st.pos) + Vector2(0.5, 0.5), Command.NO_TARGET, size * vet, kind, vet)
	p.armies.append(a)
	return a


static func _join(p: People) -> void:
	var k := 0
	while k < p.armies.size():
		var a: Army = p.armies[k]
		var j := k + 1
		while j < p.armies.size():
			var b: Army = p.armies[j]
			var busy := a.fight > 0 or b.fight > 0 or not is_nan(a.foe.x) or not is_nan(b.foe.x)
			if busy and not a.boat and not b.boat and not a.post and not b.post and a.pos.distance_to(b.pos) <= Balance.JOIN_REACH:
				var total := a.size + b.size
				a.vet = (a.vet * a.size + b.vet * b.size) / maxf(total, 1.0)
				a.full = a.full_size() + b.full_size()
				if b.size > a.size:
					a.kind = b.kind
				a.size = total
				a.ctrl = a.ctrl or b.ctrl
				a.fight = maxi(a.fight, b.fight)
				p.armies.remove_at(j)
			else:
				j += 1
		k += 1
