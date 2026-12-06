class_name SeaCheck
extends CheckBase


func run() -> void:
	_map()
	_sea()
	_council()
	_goals_rulers()
	_scenarios()
	_focus_lang()


func _map() -> void:
	var w := fresh()
	var water := 0
	for i in World.N:
		if w.terrain[i] == World.WATER:
			water += 1
	check(World.W >= 170 and water > World.N / 6, "the bigger map has seas")
	var deep := 0
	for i in World.N:
		if w.terrain[i] == World.WATER and w.height[i] < MapGen.SHALLOW * 0.3:
			deep += 1
	check(deep > 100, "seas have deep water")
	for s in 4:
		var c := Vector2i(MapGen.start(s))
		check(w.terrain[w.idx(c.x, c.y)] != World.WATER, "start %d is on land" % s)
	check(w.season[w.idx(World.W / 2, World.H / 2)] == World.VOID, "the void sits in the middle")


func _sea() -> void:
	var w := fresh()
	var sea := w.plus.sea
	var pair := _two_ports(w)
	check(not pair.is_empty(), "the world has ports")
	if pair.is_empty():
		return
	var path := sea.route(w, Sea.harbor_of(w, pair[0]), Sea.harbor_of(w, pair[1]))
	check(path.size() > 2, "a sea route connects two ports")
	var me := w.peoples[w.player]
	var gold := me.gold
	sea.ships.append({"id": 1, "k": "trade", "o": me.season, "pos": path[path.size() - 2], "path": path, "i": path.size() - 2, "to": -1})
	for k in 20:
		sea.update(w)
	check(me.gold > gold and int(w.stats.get("sea_trade", 0)) >= 1, "a trade ship brings gold home")
	var at := path[0]
	sea.ships.append({"id": 2, "k": "trade", "o": me.season, "pos": at, "path": path, "i": 0, "to": -1})
	sea.ships.append({"id": 3, "k": "pirate", "o": -1, "pos": at, "goal": at, "hp": 2, "loot": 0})
	sea._meet(w)
	check(int(w.stats.get("robbed", 0)) == 1, "pirates rob a trade ship")
	sea.ships.append({"id": 4, "k": "war", "o": me.season, "pos": at, "goal": at, "hp": 3})
	for k in 6:
		sea._meet(w)
	check(sea.count(-1, "pirate") == 0 or sea.count(me.season, "war") == 0, "warships fight pirates")


func _two_ports(w: World) -> Array:
	var out := []
	for s in 4:
		for t in 400:
			var c := Vector2i(MapGen.start(s)) + Vector2i((t * 7) % 40 - 20, (t * 13) % 30 - 15)
			if w.inside(c.x, c.y) and w.terrain[w.idx(c.x, c.y)] == World.LAND and MapGen.harbor(w, c).x >= 0:
				out.append(Settlement.make(c, 0.0, 0))
				break
	for a in out.size():
		for b in range(a + 1, out.size()):
			if w.plus.sea.route(w, Sea.harbor_of(w, out[a]), Sea.harbor_of(w, out[b])).size() > 2:
				return [out[a], out[b]]
	return []


func _council() -> void:
	var w := fresh()
	w.day = Council.FIRST
	Council.update(w)
	check(not w.plus.session.is_empty(), "the council opens a session")
	var law: String = w.plus.session["law"]
	check(w.choices.queue.has("council_" + law) and not EventBook.find("council_" + law).is_empty(), "the player gets a vote")
	w.choices.flags["council_buy"] = true
	w.peoples[w.player].gold = 1000.0
	w.day += Council.VOTE_DAYS
	Council.update(w)
	check(w.plus.session.is_empty() and Council.has(w, law), "bought votes pass the law")
	check(Annals.of_kind(w, "law").size() == 1, "the law is written in the annals")


func _goals_rulers() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	me.gold = 5000.0
	w.day = 3
	Goals.update(w)
	check(Goals.done(w, "g0c"), "a goal of the era is done")
	check(Annals.of_kind(w, "goal").size() >= 1, "goals go to the annals")
	me.leader["age"] = 90
	var name := Rulers.title(me)
	for k in 30:
		w.day = Rulers.YEAR * (k + 1) + 7
		Rulers.update(w)
	check(Rulers.title(me) != name or Rulers.age(me) < 90, "an old ruler is succeeded")
	check(Rulers.mult(me, "science") >= 1.0, "rulers give bonuses")


func _scenarios() -> void:
	var w := World.new()
	w.options = Scenarios.prepare({"scenario": "alone", "map": "continents"})
	w.generate(4242)
	var a := (w.player + 1) % 4
	var b := (w.player + 2) % 4
	check(w.day < w.ally_until[w.pair(a, b)], "in one against three the bots are allied")
	check(Scenarios.prepare({"scenario": "mars"})["era"] >= 3, "the race to Mars starts later")
	var d1 := Scenarios.daily_options(20261127)
	check(d1 == Scenarios.daily_options(20261127) and int(d1["seed"]) == 20261127, "the daily challenge is the same for everyone")
	check(Scenarios.score(w) >= 0, "the daily score is counted")


func _focus_lang() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	var base := CityFocus.mult(me, "science")
	for st in me.settlements:
		st.focus = "science"
	check(CityFocus.mult(me, "science") > base, "a science focus speeds up science")
	check(CityFocus.next(me.settlements[0]) != "science", "the focus cycles")
	var was: String = Global.gfx.get("lang", "ru")
	Global.gfx["lang"] = "en"
	check(Lang.t("Карта: Архипелаг") == "Map: Archipelago", "english translates formatted lines")
	Global.gfx["lang"] = "ru"
	check(Lang.t("Карта: Архипелаг") == "Карта: Архипелаг", "russian stays as is")
	Global.gfx["lang"] = was
