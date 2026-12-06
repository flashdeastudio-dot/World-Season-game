class_name ShotMore
extends RefCounted


static func steps(main: Node) -> Array:
	return [
		[night_lights.bind(main), "v36_night_lights.png"],
		[squad.bind(main), "v36_squad.png"],
		[fly.bind(main, "earth", "orbit"), "v36_fly.png"],
		[fly.bind(main, "orbit", "moon"), "v37_fly_moon.png"],
		[fly.bind(main, "solar", "galaxy"), "v37_fly_galaxy.png"],
		[fly.bind(main, "mars", "moon"), "v37_fly_in.png"],
		[fly.bind(main, "orbit", "earth"), "v37_fly_land.png"],
		[pull.bind(main), "v37_pull.png"],
		[body.bind(main, "moon"), "v38_moon_map.png"],
		[body.bind(main, "mars"), "v38_mars_map.png"],
		[station.bind(main), "v39_orbit_station.png"],
		[globe.bind(main), "v40_globe.png"],
		[biome.bind(main), "v40_biome.png"],
		[relay.bind(main), "v40_relay.png"],
		[lobby.bind(main), "v36_lobby.png"],
		[first_city.bind(main), "v41_first_city.png"],
		[tutorial.bind(main), "v41_tutorial.png"],
		[mars_far.bind(main), "v42_mars_far.png"],
		[strategy.bind(main), "v42_strategy.png"],
	]


static func _earth(main: Node) -> World:
	main.hud.title.visible = false
	main.hud.cutscene.visible = false
	main.hud.set_level("earth")
	return main.world


static func night_lights(main: Node) -> void:
	var w := _earth(main)
	w.peoples[w.player].era = 3
	main.night.force = DayNight.DEEP
	main.cam.zoom_target = 1.6
	main._focus_capital()


static func squad(main: Node) -> void:
	var w := _earth(main)
	main.night.force = 0.0
	var me: People = w.peoples[w.player]
	me.gold = 99999.0
	var cap := me.settlements[me.capital_index()]
	cap.pop = maxf(cap.pop, 400.0)
	for k in 3:
		var a := Command.recruit(w, cap)
		if a != null:
			a.pos += Vector2(k - 1, k % 2) * 1.5
	main.control.set_mode("people")
	main.control.pick_all()
	var at := Vector2(cap.pos) + Vector2(6.5, 3.5)
	Actions.request(w, "squad", [Squad.ids_of(me, main.control.squad), at])
	main.cam.focus_cell(Vector2(cap.pos) + Vector2(2.5, 1.5), 3.0)
	main.control.changed.emit()


static func fly(main: Node, from: String, to: String) -> void:
	var w := _earth(main)
	w.choices.flags["tut_all"] = true
	main.control.clear()
	main.hud.fly.t = -1.0
	main.hud.fly._scale(1.0, 1.0)
	main.night.force = DayNight.DEEP if from == "earth" else 0.0
	main.hud.set_level(from)
	Levels.go(to, main.hud)


static func pull(main: Node) -> void:
	var w := _earth(main)
	w.choices.flags["tut_all"] = true
	main.hud.fly.t = -1.0
	main.hud.fly.tug(1, 0.6)
	main.hud.fly.idle = -99.0


static func body(main: Node, kind: String) -> void:
	var w := _earth(main)
	w.choices.flags["tut_all"] = true
	main.hud.fly.t = -1.0
	main.hud.fly._scale(1.0, 1.0)
	main.night.force = 0.0
	var bw := Bodies.world(w, kind)
	if bw.peoples[0].settlements.is_empty():
		for s in 4:
			for k in 3:
				var at := Vector2i(30 + s * 35 + k * 6, 30 + (k % 2) * 25 + s * 5)
				var cell := Bodies._free(bw, at)
				if cell.x >= 0:
					bw.add_settlement(bw.peoples[s], cell, 120.0 + k * 60.0)
		for t in 30:
			Bodies.tick_body(bw)
	main.hud.set_level(kind)
	main.cam.zoom_target = main.cam.zoom_min * (1.0 if kind == "moon" else 1.6)
	main.cam.set_z(main.cam.zoom_target)
	main.cam.position = Vector2(WorldCore.W * 5.0, 260.0 if kind == "moon" else 380.0)
	main.cam.clamp_to_map()


static func station(main: Node) -> void:
	var w := _earth(main)
	w.choices.flags["tut_all"] = true
	main.hud.fly.t = -1.0
	main.hud.fly._scale(1.0, 1.0)
	var st: OrbitStation = w.plus.station
	for s in 4:
		for id: String in ["orbital", "lasers", "moonbase"]:
			w.peoples[s].techs[id] = true
		w.peoples[s].gold = 40000.0
		st.found(w, s, Vector2i.ZERO)
	var keep := w.player
	w.player = -1
	for t in 120:
		w.day += 1
		st.launch.fill(0)
		OrbitAI.think(w, st)
	w.player = keep
	for s in 4:
		st.refresh(w, s)
	w.set_war(keep, (keep + 1) % 4, true)
	for k in 3:
		w.day += OrbitStation.ATTACK_CD
		for i in OrbitStation.N:
			if st.at(keep, i) != 0 and i > 0 and st.attack_block(w, (keep + 1) % 4, keep, i) == "":
				st.attack(w, (keep + 1) % 4, keep, i)
				break
	main.hud.set_level("orbit")
	if Levels.orbit_view != null:
		Levels.orbit_view.view_s = keep
		Levels.orbit_view.sel = 7


static func globe(main: Node) -> void:
	_earth(main)
	main.hud.fly.t = -1.0
	main.hud.fly._scale(1.0, 1.0)
	main.night.force = 0.0
	main.cam.zoom_target = main.cam.zoom_min
	main.cam.set_z(main.cam.zoom_min)
	main.hud.fly.pull = 0.6
	main.hud.fly.pull_dir = 1
	main.hud.fly.idle = -99.0
	main.hud.fly.resting = false


static func biome(main: Node) -> void:
	var w := _earth(main)
	main.hud.fly.pull = 0.0
	LevelFly.stretch = 0.0
	w.day = Calendar.YEAR * 3 + Calendar.PART * 2 + 5
	main._map_changed()
	var me: People = w.peoples[w.player]
	var at := Vector2(me.settlements[me.capital_index()].pos) + Vector2(3.5, 2.5)
	main.cam.focus_cell(at, 3.2)
	main.control.cursor = at * 10.0


static func relay(main: Node) -> void:
	var w := _earth(main)
	for s in 4:
		w.plus.relays[s] = true
	body(main, "moon")


static func lobby(main: Node) -> void:
	main.hud.set_level("earth")
	main.hud.title.visible = true
	Net.host(main.world)
	main.hud.net_panel.open()


static func first_city(main: Node) -> void:
	var w := _earth(main)
	Net.stop()
	main.hud.net_panel.visible = false
	FirstCity.begin(w, [w.player])
	main._paint_data()
	main.cam.zoom_target = main.cam.zoom_min
	main.cam.focus_cell(Vector2(WorldCore.W, WorldCore.H) * 0.5, main.cam.zoom_min)
	for y in WorldCore.H:
		for x in WorldCore.W:
			if FirstCity.block(w, Vector2i(x, y)) == "" and absi(x - WorldCore.W / 2) < 30 and y > 45:
				main.control.cursor = Vector2(x + 0.5, y + 0.5) * 10.0
				return


static func tutorial(main: Node) -> void:
	var w := _earth(main)
	main.control.tap(main.control.cursor / 10.0)
	w.choices.flags["tut"] = 1
	main.hud.tutorial.refresh()
	var me: People = w.peoples[w.player]
	main.cam.focus_cell(Vector2(me.settlements[0].pos) + Vector2(0.5, 0.5), 2.0)


static func mars_far(main: Node) -> void:
	body(main, "mars")
	main.cam.zoom_target = main.cam.zoom_min
	main.cam.focus_cell(Vector2(WorldCore.W, WorldCore.H) * 0.5, main.cam.zoom_min)


static func strategy(main: Node) -> void:
	_earth(main)
	main.control.clear()
	main.hud.command.page = "war"
	main.hud.command.refresh(true)
