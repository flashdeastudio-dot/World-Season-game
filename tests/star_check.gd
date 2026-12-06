class_name StarCheck
extends CheckBase


func run() -> void:
	_siege()
	_planets()
	_rally()
	_core()
	_craters()


func _guarded(g: Galaxy, skip: int) -> int:
	for i in g.systems.size():
		if i != Galaxy.CORE and i != skip and int(g.systems[i]["owner"]) == Galaxy.GUARDS:
			return i
	return -1


func _fleet(g: Galaxy, s: int, kind: String, at: int, power: float) -> void:
	g.fleets.append({"owner": s, "kind": kind, "at": at, "path": [], "leg": 0.0, "power": power})


func _siege() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	var g := w.galaxy
	var target := _guarded(g, -1)
	check(target >= 0, "the galaxy has guarded systems")
	if target < 0:
		return
	var full := g.defense_of(w, target)
	for k in 5:
		_fleet(g, me.season, "battleship", target, full * 0.3)
	Siege.fight(w, g, me.season, target)
	check(int(g.systems[target].get("orbit", -1)) == me.season, "many fleets in orbit fight together and win the orbit")
	check(int(g.systems[target]["owner"]) == Galaxy.GUARDS, "winning the orbit does not take the planets")
	check(Siege.left(w, g, target) <= 0.0, "a won orbit has no defence left")
	_fleet(g, me.season, "troops", target, Landing.garrison(w, g, target) * 2.0)
	Landing.update(w, g)
	check(int(g.systems[target]["owner"]) == me.season, "troops land and take the system once the orbit is held")
	var t2 := _guarded(g, target)
	if t2 < 0:
		return
	_fleet(g, me.season, "troops", t2, 1e6)
	check(not Landing.land(w, g, me.season, t2) and int(g.systems[t2]["owner"]) == Galaxy.GUARDS, "troops cannot land while the orbit is not held")
	var weak := g.defense_of(w, t2) * 0.4
	_fleet(g, me.season, "war", t2, weak)
	Siege.fight(w, g, me.season, t2)
	check(Siege.left(w, g, t2) < g.defense_of(w, t2), "a lost battle still wears the defence down")


func _planets() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	var g := w.galaxy
	var target := _guarded(g, -1)
	if target < 0:
		return
	var sys := g.systems[target]
	sys["orbit"] = me.season
	sys["worn"] = g.defense_of(w, target)
	_fleet(g, me.season, "battleship", target, 1e5)
	Landing.update(w, g)
	check(Siege.left(w, g, target) > 0.0, "planets that are not taken launch new ships")
	var before := Landing.garrison(w, g, target)
	_fleet(g, me.season, "bomber", target, 2000.0)
	Landing.update(w, g)
	check(Landing.garrison(w, g, target) < before, "bombers wear the planet garrison down")
	var home := 0
	sys = g.systems[home]
	sys["owner"] = me.season
	var plain := g.defense_of(w, home)
	me.gold = 1e6
	check(Landing.fort_up(w, g, me, home), "a station can be upgraded")
	check(g.defense_of(w, home) > plain, "a stronger station raises the orbit defence")
	check(Landing.fort(g.systems[target]) >= 1, "guards keep a station of their own")


func _rally() -> void:
	var w := fresh()
	var g := w.galaxy
	var other := (w.player + 1) % 4
	var i := _guarded(g, -1)
	var j := g.neighbors(i)[0] if i >= 0 else -1
	if j < 0 or j == Galaxy.CORE:
		return
	g.systems[i]["owner"] = other
	g.systems[j]["owner"] = other
	_fleet(g, other, "war", j, 300.0)
	_fleet(g, w.player, "battleship", i, 50.0)
	Landing.rally(w, g, i)
	var f: Dictionary = g.fleets[-2]
	check(not f["path"].is_empty() and int(f["path"][-1]) == i, "a besieged owner pulls its fleets to the system under attack")


func _core() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	var g := w.galaxy
	me.techs["warp"] = true
	me.techs["mars_ship"] = true
	me.techs["hyperlanes"] = true
	me.era = 8
	me.settlements[0].b["spaceport"] = 1
	me.gold = 1e6
	check(g.send_block(w, me, "war", Galaxy.CORE).contains("Путь"), "the galactic core needs its technology")
	me.stars = Balance.CORE_STARS - 1
	check(not TechTree.available(me, "core_path"), "the core technology needs twenty held systems")
	me.stars = Balance.CORE_STARS
	check(TechTree.available(me, "core_path"), "twenty held systems open the core technology")
	var far := g.systems.size() - 1
	check(not g.path(0, far, false).has(Galaxy.CORE), "routes go around the core without the technology")
	g.systems[5]["owner"] = me.season
	g.systems[5]["orbit"] = (me.season + 1) % 4
	g.sync(w)
	check(me.stars == 0, "a system with an enemy over its orbit is not fully held")


func _craters() -> void:
	var w := fresh()
	var at := Vector2(-1, -1)
	for i in World.N:
		if at.x < 0 and w.terrain[i] == World.LAND and w.settle_grid[i] == -1 and w.season[i] != World.VOID:
			at = Vector2(i % World.W, i / World.W) + Vector2(0.5, 0.5)
	var cell := Vector2i(at.floor())
	Blast.strike(w, "impact", at, 3.0)
	check(w.plus.craters.size() == 1, "a meteor leaves a crater")
	check(Blast.scarred(w, cell) and not w.can_settle(cell), "nobody builds a city inside a fresh crater")
	Blast.strike(w, "shell", at, 1.0)
	check(w.plus.craters.size() == 1, "a field shell leaves no crater")
	var copy := World.new()
	copy.from_dict(w.to_dict())
	check(copy.plus.craters.size() == 1, "craters survive a save")
	w.day = Balance.CRATER_DAYS + 60
	Blast.update(w)
	check(w.plus.craters.is_empty(), "old craters fade away")
