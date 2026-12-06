class_name WarCheck
extends CheckBase


func run() -> void:
	_mass()
	_hold_land()
	_fire()
	_supply()
	_pocket()
	_walls()
	_weary()
	_migrants()
	_nuke()
	_no_swarms()
	_small_moves()
	_station()
	_contact()
	_settlers()


func _pair(w: World) -> Array:
	var me := w.peoples[World.SPRING]
	var foe := w.peoples[World.SUMMER]
	w.set_war(me.season, foe.season, true)
	return [me, foe]


func _mass() -> void:
	var w := fresh()
	var pf := _pair(w)
	var me: People = pf[0]
	me.stance = "mass"
	var front: Array = Strategy._front(w, me)
	check(not front.is_empty(), "a front city faces the enemy")
	var st: Settlement = front[0]
	var c := Vector2(st.pos) + Vector2(0.5, 0.5)
	var a := Army.make(c, Command.NO_TARGET, 20.0, "spear", 1.0)
	me.armies.append(a)
	Strategy.on_raise(w, me, a)
	check(a.hold and a.target == Command.NO_TARGET and a.dest.distance_to(c) < 0.1, "mass stance gathers at the front city")
	Strategy._strike(w, me)
	check(a.hold, "a small band waits for more troops")
	a.size = 5000.0
	Strategy._strike(w, me)
	check(not a.hold and a.target == (front[2] as Settlement).pos, "a big band marches on the enemy city")


func _hold_land() -> void:
	var w := fresh()
	var pf := _pair(w)
	var me: People = pf[0]
	check(Strategy.set_stance(w, me, "land") and not Strategy.set_stance(w, me, "nope"), "stances switch")
	var a := Army.make(Vector2(me.settlements[0].pos) + Vector2(0.5, 0.5), Command.NO_TARGET, 150.0, "spear", 1.0)
	me.armies.append(a)
	Strategy.on_raise(w, me, a)
	check(a.target == Command.NO_TARGET and a.hold, "land defence never marches on foreign cities")
	Strategy.set_stance(w, me, "free")
	check(not a.hold and a.target != Command.NO_TARGET, "free stance releases held troops")
	Strategy.set_stance(w, me, "cities")
	check(a.hold and a.target == Command.NO_TARGET and a.dest.distance_to(Tactics._home(me, a.pos)) < 0.1, "city defence calls marching troops home")


func _fire() -> void:
	var w := fresh()
	var pf := _pair(w)
	var me: People = pf[0]
	var foe: People = pf[1]
	var st: Settlement = me.settlements[0]
	var e := Army.make(Vector2(st.pos) + Vector2(1.5, 0.5), Command.NO_TARGET, 50.0, "spear", 1.0)
	foe.armies.append(e)
	w.set_season(w.idx(st.pos.x + 1, st.pos.y), me.season, 1.0)
	Strategy._fire(w, me)
	check(e.size == 50.0, "no artillery, no fire")
	me.techs["palisade"] = true
	me.techs["ballista"] = true
	Strategy._fire(w, me)
	check(e.size == 50.0, "no guns on the walls, no fire")
	st.b["walls"] = 1
	Strategy._fire(w, me)
	check(e.size < 50.0, "cities shell enemies on their land")
	check(Strategy.siege(me) > 1.1 and Strategy.forts(me) > 1.1, "artillery helps sieges and walls")


func _supply() -> void:
	var w := fresh()
	var me := w.peoples[World.SPRING]
	var far := Vector2i(-1, -1)
	var lands := Strategy._lands(w)
	var home := lands[w.idx(me.settlements[0].pos.x, me.settlements[0].pos.y)]
	for i in WorldCore.N:
		if far.x < 0 and w.terrain[i] == WorldCore.LAND and lands[i] != home and w.season[i] == WorldCore.NONE:
			var c := Vector2i(i % WorldCore.W, i / WorldCore.W)
			if Strategy._coast_cell(w, c).x < 0:
				far = c
	if far.x < 0:
		check(true, "no island to test supply")
		return
	var a := Army.make(Vector2(far) + Vector2(0.5, 0.5), Command.NO_TARGET, 100.0, "spear", 1.0)
	a.ctrl = true
	me.armies.append(a)
	me.gold = 0.0
	Strategy._supply(w, me)
	check(a.size < 100.0, "an army without supply wastes away")


func _pocket() -> void:
	var w := fresh()
	var pf := _pair(w)
	var me: People = pf[0]
	var foe: People = pf[1]
	var st: Settlement = me.settlements[0]
	var c := Vector2(st.pos) + Vector2(0.5, 0.5)
	for i in w.cells_in(c, 6.5):
		if (Vector2(i % WorldCore.W, i / WorldCore.W) + Vector2(0.5, 0.5)).distance_to(c) >= 3.5:
			w.set_season(i, foe.season, 1.0)
	check(Strategy.encircled(w, me, st), "a city ringed by enemy land is encircled")
	var a := Army.make(c, Command.NO_TARGET, 100.0, "spear", 1.0)
	a.ctrl = true
	me.armies.append(a)
	me.faith = 50.0
	Strategy._pockets(w, me)
	check(a.size < 100.0 and a.size > 0.0, "encircled troops weaken")


func _walls() -> void:
	var w := fresh()
	var me := w.peoples[World.SPRING]
	var st: Settlement = me.settlements[0]
	check(is_equal_approx(CitySiege.wall_mult(st), 2.0), "a garrison fights twice as hard in a city")
	st.b["walls"] = 1
	check(is_equal_approx(CitySiege.wall_mult(st), 3.0), "walls make it three times")
	st.b["walls"] = 2
	check(is_equal_approx(CitySiege.wall_mult(st), 4.5), "better walls add half again")
	var a := Army.make(Vector2(st.pos), Command.NO_TARGET, 50.0, "spear", 1.0)
	var foe := w.peoples[World.SUMMER]
	check(not CitySiege.can_siege(foe, a), "spears cannot besiege")
	foe.techs["palisade"] = true
	check(CitySiege.can_siege(foe, a), "artillery allows a siege")


func _weary() -> void:
	var w := fresh()
	var pf := _pair(w)
	var me: People = pf[0]
	var foe: People = pf[1]
	check(WarWeary.peace_block(w, me.season, foe.season) != "", "no peace right after a war starts")
	for d in 30:
		WarWeary.update(w, me)
	check(me.weary > 1.0, "war wears a people down")
	WarWeary.made_peace(w, me.season, foe.season)
	check(WarWeary.war_block(w, me.season, foe.season) != "", "no new war right after peace")


func _migrants() -> void:
	var w := fresh()
	var me := w.peoples[World.SPRING]
	me.techs["caravans"] = true
	if me.settlements.size() < 2:
		return
	me.settlements[0].pop = 300.0
	me.settlements[1].pop = 10.0
	var before := w.caravans.size()
	var sent := Migrants.send(w, me)
	check(not sent or (w.caravans.size() == before + 1 and float(w.caravans[-1]["m"]) > 0.0), "settlers go to a small town")


func _nuke() -> void:
	var w := fresh()
	var at := Vector2(-1, -1)
	for i in WorldCore.N:
		var c := Vector2(i % WorldCore.W, i / WorldCore.W) + Vector2(0.5, 0.5)
		if at.x < 0 and w.terrain[i] == WorldCore.LAND and w.settlements_near(c, 12.0).is_empty() and c.x > 20 and c.x < WorldCore.W - 20:
			at = c
	Nukes.detonate(w, 0, at)
	check(Blast.toxic(w, at) and not w.can_settle(Vector2i(at.floor())), "scorched ground cannot be settled")
	var from := at + Vector2(-14, 0)
	var way := Blast.detour(w, from, at + Vector2(14, 0))
	check(way.distance_to(at) > Balance.NUKE_RADIUS, "armies walk around the scorched land")
	w.day += Blast.TOXIC_DAYS + 30
	w.day = (w.day / 30) * 30
	Blast.update(w)
	check(not Blast.toxic(w, at), "the land heals after five years")


func _no_swarms() -> void:
	var w := fresh()
	var pf := _pair(w)
	var me: People = pf[0]
	var foe: People = pf[1]
	me.stance = "free"
	var tiny := Army.make(Vector2(me.settlements[0].pos) + Vector2(0.5, 0.5), foe.settlements[0].pos, 30.0, "spear", 1.0)
	me.armies.append(tiny)
	Strategy._enforce(w, me)
	check(tiny.target == Command.NO_TARGET and tiny.hold, "a small band never marches on a city")
	me.stance = "mass"
	var front: Array = Strategy._front(w, me)
	var c := Vector2((front[0] as Settlement).pos) + Vector2(0.5, 0.5)
	me.armies.clear()
	for k in 5:
		var a := Army.make(c, Command.NO_TARGET, 60.0, "spear", 1.0)
		a.hold = true
		a.post = true
		me.armies.append(a)
	(front[2] as Settlement).pop = 10.0
	Strategy._strike(w, me)
	check(me.armies.size() == 1 and me.armies[0].size >= 300.0 and me.armies[0].target != Command.NO_TARGET, "a gathered band marches as one division")


func _small_moves() -> void:
	var w := fresh()
	var me := w.peoples[World.SPRING]
	if me.settlements.size() < 2:
		return
	var home := Vector2(me.settlements[0].pos) + Vector2(0.5, 0.5)
	var other := Vector2(me.settlements[1].pos) + Vector2(0.5, 0.5)
	var a := Army.make(home, Command.NO_TARGET, 30.0, "spear", 1.0)
	check(CitySiege.move_block(me, a, other) != "", "under 500 men a band stays in its city")
	a.size = 70.0
	check(CitySiege.move_block(me, a, other) == "" and CitySiege.move_block(me, a, home + Vector2(5, 0)) != "", "500 to 1000 men march only between own cities")
	a.pos = home + Vector2(4, 0)
	a.size = 20.0
	check(CitySiege.move_block(me, a, home) == "", "a band in the field may always go home")
	a.size = 120.0
	check(CitySiege.move_block(me, a, home + Vector2(9, 3)) == "", "a division goes anywhere")


func _station() -> void:
	var w := fresh()
	var st: OrbitStation = w.plus.station
	for s in 4:
		for id: String in ["orbital", "lasers", "moonbase"]:
			w.peoples[s].techs[id] = true
		w.peoples[s].gold = 50000.0
	check(st.found(w, 0, Vector2i.ZERO) and st.has(0) and not st.has(1), "each people builds its own station")
	check(st.block(w, 0, 5, 2) != "", "a lab needs a node to dock to")
	check(st.place(w, 0, 2, 1) == "" and st.block(w, 0, 5, 2).begins_with("окно запуска"), "one module per launch window")
	check(OrbitStation.years(w.peoples[0]) == 10, "a launch window opens every ten years at first")
	w.peoples[0].techs["space_elevator"] = true
	check(OrbitStation.years(w.peoples[0]) == 5, "the space elevator brings it to five")
	w.peoples[0].techs["massdriver"] = true
	check(OrbitStation.years(w.peoples[0]) == 2, "the mass driver brings it to two")
	st.launch.fill(0)
	check(st.place(w, 0, 5, 2) == "", "node then lab dock along the spine")
	st.launch.fill(0)
	check(st.block(w, 0, 4, 1) != "" and st.place(w, 0, 4, 16) == "", "solar wings go only on the truss")
	st.launch.fill(0)
	var gun := st.place(w, 0, 7, 14)
	st.launch.fill(0)
	check(gun == "" and st.place(w, 0, 7, 15) == "", "turrets on truss mounts")
	check(not st.dismantle(w, 0, 2), "a module with others docked to it stays")
	st.found(w, 1, Vector2i.ZERO)
	st.launch.fill(0)
	st.place(w, 1, 2, 1)
	check(st.attack_block(w, 0, 1, 1) == "нужна война", "station attacks need a war")
	w.set_war(0, 1, true)
	var before := int(st.stats[1].get("blocks", 0))
	st.hp[1 * OrbitStation.N + 1] = 1.0
	check(st.attack(w, 0, 1, 1) == "" and st.attack_block(w, 0, 1, 0) != "", "turrets cool down after a strike")
	check(st.at(1, 1) == 0 or int(st.stats[1].get("blocks", 0)) <= before, "a strike breaks a module")
	st.launch.fill(0)
	st.place(w, 0, 2, 3)
	st.launch.fill(0)
	st.place(w, 0, 3, 5)
	st.hit(w, 0, 2, 9999.0, 1)
	check(st.at(0, 2) == 0 and st.at(0, 3) == 0 and st.at(0, 5) == 0 and st.at(0, 16) == 0, "a broken module tears off what was docked to it")
	var old := OrbitStation.new()
	old.from_dict({"own": [], "kind": [], "hp": [], "loose": [], "cores": [5, -1, -1, 9]})
	check(old.has(0) and old.has(3) and not old.has(1), "old saves keep their station cores")


func _contact() -> void:
	var w := World.new()
	w.player = World.WINTER
	w.generate(4242)
	check(not Contact.met(w, 0, 2) and DiplomacyActions.block(w, 0, "war") != "", "peoples do not know each other at first")
	var a := w.peoples[0]
	var b := w.peoples[2]
	b.settlements[0].pos = a.settlements[0].pos + Vector2i(6, 0)
	w.day = Contact.EVERY
	Contact.update(w)
	check(Contact.met(w, 0, 2), "close cities make peoples meet")


func _settlers() -> void:
	var w := fresh()
	var me := w.peoples[World.SPRING]
	var st: Settlement = me.settlements[0]
	st.pop = 200.0
	var spot := Vector2i(-1, -1)
	for r in range(5, 9):
		for k in 16:
			var c := st.pos + Vector2i((Vector2.from_angle(k * TAU / 16.0) * r).round())
			if spot.x < 0 and w.can_settle(c) and Roads.linked(w, st.pos, c):
				spot = c
	if spot.x < 0:
		return
	var n := me.settlements.size()
	check(Migrants.found(w, me, spot, 30.0, st) and me.settlements.size() == n, "a new town waits for its settlers")
	for d in 60:
		Realm._caravans(w)
	check(me.settlements.size() == n + 1, "the settlers arrive and the town rises")
