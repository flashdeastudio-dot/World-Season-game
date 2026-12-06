@tool
class_name Disasters
extends RefCounted

const QUAKE_SHOW := 40


static func update(w: World) -> void:
	var wt := w.weather
	if not w.awake():
		wt.next_quake = maxi(wt.next_quake, w.day + 30)
	if w.day >= wt.next_quake:
		wt.next_quake = w.day + w.rng.randi_range(Balance.QUAKE_GAP_MIN, Balance.QUAKE_GAP_MAX)
		quake(w, _epicentre(w), w.rng.randf_range(0.6, 1.4))
	while not wt.quakes.is_empty() and w.day - int(wt.quakes[0]["day"]) > QUAKE_SHOW:
		wt.quakes.pop_front()
	for k in range(wt.waves.size() - 1, -1, -1):
		if not _wave_step(w, wt.waves[k]):
			wt.waves.remove_at(k)


static func _epicentre(w: World) -> Vector2:
	var best := Vector2(w.rng.randf_range(8, World.W - 8), w.rng.randf_range(6, World.H - 6))
	for t in 24:
		var c := Vector2i(w.rng.randi_range(4, World.W - 5), w.rng.randi_range(4, World.H - 5))
		var i := w.idx(c.x, c.y)
		if w.season[i] != World.VOID and (w.terrain[i] == World.MOUNTAIN or w.height[i] > 0.7):
			return Vector2(c) + Naval.HALF
	return best


static func quake(w: World, at: Vector2, power: float) -> void:
	var r := Balance.QUAKE_RADIUS * power
	var hit := false
	for e in w.settlements_near(at, r):
		var st: Settlement = e["st"]
		var near := 1.0 - (Vector2(st.pos) + Naval.HALF).distance_to(at) / r
		var harm := Buildings.damage(w, st, Balance.QUAKE_DAMAGE * power * near)
		st.pop = maxf(1.0, st.pop * (1.0 - 0.12 * power * near * harm))
		var p: People = e["people"]
		p.grief = maxf(p.grief, 8.0 * power)
		hit = hit or p.season == w.player
	for e in w.armies_near(at, r * 0.7):
		var a: Army = e["army"]
		a.size *= 0.94
	var lost := Naval.wreck(w, at, r * 0.8, 0.45 * power)
	w.weather.quakes.append({"pos": at, "r": r, "day": w.day, "s": power})
	w.fx_add("quake", at, 30, World.VOID, r)
	w.count_stat("quakes")
	if hit:
		w.log_event("Землетрясение разрушило дома в наших городах!" + (" Рухнули мосты." if lost > 0 else ""))
		w.cue("boom")
	else:
		w.announce("Где-то в мире прошло землетрясение")
	var sea := _sea_near(w, at, r)
	if sea.x >= 0.0:
		sea_wave(w, sea, power)
		w.announce("Землетрясение под водой подняло цунами!")


static func _sea_near(w: World, at: Vector2, r: float) -> Vector2:
	for i in w.cells_in(at, r):
		if w.terrain[i] == World.WATER and w.height[i] < MapGen.SHALLOW * 0.6:
			return Naval.center(i)
	return Vector2(-1, -1)


static func _wave_step(w: World, wave: Dictionary) -> bool:
	var r0 := float(wave["r"])
	var r1 := r0 + Balance.TSUNAMI_SPEED
	wave["r"] = r1
	var mx := float(wave["max"])
	if r1 > mx:
		return false
	var at: Vector2 = wave["pos"]
	var force := float(wave["s"]) * (1.0 - r1 / mx)
	for e in w.settlements_near(at, r1):
		var st: Settlement = e["st"]
		var d := (Vector2(st.pos) + Naval.HALF).distance_to(at)
		if d < r0 or not _coastal(w, st.pos) or w.height[w.idx(st.pos.x, st.pos.y)] > runup(force):
			continue
		Buildings.damage(w, st, Balance.TSUNAMI_DAMAGE * force)
		st.pop = maxf(1.0, st.pop * (1.0 - 0.15 * force))
		var p: People = e["people"]
		p.grief = maxf(p.grief, 10.0 * force)
		if p.season == w.player:
			w.log_event("Цунами обрушилось на наш берег!")
			w.cue("boom")
	for p in w.peoples:
		for a in p.armies:
			var d := a.pos.distance_to(at)
			if d >= r0 and d < r1 and (a.boat or flooded(w, Vector2i(a.pos.floor()), force)):
				a.size *= 1.0 - 0.3 * force
	for i: int in w.plus.bridges.keys():
		var d := Naval.center(i).distance_to(at)
		if d >= r0 and d < r1 and w.rng.randf() < force:
			w.plus.bridges.erase(i)
	for k in range(w.plus.piers.size() - 1, -1, -1):
		var d := (Vector2(w.plus.piers[k]["c"]) + Naval.HALF).distance_to(at)
		if d >= r0 and d < r1 and w.rng.randf() < force:
			w.plus.piers.remove_at(k)
	return true


static func runup(force: float) -> float:
	return Balance.SEA_EDGE + Balance.RUNUP * force


static func flooded(w: WorldCore, c: Vector2i, force: float) -> bool:
	return w.inside(c.x, c.y) and _coastal(w, c) and w.height[w.idx(c.x, c.y)] <= runup(force)


static func sea_wave(w: World, at: Vector2, power: float) -> void:
	w.weather.waves.append({"pos": at, "r": 0.0, "max": Balance.TSUNAMI_REACH * power, "s": power, "day": w.day})


static func _coastal(w: WorldCore, c: Vector2i) -> bool:
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var x := c.x + dx
			var y := c.y + dy
			if w.inside(x, y) and w.terrain[w.idx(x, y)] == World.WATER:
				return true
	return false


static func storm_harm(w: World, pos: Vector2, r: float, force: float) -> void:
	var lost := Naval.wreck(w, pos, r * 0.6, Balance.STORM_WRECK * force)
	for i in w.cells_in(pos, r * 0.5):
		if Timber.forest(w, i) and w.rng.randf() < Balance.STORM_BLOWDOWN * force:
			w.cut[i] = Timber.STUMP
			w.cut_list.append(i)
			w.mark(i)
	var mine := false
	for e in w.settlements_near(pos, r * 0.55):
		var st: Settlement = e["st"]
		Buildings.damage(w, st, 0.02 * force)
		mine = mine or (e["people"] as People).season == w.player
	for p in w.peoples:
		for a in p.armies:
			if a.boat and a.pos.distance_to(pos) < r:
				a.size *= 1.0 - 0.04 * force
	if lost > 0 and mine:
		w.log_event("Буря снесла мосты и причалы у наших городов")
