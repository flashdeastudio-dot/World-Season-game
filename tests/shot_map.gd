class_name ShotMap
extends RefCounted


static func biome_shot(main: Node, s: int, part: int, z: float) -> void:
	main.hud.title.visible = false
	main.hud.drawer.toggle("")
	var w: World = main.world
	w.choices.flags["tut"] = 99
	w.day = (w.day / Calendar.CYCLE) * Calendar.CYCLE + part * Calendar.PART + 20
	main._map_changed()
	var p: People = w.peoples[s]
	var k := p.capital_index()
	if z < 1.5 or k < 0:
		main.cam.focus_cell(Vector2(w.W * 0.5, w.H * 0.5), z)
	else:
		main.cam.focus_cell(Vector2(p.settlements[k].pos) + Vector2(4.5, 2.5), z)


static func sea_shot(main: Node, z: float) -> void:
	main.hud.title.visible = false
	main.hud.handbook.visible = false
	main.hud.extra.book.visible = false
	main.hud.drawer.toggle("")
	var w: World = main.world
	var best := Vector2(w.W * 0.5, w.H * 0.5)
	var near := 0
	for s in w.plus.sea.ships:
		var count := 0
		for o in w.plus.sea.ships:
			if Vector2(o["pos"]).distance_to(s["pos"]) < 12.0:
				count += 1
		if count > near:
			near = count
			best = Vector2(s["pos"])
	main.cam.focus_cell(best, z)


static func tab_shot(main: Node, id: String) -> void:
	main.hud.extra.book.visible = false
	main.hud.drawer.toggle("")
	main.hud.open_tab(id)
	main.hud.drawer.refresh(true)


static func book_shot(main: Node) -> void:
	main.hud.drawer.toggle("")
	main.hud.extra.toggle_book(main.hud)


static func english(main: Node) -> void:
	Global.gfx["lang"] = "en"
	var w: World = main.world
	var me: People = w.peoples[w.player]
	var k := me.capital_index()
	main.control.select_city(me.settlements[k])
	main.cam.focus_cell(Vector2(me.settlements[k].pos) + Vector2(0.5, 0.5), 2.4)
	main.hud.open_tab("goals")
	main._map_changed()
	Lang.apply()


static func title(main: Node) -> void:
	Global.gfx["lang"] = "ru"
	main.hud.drawer.toggle("")
	main.hud.title.open(true)


static func fresh_start(main: Node, days: int) -> void:
	Global.bench = false
	main.hud.title.visible = false
	main._new_world({})
	main.world.auto_research = false
	main.world.auto_choices = false
	main._on_season_chosen(3)
	main.hud.overlay.visible = false
	for t in days:
		main.world.tick()
	main._map_changed()


static func intro(main: Node, t: float) -> void:
	main.hud.title.visible = false
	main.hud.cutscene.play("intro", main.world.player)
	main.hud.cutscene.time = t


static func hosp(main: Node, at: float) -> void:
	main.hud.cutscene.visible = false
	var h: Hospital = main.hud.hospital
	if not h.visible:
		h.open(main.world)
	h.opened = [true, true]
	h.have = {"key": true, "cat": true}
	h.found = {"fish": true, "tv": true}
	h.x = at
	h.cam = clampf(at - 160.0, 0.0, Hospital.LEVEL - 320.0)
	h.said_ttl = 0.0


static func hud(main: Node, people: bool, city: bool) -> void:
	main.hud.title.visible = false
	main.hud.hospital.visible = false
	main.hud.cutscene.visible = false
	main.hud.drawer.toggle("")
	var w: World = main.world
	w.choices.flags["tut"] = 99
	if (main.control.mode == "people") != people:
		main.hud.toggle_mode()
	var me: People = w.peoples[w.player]
	var k := me.capital_index()
	if city:
		main.control.select_city(me.settlements[k])
	else:
		main.control.clear()
	main.cam.focus_cell(Vector2(me.settlements[k].pos) + Vector2(0.5, 0.5), 2.0)
	main._map_changed()


static func storm(main: Node) -> void:
	main.hud.toggle_tech()
	var w: World = main.world
	var me: People = w.peoples[w.player]
	var cap: Vector2i = me.settlements[me.capital_index()].pos
	w.weather.storms.append({"pos": Vector2(cap) + Vector2(-6, 2), "radius": 7.0, "kind": "typhoon", "spin": 1.0, "ttl": 60, "max": 90, "vel": Vector2.ZERO})
	for k in 3:
		w.void_spread.creatures.append({"pos": Vector2(cap) + Vector2(5 + k * 2, 4 - k), "target": cap, "hp": 40.0 + k * 30.0, "frozen": 0})
	main.cam.focus_cell(Vector2(cap) + Vector2(0, 2), 3.0)
	main._map_changed()


static func _clear_view(main: Node) -> World:
	main.hud.title.visible = false
	main.hud.cutscene.visible = false
	main.hud.hospital.visible = false
	main.hud.drawer.toggle("")
	var w: World = main.world
	w.choices.flags["tut"] = 99
	return w


static func nature(main: Node, kind: String) -> void:
	var w := _clear_view(main)
	w.weather.storms.clear()
	w.weather.spawn_storm(w, kind)
	var me: People = w.peoples[w.player]
	var at := Vector2(me.settlements[me.capital_index()].pos) + Vector2(3, 1)
	w.weather.storms[-1]["pos"] = at
	w.weather.storms[-1]["ttl"] = 120
	main.cam.focus_cell(at, 2.2 if kind == "cyclone" else 2.6)


static func disasters(main: Node) -> void:
	var w := _clear_view(main)
	w.weather.storms.clear()
	var me: People = w.peoples[w.player]
	var at := Vector2(me.settlements[me.capital_index()].pos) + Vector2(2, 2)
	w.weather.quakes.append({"pos": at, "r": 8.0, "day": w.day - 2, "s": 1.0})
	var sea := Vector2(-1, -1)
	for i in w.cells_in(at, 20.0):
		if w.terrain[i] == World.WATER and w.height[i] < MapGen.SHALLOW * 0.6:
			sea = Naval.center(i)
			break
	if sea.x >= 0.0:
		w.weather.waves.append({"pos": sea, "r": 7.0, "max": 26.0, "s": 1.0, "day": w.day})
	main.cam.focus_cell(at, 2.4)


static func naval(main: Node) -> void:
	var w := _clear_view(main)
	w.weather.storms.clear()
	w.weather.quakes.clear()
	w.weather.waves.clear()
	var me: People = w.peoples[w.player]
	var cap := me.settlements[me.capital_index()]
	var c := Vector2i(-1, -1)
	for i in w.cells_in(Vector2(cap.pos), 25.0):
		var x := i % World.W
		if c.x < 0 and w.terrain[i] == World.LAND and x + 6 < World.W and Naval.water(w, i + 1) and Naval.water(w, i + 5):
			c = Vector2i(x, i / World.W)
	if c.x < 0:
		return
	w.plus.piers.append({"c": c, "s": c + Vector2i(1, 0), "o": me.season, "day": w.day})
	var kinds := ["ladya", "galleon", "steamer", "landing"]
	for k in kinds.size():
		var a := Army.make(Vector2(c) + Vector2(2.5 + k * 2.2, 0.5 + (k % 2) * 1.6), Command.NO_TARGET, 120.0, "spear", 1.0)
		a.boat = true
		a.ship = kinds[k]
		me.armies.append(a)
	for k in 3:
		w.plus.bridges[w.idx(c.x + 1 + k, c.y - 3)] = me.season * 16 + k * 2
	main.cam.focus_cell(Vector2(c) + Vector2(4, 0), 3.4)


static func pits(main: Node) -> void:
	var w := _clear_view(main)
	var me: People = w.peoples[w.player]
	var at := Vector2(me.settlements[me.capital_index()].pos)
	var best := -1
	for i in w.cells_in(at, 30.0):
		if best < 0 and w.terrain[i] == World.MOUNTAIN:
			best = i
	if best < 0:
		return
	for i in w.cells_in(Naval.center(best), 1.8):
		if w.terrain[i] == World.MOUNTAIN:
			w.cut[i] = Timber.QUARRY
	main._map_changed()
	main.cam.focus_cell(Naval.center(best), 4.0)


static func look(main: Node, biome: int) -> void:
	var w := _clear_view(main)
	var me: People = w.peoples[w.player]
	me.era = 1
	for st in me.settlements:
		w.biome[w.idx(st.pos.x, st.pos.y)] = biome
		st.pop = maxf(st.pop, 200.0)
	var cap := me.settlements[me.capital_index()]
	main._map_changed()
	main.cam.focus_cell(Vector2(cap.pos) + Vector2(0.5, 0.5), 4.0)


static func regiments(main: Node, z: float) -> void:
	var w := _clear_view(main)
	w.weather.storms.clear()
	var me: People = w.peoples[w.player]
	var cap := Vector2(me.settlements[me.capital_index()].pos)
	me.armies.clear()
	var kinds := ["spear", "knight", "rifle", "tank", "mech", "sword"]
	for k in kinds.size():
		var a := Army.make(
			cap + Vector2(-6 + (k % 3) * 6, 3 + (k / 3) * 4), Command.NO_TARGET, [60.0, 240.0, 520.0, 1400.0, 300.0, 120.0][k], kinds[k], 1.0 + k * 0.1
		)
		a.dest = a.pos + Vector2(4, 0)
		a.ctrl = true
		a.post = k == 2
		if a.post:
			a.dest = a.pos
		me.armies.append(a)
	main.cam.focus_cell(cap + Vector2(0, 5), z)


static func star_siege(main: Node) -> void:
	var w := _clear_view(main)
	w.choices.flags["tut_all"] = true
	var me: People = w.peoples[w.player]
	me.era = 8
	me.techs["warp"] = true
	var g: Galaxy = w.galaxy
	var target := 5
	for i in g.systems.size():
		g.systems[i]["explored"] = 15
		if int(g.systems[i]["owner"]) == Galaxy.GUARDS and target == 5:
			target = i
	g.systems[target]["worn"] = g.defense_of(w, target)
	g.systems[target]["orbit"] = w.player
	var kinds := ["scout", "colony", "corvette", "war", "carrier", "battleship", "bomber", "troops"]
	for k in kinds.size():
		g.fleets.append({"owner": w.player, "kind": kinds[k], "at": target, "path": [], "leg": 0.0, "power": 900.0 * (k + 1), "charge": 0})
	main.hud.galaxy.system_view.visible = false
	main.hud.set_level("galaxy")
	var gv: GalaxyView = main.hud.galaxy
	gv.zoom_goal = 4.0
	gv.zoom = 4.0
	gv.center_goal = g.systems[target]["pos"]
	gv.center = gv.center_goal
	gv.panel.selected = target


static func blasts(main: Node, group: int) -> void:
	var w := _clear_view(main)
	main.hud.set_level("earth")
	w.weather.storms.clear()
	w.fx.clear()
	w.plus.craters.clear()
	main.fx_layer.parts.clear()
	var me: People = w.peoples[w.player]
	var at := Vector2(me.settlements[me.capital_index()].pos) + Vector2(4, 3)
	var sets := [["boom", "shell", "bomb", "impact", "kinetic", "splash"], ["nuke", "beam"], []]
	var list: Array = sets[group]
	for k in list.size():
		var mx := 40 if list[k] == "nuke" else 16
		var pos := at + Vector2((k % 3) * 7.0 - 7.0, (k / 3) * 7.0 - 3.0) * (1.6 if group == 1 else 1.0)
		w.fx_seq += 1
		w.fx.append(
			{
				"id": w.fx_seq,
				"kind": list[k],
				"pos": pos,
				"pos2": Vector2.ZERO,
				"radius": 3.0 if group == 1 else 1.8,
				"season": me.season,
				"ttl": int(mx * 0.6),
				"max": mx
			}
		)
	if group == 2:
		var kinds := ["impact", "kinetic", "nuke", "beam", "bomb"]
		for k in kinds.size():
			w.plus.craters.append(
				{"p": at + Vector2(k * 5.0 - 10.0, (k % 2) * 4.0), "r": 2.4 if kinds[k] != "bomb" else 1.0, "day": w.day - k * 30, "k": kinds[k]}
			)
	main.cam.focus_cell(at, 2.4 if group != 1 else 1.6)


static func front(main: Node) -> void:
	var w := _clear_view(main)
	main.hud.set_level("earth")
	w.weather.storms.clear()
	var me: People = w.peoples[w.player]
	var at := Vector2(me.settlements[me.capital_index()].pos)
	w.weather.fronts.clear()
	w.weather.fronts.append({"pos": at + Vector2(8, 0), "r": 34.0, "k": "thunder", "ttl": 100, "max": 160, "vel": Vector2.ZERO, "ang": 0.7})
	w.fx_seq += 1
	w.fx.append({"id": w.fx_seq, "kind": "bolt", "pos": at + Vector2(3, 2), "pos2": Vector2.ZERO, "radius": 1.0, "season": World.VOID, "ttl": 6, "max": 8})
	main.cam.focus_cell(at + Vector2(4, 0), 1.0)


static func air(main: Node) -> void:
	var w := _clear_view(main)
	main.hud.set_level("earth")
	w.weather.storms.clear()
	w.weather.fronts.clear()
	var me: People = w.peoples[w.player]
	var at := Vector2(me.settlements[me.capital_index()].pos)
	for k in 4:
		var p: People = w.peoples[k]
		p.era = [3, 4, 6, 7][k]
		p.planes.assign(
			[{"pos": at + Vector2(k * 4.0 - 6.0, 2.0 + (k % 2) * 3.0), "dest": at + Vector2(30, -8 + k * 6), "mode": "bomb", "target": Vector2i(-1, -1)}]
		)
	main.cam.focus_cell(at + Vector2(0, 3), 5.0)


static func late(main: Node) -> Array:
	return (
		[
			[blasts.bind(main, 0), "v32_blasts.png"],
			[blasts.bind(main, 1), "v32_nuke.png"],
			[blasts.bind(main, 2), "v32_craters.png"],
			[front.bind(main), "v33_front.png"],
			[air.bind(main), "v34_air.png"],
			[smog.bind(main), "v35_smog.png"],
		]
		+ ShotMore.steps(main)
	)


static func smog(main: Node) -> void:
	var w := _clear_view(main)
	main.hud.set_level("earth")
	w.weather.storms.clear()
	w.weather.fronts.clear()
	var me: People = w.peoples[w.player]
	me.era = 3
	Pollute.ensure(w)
	var cap: Settlement = me.settlements[me.capital_index()]
	cap.pop = 420.0
	cap.b["shield"] = 1
	for i in w.cells_in(Vector2(cap.pos) + Vector2(0.5, 0.5), 7.0):
		var d := (Vector2(i % World.W, i / World.W)).distance_to(Vector2(cap.pos))
		w.plus.smog[i] = clampi(int(240 - d * 30), 0, 255)
	for i in w.cells_in(Vector2(cap.pos) + Vector2(-5.5, 3.5), 4.0):
		w.plus.soil[i] = 220
	if me.settlements.size() > 1:
		me.settlements[1].b["qshield"] = 1
		me.settlements[1].qs = 0.5
	main.cam.focus_cell(Vector2(cap.pos) + Vector2(0, 2), 3.0)


static func with_late(main: Node, plan: Array) -> Array:
	var cut := plan.size()
	for k in plan.size():
		if plan[k][1] == "v31_star_siege.png":
			cut = k + 1
	return plan.slice(0, cut) + late(main) + plan.slice(cut)


static func taps(main: Node) -> void:
	main.hud.title.visible = false
	main.hud.set_level("earth")
	var w: World = main.world
	var me: People = w.peoples[w.player]
	var st: Settlement = me.settlements[me.capital_index()]
	main.cam.focus_cell(Vector2(st.pos) + Vector2(0.5, 0.5), 2.0)
	var t: MapTaps = main.control.taps
	t.world = w
	me.gold = 500.0
	for k in 12:
		t.spawn()
	for r in range(4, 14):
		for k in 24:
			var cell := st.pos + Vector2i((Vector2.from_angle(TAU * k / 24.0) * r).round())
			if t.kind == "" and Claims.kind_at(w, w.player, cell) == "land":
				t.kind = "land"
				t.target = cell
				t.clicks = 3


static func solar(main: Node) -> void:
	main.world.choices.flags["tut_all"] = true
	main.hud.set_level("solar")


static func orbit_night(main: Node) -> void:
	main.world.day = int(DayNight.cycle() * 7.0 + DayNight.cycle() * 0.72)
	main.world.choices.flags["tut_all"] = true
	main.hud.set_level("orbit")
