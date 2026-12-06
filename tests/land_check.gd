class_name LandCheck
extends CheckBase


func run() -> void:
	_biomes()
	_year()
	_borders()
	_goods_and_sea()
	_pacing()
	_unlocks()
	_english()


func _biomes() -> void:
	var w := fresh()
	var seen := {}
	for i in World.N:
		seen[w.biome[i]] = true
	check(
		seen.has(Biomes.DESERT) and seen.has(Biomes.TUNDRA) and seen.has(Biomes.FOREST) and seen.has(Biomes.STEPPE),
		"the world has deserts, tundra, forests and steppes"
	)
	check(seen.size() >= 9, "the world has many biomes")
	var flame := w.peoples[World.SUMMER]
	var native := 0
	for st in flame.settlements:
		native += int(Biomes.native(World.SUMMER, Biomes.of(w, w.idx(st.pos.x, st.pos.y))))
	check(native >= 1, "the flame people starts in its native lands")
	check(Biomes.growth(Biomes.PLAINS) > Biomes.growth(Biomes.DESERT), "meadows feed more than deserts")


func _year() -> void:
	var w := fresh()
	check(Calendar.part(0) == Calendar.SPRING and Calendar.part(Calendar.PART * 3 + 1) == Calendar.WINTER, "the year has four parts")
	check(Calendar.growth(Calendar.PART * 3, Biomes.TUNDRA) < Calendar.growth(0, Biomes.TUNDRA), "winter slows growth in the north")
	var sea := -1
	for i in World.N:
		if Biomes.of(w, i) == Biomes.COLD_SEA and w.height[i] > MapGen.SHALLOW * 0.5:
			sea = i
			break
	w.day = Calendar.PART * 3 + 5
	check(sea < 0 or Calendar.frozen(w, sea), "cold seas freeze in winter")
	w.day = Calendar.PART * 2 - 1
	var me := w.peoples[w.player]
	var gold := me.gold
	w.day += 1
	Calendar.update(w)
	check(me.gold > gold, "autumn brings the harvest")


func _borders() -> void:
	var w := fresh()
	var me := w.peoples[w.player]
	for st in me.settlements:
		st.pop = 200.0
	var before := w.counts[me.season]
	for t in 64:
		w.day += 1
		Borders.update(w)
	check(w.counts[me.season] > before, "borders grow from cities")
	check(w.counts[World.NONE] > 0, "wild land is nobody's")
	var far := Vector2(MapGen.start((w.player + 2) % 4))
	check(not w.use_ability(w.player, far), "the power does not reach far lands")
	check(w.use_ability(w.player, Vector2(me.settlements[0].pos) + Vector2(0.5, 0.5)), "the power works near own cities")


func _goods_and_sea() -> void:
	var w := fresh()
	w.day = Goods.EVERY
	Goods.update(w)
	var any := 0
	for s in 4:
		any += Goods.count(w, s)
	check(any >= 3, "peoples own goods of their lands")
	var a := w.player
	var b := (w.player + 1) % 4
	var before := Goods.count(w, a)
	Goods.share(w, b, a)
	check(Goods.count(w, a) >= before, "trade brings foreign goods")


func _pacing() -> void:
	var w := fresh()
	var top := w.peoples[0]
	for st in top.settlements:
		st.pop = 900.0
	top.gold = 1000.0
	w.day = Pacing.EVERY * 10
	Pacing.update(w)
	check(int(w.stats.get("crisis", 0)) == 1, "a runaway leader meets a crisis")


func _unlocks() -> void:
	var w := fresh()
	var was := Global.bench
	Global.bench = false
	w.peoples[w.player].era = 0
	check(not Tutorial.unlocked(w, "moon") and Tutorial.unlocked(w, "earth"), "space opens with the eras")
	w.choices.flags["tut_all"] = true
	check(Tutorial.unlocked(w, "moon"), "skipping the tutorial opens everything")
	Global.bench = was


func _english() -> void:
	var was: String = Global.gfx.get("lang", "ru")
	Global.gfx["lang"] = "en"
	check(Lang.t("Урожай собран: +12 золота") == "Harvest gathered: +12 gold", "english translates numbers in lines")
	check(Lang.t("Наступила зима: снег лёг на север, реки встали") == "Winter has come: snow covers the north, rivers freeze", "english translates the year")
	check(Lang.t("Ярослав") == "Yaroslav" and Lang.t("Москва") == "Moskva", "names are transliterated")
	check(Lang.t_upper("НОВАЯ ЭПОХА") == "NEW ERA", "pixel titles translate")
	Global.gfx["lang"] = was
