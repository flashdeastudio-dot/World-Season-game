extends Node

var main: Node
var frame := 0
var out := ""
var steps := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else OS.get_user_data_dir()
	Engine.set_meta("bench", 777)
	Engine.set_meta("bench_days", int(args[1]) if args.size() > 1 else 2600)
	main = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	var plan: Array = [
		[_start, "v11_map.png"],
		[_people_mode, "v11_people.png"],
		[_tech, "v11_tech.png"],
		[_orbit, "v11_orbit.png"],
		[_moon, "v11_moon.png"],
		[_mars, "v11_mars.png"],
		[_event, "v11_event.png"],
		[_research, "v11_research.png"],
		[_rivalry, "v11_rivalry.png"],
		[_chronicle, "v11_chronicle.png"],
		[_diplomacy, "v11_diplomacy.png"],
		[_saga, "v11_saga.png"],
		[_victory, "v11_victory.png"],
		[_city, "v12_city.png"],
		[_threats, "v12_threats.png"],
		[_galaxy, "v12_galaxy.png"],
		[_alien_scene, "v12_scene_aliens.png"],
		[_tech_hover, "v13_tech.png"],
		[ShotMap.storm.bind(main), "v13_storm.png"],
		[_giant_scene, "v13_scene_giants.png"],
		[_doctrine_scene, "v13_scene_doctrine.png"],
		[ShotMap.taps.bind(main), "v32_taps.png"],
		[ShotMap.solar.bind(main), "v33_solar.png"],
		[ShotMap.orbit_night.bind(main), "v33_orbit_night.png"],
		[_title, "v15_title.png"],
		[_settings, "v15_settings.png"],
		[_hospital, "v15_hospital.png"],
		[_galaxy2, "v15_galaxy.png"],
		[_city_tabs, "v14_city.png"],
		[_ending, "v12_ending.png"],
		[ShotMap.hosp.bind(main, 100.0), "v29_hosp_ward.png"],
		[ShotMap.hosp.bind(main, 330.0), "v29_hosp_nurse.png"],
		[ShotMap.hosp.bind(main, 640.0), "v29_hosp_oldman.png"],
		[ShotMap.hosp.bind(main, 470.0), "v29_hosp_corridor.png"],
		[ShotMap.hosp.bind(main, 800.0), "v29_hosp_cafe.png"],
		[ShotMap.hosp.bind(main, 1130.0), "v29_hosp_play.png"],
		[_tech_scroll, "v16_tech.png"],
		[_galaxy3.bind(1.0), "v16_galaxy_far.png"],
		[_galaxy3.bind(4.0), "v16_galaxy_near.png"],
		[_system_shot, "v16_system.png"],
		[_ships, "v17_ships.png"],
		[_book, "v18_handbook.png"],
		[_cities.bind(2.4), "v19_cities.png"],
		[_cities.bind(4.0), "v19_city_close.png"],
		[_city_sheet, "v19_city_map.png"],
		[_life, "v20_life.png"],
		[_moods_shot, "v21_moods.png"],
		[ShotMap.nature.bind(main, "hurricane"), "v22_nature.png"],
		[ShotMap.nature.bind(main, "typhoon"), "v31_typhoon.png"],
		[ShotMap.nature.bind(main, "cyclone"), "v31_cyclone.png"],
		[ShotMap.disasters.bind(main), "v31_quake.png"],
		[ShotMap.naval.bind(main), "v31_naval.png"],
		[ShotMap.pits.bind(main), "v31_quarry.png"],
		[ShotMap.regiments.bind(main, 3.2), "v31_army.png"],
		[ShotMap.regiments.bind(main, 1.2), "v31_army_far.png"],
		[ShotMap.star_siege.bind(main), "v31_star_siege.png"],
		[ShotMap.look.bind(main, Biomes.DESERT), "v31_city_desert.png"],
		[ShotMap.look.bind(main, Biomes.SAVANNA), "v31_city_savanna.png"],
		[ShotMap.look.bind(main, Biomes.JUNGLE), "v31_city_jungle.png"],
		[ShotMap.look.bind(main, Biomes.SWAMP), "v31_city_swamp.png"],
		[ShotMap.look.bind(main, Biomes.TAIGA), "v31_city_north.png"],
		[ShotMap.look.bind(main, Biomes.GLACIER), "v31_city_ice.png"],
		[ShotMap.look.bind(main, Biomes.STEPPE), "v31_city_steppe.png"],
		[_era_shot.bind(1), "v22_era_kingdom.png"],
		[_era_shot.bind(2), "v22_era_industry.png"],
		[_era_shot.bind(4), "v22_era_space.png"],
		[_era_shot.bind(6), "v22_era_moon.png"],
		[_era_shot.bind(0), "v23_era_tribes.png"],
		[_era_shot.bind(3), "v23_era_air.png"],
		[_era_shot.bind(5), "v23_era_orbit.png"],
		[_era_shot.bind(7), "v23_era_mars.png"],
		[_era_shot.bind(8), "v23_era_galaxy.png"],
		[_era_shot.bind(9), "v23_era_eternity.png"],
		[ShotMap.biome_shot.bind(main, 0, 0, 2.2), "v26_forest_spring.png"],
		[ShotMap.biome_shot.bind(main, 1, 1, 2.2), "v26_flame_summer.png"],
		[ShotMap.biome_shot.bind(main, 2, 2, 2.2), "v26_wind_autumn.png"],
		[ShotMap.biome_shot.bind(main, 3, 3, 2.2), "v26_ice_winter.png"],
		[ShotMap.biome_shot.bind(main, 0, 3, 1.0), "v26_world_winter.png"],
		[ShotMap.biome_shot.bind(main, 0, 1, 1.0), "v26_world_summer.png"],
		[ShotMap.english.bind(main), "v26_english.png"],
		[ShotMap.title.bind(main), "v27_title.png"],
		[ShotMap.intro.bind(main, 2.5), "v27_intro_a.png"],
		[ShotMap.intro.bind(main, 7.4), "v27_intro_b.png"],
		[ShotMap.intro.bind(main, 14.5), "v27_intro_c.png"],
		[ShotMap.intro.bind(main, 20.5), "v27_intro_d.png"],
		[_scene_at.bind("giants", 1.5), "v28_giants_a.png"],
		[_scene_at.bind("giants", 5.5), "v28_giants_b.png"],
		[_threats, "v28_map_giant.png"],
		[_scene_at.bind("aliens", 4.0), "v28_aliens.png"],
		[_scene_at.bind("doctrine", 3.5), "v28_doctrine.png"],
		[_scene_at.bind("contact", 3.6), "v28_contact.png"],
		[_scene_at.bind("contact", 0.8), "v28_contact_a.png"],
		[_scene_at.bind("ending", 6.0), "v29_ending_m.png"],
		[_scene_at.bind("ending", 2.0), "v29_ending_a.png"],
		[_scene_at.bind("ending", 3.4), "v29_ending_z.png"],
		[_scene_at.bind("ending", 8.3), "v29_ending_c.png"],
		[_scene_at.bind("ending", 10.6), "v29_ending_w.png"],
		[_scene_at.bind("ending", 13.5), "v29_ending_b.png"],
		[ShotMap.hud.bind(main, true, false), "v30_hud_people.png"],
		[ShotMap.hud.bind(main, true, true), "v30_hud_city.png"],
		[ShotMap.hud.bind(main, false, false), "v30_hud_powers.png"],
		[ShotMap.tab_shot.bind(main, "rivalry"), "v30_hud_world.png"],
		[ShotMap.tab_shot.bind(main, "chronicle"), "v30_hud_story.png"],
		[ShotMap.fresh_start.bind(main, 5), "v27_start.png"],
		[ShotMap.fresh_start.bind(main, 60), "v27_start_60.png"],
		[ShotMap.sea_shot.bind(main, 1.0), "v25_map.png"],
		[ShotMap.sea_shot.bind(main, 3.2), "v25_sea.png"],
		[ShotMap.tab_shot.bind(main, "goals"), "v25_goals.png"],
		[ShotMap.tab_shot.bind(main, "council"), "v25_council.png"],
		[ShotMap.tab_shot.bind(main, "annals"), "v25_annals.png"],
		[ShotMap.book_shot.bind(main), "v25_book.png"],
		[_new_game, "v25_new_game.png"],
		[_settings, "v25_settings.png"],
		[_tech_scroll, "v23_tech.png"],
		[_close_shot.bind(0), "v24_close_0.png"],
		[_close_shot.bind(1), "v24_close_1.png"],
		[_close_shot.bind(2), "v24_close_2.png"],
		[_close_shot.bind(3), "v24_close_3.png"],
		[_close_shot.bind(4), "v24_close_4.png"],
		[_close_shot.bind(5), "v24_close_5.png"],
		[_close_shot.bind(6), "v24_close_6.png"],
		[_close_shot.bind(7), "v24_close_7.png"],
		[_close_shot.bind(8), "v24_close_8.png"],
		[_close_shot.bind(9), "v24_close_9.png"],
		[_scene_at.bind("wonder:garden", 1.0), "v24_wonder_garden_a.png"],
		[_scene_at.bind("wonder:garden", 5.5), "v24_wonder_garden_b.png"],
		[_scene_at.bind("wonder:colossus", 5.5), "v24_wonder_colossus_b.png"],
		[_scene_at.bind("wonder:clock", 1.2), "v24_wonder_clock_a.png"],
		[_scene_at.bind("wonder:lighthouse", 5.5), "v24_wonder_lighthouse_b.png"],
		[_scene_at.bind("wonder:radio", 5.5), "v24_wonder_radio_b.png"],
		[_scene_at.bind("wonder:gate", 5.5), "v24_wonder_gate_b.png"],
		[_scene_at.bind("wonder:temple", 5.5), "v24_wonder_temple_b.png"],
		[_scene_at.bind("wonder:library", 1.4), "v24_wonder_library_a.png"],
		[_scene_at.bind("wonder:ring", 5.5), "v24_wonder_ring_b.png"],
		[_scene_at.bind("eclipse", 2.8), "v24_eclipse_a.png"],
		[_scene_at.bind("eclipse", 5.0), "v24_eclipse_b.png"],
		[_scene_at.bind("aurora", 2.0), "v24_aurora_a.png"],
		[_scene_at.bind("aurora", 5.0), "v24_aurora_b.png"],
		[_scene_at.bind("starfall", 2.0), "v24_starfall_a.png"],
		[_scene_at.bind("starfall", 5.2), "v24_starfall_b.png"],
		[_galaxy3.bind(1.0), "v18_galaxy.png"],
		[_scene_at.bind("forge", 6.5), "v17_forge.png"],
		[_scene_at.bind("crusher", 4.4), "v17_crusher_a.png"],
		[_scene_at.bind("crusher", 7.0), "v17_crusher_b.png"],
		[_scene_at.bind("crushed", 5.6), "v17_crushed.png"],
		[_scene_at.bind("dawn", 5.0), "v16_scene_dawn.png"],
		[_scene_at.bind("war", 5.0), "v16_scene_war.png"],
		[_scene_at.bind("fall", 4.5), "v16_scene_fall.png"],
		[_scene_at.bind("wake", 2.0), "v29_wake_a.png"],
		[_scene_at.bind("wake", 7.0), "v29_wake_b.png"],
		[_scene_at.bind("wake", 10.6), "v29_wake_c.png"],
		[_scene_at.bind("wake", 13.6), "v29_wake_d.png"],
		[_night, "v16_night.png"],
		[_new_game, "v16_new_game.png"],
	]
	plan = ShotMap.with_late(main, plan)
	if args.size() > 2:
		plan = plan.filter(func(step: Array) -> bool: return step[1] == "v11_map.png" or step[1].begins_with(args[2]))
	var at := 120
	for step: Array in plan:
		steps[at] = step[0]
		steps[at + 30] = _shot.bind(step[1])
		if step[1] == "v12_ending.png":
			steps.erase(at + 30)
			steps[at + 30 + 840] = _shot.bind(step[1])
			at += 840
		at += 31
	steps[at + 5] = get_tree().quit


func _process(_delta: float) -> void:
	frame += 1
	if steps.has(frame):
		steps[frame].call()


func _shot(name: String) -> void:
	var img := get_tree().root.get_texture().get_image()
	img.save_png(out.path_join(name))
	print("SHOT ", name)


func _start() -> void:
	main._on_speed(0.0)
	main.world.notice = {}
	main.world.scenes.clear()
	main.world.choices.active = {}
	main.world.offers.clear()
	main.world.choices.flags["tut"] = 0
	Global.bench = false
	main._map_changed()


func _people_mode() -> void:
	main.world.choices.flags["tut"] = 99
	main.hud.toggle_mode()
	var me: People = main.world.peoples[main.world.player]
	var k := me.capital_index()
	if k >= 0:
		main.control.select_city(me.settlements[k])
		main.cam.focus_cell(Vector2(me.settlements[k].pos) + Vector2(0.5, 0.5), 2.6)
	main.hud.toggle_armies()
	main._map_changed()


func _tech() -> void:
	main.hud.toggle_armies()
	main.hud.toggle_tech()


func _orbit() -> void:
	main.hud.toggle_tech()
	var w: World = main.world
	var me: People = w.peoples[w.player]
	var enemy: People = w.peoples[(w.player + 1) % 4]
	me.orbit["hangar"] = 2
	me.fleet["ships"] = 7
	enemy.fleet["ships"] = 3
	if not w.at_war(me.season, enemy.season):
		w.declare_war(me.season, enemy.season)
	Fleet.order(w, me, "raid", enemy.season)
	w.fights.append({"a": me.season, "b": enemy.season, "kind": "raid", "won": true, "day": w.day})
	w.peoples[(w.player + 2) % 4].fleet["ships"] = 5
	main.hud.set_level("orbit")


func _moon() -> void:
	main.hud.set_level("moon")


func _mars() -> void:
	var me: People = main.world.peoples[main.world.player]
	me.mars["fleet"] = 1
	me.mars["colony"] = 3
	me.mars["farm"] = 2
	me.mars["terra"] = 1
	main.hud.set_level("mars")


func _event() -> void:
	main.hud.set_level("earth")
	main.world.auto_choices = false
	main.world.choices.active = {"id": "forest_seed", "day": main.world.day}
	main._map_changed()


func _research() -> void:
	main.world.choices.choose(main.world, 0)
	main.world.auto_research = false
	main.world.peoples[main.world.player].research = ""
	main._map_changed()


func _rivalry() -> void:
	main.world.peoples[main.world.player].research = "future"
	main.world.auto_research = true
	main.hud.toggle_mode()
	main.hud.toggle_rivalry()
	main._map_changed()


func _chronicle() -> void:
	main.hud.toggle_chronicle()
	main._map_changed()


func _diplomacy() -> void:
	main.hud.toggle_diplomacy()
	main._map_changed()


func _saga() -> void:
	main.hud.toggle_saga()
	main._map_changed()


func _victory() -> void:
	main.hud.toggle_victory()
	main._map_changed()


func _city() -> void:
	main.hud.cutscene.visible = false
	main.world.scenes.clear()
	main.hud.toggle_victory()
	var me: People = main.world.peoples[main.world.player]
	var k := me.capital_index()
	main.hud.set_level("earth")
	if main.control.mode != "people":
		main.hud.toggle_mode()
	main.control.select_city(me.settlements[k])
	me.settlements[(k + 1) % me.settlements.size()].dmg = 0.7
	main.cam.focus_cell(Vector2(me.settlements[k].pos) + Vector2(0.5, 0.5), 3.4)
	main._map_changed()


func _threats() -> void:
	var w: World = main.world
	main.hud.cutscene.visible = false
	w.scenes.clear()
	main.hud.toggle_mode()
	var me: People = w.peoples[w.player]
	var cap: Vector2i = me.settlements[me.capital_index()].pos
	w.threats.giants.append({"pos": Vector2(cap) + Vector2(-4, 3), "target": cap, "hp": 900.0, "max": 1200.0})
	w.threats.raiders.append({"pos": Vector2(cap) + Vector2(5, -2), "target": cap, "hp": 500.0, "max": 500.0})
	w.threats.camps.append({"pos": cap + Vector2i(7, -4), "hp": 2000.0, "max": 2400.0, "cd": 30})
	main.cam.focus_cell(Vector2(cap) + Vector2(2, 0), 2.6)
	main._map_changed()


func _galaxy() -> void:
	var w: World = main.world
	var g := w.galaxy
	for i in g.systems.size():
		g.systems[i]["explored"] = 15
		if i > 1 and i % 5 == 0:
			g.systems[i]["owner"] = i % 4
	for k in 6:
		g.fleets.append({"owner": k % 4, "kind": "war" if k % 2 == 0 else "scout", "at": 0, "path": g.path(0, 2 + k * 3), "leg": 0.4, "power": 100.0})
	g.sync(w)
	main.hud.set_level("galaxy")
	main.hud.galaxy.panel.selected = 1
	main._map_changed()


func _alien_scene() -> void:
	main.hud.set_level("earth")
	main.hud.cutscene.play("aliens", main.world.player)
	main.hud.cutscene.time = 4.5


func _ending() -> void:
	main.hud.cutscene.play("ending", main.world.player)


func _tech_hover() -> void:
	main.hud.cutscene.visible = false
	main.hud.set_level("earth")
	main.hud.toggle_tech()
	main.hud.tech_panel.pan = Vector2(-700.0, 0.0)
	main.hud.tech_panel.hover = "mars_colony"
	main.hud.tech_panel.queue_redraw()


func _giant_scene() -> void:
	main.hud.cutscene.play("giants", main.world.player)
	main.hud.cutscene.time = 5.0


func _doctrine_scene() -> void:
	main.hud.cutscene.play("doctrine", main.world.player)
	main.hud.cutscene.time = 3.6


func _title() -> void:
	main.hud.cutscene.visible = false
	main.hud.title.open(true)


func _settings() -> void:
	main.hud.title.visible = false
	Signals.settings_requested.emit()


func _hospital() -> void:
	var panel := get_tree().root.find_child("SettingsPanel", true, false)
	if panel != null:
		panel.visible = false
	for c in main.get_node("PauseMenu").get_children():
		if c is SettingsPanel:
			c.visible = false
	main.hud.hospital.open(main.world)
	main.hud.hospital.x = 400.0
	main.hud.hospital.opened = [true, false]


func _scene_at(id: String, t: float) -> void:
	main.hud.hospital.visible = false
	main.hud.galaxy.system_view.visible = false
	main.hud.galaxy.visible = false
	main.hud.set_level("earth")
	main.hud.cutscene.play(id, main.world.player)
	main.hud.cutscene.time = t


func _night() -> void:
	main.hud.cutscene.visible = false
	main.night.force = DayNight.DEEP
	main.cam.zoom_target = 2.2
	main._focus_capital()


func _new_game() -> void:
	main.night.force = 0.0
	main.hud.new_game.open()


func _cities(z: float) -> void:
	main.hud.handbook.visible = false
	main.hud.galaxy.visible = false
	main.hud.set_level("earth")
	main.hud.cutscene.visible = false
	main.night.force = 0.0
	var w: World = main.world
	var me: People = w.peoples[1]
	var k := me.capital_index()
	var st: Settlement = me.settlements[k]
	st.pop = 900.0
	st.b["walls"] = 2
	st.b["hospital"] = 1
	st.b["market"] = 1
	st.b["farm"] = 2
	if me.settlements.size() > 1:
		me.settlements[1].pop = 300.0
	w.set_war(w.player, (w.player + 1) % 4, true)
	w.set_war(1, (w.player + 2) % 4, true)
	main.cities.cache.clear()
	main.cam.focus_cell(Vector2(st.pos) + Vector2(0.5, 0.5), z)


func _city_sheet() -> void:
	var w: World = main.world
	var sheet := Image.create(1280, 720, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("3a5a2a"))
	var x := 10
	var y := 10
	var specs := [[0, 120.0, 0, false], [1, 380.0, 1, false], [2, 900.0, 2, true], [3, 1400.0, 3, false], [1, 1500.0, 0, true]]
	for spec: Array in specs:
		var p: People = w.peoples[spec[0]]
		var st: Settlement = p.settlements[0].copy()
		st.pop = spec[1]
		st.b = {"walls": spec[2], "hospital": 1, "market": 1, "farm": 2, "temple": 1, "university": 1}
		w.set_war(spec[0], (spec[0] + 1) % 4, spec[3])
		var img := CityArt.render(p, st, true, w)
		img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
		if x + img.get_width() > 1280:
			x = 10
			y += 300
		sheet.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(x, y))
		x += img.get_width() + 10
	sheet.save_png(out.path_join("v19_city_sheet.png"))


func _life() -> void:
	var w: World = main.world
	var me: People = w.peoples[w.player]
	var st: Settlement = me.settlements[1 if me.settlements.size() > 1 else 0]
	st.pop = 500.0
	Fires.ignite(w, st.pos, 1.0)
	var foe := (w.player + 1) % 4
	w.set_war(w.player, foe, true)
	var home := Vector2(st.pos) + Vector2(0.5, 0.5)
	me.armies.append(Army.from_dict({"pos": home + Vector2(3, 1), "target": Command.NO_TARGET, "size": 20.0, "full": 100.0, "heal": true, "dest": home}))
	me.armies[-1].wait = 0
	me.armies[-1].frozen = 999
	me.armies[-1].kind = "spear"
	me.armies[-1].vet = 1.0
	main.cam.focus_cell(home, 3.2)


func _moods_shot() -> void:
	var w: World = main.world
	var me: People = w.peoples[w.player]
	var kinds := ["feast", "fair", "mourn", "hide", "plague", "prayer", "hunger", "rain"]
	for k in me.settlements.size():
		var st: Settlement = me.settlements[k]
		st.mood = ""
		Moods.set_mood(w, me.season, st, kinds[k % kinds.size()])
	w.fires.clear()
	main.cam.focus_cell(Vector2(me.settlements[0].pos) + Vector2(0.5, 0.5), 3.0)


func _era_shot(era: int) -> void:
	var w: World = main.world
	w.peoples[w.player].era = era
	main.hud.cutscene.play("era", w.player)
	main.hud.cutscene.time = 1.6


func _close_shot(era: int) -> void:
	var w: World = main.world
	w.peoples[w.player].era = era
	main.hud.cutscene.play("era", w.player)
	main.hud.cutscene.time = 5.6


func _book() -> void:
	main.hud.set_level("earth")
	main.hud.handbook.toggle()
	main.hud.handbook._show(Handbook.TOPICS.size())


func _ships() -> void:
	var gv: GalaxyView = main.hud.galaxy
	gv.system_view.visible = false
	var g: Galaxy = main.world.galaxy
	main.world.peoples[main.world.player].techs["warp"] = true
	for i in g.systems.size():
		g.systems[i]["explored"] = 15
	main.hud.set_level("galaxy")
	var kinds := ["scout", "colony", "corvette", "war", "carrier", "battleship", "crusher"]
	for k in kinds.size():
		g.fleets.append({"owner": k % 4, "kind": kinds[k], "at": 5, "path": [], "leg": 0.0, "power": 20000.0, "charge": 0})
	gv.zoom_goal = 6.0
	gv.zoom = 6.0
	gv.center_goal = g.systems[5]["pos"]
	gv.center = gv.center_goal


func _tech_scroll() -> void:
	main.hud.hospital.visible = false
	main.hud.tech_panel.world = main.world
	main.hud.tech_panel.visible = true
	main.hud.tech_panel._scroll_to(-900.0, 0.0)
	print("TECH ", main.hud.tech_panel.size, " ", main.hud.tech_panel.span, " ", main.hud.tech_panel.pan)


func _galaxy3(z: float) -> void:
	main.hud.handbook.visible = false
	main.hud.tech_panel.visible = false
	main.hud.hospital.visible = false
	var w: World = main.world
	var me: People = w.peoples[w.player]
	me.techs["warp"] = true
	for i in w.galaxy.systems.size():
		w.galaxy.systems[i]["explored"] = 15
	for i in [2, 3, 4]:
		w.galaxy.systems[i]["owner"] = w.player
	if w.galaxy.fleets.is_empty():
		w.galaxy.fleets.append({"owner": w.player, "kind": "war", "at": 0, "path": [2], "leg": 0.5, "power": 14000.0})
		w.galaxy.fleets.append({"owner": w.player, "kind": "war", "at": 2, "path": [], "leg": 0.0, "power": 6000.0})
		w.galaxy.fleets.append({"owner": w.player, "kind": "scout", "at": 3, "path": [0], "leg": 0.05, "power": 0.0})
		w.galaxy.clashes.append({"i": 2, "a": w.player, "b": Galaxy.GUARDS, "day": w.day})
	main.hud.set_level("galaxy")
	var gv: GalaxyView = main.hud.galaxy
	gv.zoom_goal = z
	gv.zoom = z
	gv.center_goal = w.galaxy.systems[2 if z > 2.0 else 0]["pos"]
	gv.center = gv.center_goal
	gv.panel.selected = 0
	gv.panel.fleet = 0
	main._map_changed()


func _system_shot() -> void:
	var gv: GalaxyView = main.hud.galaxy
	main.world.galaxy.systems[2]["ruins"] = 1
	gv.system_view.open(main.world, 2)


func _galaxy2() -> void:
	main.hud.hospital.visible = false
	var w: World = main.world
	w.peoples[w.player].techs["warp"] = true
	for i in w.galaxy.systems.size():
		w.galaxy.systems[i]["explored"] = 15
	main.hud.set_level("galaxy")
	main.hud.galaxy.panel.selected = int(w.galaxy.races[0]["home"])
	main.hud.galaxy.panel.fleet = 0
	main._map_changed()


func _city_tabs() -> void:
	main.hud.set_level("earth")
	main.hud.title.visible = false
	var me: People = main.world.peoples[main.world.player]
	if main.control.mode != "people":
		main.hud.toggle_mode()
	main.control.select_city(me.settlements[me.capital_index()])
	main._map_changed()
