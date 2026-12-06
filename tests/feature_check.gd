extends Node

var failures := 0
var checks := 0


func _ready() -> void:
	_relief()
	_buildings_and_tech()
	_command_and_battle()
	_nukes()
	_space()
	_luna()
	_requests()
	_endless()
	_saves()
	_deposits_and_victory()
	_choices_and_research()
	_diplomacy()
	_wonders()
	_story()
	DepthCheck.new(self).run()
	EpicCheck.new(self).run()
	RealmCheck.new(self).run()
	OmensCheck.new(self).run()
	SeaCheck.new(self).run()
	LandCheck.new(self).run()
	NavalCheck.new(self).run()
	StarCheck.new(self).run()
	FieldCheck.new(self).run()
	WarCheck.new(self).run()
	print("FEATURE_CHECK %s checks=%d failures=%d" % ["FAIL" if failures > 0 else "OK", checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", what)


func fresh(seed_value: int = 4242) -> World:
	var w := World.new()
	w.player = World.WINTER
	w.auto_research = true
	w.auto_choices = true
	w.generate(seed_value)
	for p in w.peoples:
		for id: String in TechTree.GIVEN:
			p.techs[id] = true
	for a in 4:
		for b in range(a + 1, 4):
			Contact.meet(w, a, b)
	return w


func _relief() -> void:
	var w := fresh()
	w.height[w.idx(10, 10)] = 0.2
	w.height[w.idx(11, 10)] = 0.8
	var up := Relief.step_factor(w, Vector2(10.5, 10.5), Vector2(11.5, 10.5))
	var down := Relief.step_factor(w, Vector2(11.5, 10.5), Vector2(10.5, 10.5))
	check(up < 1.0 and down > 1.0 and up < down, "uphill slower than downhill")
	check(Relief.defense_bonus(w, Vector2i(11, 10), Vector2(10.5, 10.5)) > 1.0, "high ground defends")


func _buildings_and_tech() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	var st: Settlement = me.settlements[0]
	me.gold = 10.0
	check(Buildings.block_reason(me, st, "farm").begins_with("нужно"), "farm needs agriculture")
	me.techs["agriculture"] = true
	check(Buildings.block_reason(me, st, "farm").begins_with("казна"), "farm needs gold")
	me.gold = 1000.0
	check(Buildings.build(w, me, st, "farm") and Buildings.level_of(st, "farm") == 1 and me.gold < 1000.0, "farm built and paid")
	me.research = "masonry"
	TechTree.update(w, me, 1000.0)
	check(me.techs.has("masonry"), "research completes")
	me.research = "bronze"
	TechTree.update(w, me, 1000.0)
	check(me.era == 1, "bronze opens era 1")
	var raw := People.new(0)
	var slow := TechBranches.sail(raw)
	check(slow < 0.12 and TechBranches.armor(raw, 0.0) < 0.05, "early boats are slow and fragile")
	check(TechBranches.order(me, "ironclads") and me.queue.back() == "ironclads" and TechTree.available(me, me.research), "far tech queues its path")
	for k in 12:
		TechTree.update(w, me, 2000.0)
	check(me.techs.has("ironclads") and me.queue.is_empty(), "queue walks the whole path")
	check(TechBranches.sail(me) > slow * 2.0 and TechBranches.armor(me, 0.0) > 0.3, "shipbuilding speeds and armours boats")
	var fw := fresh()
	FirstCity.begin(fw, [fw.player])
	check(FirstCity.waiting(fw) and fw.peoples[fw.player].settlements.is_empty(), "human waits for a first city")
	var spot := Vector2i(-1, -1)
	for i in WorldCore.N:
		if spot.x < 0 and FirstCity.block(fw, Vector2i(i % WorldCore.W, i / WorldCore.W)) == "":
			spot = Vector2i(i % WorldCore.W, i / WorldCore.W)
	check(Actions.run(fw, fw.player, "first_city", [spot]) and not FirstCity.waiting(fw), "first city starts time")
	for id: String in TechTree.TECHS:
		me.techs[id] = true
	check(TechTree.options(me) == [TechTree.FUTURE], "future tech after the tree")


func _command_and_battle() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	me.gold = 1000.0
	var st: Settlement = me.settlements[0]
	st.pop = 200.0
	var a := Command.recruit(w, st)
	check(a != null and a.ctrl and me.armies.size() == 1, "recruit makes a controlled army")
	var enemy := w.peoples[World.SPRING]
	var target := Vector2(enemy.settlements[0].pos) + Vector2(0.5, 0.5)
	check(Command.order(w, a, target) != "в бой", "a small band does not attack a city")
	a.size = CitySiege.MIN_ATTACK + 10.0
	check(Command.order(w, a, target) == "в бой" and w.at_war(me.season, enemy.season), "attack order declares war")
	Command.order(w, a, Vector2(a.pos) + Vector2(3, 0))
	for t in 20:
		me.update_units(w)
	check(me.armies.has(a) and Vector2(a.pos).distance_to(Command.goal_of(a)) < 0.5, "army marches and holds")
	var b := Army.make(a.pos, Command.NO_TARGET, 100.0, "spear", 1.0)
	b.ctrl = true
	b.dest = a.pos
	enemy.armies.append(b)
	var before := a.size
	Combat.field_battles(w)
	check(a.size < before and b.size < 100.0, "field battle hurts both")


func _nukes() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	me.settlements[0].b["silo"] = 1
	me.res["uranium"] = 1
	me.gold = 1000.0
	var victim := w.peoples[World.SUMMER]
	var vst: Settlement = victim.settlements[0]
	vst.pop = 300.0
	var at := Vector2(vst.pos) + Vector2(0.5, 0.5)
	check(Nukes.launch(w, me, at), "launch works")
	check(Nukes.block_reason(me) != "", "silo reloads")
	for t in 400:
		if w.missiles.is_empty():
			break
		Nukes.update(w)
	check(not victim.settlements.has(vst) or vst.pop < 30.0, "blast destroys the city")
	check(not w.fallout.is_empty() and w.winter_until > w.day, "fallout and nuclear winter")
	var hp := w.void_spread.core_hp
	Nukes.detonate(w, me.season, Vector2(w.void_spread.core) + Vector2(0.5, 0.5))
	check(w.void_spread.core_hp < hp, "nuke hurts the Heart")
	var w2 := fresh()
	var p2 := w2.peoples[w2.player]
	p2.settlements[0].b["silo"] = 1
	p2.res["uranium"] = 1
	p2.gold = 1000.0
	var guard := w2.peoples[World.AUTUMN]
	guard.settlements[0].b["shield"] = 1
	w2.rng.seed = 1
	var intercepted := 0
	for k in 20:
		p2.nuke_cd = 0
		p2.gold = 1000.0
		Nukes.launch(w2, p2, Vector2(guard.settlements[0].pos))
		if int(w2.missiles[-1]["doom"]) >= 0:
			intercepted += 1
	check(intercepted > 3 and intercepted < 20, "shield intercepts some missiles")


func _space() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	me.gold = 100000.0
	check(Space.block_reason(me, "orbit", "station").begins_with("нужно"), "station needs tech")
	for id: String in TechTree.TECHS:
		me.techs[id] = true
	me.era = 6
	me.settlements[0].b["spaceport"] = 1
	check(Space.build(w, me, "orbit", "station") and Space.build(w, me, "orbit", "laser"), "orbit station and laser")
	var enemy := w.peoples[World.SPRING]
	var a := Army.from_dict({"pos": Vector2(30, 30), "target": Command.NO_TARGET, "size": 100.0, "wait": 0, "frozen": 0, "kind": "spear"})
	enemy.armies.append(a)
	check(Space.fire(w, me, "laser", Vector2(30, 30)) and a.size < 100.0, "laser hits the ground")
	check(Space.block_reason(me, "moon", "base").begins_with("нужна"), "moon needs a dock")
	Space.build(w, me, "orbit", "dock")
	check(Space.build(w, me, "moon", "base"), "moon base")


func _space_ready(w: World) -> People:
	var me := w.peoples[w.player]
	me.gold = 200000.0
	for id: String in TechTree.TECHS:
		me.techs[id] = true
	me.era = 6
	me.settlements[0].b["spaceport"] = 1
	for pair: Array in [["orbit", "station"], ["orbit", "dock"], ["moon", "base"]]:
		Space.build(w, me, pair[0], pair[1])
	return me


func _luna() -> void:
	var w := fresh()
	var me := _space_ready(w)
	me.gold = 200000.0
	check(Bodies.launch_block(w, me.season, "moon").begins_with("нужна станция"), "the Moon needs a refuel station first")
	w.plus.relays[me.season] = true
	check(Bodies.launch(w, me.season, "moon", Vector2i(80, 50)) == "", "a rocket leaves for the Moon")
	for t in int(Bodies.TRAVEL["earth"]["moon"]) + 1:
		w.tick()
	check(Bodies.cities(w, "moon", me.season) > 0, "the rocket founds a Moon city")
	w.auto_choices = false
	w.choices.active = {}
	w.luna._discover(w, me)
	check(str(w.choices.active.get("id", "")).begins_with(Luna.PREFIX), "a Moon colony finds lunar events")
	w.luna.crystals[me.season] = 2.0
	var void_before := w.counts[World.VOID]
	check(w.luna.use_power(w, me, "freeze") and w.luna.frozen(w), "time stops")
	for t in 5:
		w.void_spread.step(w)
	check(w.counts[World.VOID] <= void_before, "frozen void does not grow")
	var copy := World.new()
	copy.from_dict(w.to_dict())
	check(Bodies.cities(copy, "moon", me.season) == Bodies.cities(w, "moon", me.season), "Moon colonies survive a save")


func _requests() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	var pos: Vector2i = me.settlements[0].pos
	w.requests.active = {"kind": "rain", "pos": pos, "have": 0, "need": 1, "until": w.day + 50}
	var gold := me.gold
	check(w.use_ability(w.player, Vector2(pos) + Vector2(0.5, 0.5)), "the power strikes near own city")
	w.requests.update(w)
	check(w.requests.active.is_empty() and me.gold > gold, "fulfilled request pays")


func _endless() -> void:
	var w := fresh()
	w.void_spread.core_hp = 0.0
	w.tick()
	check(w.result == "" and w.void_spread.reborn_day > w.day, "broken Heart does not end the game")
	w.day = w.void_spread.reborn_day
	w._check_end()
	check(w.void_spread.core_hp > Balance.CORE_HP and w.void_spread.cycle == 1, "Heart returns stronger")
	var p := w.peoples[World.SUMMER]
	p.settlements.clear()
	p.armies.clear()
	w._check_end()
	w.day = p.rebirth_day
	w._check_end()
	check(not p.settlements.is_empty(), "lost people is reborn")


func _saves() -> void:
	var w := fresh()
	for t in 300:
		w.tick()
	var d := w.to_dict()
	var copy := World.new()
	copy.from_dict(bytes_to_var(var_to_bytes(d)))
	check(var_to_bytes(copy.to_dict()) == var_to_bytes(d), "v5 round trip")
	var old := w.to_dict()
	for key: String in ["height", "missiles", "fallout", "advisor", "winter_until", "heart_broken", "requests"]:
		old.erase(key)
	old["v"] = 4
	for pd: Dictionary in old["peoples"]:
		for key: String in ["gold", "techs", "research", "orbit", "moon"]:
			pd.erase(key)
		for st: Dictionary in pd["settlements"]:
			st.erase("b")
	var mig := World.new()
	mig.from_dict(old)
	check(mig.height.size() == World.N and not mig.peoples[0].techs.is_empty(), "v4 save migrates")
	mig.tick()
	check(mig.day == w.day + 1, "migrated world ticks")


func _deposits_and_victory() -> void:
	var w := fresh()
	check(w.deposits.size() >= 20, "deposits placed")
	var me := w.peoples[w.player]
	me.era = 2
	me.res = {}
	check(Deposits.army_mult(me) < 1.0, "missing iron and oil weaken armies")
	me.res = {"iron": 1, "oil": 1}
	check(is_equal_approx(Deposits.army_mult(me), 1.0), "resources restore strength")
	var poor := w.peoples[World.SPRING]
	poor.era = 2
	poor.res = {}
	check(Deposits.envy(poor, me) > 0.0, "lacking resources breeds tension")
	me.res = {}
	me.settlements[0].b["silo"] = 1
	me.gold = 1000.0
	check(Nukes.block_reason(me) == "нужен уран", "no uranium no nukes")
	for p in w.peoples:
		if p != me:
			p.settlements.clear()
			p.armies.clear()
			p.fallen = true
	w.day = 10
	Victory.update(w)
	check(w.victories.has("conquest") and w.notice.get("type", "") == "conquest", "conquest victory")
	for t in 80:
		w.tick()
	check(w.peoples[World.SPRING].settlements.is_empty(), "fallen people is not reborn")


func _choices_and_research() -> void:
	var w := fresh()
	w.auto_research = false
	w.auto_choices = false
	var me := w.peoples[w.player]
	me.research = ""
	TechTree.update(w, me, 10.0)
	check(me.research != "", "the first research is picked for the player")
	me.research = ""
	w.day = Balance.FIRST_RESEARCH_CHOICE
	TechTree.update(w, me, 10.0)
	check(me.research == "" and me.progress >= 10.0, "player research waits for a choice")
	w.choices.active = {"id": "treasure", "day": w.day}
	var gold := me.gold
	w.tick()
	check(not w.choices.active.is_empty(), "event waits for the player")
	w.choices.choose(w, 0)
	check(w.choices.active.is_empty() and me.gold >= gold + 179.0, "option applies its effect")
	w.choices.active = {"id": "stranger", "day": w.day}
	w.choices.choose(w, 0)
	check(w.choices.flags.has("stranger_kept"), "chain flag is set")
	w.day = 600
	var e: Dictionary = EventBook.find("stranger_truth")
	check(w.choices._eligible(w, e), "chain follow-up unlocks")
	w.auto_choices = true
	w.choices.active = {"id": "plague", "day": w.day}
	w.choices.update(w)
	check(w.choices.active.is_empty(), "advisor answers events")


func _diplomacy() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	var b := w.peoples[World.SPRING]
	var c := w.peoples[World.SUMMER]
	check(not b.leader.is_empty() and Leaders.TRAITS.has(Leaders.trait_of(b)), "leaders have traits")
	b.leader["trait"] = "sage"
	w.opinion[b.season * 4 + me.season] = -50.0
	check(
		DiplomacyActions.act(w, b.season, "alliance").contains("отказ") and Diplomacy.pact_of(w, me.season, b.season) == Diplomacy.NONE,
		"low opinion refuses alliance"
	)
	w.opinion[b.season * 4 + me.season] = 80.0
	DiplomacyActions.act(w, b.season, "alliance")
	check(Diplomacy.pact_of(w, me.season, b.season) == Diplomacy.ALLIANCE, "alliance signed")
	w.declare_war(me.season, c.season)
	Diplomacy._calls_to_arms(w)
	check(not w.at_war(b.season, c.season), "an ally does not join our own attack")
	w.set_war(me.season, c.season, false)
	w.declare_war(c.season, me.season)
	Diplomacy._calls_to_arms(w)
	check(w.at_war(b.season, c.season), "ally joins the war")
	var before := Relations.memory(w, World.AUTUMN, me.season)
	w.declare_war(me.season, b.season)
	check(
		Diplomacy.pact_of(w, me.season, b.season) == Diplomacy.NONE and Relations.memory(w, World.AUTUMN, me.season) < before,
		"betrayal breaks the pact and is remembered"
	)
	var op := Diplomacy.opinion(w, World.AUTUMN, me.season)
	me.gold = 500.0
	DiplomacyActions.act(w, World.AUTUMN, "gift")
	check(Diplomacy.opinion(w, World.AUTUMN, me.season) > op and me.gold < 500.0, "gift improves opinion")
	var weak := w.peoples[World.AUTUMN]
	for st in weak.settlements:
		st.pop = 5.0
	weak.gold = 300.0
	for st in me.settlements:
		st.pop = 400.0
	w.opinion[weak.season * 4 + me.season] = 0.0
	var gold := me.gold
	DiplomacyActions.act(w, weak.season, "tribute")
	check(me.gold > gold, "weak people pays tribute")
	w.war_since[w.pair(me.season, c.season)] = w.day - WarWeary.MIN_WAR
	check(DiplomacyActions.act(w, c.season, "peace") != "нет войны" and not w.at_war(me.season, c.season), "losing enemy accepts peace")
	DiplomacyActions.act(w, World.AUTUMN, "trade")
	w.opinion[World.AUTUMN * 4 + me.season] = 50.0
	DiplomacyActions.act(w, World.AUTUMN, "trade")
	var g2 := me.gold
	w.day = 10
	Diplomacy._trade_income(w)
	check(Diplomacy.pact_of(w, me.season, World.AUTUMN) == Diplomacy.TRADE and me.gold > g2, "trade pays")
	w.auto_choices = false
	w.offers.append({"from": World.SUMMER, "kind": "alliance", "gold": 0.0})
	w.day = 1
	Diplomacy.update(w)
	check(w.offers.size() == 1, "offer waits for the player")
	DiplomacyOffers.answer(w, true)
	check(w.offers.is_empty() and Diplomacy.pact_of(w, me.season, World.SUMMER) == Diplomacy.ALLIANCE, "accepted offer applies")
	w.auto_choices = true
	w.offers.append({"from": World.AUTUMN, "kind": "trade", "gold": 0.0})
	Diplomacy.update(w)
	check(w.offers.is_empty(), "advisor answers offers")


func _wonders() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	var other := w.peoples[World.SPRING]
	for p in [me, other]:
		for id: String in TechTree.TECHS:
			p.techs[id] = true
		p.gold = 100000.0
		for st in p.settlements:
			st.pop = 300.0
	var st: Settlement = me.settlements[0]
	var rate := Wonders.mult(me, "science")
	check(Wonders.build(w, me, st, "library") and Wonders.mult(me, "science") > rate, "wonder built and works")
	check(Wonders.block_reason(w, other, other.settlements[0], "library").begins_with("уже"), "wonder is unique")
	check(Wonders.block_reason(w, me, me.settlements[1], "vault") == "откроется по сюжету", "vault needs the story")
	check(Wonders.ai_build(w, other) and Wonders.owned(other).size() == 1, "AI builds a wonder when rich")
	w.declare_war(other.season, me.season)
	var a := Army.from_dict({"pos": Vector2(st.pos) + Vector2(0.5, 0.5), "target": st.pos, "size": 100000.0, "wait": 0, "frozen": 0, "kind": "tank"})
	w.resolve_battle(other, a)
	check(Wonders.has(other, "library") and not Wonders.has(me, "library"), "capturing a city takes its wonder")


func _story() -> void:
	var w := fresh()
	w.auto_choices = false
	for t in 6:
		w.tick()
	check(w.choices.active.get("id", "") == "story:prologue", "prologue opens the saga")
	w.choices.choose(w, 0)
	w.peoples[w.player].era = 1
	w.tick()
	check(w.choices.active.get("id", "") == "story:towns", "next chapter follows the milestone")
	w.choices.choose(w, 0)
	check(Story.chapters(w).size() == 2, "chapters are kept for the saga")
	for kind: String in ["moon", "orbit"]:
		var bw := Bodies.world(w, kind)
		bw.add_settlement(bw.peoples[w.player], Bodies._free(bw, Vector2i(80, 50)), 40.0)
	w.auto_choices = true
	for t in 3:
		w.tick()
	check(w.choices.flags.has("vault_known"), "the Moon chapter opens the vault")
	var dialog := ChoiceDialog.new()
	dialog.world = w
	w.choices.active = {"id": "treasure", "day": w.day}
	w.auto_choices = true
	dialog.refresh(false)
	check(not dialog.visible, "no dialog while the advisor decides")
	w.auto_choices = false
	dialog.refresh(false)
	check(dialog.visible, "dialog shows when the player decides")
	dialog.free()
