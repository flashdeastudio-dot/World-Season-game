class_name OmensCheck
extends CheckBase


func run() -> void:
	_omens()
	_omen_events()
	_pioneers()
	_wonders()


func _omens() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	var foe := w.peoples[(w.player + 1) % 4]
	w.set_war(me.season, foe.season, true)
	w.scenes.clear()
	var army := Realm.army_mult(foe)
	Omens.start(w, "eclipse")
	check(Omens.active(w) == "eclipse" and w.choices.queue.has("omen_eclipse"), "an eclipse starts and asks the player")
	check(w.scenes.has("eclipse") and w.scenes_seen.has("eclipse"), "the first eclipse plays its scene")
	check(Realm.army_mult(foe) < army, "armies at war fear the eclipse")
	w.day = int(w.omen["until"])
	Omens.update(w)
	check(Omens.active(w) == "", "an omen passes")
	w.omen_next = w.day
	Omens.update(w)
	check(Omens.active(w) != "" and w.omen_next > w.day, "omens come again later")


func _omen_events() -> void:
	var w := fresh()
	for kind: String in Omens.KINDS:
		check(not EventBook.find("omen_" + kind).is_empty(), "omen %s has a choice" % kind)
		check(CutsceneOmens.LINES.has(kind) and Cutscene.LENGTH.has(kind), "omen %s has a scene" % kind)
	var deposits := w.deposits.size()
	w.choices.active = {"id": "omen_starfall", "day": w.day, "s": w.player}
	w.choices.choose(w, 0)
	check(w.deposits.size() == deposits + 1, "a fallen star gives star iron")


func _pioneers() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	var other := w.peoples[(w.player + 1) % 4]
	var base := Pioneers.science_mult(w, other)
	me.era = 1
	Pioneers.on_era(w, me, 1)
	check(Pioneers.first_of(w, 1) == me.season and int(me.buffs.get("pioneer", 0)) > 0, "the first people in an era flourishes")
	check(Pioneers.science_mult(w, other) > base, "peoples behind learn faster")
	other.era = 1
	Pioneers.on_era(w, other, 1)
	check(not other.buffs.has("pioneer") and Pioneers.count(w, me.season) == 1, "only the first one is a pioneer")
	check(Achievements.LIST.any(func(r: Array) -> bool: return r[0] == "pioneer"), "pioneer has an achievement")


func _wonders() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	for id: String in Wonders.LIST:
		check(TechTree.TECHS.has(Wonders.LIST[id][1]) and CutsceneWonder.LINES.has(id), "wonder %s has a tech and a scene" % id)
	me.techs["navigation"] = true
	me.gold = 1e6
	var st: Settlement = me.settlements[0]
	st.pop = 400.0
	var gold := Wonders.mult(me, "gold")
	w.scenes.clear()
	check(Wonders.build(w, me, st, "lighthouse") and Wonders.mult(me, "gold") > gold, "the lighthouse fills the treasury")
	check(w.scenes.has("wonder:lighthouse"), "a wonder plays its scene")
	check(CutsceneWonder.era_of("gate") == 8 and CutsceneWonder.era_of("garden") == 0, "wonder scenes know their era")
