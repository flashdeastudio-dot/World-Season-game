class_name DepthCheck
extends CheckBase


func run() -> void:
	_seasons_and_tech()
	_contests()
	_absorb()
	_powers_and_economy()
	_mars()
	_tales()
	_panels()
	_fleet()
	_sound()


func _seasons_and_tech() -> void:
	var w := fresh()
	var spring := w.peoples[World.SPRING]
	var winter := w.peoples[World.WINTER]
	check(Seasons.mult(spring, "growth") > 1.0 and Seasons.mult(winter, "growth") == 1.0, "Spring grows faster")
	check(Seasons.mult(winter, "defense") > 1.0, "Winter defends better")
	var before := TechTree.bonus(spring, "science")
	spring.techs["philosophy"] = true
	check(TechTree.bonus(spring, "science") > before, "philosophy adds science")
	spring.techs["faith"] = true
	var uniques := 0
	for t in 40:
		if Seasons.pick_kind(w, spring) == "druid":
			uniques += 1
	check(uniques > 3 and uniques < 30, "Spring raises druids sometimes")
	check(TechTree.TECHS.size() >= 90 and Balance.ERA_NAMES.size() == 10, "ten eras and 90+ techs")


func _contests() -> void:
	var w := fresh()
	w.rivalry.next_day = w.day
	w.rivalry.update(w)
	check(not w.rivalry.contest.is_empty(), "a contest starts")
	var id: String = w.rivalry.contest["id"]
	var metric: String = Rivalry.CONTESTS[id][2]
	var leader := w.peoples[World.SUMMER]
	leader.tech += 1e6
	leader.earned += 1e6
	leader.faith_total += 1e6
	for st in leader.settlements:
		st.pop = st.pop + 500.0
		st.b["farm"] = 3
	if metric == "land" or metric == "army":
		w.rivalry.contest["base"][World.SUMMER] = -1e6
	var glory := w.glory[World.SUMMER]
	w.day = int(w.rivalry.contest["end"])
	w.rivalry.update(w)
	check(w.rivalry.contest.is_empty() and w.rivalry.past.size() == 1, "the contest ends")
	if metric != "army":
		check(w.glory[World.SUMMER] > glory, "the leader wins glory (%s)" % id)
	w.peoples[World.AUTUMN].era = 1
	w.day = 10
	w.rivalry.update(w)
	check(w.rivalry.firsts.get("era1", -1) == World.AUTUMN, "first to a new era gets a record")


func _absorb() -> void:
	var w := fresh()
	var weak := w.peoples[World.SPRING]
	var strong := w.peoples[World.SUMMER]
	while weak.settlements.size() > 1:
		w.transfer_settlement(weak, weak.settlements.size() - 1, strong)
	weak.settlements[0].pop = 5.0
	for st in strong.settlements:
		st.pop = 900.0
	w.declare_war(strong.season, weak.season)
	w.day = 30
	w.rivalry.update(w)
	check(weak.fallen and weak.settlements.is_empty(), "a crushed people is absorbed")


func _powers_and_economy() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	check(Powers.block_reason(me, "bless").begins_with("единство"), "powers need faith")
	me.faith = 200.0
	var cap: Settlement = me.settlements[me.capital_index()]
	var pop: float = cap.pop
	check(Powers.cast(w, me, "bless", Vector2(cap.pos) + Vector2(0.5, 0.5)) and cap.pop > pop, "blessing grows the city")
	var other := w.peoples[World.SPRING]
	var ost: Settlement = other.settlements[0]
	var opop: float = ost.pop
	check(Powers.cast(w, me, "quake", Vector2(ost.pos) + Vector2(0.5, 0.5)) and ost.pop < opop, "earthquake hurts others")
	me.armies.append(Army.from_dict({"pos": Vector2(5, 5), "target": Command.NO_TARGET, "size": 1000.0, "wait": 0, "frozen": 0, "kind": "spear"}))
	check(Economy.upkeep(me) >= 20.0, "armies cost gold")
	me.gold = 1000.0
	var progress := me.progress
	check(Economy.grant(w, me) > 0.0 and me.progress > progress and me.gold < 1000.0, "grants buy science")
	me.blessing = 0.0
	check(Economy.festival(w, me) and me.blessing >= Balance.FESTIVAL_BLESS, "a festival cheers the people")


func _mars() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	me.gold = 1e6
	for id: String in TechTree.TECHS:
		me.techs[id] = true
	me.era = 7
	me.settlements[0].b["spaceport"] = 1
	check(Space.block_reason(me, "mars", "fleet") == "нужна Лунная база", "Mars needs the Moon")
	for pair: Array in [["orbit", "station"], ["orbit", "dock"], ["moon", "base"], ["mars", "fleet"]]:
		Space.build(w, me, pair[0], pair[1])
	for k in 5:
		Space.build(w, me, "mars", "colony")
	for k in 3:
		Space.build(w, me, "mars", "terra")
	check(Victory.progress(w, "mars") >= 1.0, "five colonies and a living Mars win")
	check(Space.growth_mult(me) == 1.0 and Space.science_mult(me) > 1.4, "Mars feeds science")


func _tales() -> void:
	var w := fresh()
	w.auto_choices = false
	w.choices.active = {"id": "forest_seed", "day": w.day}
	w.choices.choose(w, 0)
	check(w.choices.queue.has("forest_grown"), "a choice schedules its consequence")
	w.choices.queue["forest_grown"] = w.day
	w.choices.update(w)
	check(w.choices.active.get("id", "") == "forest_grown", "the consequence arrives later")
	check(EventArt.kind_of(EventBook.find("forest_grown")) == "forest", "tales carry art")
	check(not Icons.chips({"gold": 100.0, "war": true}).is_empty(), "effects become chips")


func _panels() -> void:
	var w := fresh()
	w.rivalry.next_day = w.day
	w.rivalry.update(w)
	for page: Control in [RivalryPanel.new(), DiplomacyPanel.new(), SagaPanel.new(), ChroniclePanel.new(), VictoryPanel.new()]:
		fc.add_child(page)
		page.set("world", w)
		page.visible = true
		if page.has_method("refresh"):
			page.call("refresh")
		check(page.get_child_count() > 0 or page.custom_minimum_size.y > 0.0, "%s builds" % page.get_class())
		page.queue_free()


func _fleet() -> void:
	var w := fresh()
	var a := w.peoples[w.player]
	var b := w.peoples[World.SUMMER]
	for p in [a, b]:
		p.gold = 1e6
		p.orbit = {"station": 1, "hangar": 1}
	b.orbit["lab"] = 2
	for t in Balance.FLEET_BUILD_DAYS + 1:
		Fleet.update(w)
	check(Fleet.ships(a) == 1, "the hangar launches a warship")
	a.fleet["ships"] = 8
	b.fleet["ships"] = 2
	check(not Fleet.order(w, a, "raid", b.season), "no raid without war")
	w.declare_war(a.season, b.season)
	check(Fleet.order(w, a, "raid", b.season), "raid ordered in war")
	var mods := Space.modules(b)
	w.day = Balance.FLEET_BATTLE_EVERY * 7
	Fleet.update(w)
	check(Fleet.ships(b) < 2 and not w.fights.is_empty(), "fleets fight in orbit")
	check(Space.modules(b) <= mods, "a won raid can damage the station")
	b.fleet["ships"] = 0
	var gold_before := Space.gold_mult(b)
	b.orbit["solar"] = 3
	gold_before = Space.gold_mult(b)
	Fleet.order(w, a, "siege", b.season)
	w.day = Balance.FLEET_BATTLE_EVERY * 8
	Fleet.update(w)
	w.day += 1
	Fleet.update(w)
	check(b.fleet.get("blocked", false) and Space.gold_mult(b) < gold_before, "a blockade halves space income")
	check(Economy.upkeep(a) >= Fleet.ships(a) * Balance.SHIP_UPKEEP, "warships cost upkeep")
	check(not w.cues.is_empty(), "battles cue sounds")


func _sound() -> void:
	for name: String in ["click", "build", "boom", "laser", "space_battle", "fanfare", "chime", "nuke"]:
		var s := Synth.effect(name)
		check(s.data.size() > 400, "sound %s is synthesized" % name)
	var m := Synth.music(World.WINTER)
	check(m.loop_mode == AudioStreamWAV.LOOP_FORWARD and m.data.size() > Synth.MUSIC_RATE * 10, "winter music loops")
