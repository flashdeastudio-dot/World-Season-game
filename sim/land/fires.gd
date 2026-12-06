@tool
class_name Fires
extends RefCounted

const MAX := 60
const BURNT := 3


static func ignite(w: WorldCore, cell: Vector2i, heat: float) -> void:
	if not w.inside(cell.x, cell.y) or w.fires.size() >= MAX:
		return
	for f in w.fires:
		if f["pos"] == cell:
			f["heat"] = maxf(float(f["heat"]), heat)
			return
	var i := w.idx(cell.x, cell.y)
	var city := w.settle_grid[i] != -1
	var wood: bool = w.terrain[i] == WorldCore.LAND and w.season[i] != WorldCore.VOID and w.cut[i] == 0 and (Biomes.wooded(w, i) or Biomes.dry(Biomes.of(w, i)))
	if not city and not wood:
		return
	w.fires.append({"pos": cell, "heat": heat, "city": city, "age": 0})
	if city and w.settle_grid[i] == w.player:
		w.log_event("Пожар в городе! Жители тушат огонь")


static func update(w: World) -> void:
	_sparks(w)
	for k in range(w.fires.size() - 1, -1, -1):
		var f: Dictionary = w.fires[k]
		f["age"] = int(f["age"]) + 1
		var cell: Vector2i = f["pos"]
		var i := w.idx(cell.x, cell.y)
		var heat := float(f["heat"]) + (0.03 if f["city"] else 0.08)
		heat -= _rain(w, cell) - Calendar.heat(w, i)
		if f["city"]:
			heat -= _brigade(w, cell)
			_burn_city(w, cell, heat)
		elif w.has_settlement_near(cell, 2):
			heat -= 0.15
		elif heat > 1.0:
			_spread(w, cell, heat)
			if int(f["age"]) > 4:
				w.cut[i] = BURNT
				w.cut_list.append(i)
				w.mark(i)
				heat = 0.0
		f["heat"] = heat
		if heat <= 0.0 or (f["city"] and w.settle_grid[i] == -1):
			w.fires.remove_at(k)


static func _sparks(w: World) -> void:
	if w.rng.randf() < Balance.FIRE_SUMMER:
		var cell := Vector2i(w.rng.randi_range(1, World.W - 2), w.rng.randi_range(1, World.H - 2))
		var b := Biomes.of(w, w.idx(cell.x, cell.y))
		if Calendar.part(w.day) == Calendar.SUMMER and (Biomes.dry(b) or b == Biomes.TAIGA or b == Biomes.FOREST):
			ignite(w, cell, 0.4)
	for s in w.weather.storms:
		if w.rng.randf() < Balance.FIRE_LIGHTNING:
			ignite(w, Vector2i(Vector2(s["pos"]).round()) + Vector2i(w.rng.randi_range(-3, 3), w.rng.randi_range(-3, 3)), 0.5)


static func _rain(w: World, cell: Vector2i) -> float:
	if Fronts.covers(w, Vector2(cell) + Vector2(0.5, 0.5)) > 0.0:
		return 0.35
	for s in w.weather.storms:
		if Vector2(s["pos"]).distance_to(Vector2(cell)) < float(s["radius"]):
			return 0.35
	return 0.0


static func brigade_power(w: World, st: Settlement, p: People) -> float:
	var power := 0.04 + st.pop / 3000.0 + 0.05 * Buildings.level_of(st, "hospital") + 0.04 * Buildings.level_of(st, "workshop")
	if p.season == World.WINTER:
		power *= 1.5
	if water_near(w, st.pos) != Vector2i(-1, -1):
		power *= 1.3
	return power


static func water_near(w: World, at: Vector2i) -> Vector2i:
	for i in w.cells_in(Vector2(at) + Vector2(0.5, 0.5), 4.0):
		if w.terrain[i] == World.WATER:
			return Vector2i(i % World.W, i / World.W)
	return Vector2i(-1, -1)


static func _brigade(w: World, cell: Vector2i) -> float:
	var p := w.owner_of(cell)
	if p == null:
		return 0.0
	for st in p.settlements:
		if st.pos == cell:
			return brigade_power(w, st, p)
	return 0.0


static func _burn_city(w: World, cell: Vector2i, heat: float) -> void:
	var p := w.owner_of(cell)
	if p == null or heat <= 0.0:
		return
	for st in p.settlements:
		if st.pos == cell:
			st.dmg = minf(1.0, st.dmg + 0.002 * heat)
			st.pop = maxf(1.0, st.pop - 0.2 * heat)
			if (w.day + cell.x) % 9 == 0:
				_spread(w, cell, heat * 0.5)
			return


static func _spread(w: World, cell: Vector2i, heat: float) -> void:
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if w.rng.randf() < 0.06 * heat:
			ignite(w, cell + d, 0.3)


static func near(w: World, at: Vector2, r: float) -> int:
	var n := 0
	for f in w.fires:
		if Vector2(f["pos"]).distance_to(at) < r:
			n += 1
	return n
