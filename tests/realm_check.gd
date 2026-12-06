class_name RealmCheck
extends CheckBase


func run() -> void:
	_caravans()
	_greats()
	_spies()
	_climate()
	_options()
	_remote_events()
	_replay()
	_crusher()
	_achievements()
	_sounds()
	_city_plan()
	_fires()
	_tactics()
	_moods()
	_eras()


func _caravans() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	me.era = 1
	var a: Vector2i = me.settlements[0].pos
	w.day = 1
	w.caravans.append({"o": me.season, "a": a, "b": a + Vector2i(4, 0), "t": 0.95, "v": 0.1, "g": 100.0, "p": -1})
	var gold := me.gold
	Realm.update(w)
	check(w.caravans.is_empty() and me.gold > gold + 90.0, "a caravan brings gold home")


func _greats() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	w.advisor = false
	me.great_pts = me.great_need
	w.day = 5
	Realm.update(w)
	check(me.greats.size() == 1, "a great person is born")
	me.greats = [{"kind": "merchant", "name": "Ария"}]
	var gold := me.gold
	check(Actions.request(w, "great", [0]) and me.gold > gold + 200.0 and me.greats.is_empty(), "a merchant fills the treasury")
	me.greats = [{"kind": "general", "name": "Борей"}]
	Actions.request(w, "great", [0])
	check(Realm.army_mult(me) > 1.1, "a general makes armies stronger")


func _spies() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	me.era = 2
	me.gold = 5000.0
	var target := (w.player + 1) % 4
	check(Realm.spy_block(w, me, target, "unrest") == "", "spies are ready")
	Actions.request(w, "spy", [target, "unrest"])
	check(me.gold < 5000.0 and Realm.spy_block(w, me, target, "unrest") != "", "a spy mission costs gold and needs rest")
	Realm.hurt(w, target, me.season, 30.0)
	check(w.memory[target * 4 + me.season] >= 30.0, "a people remembers the wrong")


func _climate() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	var calm := Realm.growth_mult(w, me)
	w.climate = 80.0
	check(Realm.growth_mult(w, me) < calm, "a hot climate slows growth")


func _options() -> void:
	var w := World.new()
	w.options = {"map": "archipelago", "era": 2, "difficulty": 2}
	w.generate(99)
	var water := 0
	for i in World.N:
		if w.terrain[i] == World.WATER:
			water += 1
	check(water > World.N / 10, "an archipelago has much water")
	check(w.peoples[0].era == 2 and w.peoples[0].techs.size() > 10, "a later start gives eras and techs")
	check(Realm.diff_mult(w, w.peoples[(w.player + 1) % 4]) > 1.0, "hard bots get a bonus")
	check(w.scenes.has("intro"), "a new world opens with the intro scene")


func _remote_events() -> void:
	var w := fresh()
	var other := (w.player + 1) % 4
	w.net = true
	w.humans = [w.player, other]
	w.choices.remote[other] = {"id": "treasure", "day": w.day, "s": other}
	var gold := w.peoples[other].gold
	check(w.choices.mine(w).get("id", "") != "treasure", "the host does not see a guest's event")
	Actions.run(w, other, "choose", [0])
	check(not w.choices.remote.has(other) and w.peoples[other].gold > gold, "a guest answers their own event")


func _replay() -> void:
	var w := fresh()
	Realm.sample(w)
	check(w.replay.size() == 1 and w.replay[0].size() == (World.W / Realm.REPLAY_STEP) * (World.H / Realm.REPLAY_STEP), "history keeps border frames")


func _crusher() -> void:
	var w := fresh()
	var g := w.galaxy
	var me := w.peoples[w.player]
	me.techs["warp"] = true
	me.era = 7
	check(Crusher.build_block(w, me) != "", "a world crusher needs an empire first")
	for i in [2, 3, 4, 5]:
		g.systems[i]["owner"] = me.season
	g.sync(w)
	me.gold = Crusher.COST + 10.0
	if me.spaceport_index() < 0:
		me.settlements[0].b["spaceport"] = 1
	check(Actions.request(w, "crusher_build", []) and me.gold < 100.0, "a world crusher costs a fortune")
	w.day += Crusher.BUILD_DAYS
	Crusher.update(w, g)
	var k := Crusher.own(g, me.season)
	check(k >= 0, "the shipyard finishes the crusher")
	var foe := (me.season + 1) % 4
	var target := 6
	g.systems[target]["owner"] = foe
	g.systems[target]["planets"] = ["ocean", "gas"]
	g.fleets[k]["at"] = target
	check(Actions.request(w, "crusher_fire", [k]), "the crusher fires")
	check(g.systems[target]["planets"].size() == 1 and int(g.systems[target]["owner"]) == -1, "a planet breaks and the colony is gone")
	check(Crusher.fire_block(w, me.season, k) != "", "the crusher must recharge")
	check(w.scenes.has("crusher") and w.memory[foe * 4 + me.season] >= 30.0, "the victim never forgets")
	for kind: String in ["corvette", "carrier", "battleship"]:
		check(Galaxy.POWER.has(kind) and Galaxy.SPEED.has(kind) and ShipArt.has(kind), "ship class %s is complete" % kind)


func _achievements() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	me.gold = 60000.0
	check(Achievements._met(w, "rich") and not Achievements._met(w, "galaxy"), "achievements read the world")
	check(Handbook.TOPICS.size() >= 12, "the handbook covers the mechanics")


func _sounds() -> void:
	var ok := true
	for name: String in SynthKit.NAMES:
		var wav := SynthKit.effect(name)
		ok = ok and wav.data.size() > 200
	check(ok, "every new sound is generated")
	var loops := true
	for kind: String in SynthKit.AMBIENCE:
		var amb := SynthKit.ambience(kind)
		loops = loops and amb.loop_mode == AudioStreamWAV.LOOP_FORWARD and amb.data.size() > 1000
	check(loops, "every ambience loops")
	check(Synth.music(0, 1, true).data.size() > 1000, "tense music is generated")


func _city_plan() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	var st: Settlement = me.settlements[0].copy()
	st.pop = 1400.0
	var plan := CityPlan.make(st, People.level(st.pop), 7, w)
	var inside := 0
	for v in plan.mask:
		if v == CityPlan.IN:
			inside += 1
	check(inside > 400 and plan.edge_at(0.0) != plan.edge_at(PI * 0.5) or plan.edge_at(1.0) != plan.edge_at(2.0), "a big city has an uneven footprint")
	st.b["walls"] = 0
	w.set_war(w.player, (w.player + 1) % 4, true)
	check(CityArt.signature(me, st, false, w) != CityArt.signature(me, st, false, null), "war changes the city look for palisades")


func _fires() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	var st: Settlement = me.settlements[0]
	st.pop = 900.0
	Fires.ignite(w, st.pos, 0.5)
	check(w.fires.size() == 1 and w.fires[0]["city"], "a city can catch fire")
	for d in 40:
		w.day += 1
		Fires.update(w)
	check(w.fires.filter(func(f: Dictionary) -> bool: return f["pos"] == st.pos).is_empty(), "a big city puts its fire out")
	var forest := -1
	for i in World.N:
		if Timber.forest(w, i) and w.season[i] != World.WINTER:
			forest = i
			break
	Fires.ignite(w, Vector2i(forest % World.W, forest / World.W), 1.2)
	for d in 12:
		w.day += 1
		Fires.update(w)
	check(w.cut[forest] == Fires.BURNT, "a forest fire leaves burnt land")


func _tactics() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	var foe := w.peoples[(w.player + 1) % 4]
	w.set_war(me.season, foe.season, true)
	var at := Vector2(me.settlements[0].pos) + Vector2(6.5, 0.5)
	me.armies.append(
		Army.from_dict({"pos": at, "target": foe.settlements[0].pos, "size": 20.0, "full": 100.0, "wait": 0, "frozen": 0, "kind": "spear", "vet": 1.0})
	)
	foe.armies.append(
		Army.from_dict({"pos": at + Vector2(1, 0), "target": me.settlements[0].pos, "size": 80.0, "wait": 0, "frozen": 0, "kind": "spear", "vet": 1.0})
	)
	w.advisor = true
	var a: Army = me.armies[-1]
	for d in 3:
		w.day = d
		Tactics.update(w, me)
	check(Tactics.healing(a) and a.target == Command.NO_TARGET, "a beaten army retreats home to heal")
	a.pos = a.dest
	foe.armies.clear()
	for d in 120:
		w.day = 300 + d
		Tactics.update(w, me)
	check(not Tactics.healing(a) and a.size >= 90.0 or a.size == 0.0, "a healed army returns to war or goes home")
	me.armies.clear()
	for k in 2:
		me.armies.append(Army.from_dict({"pos": at, "target": foe.settlements[0].pos, "size": 30.0, "wait": 0, "frozen": 0, "kind": "spear", "vet": 1.0}))
	w.day = me.season
	Tactics.update(w, me)
	w.day = 5 + me.season
	Tactics.update(w, me)
	check(me.armies.size() == 1 and float(me.armies[0].size) >= 60.0, "armies on one road merge")


func _moods() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	var st: Settlement = me.settlements[0]
	me.gold = Economy.festival_cost(me) + 10.0
	Economy.festival(w, me)
	check(Moods.of(st) == "feast", "a festival fills the streets")
	Moods.set_mood(w, me.season, st, "rain")
	check(Moods.of(st) == "feast", "a calmer mood does not drown a feast")
	Moods.set_mood(w, me.season, st, "mourn")
	check(Moods.of(st) == "mourn", "grief wins over joy")
	var foe := w.peoples[(w.player + 1) % 4]
	var at := Vector2(foe.settlements[0].pos) + Vector2(0.5, 0.5)
	var before := w.memory[foe.season * 4 + me.season]
	Moods.on_power(w, me, "plague", at, 3.0)
	check(w.memory[foe.season * 4 + me.season] > before and Moods.of(foe.settlements[0]) == "plague", "a cursed people hates the caster")
	var friend := w.peoples[(w.player + 2) % 4]
	var good := Relations.memory(w, friend.season, me.season)
	Moods.on_power(w, me, "bless", Vector2(friend.settlements[0].pos) + Vector2(0.5, 0.5), 3.0)
	check(Relations.memory(w, friend.season, me.season) > good, "a blessed people is grateful")


func _eras() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	me.research = "agriculture"
	for id: String in TechTree.TECHS:
		if int(TechTree.TECHS[id][1]) == 0:
			me.techs[id] = true
	w.scenes.clear()
	for id: String in TechTree.TECHS:
		if int(TechTree.TECHS[id][1]) == 1 and TechTree.available(me, id):
			me.research = id
			me.progress = 1e6
			TechTree.update(w, me, 0.0)
			break
	check(me.era >= 1 and w.scenes.has("era"), "a new era plays its scene")
	check(CutsceneEra.title(2) == "ЭПОХА ИНДУСТРИИ" and CutsceneEra.LINES.size() == Balance.ERA_NAMES.size(), "every era has words and a title")
