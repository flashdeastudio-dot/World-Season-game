@tool
class_name Nukes
extends RefCounted


static func silo_of(p: People) -> int:
	for k in p.settlements.size():
		if Buildings.level_of(p.settlements[k], "silo") > 0:
			return k
	return -1


static func block_reason(p: People) -> String:
	if silo_of(p) < 0:
		return "нет шахты"
	if not Deposits.has(p, "uranium"):
		return "нужен уран"
	if p.nuke_cd > 0:
		return "готовится"
	if p.gold < Balance.NUKE_COST:
		return "казна %d" % roundi(Balance.NUKE_COST)
	return ""


static func launch(w: World, p: People, target: Vector2) -> bool:
	if block_reason(p) != "" or w.result != "":
		return false
	var k := silo_of(p)
	var from := Vector2(p.settlements[k].pos) + Vector2(0.5, 0.5)
	Council.on_nuke(w, p)
	p.gold -= Balance.NUKE_COST
	p.nuke_cd = Balance.NUKE_COOLDOWN
	var dur := maxi(10, roundi(from.distance_to(target) / Balance.NUKE_SPEED) + 8)
	var doom := -1
	for other in w.peoples:
		if other == p:
			continue
		for st in other.settlements:
			if Buildings.level_of(st, "shield") == 0:
				continue
			var sp := Vector2(st.pos) + Vector2(0.5, 0.5)
			if sp.distance_to(target) <= Balance.SHIELD_RANGE and w.rng.randf() < Balance.SHIELD_HIT:
				doom = roundi(dur * 0.8)
	var victim := w.owner_of(Vector2i(target.floor()))
	if doom < 0 and victim != null and victim != p and Space.level(victim, "orbit", "shield") > 0:
		if w.rng.randf() < Balance.ORBIT_SHIELD_CUT * Space.level(victim, "orbit", "shield"):
			doom = roundi(dur * 0.5)
	w.missiles.append({"from": from, "to": target, "pos": from, "t": 0, "dur": dur, "season": p.season, "doom": doom, "drift": Vector2.ZERO})
	w.announce("%s запустил ядерную ракету!" % World.PEOPLE[p.season])
	w.count_stat("nukes")
	if victim != null and victim != p and not w.at_war(p.season, victim.season) and not w.truce:
		w.declare_war(p.season, victim.season)
	return true


static func arc_point(m: Dictionary, frac: float) -> Vector3:
	var from: Vector2 = m["from"]
	var to: Vector2 = m["to"]
	var drift: Vector2 = m["drift"]
	var ground := from.lerp(to, frac) + drift * frac
	var peak := clampf(from.distance_to(to) * 0.35, 6.0, 30.0)
	return Vector3(ground.x, ground.y, 4.0 * peak * frac * (1.0 - frac))


static func update(w: World) -> void:
	var wind := w.weather.wind()
	for i in range(w.missiles.size() - 1, -1, -1):
		var m: Dictionary = w.missiles[i]
		var t: int = int(m["t"]) + 1
		m["t"] = t
		m["drift"] = Vector2(m["drift"]) + wind * 0.04
		var dur: int = m["dur"]
		var p3 := arc_point(m, float(t) / dur)
		m["pos"] = Vector2(p3.x, p3.y)
		if int(m["doom"]) >= 0 and t >= int(m["doom"]):
			w.fx_add("boom", m["pos"], 12, int(m["season"]), 2.5)
			w.log_event("Щит ПРО сбил ракету %s" % World.PEOPLE_GEN[int(m["season"])])
			w.count_stat("intercepted")
			w.missiles.remove_at(i)
			continue
		if t >= dur:
			w.missiles.remove_at(i)
			detonate(w, int(m["season"]), Vector2(p3.x, p3.y))
	_update_fallout(w)


static func detonate(w: World, s: int, at: Vector2, r: float = Balance.NUKE_RADIUS, msg: String = "Ядерный взрыв! Мир накрыла ядерная зима.") -> void:
	w.fx_add("nuke", at, 40, s, r)
	Blast.strike(w, "nuke", at, r)
	for e in w.settlements_near(at, r):
		var p: People = e["people"]
		var st: Settlement = e["st"]
		var d := (Vector2(st.pos) + Vector2(0.5, 0.5)).distance_to(at)
		var keep := pow(clampf(d / r, 0.0, 1.0), 1.5) * (1.0 - 0.15 * Buildings.level_of(st, "walls"))
		if Buildings.damage(w, st, 1.0 - keep) < 1.0:
			keep = 1.0
		st.pop = st.pop * maxf(0.0, keep)
		p.grief = maxf(p.grief, Balance.NUKE_GRIEF * 2.0)
		Realm.hurt(w, p.season, s, 40.0, "ядерный удар")
	for p in w.peoples:
		for k in range(p.settlements.size() - 1, -1, -1):
			if float(p.settlements[k].pop) < 4.0:
				w.remove_settlement(p, k)
		_shockwave(p, at, r)
		p.grief = maxf(p.grief, Balance.NUKE_GRIEF)
	for i in w.cells_in(at, r):
		if w.season[i] != World.VOID:
			w.set_strength(i, w.strength[i] * 0.15)
	w.void_spread.kill_near(w, at, r * 1.2)
	w.threats.hit_near(w, at, r * 1.2, 5000.0, s)
	var core := Vector2(w.void_spread.core) + Vector2(0.5, 0.5)
	if core.distance_to(at) <= r + 3.0:
		w.void_spread.damage_core(w, Balance.NUKE_CORE_DMG)
	for k in 6:
		Fires.ignite(w, Vector2i(at.floor()) + Vector2i(w.rng.randi_range(-4, 4), w.rng.randi_range(-3, 3)), 1.2)
	w.fallout.append({"pos": at, "radius": r * 1.4, "ttl": Balance.FALLOUT_TTL})
	w.winter_until = maxi(w.winter_until, w.day + Balance.NUKE_WINTER_DAYS)
	w.announce(msg)


static func _shockwave(p: People, at: Vector2, r: float) -> void:
	for k in range(p.armies.size() - 1, -1, -1):
		var a: Army = p.armies[k]
		var pos: Vector2 = a.pos
		var d := pos.distance_to(at)
		if d > r * 1.5:
			continue
		if d < r * 0.6:
			p.armies.remove_at(k)
			continue
		var away := (pos - at).normalized() if d > 0.01 else Vector2.RIGHT
		a.pos = pos + away * (r * 1.5 - d) * 0.5
		a.size = a.size * clampf(d / (r * 1.5), 0.2, 1.0)
		a.frozen = maxi(a.frozen, 8)
	for k in range(p.planes.size() - 1, -1, -1):
		var pl_pos: Vector2 = p.planes[k]["pos"]
		if pl_pos.distance_to(at) < r * 1.5:
			p.planes.remove_at(k)


static func _update_fallout(w: World) -> void:
	for k in range(w.fallout.size() - 1, -1, -1):
		var f: Dictionary = w.fallout[k]
		var ttl: int = int(f["ttl"]) - 1
		if ttl <= 0:
			w.fallout.remove_at(k)
			continue
		f["ttl"] = ttl
		var c: Vector2 = f["pos"]
		var r: float = f["radius"]
		for t in 6:
			var cell := Vector2i((c + Vector2.from_angle(w.rng.randf() * TAU) * sqrt(w.rng.randf()) * r).floor())
			if w.inside(cell.x, cell.y):
				var i := w.idx(cell.x, cell.y)
				if w.season[i] != World.VOID:
					w.set_strength(i, w.strength[i] * Balance.FALLOUT_DRAIN)


static func ai_consider(w: World, p: People) -> void:
	if p.era < 3 or w.truce or block_reason(p) != "" or w.rng.randf() > Balance.AI_NUKE_CHANCE:
		return
	var core := Vector2(w.void_spread.core) + Vector2(0.5, 0.5)
	if w.void_spread.core_hp > 0.0 and w.void_spread.core_hp < w.void_spread.max_hp * 0.45 or w.share(World.VOID) > 0.3:
		launch(w, p, core)
		return
	if w.wars_of(p.season) == 0:
		return
	var best: Variant = null
	var best_pop := 120.0
	for other in w.peoples:
		if not w.at_war(p.season, other.season):
			continue
		for st in other.settlements:
			if st.pop > best_pop:
				best_pop = st.pop
				best = Vector2(st.pos) + Vector2(0.5, 0.5)
	if best != null:
		launch(w, p, best)
