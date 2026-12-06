@tool
class_name Squad
extends RefCounted

const GAP := 1.3
const MERGE_REACH := 3.0
const SPLIT_MIN := 20.0
const NAMES := {
	"hold": "стоят",
	"home": "идут домой",
	"guard": "встали на охрану",
	"charge": "в атаку",
	"merge": "объединены",
	"split": "разделены",
	"disband": "распущены",
}


static func ids_of(p: People, list: Array) -> Array:
	var out: Array = []
	for a: Army in list:
		var k := p.armies.find(a)
		if k >= 0:
			out.append(k)
	return out


static func pick(p: People, ids: Array) -> Array[Army]:
	var out: Array[Army] = []
	for k: int in ids:
		if k >= 0 and k < p.armies.size() and not out.has(p.armies[k]):
			out.append(p.armies[k])
	return out


static func slot(k: int) -> Vector2:
	if k == 0:
		return Vector2.ZERO
	var ring := 1
	var left := k - 1
	while left >= ring * 6:
		left -= ring * 6
		ring += 1
	return Vector2.from_angle(TAU * left / (ring * 6.0) + ring * 0.5) * GAP * ring


static func send(w: World, p: People, ids: Array, at: Vector2) -> bool:
	var list := pick(p, ids)
	if list.is_empty():
		return false
	var cell := Vector2i(at.floor())
	var victim := w.owner_of(cell)
	var hostile := w.threats.camp_at(cell) >= 0 or (victim != null and victim != p and not w.truce)
	if hostile and (CitySiege.doom(w, p, list, cell, 0.5) or victim != null and CitySiege.attack_block(list) != ""):
		return false
	if victim != null and victim != p and not w.truce and not w.at_war(p.season, victim.season):
		w.declare_war(p.season, victim.season)
		w.announce("%s объявил войну %s!" % [World.PEOPLE[p.season], World.PEOPLE_DAT[victim.season]])
	for k in list.size():
		var a := list[k]
		a.ctrl = true
		a.post = false
		a.retry = 0
		if hostile:
			a.target = cell
		else:
			a.target = Command.NO_TARGET
			a.dest = _land(w, at + slot(k), at)
	return true


static func _land(w: World, want: Vector2, fallback: Vector2) -> Vector2:
	var c := Vector2i(want.floor())
	if not w.inside(c.x, c.y) or w.terrain[w.idx(c.x, c.y)] == WorldCore.WATER:
		return fallback
	return want


static func order(w: World, p: People, ids: Array, cmd: String) -> bool:
	var list := pick(p, ids)
	if list.is_empty():
		return false
	match cmd:
		"hold":
			for a in list:
				a.ctrl = true
				a.target = Command.NO_TARGET
				a.dest = a.pos
		"home":
			for k in list.size():
				var st := _nearest_city(p, list[k].pos)
				if st != null:
					_go(list[k], Vector2(st.pos) + Vector2(0.5, 0.5) + slot(k) * 0.6)
		"guard":
			var spot := _front(w, p, list[0].pos)
			for k in list.size():
				_go(list[k], spot + slot(k))
				list[k].post = true
		"charge":
			var aim: Variant = w.nearest_enemy_settlement(p.season, list[0].pos, 200.0)
			if aim == null:
				return false
			return send(w, p, ids, Vector2(aim) + Vector2(0.5, 0.5))
		"merge":
			return _merge(p, list)
		"split":
			return _split(p, list)
		"disband":
			for a in list:
				Command.disband(w, a)
		_:
			return false
	return true


static func _go(a: Army, at: Vector2) -> void:
	a.ctrl = true
	a.retry = 0
	a.target = Command.NO_TARGET
	a.dest = at


static func _nearest_city(p: People, at: Vector2) -> Settlement:
	var best: Settlement = null
	var best_d := 1e9
	for st in p.settlements:
		var d := (Vector2(st.pos) + Vector2(0.5, 0.5)).distance_to(at)
		if d < best_d:
			best_d = d
			best = st
	return best


static func _front(w: World, p: People, at: Vector2) -> Vector2:
	var foe: Variant = w.nearest_enemy_settlement(p.season, at, 200.0)
	var home := _nearest_city(p, Vector2(foe) if foe != null else at)
	if home == null:
		return at
	var c := Vector2(home.pos) + Vector2(0.5, 0.5)
	if foe == null:
		return c
	return c + (Vector2(foe) - c).normalized() * 2.0


static func _merge(p: People, list: Array[Army]) -> bool:
	var lead := list[0]
	var joined := false
	for k in range(1, list.size()):
		var b := list[k]
		if b.boat or lead.boat or b.pos.distance_to(lead.pos) > MERGE_REACH:
			continue
		var total := lead.size + b.size
		lead.vet = (lead.vet * lead.size + b.vet * b.size) / maxf(total, 1.0)
		lead.full = lead.full_size() + b.full_size()
		if b.size > lead.size:
			lead.kind = b.kind
		lead.size = total
		lead.fight = maxi(lead.fight, b.fight)
		p.armies.erase(b)
		joined = true
	return joined


static func _split(p: People, list: Array[Army]) -> bool:
	var done := false
	for a in list:
		if a.size < SPLIT_MIN or a.boat:
			continue
		var half := a.size * 0.5
		var whole := a.full_size()
		a.size = half
		a.full = whole * 0.5
		var b := Army.make(a.pos + Vector2(0.6, 0.3), Command.NO_TARGET, half, a.kind, a.vet)
		b.full = a.full
		b.ctrl = true
		b.dest = b.pos
		p.armies.append(b)
		done = true
	return done
