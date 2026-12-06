class_name EpicCheck
extends CheckBase


func run() -> void:
	_doctrines()
	_damage()
	_giants()
	_aliens()
	_galaxy()
	_bombard()
	_art()
	_timber()
	_races()
	_actions()


func _doctrines() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	for id: String in ["writing", "bronze", "agriculture", "masonry"]:
		me.techs[id] = true
	check(TechTree.available(me, "humanism") and TechTree.available(me, "iron_will"), "both paths open at first")
	me.research = "humanism"
	me.progress = 1e6
	TechTree.update(w, me, 0.0)
	check(me.techs.has("humanism") and TechTree.closed(me, "iron_will") and not TechTree.available(me, "iron_will"), "a doctrine closes its rival forever")
	check(w.scenes.has("doctrine"), "a doctrine plays its scene")


func _damage() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	var st: Settlement = me.settlements[0]
	Buildings.damage(w, st, 0.6)
	check(st.dmg >= 0.6, "cities take damage")
	Buildings.repair(st)
	check(st.dmg < 0.6, "cities rebuild")
	st.b["qshield"] = 1
	st.qs = 1.0
	var dmg: float = st.dmg
	check(Buildings.damage(w, st, 0.5) < 1.0 and st.dmg == dmg, "a quantum shield absorbs the hit")


func _giants() -> void:
	var w := fresh()
	w.peoples[w.player].era = 2
	w.threats.next_giants = w.day
	w.threats.update(w)
	check(not w.threats.giants.is_empty() and w.scenes.has("giants"), "giants come down from the mountains")
	var g: Dictionary = w.threats.giants[0]
	var owner := w.owner_of(g["target"])
	var st := w.settlement_at(g["target"])
	var pop: float = st.pop
	g["pos"] = Vector2(g["target"]) + Vector2(0.5, 0.5)
	w.threats.update(w)
	check(st.pop < pop or owner.settlements.find(st) < 0, "a giant smashes a city")
	var p := w.peoples[World.SPRING]
	p.armies.append(
		Army.from_dict({"pos": Vector2(w.threats.giants[0]["pos"]), "target": Command.NO_TARGET, "size": 5000.0, "wait": 0, "frozen": 0, "kind": "tank"})
	)
	var n := w.threats.giants.size()
	for t in 60:
		w.threats._brawl(w, w.threats.giants)
	check(w.threats.giants.size() < n, "armies slay giants")
	w.threats.next_giants = w.day
	w.threats.update(w)
	var tired: Dictionary = w.threats.giants[0]
	check(float(tired["hp"]) < float(tired["max"]) * 1.01 and tired.has("home"), "giants remember their mountain")
	tired["rage"] = 0
	tired["pos"] = Vector2(tired["home"]) + Vector2(6.5, 0.5)
	w.threats.update(w)
	check(bool(tired.get("going", false)) and tired["target"] == tired["home"], "a tired giant walks home")
	tired["pos"] = Vector2(tired["home"]) + Vector2(0.5, 0.5)
	var left := w.threats.giants.size()
	w.threats.update(w)
	check(w.threats.giants.size() < left and not w.threats.giants.has(tired), "a giant at home turns to stone")


func _aliens() -> void:
	var w := fresh()
	w.peoples[0].era = Balance.INVASION_ERA
	w.threats.next_invasion = w.day
	w.threats.update(w)
	check(not w.threats.camps.is_empty() and w.scenes.has("aliens"), "aliens land")
	var camp: Dictionary = w.threats.camps[0]
	var cell: Vector2i = camp["pos"]
	var me := w.peoples[w.player]
	var a := Army.from_dict({"pos": Vector2(cell) + Vector2(0.5, 0.5), "target": cell, "size": 1e5, "wait": 0, "frozen": 0, "kind": "tank"})
	check(w.threats.attack_camp(w, me, a), "armies storm a camp")
	check(w.threats.camp_at(cell) < 0, "a stormed camp falls")
	var raider := {"pos": Vector2(me.settlements[0].pos) + Vector2(0.5, 0.5), "target": me.settlements[0].pos, "hp": 1e6, "max": 1e6}
	w.threats.raiders.append(raider)
	var cities := me.settlements.size()
	w.threats._walk(w, w.threats.raiders, 0.1, false)
	check(me.settlements.size() == cities and w.threats.camps.size() <= 2, "raiders raze a town but do not take it or spread")


func _galaxy() -> void:
	var w := fresh()
	var g := w.galaxy
	check(g.systems.size() >= 30 and g.systems[1]["owner"] == Galaxy.GUARDS, "a galaxy with a guarded core")
	check(not g.path(0, 1).is_empty(), "every system is reachable")
	var me := w.peoples[w.player]
	check(g.send_block(w, me, "scout", 0) != "", "stars need warp")
	me.techs["warp"] = true
	me.era = 7
	me.settlements[0].b["spaceport"] = 1
	me.gold = 1e6
	check(g.send(w, me, "scout", 0), "scout launched")
	for t in 400:
		g.update(w)
	var seen := 0
	for i in g.systems.size():
		if g.explored(i, me.season):
			seen += 1
	check(seen > 5, "the scout explores systems")
	var free := 0 if g.send_block(w, me, "colony", 0) == "" else -1
	check(free >= 0 and g.send(w, me, "colony", free), "colony ship sent")
	check(g.owned(me.season) >= 1 and me.stars >= 1 and Galaxy.mult(me, "gold") > 1.0, "a colonised system pays")
	me.techs["core_path"] = true
	for k in 12:
		g.fleets.append({"owner": me.season, "kind": "war", "at": 0, "path": g.path(0, 1), "leg": 0.0, "power": 1e5})
	g.fleets.append({"owner": me.season, "kind": "troops", "at": 0, "path": g.path(0, 1), "leg": 0.0, "power": 1e5})
	for t in 800:
		w.day += 1
		g.update(w)
		if g.ended:
			break
	check(g.ended and int(g.systems[1]["owner"]) == me.season and w.scenes.has("ending"), "taking the core ends the story")
	var copy := World.new()
	copy.from_dict(w.to_dict())
	check(copy.galaxy.systems.size() == g.systems.size() and copy.peoples[me.season].stars == me.stars, "the galaxy survives a save")


func _bombard() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	var enemy := w.peoples[World.SPRING]
	me.orbit = {"station": 1, "hangar": 2}
	me.fleet["ships"] = 8
	w.declare_war(me.season, enemy.season)
	check(Fleet.order_block(w, me, "bombard", enemy.season) != "", "bombardment needs the doctrine")
	me.techs["orbital_bombard"] = true
	var big := Fleet._biggest(enemy)
	var pop: float = big["pop"]
	Fleet._bombard(w, me, enemy)
	check(float(big["pop"]) < pop, "orbital bombardment hits a city")
	var armies := me.armies.size()
	check(Fleet.drop(w, me, enemy.season) and me.armies.size() == armies + 1, "an orbital landing drops an army")


func _art() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	var st: Settlement = me.settlements[0]
	st.pop = 900.0
	me.era = 6
	st.b = {"walls": 2, "temple": 1, "market": 2, "spaceport": 1, "university": 1}
	var img := CityArt.render(me, st, true)
	check(img.get_width() == CityArt.size_of(4).x and not img.is_invisible(), "a megapolis gets a big pixel portrait")
	Global.set_auto_events(w, true)
	check(w.auto_choices and Global.auto_events, "the advisor can take over events")
	Global.set_auto_events(w, false)


func _timber() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	check(not w.awake() and w.void_spread.creatures.is_empty(), "the void sleeps before kingdoms")
	var wood := me.wood
	for t in 30:
		w.tick()
	check(me.wood != wood and not w.cut_list.is_empty(), "cities cut forests for wood")
	var st: Settlement = me.settlements[0]
	me.gold = 1e5
	me.techs["agriculture"] = true
	st.b = {}
	me.wood = 0.0
	check(Buildings.block_reason(me, st, "farm").begins_with("дерево"), "buildings need wood")
	me.wood = 1e4
	me.stone = 1e4
	check(Buildings.build(w, me, st, "farm") and me.wood < 1e4, "building spends wood")
	me.era = 1
	check(not w.awake(), "the void sleeps through the kingdoms")
	me.era = 2
	check(w.awake(), "the void wakes with industry")


func _races() -> void:
	var w := fresh()
	var g := w.galaxy
	check(g.races.size() == 6 and g.systems.size() >= 50, "a big galaxy with six races")
	var home := int(g.races[0]["home"])
	check(StarRaces.is_race(int(g.systems[home]["owner"])), "races own their home systems")
	var me := w.peoples[w.player]
	StarRaces.meet(w, g, home, me.season)
	var r := 0
	for k in g.races.size():
		if g.races[k]["trait"] == "peaceful":
			r = k
	g.races[r]["met"][me.season] = true
	me.gold = 1e5
	check(StarRaces.pact(w, g, r, me.season) and me.star_pacts == 1 and Galaxy.mult(me, "gold") > 1.0, "a star pact pays")
	me.techs["warp"] = true
	me.era = 7
	me.settlements[0].b["spaceport"] = 1
	check(g.send(w, me, "scout", 0), "scout for orders")
	var k2: int = g.mine(me.season)[0]
	check(g.order(w, me.season, k2, 5) and not g.fleets[k2]["path"].is_empty(), "a fleet takes a manual order")


func _actions() -> void:
	var w := fresh()
	var me := w.peoples[World.SPRING]
	w.humans = [w.player, World.SPRING]
	check(w.is_human(World.SPRING) and not me.auto(w) or w.advisor, "other humans are not bots")
	me.research = ""
	check(Actions.run(w, World.SPRING, "research", ["writing"]) and (me.research == "writing" or me.queue.back() == "writing"), "actions run for any seat")
	check(w.player == World.WINTER, "actions restore the local player")
