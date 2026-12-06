@tool
class_name VoidSpread
extends RefCounted

const RING := [
	Vector2i(2, 0),
	Vector2i(-2, 0),
	Vector2i(0, 2),
	Vector2i(0, -2),
	Vector2i(2, 2),
	Vector2i(-2, -2),
	Vector2i(2, -2),
	Vector2i(-2, 2),
	Vector2i(1, 1),
	Vector2i(-1, -1),
	Vector2i(1, -1),
	Vector2i(-1, 1),
]

const WILD := 0.45

var core := Vector2i(88, 50)
var core_hp := Balance.CORE_HP
var max_hp := Balance.CORE_HP
var cycle := 0
var reborn_day := -1
var core_hit_ttl := 0
var screams := 0
var creatures: Array[Dictionary] = []
var eaten := PackedInt32Array()
var ring_off := PackedInt32Array()
var tally := PackedInt32Array([0, 0, 0, 0, 0, 0])
var cand := PackedInt32Array([0, 0, 0, 0])
var edge := PackedInt32Array([0, 0, 0, 0, 0, 0])


func power(w: World) -> float:
	var p := 1.0 + w.day / Balance.VOID_POWER_DAYS
	if w.day < w.eclipse_until:
		p *= 2.0
	if Wonders.void_dampened(w):
		p *= 0.75
	return p


func step(w: World) -> void:
	if core_hp <= 0.0 or w.luna.frozen(w) or not w.awake():
		return
	var ci := w.idx(core.x, core.y)
	if w.season[ci] != World.VOID:
		w.set_season(ci, World.VOID, 1.0)

	var pw := power(w)
	var growth := Balance.VOID_GROWTH * 2.0 * pw
	var pressure := Balance.VOID_PRESSURE * 2.0 * pw
	eaten = PackedInt32Array()
	var to_free := PackedInt32Array()

	var season := w.season
	var cw := World.W
	var ch := World.H
	for y in range(w.day % 2, ch, 2):
		var row := y * cw
		var i := season.find(World.VOID, row)
		while i >= 0 and i < row + cw:
			var x := i - row
			var r1 := x + 1 < cw and season[i + 1] != World.VOID
			var l1 := x > 0 and season[i - 1] != World.VOID
			var d1 := y + 1 < ch and season[i + cw] != World.VOID
			var u1 := y > 0 and season[i - cw] != World.VOID
			if r1 or l1 or d1 or u1:
				cand[0] = i + 1 if r1 else -1
				cand[1] = i - 1 if l1 else -1
				cand[2] = i + cw if d1 else -1
				cand[3] = i - cw if u1 else -1
				for j in cand:
					if j < 0 or w.strength[j] >= Balance.VOID_IMMUNE:
						continue
					var st := maxf(0.0, w.strength[j] - pressure * (WILD if season[j] == World.NONE else (0.75 if season[j] == World.WINTER else 1.0)))
					w.set_strength(j, st)
					if st < Balance.VOID_EAT_BELOW and w.rng.randf() < growth:
						eaten.append(j)
				var s := _retreat_season(season, w.rng, x, y)
				if s >= 0:
					to_free.append(i)
					to_free.append(s)
			i = season.find(World.VOID, i + 1)

	for j in eaten:
		if not w.in_seal(Vector2(j % World.W, floori(j / float(World.W))) + Vector2(0.5, 0.5)):
			w.set_season(j, World.VOID, 0.5)
	for k in range(0, to_free.size(), 2):
		if to_free[k] != ci:
			w.set_season(to_free[k], to_free[k + 1], 0.3)

	_core_tick(w)


func _retreat_season(season: PackedByteArray, rng: RandomNumberGenerator, x: int, y: int) -> int:
	if x >= 2 and y >= 2 and x < World.W - 2 and y < World.H - 2:
		return _retreat_inner(season, rng, y * World.W + x)
	edge.fill(0)
	for d: Vector2i in RING:
		var nx := x + d.x
		var ny := y + d.y
		if nx < 0 or ny < 0 or nx >= World.W or ny >= World.H:
			continue
		edge[season[ny * World.W + nx]] += 1
	return _pick_retreat(rng, edge)


func _retreat_inner(season: PackedByteArray, rng: RandomNumberGenerator, i: int) -> int:
	if ring_off.is_empty():
		for d: Vector2i in RING:
			ring_off.append(d.y * World.W + d.x)
	tally.fill(0)
	for o in ring_off:
		tally[season[i + o]] += 1
	return _pick_retreat(rng, tally)


func _pick_retreat(rng: RandomNumberGenerator, c: PackedInt32Array) -> int:
	var distinct := 0
	var best := 0
	var best_n := -1
	for s in [0, 1, 2, 3, World.NONE]:
		if c[s] > 0:
			distinct += 1
		if c[s] > best_n:
			best_n = c[s]
			best = s
	var chance := 0.8 if distinct >= 3 else (0.05 if distinct == 2 else 0.0)
	return best if rng.randf() < chance else -1


func _core_tick(w: World) -> void:
	if core_hit_ttl > 0:
		core_hit_ttl -= 1
	var c := Vector2(core) + Vector2(0.5, 0.5)
	var siege := 0.0
	var sides := 0
	for p in w.peoples:
		var here := 0.0
		for a in p.armies:
			if Vector2(a.pos).distance_to(c) <= Balance.CORE_SIEGE:
				here += a.size
				a.size = a.size - 0.3
		if here > 0.0:
			sides += 1
			siege += here
	if siege > 0.0:
		damage_core(w, Balance.CORE_CLOUD_DMG * (1.0 + sqrt(siege) * 0.12) * (1.0 + 0.5 * (sides - 1)))
	else:
		core_hp = minf(max_hp, core_hp + Balance.CORE_REGEN)


func damage_core(w: World, amount: float) -> void:
	if core_hp <= 0.0:
		return
	core_hp -= amount * (1.5 if Wonders.void_dampened(w) else 1.0) * (1.3 if Council.has(w, "void_crusade") else 1.0)
	core_hit_ttl = 6
	var frac := core_hp / max_hp
	if (screams == 0 and frac < 0.5) or (screams == 1 and frac < 0.25):
		screams += 1
		w.eclipse_until = w.day + 60
		for k in 3 + screams * 2:
			spawn_creature(w)
		w.announce("Сердце Безвременья кричит! Пустота в ярости, держитесь!")


func collapse(w: World) -> void:
	for i in World.N:
		if w.season[i] != World.VOID:
			continue
		w.set_season(i, World.NONE, 0.5)
	creatures.clear()
	w.fx_add("wave", Vector2(core) + Vector2(0.5, 0.5), 30, World.VOID, 40.0)
	reborn_day = w.day + Balance.HEART_REBORN_DAYS


func revive(w: World) -> void:
	cycle += 1
	max_hp = Balance.CORE_HP * (1.0 + Balance.HEART_CYCLE_GROWTH * cycle)
	core_hp = max_hp
	screams = 0
	reborn_day = -1
	open_rift(w, Vector2(core) + Vector2(0.5, 0.5))
	for i in w.cells_in(Vector2(core) + Vector2(0.5, 0.5), 7.0):
		if w.terrain[i] != World.WATER:
			w.set_season(i, World.VOID, 1.0)
	w.announce("Сердце Безвременья возродилось сильнее! Начался цикл %d." % (cycle + 1))


func open_rift(w: World, at: Vector2) -> void:
	for i in w.cells_in(at, Balance.RIFT_RADIUS):
		if w.terrain[i] != World.WATER:
			w.set_season(i, World.VOID, 0.8)
	w.fx_add("wave", at, 20, World.VOID, Balance.RIFT_RADIUS * 2.0)


func spawn_creature(w: World) -> void:
	if creatures.size() >= Balance.CREATURE_MAX or not w.awake():
		return
	for t in 40:
		var p := Vector2(core) + Vector2.from_angle(w.rng.randf() * TAU) * w.rng.randf_range(2.0, 30.0)
		var cell := Vector2i(p.floor())
		if not w.inside(cell.x, cell.y) or w.season[w.idx(cell.x, cell.y)] != World.VOID:
			continue
		var target: Variant = w.nearest_settlement(p, 70.0)
		if target == null:
			return
		creatures.append({"pos": p, "target": target, "hp": 30.0 + w.day * 0.008, "frozen": 0})
		return


func update_creatures(w: World) -> void:
	if not w.awake():
		return
	if core_hp > 0.0 and w.day >= Balance.CREATURE_START_DAY and w.day % Balance.CREATURE_EVERY == 0:
		var count := 1 + floori(w.counts[World.VOID] / 700.0)
		for k in count:
			spawn_creature(w)

	for i in range(creatures.size() - 1, -1, -1):
		var cr: Dictionary = creatures[i]
		var pos: Vector2 = cr["pos"]
		var hp: float = cr["hp"]
		var frozen: int = cr["frozen"]

		for p in w.peoples:
			for st in p.settlements:
				var lv := People.level(st.pop)
				if lv < 2:
					continue
				var spos: Vector2i = st.pos
				var sc := Vector2(spos) + Vector2(0.5, 0.5)
				if sc.distance_to(pos) <= 3.5:
					hp -= 0.8 * lv * (2.0 if p.has_aa(st) else 1.0)
					if w.rng.randf() < 0.15:
						w.fx_add("shot", sc, 4, p.season, 0.0, pos)
		cr["hp"] = hp
		if hp <= 0.0:
			w.fx_add("boom", pos, 10, World.VOID, 1.5)
			creatures.remove_at(i)
			continue
		if frozen > 0:
			cr["frozen"] = frozen - 1
			continue

		var target: Vector2i = cr["target"]
		if w.owner_of(target) == null:
			var nt: Variant = w.nearest_settlement(pos, 70.0)
			if nt == null:
				creatures.remove_at(i)
				continue
			target = nt
			cr["target"] = nt
		var tp := Vector2(target) + Vector2(0.5, 0.5)
		if pos.distance_to(tp) < 0.8:
			var st := w.settlement_at(target)
			var victim := w.owner_of(target)
			if st != null and victim != null:
				st.pop = maxf(1.0, st.pop - hp * 0.8)
				victim.grief = maxf(victim.grief, 5.0)
				if victim.season == w.player:
					w.log_event("Порождение пустоты напало на ваше поселение!")
			for c in w.cells_in(tp, 2.5):
				if w.season[c] != World.VOID:
					w.set_strength(c, minf(w.strength[c], 0.2))
			w.fx_add("boom", tp, 12, World.VOID, 2.5)
			creatures.remove_at(i)
			continue
		cr["pos"] = pos.move_toward(tp, Balance.CREATURE_SPEED)


func ability_hits_creatures(w: World, s: int, c: Vector2, r: float) -> void:
	for i in range(creatures.size() - 1, -1, -1):
		var cr: Dictionary = creatures[i]
		var pos: Vector2 = cr["pos"]
		if pos.distance_to(c) > r:
			continue
		if s == World.WINTER:
			cr["frozen"] = 25
		else:
			w.fx_add("boom", pos, 10, s, 1.5)
			creatures.remove_at(i)


func nearest_creature(from: Vector2, max_dist: float) -> Variant:
	var best: Variant = null
	var best_d := max_dist
	for cr in creatures:
		var pos: Vector2 = cr["pos"]
		var d := pos.distance_to(from)
		if d < best_d:
			best_d = d
			best = pos
	return best


func kill_near(w: World, c: Vector2, r: float) -> void:
	for i in range(creatures.size() - 1, -1, -1):
		var pos: Vector2 = creatures[i]["pos"]
		if pos.distance_to(c) <= r:
			w.fx_add("boom", pos, 8, World.VOID, 1.2)
			creatures.remove_at(i)


func to_dict() -> Dictionary:
	return {"core": core, "core_hp": core_hp, "screams": screams, "creatures": creatures, "max_hp": max_hp, "cycle": cycle, "reborn_day": reborn_day}


func from_dict(d: Dictionary) -> void:
	core = d["core"]
	core_hp = d["core_hp"]
	screams = d["screams"]
	creatures.assign(d["creatures"])
	max_hp = float(d.get("max_hp", Balance.CORE_HP))
	cycle = int(d.get("cycle", 0))
	reborn_day = int(d.get("reborn_day", -1))
