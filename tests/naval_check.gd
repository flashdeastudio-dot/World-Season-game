class_name NavalCheck
extends CheckBase


func run() -> void:
	_water()
	_ships()
	_escort()
	_merge_and_quarry()
	_bridges()


func _coast(w: World) -> Vector2i:
	for i in World.N:
		var c := Vector2i(i % World.W, i / World.W)
		if w.terrain[i] != World.LAND or w.season[i] == World.VOID or w.settle_grid[i] != -1:
			continue
		var right := c + Vector2i(1, 0)
		var far := c + Vector2i(3, 0)
		if w.inside(far.x, far.y) and Naval.water(w, w.idx(right.x, right.y)) and Naval.water(w, w.idx(far.x, far.y)):
			if not Naval.ford(w, w.idx(right.x, right.y)):
				return c
	return Vector2i(-1, -1)


func _port_people(w: World) -> People:
	for p in w.peoples:
		for st in p.settlements:
			st.pop = maxf(st.pop, 80.0)
		if not Sea.ports(w, p).is_empty():
			return p
	return null


func _water() -> void:
	var w := fresh()
	var c := _coast(w)
	check(c.x >= 0, "the map has a coast with open water")
	if c.x < 0:
		return
	var me := w.peoples[w.player]
	me.era = 0
	var a := Army.make(Vector2(c) + Naval.HALF, Command.NO_TARGET, 50.0, "spear", 1.0)
	a.dest = Vector2(c) + Vector2(6.5, 0.5)
	a.ctrl = true
	me.armies = [a]
	for t in 20:
		me._update_armies(w)
	check(not a.boat and not Naval.water(w, w.idx(int(a.pos.x), int(a.pos.y))), "an army without ships does not walk on water")
	check(not Naval.road_clear(w, Vector2(c) + Naval.HALF, Vector2(c) + Vector2(4.5, 0.5)), "carts do not drive over water")


func _ships() -> void:
	var w := fresh()
	var p := _port_people(w)
	check(p != null, "some people has a port")
	if p == null:
		return
	p.era = 1
	var port: Settlement = Sea.ports(w, p)[0]
	var a := Army.make(Vector2(port.pos) + Naval.HALF, Command.NO_TARGET, 50.0, "spear", 1.0)
	var hb := Sea.harbor_of(w, port)
	check(Naval.blocked(w, p, a, Vector2(hb) + Vector2(0.5, 0.5)) and a.boat and a.ship == "ladya", "an army boards ships at a port")
	check(Naval.water(w, w.idx(int(a.pos.x), int(a.pos.y))), "boarded troops are on the water")
	var c := _coast(w)
	if c.x < 0:
		return
	var b := Army.make(Vector2(c) + Naval.HALF, Command.NO_TARGET, 50.0, "spear", 1.0)
	b.dest = Vector2(c) + Vector2(30.5, 0.5)
	w.plus.piers.clear()
	var far_from_docks := true
	for land: int in Naval.docks(w, p):
		if Naval.center(land).distance_to(b.pos) < 60.0:
			far_from_docks = false
	if far_from_docks:
		Naval.blocked(w, p, b, b.dest)
		check(w.plus.piers.size() == 1 and b.frozen > 0, "an army far from a port builds a pier")
		b.frozen = 0
		Naval.blocked(w, p, b, b.dest)
		check(b.boat, "the army sails from its pier")
	var copy := World.new()
	copy.from_dict(w.to_dict())
	check(copy.plus.piers.size() == w.plus.piers.size(), "piers survive a save")


func _escort() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	var foe := w.peoples[(w.player + 1) % 4]
	w.declare_war(me.season, foe.season)
	var c := _coast(w)
	if c.x < 0:
		return
	var at := Vector2(c) + Vector2(2.5, 0.5)
	var a := Army.make(at, Command.NO_TARGET, 100.0, "spear", 1.0)
	a.boat = true
	a.ship = "ladya"
	me.armies = [a]
	var sea := w.plus.sea
	sea.ships = [{"id": 1, "k": "war", "o": foe.season, "pos": at, "goal": at, "hp": 3}]
	sea._boats(w)
	check(a.size < 100.0, "troops at sea are easy prey")
	var hurt := a.size
	sea.ships.append({"id": 2, "k": "war", "o": me.season, "pos": at, "goal": at, "hp": 3})
	sea._boats(w)
	check(is_equal_approx(a.size, hurt), "an escort shields the transports")
	var b := Army.make(at, Command.NO_TARGET, 100.0, "spear", 1.0)
	b.boat = true
	b.ship = "landing"
	sea.ships = [sea.ships[0]]
	me.armies = [b]
	sea._boats(w)
	check(100.0 - b.size < 100.0 - hurt, "landing ships take less harm than boats")


func _merge_and_quarry() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	var st := me.settlements[0]
	st.pop = 60.0
	var n := me.settlements.size()
	var spot := Vector2i(-1, -1)
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var c := st.pos + Vector2i(dx, dy)
			if spot.x < 0 and (dx != 0 or dy != 0) and w.inside(c.x, c.y) and w.terrain[w.idx(c.x, c.y)] == World.LAND and w.settle_grid[w.idx(c.x, c.y)] == -1:
				spot = c
	check(not w.can_settle(spot), "no new city right next to another")
	w.add_settlement(me, spot, 40.0)
	var pop := st.pop + 40.0
	w.day = Balance.MERGE_EVERY + 3
	Merge.update(w)
	check(me.settlements.size() == n and is_equal_approx(me.settlements[0].pop, minf(me.pop_cap(), pop)), "touching cities grow into one")
	var m := -1
	for i in World.N:
		if w.terrain[i] == World.MOUNTAIN:
			m = i
			break
	w.cut[m] = Timber.QUARRY
	var side := MapGen.around(m)[0]
	check(Timber.pit_next(w, side), "a new quarry cell joins the pit next to it")


func _bridges() -> void:
	var w := fresh()
	var c := _coast(w)
	if c.x < 0:
		return
	var a := Vector2(c) + Naval.HALF
	var b := Vector2(c) + Vector2(1.5, 0.5)
	check(not Naval.road_clear(w, a, b), "water blocks the road")
	w.plus.bridges[w.idx(c.x + 1, c.y)] = 0
	check(Naval.road_clear(w, a, b) and Naval.walkable(w, w.idx(c.x + 1, c.y)), "a bridge carries the road")
	var copy := World.new()
	copy.from_dict(w.to_dict())
	check(copy.plus.bridges.has(w.idx(c.x + 1, c.y)), "bridges survive a save")
	check(Naval.wreck(w, a, 3.0, 1.0) >= 1 and w.plus.bridges.is_empty(), "a storm can wreck a bridge")
