@tool
class_name GalaxyPanel
extends PanelContainer

signal acted
signal open_system(i: int)

const WIDE := 256.0
const PLANET_NAMES := {"rocky": "скалы", "ocean": "океан", "desert": "пустыня", "ice": "лёд", "gas": "газовый гигант", "garden": "сад", "toxic": "ядовитая"}

var world: World
var selected := 0
var fleet := -1
var list: VBoxContainer
var signature := ""


func _init() -> void:
	list = PixelScreen.side_list(self, Palette.GOLD, WIDE)


func refresh(force: bool) -> void:
	if world == null:
		return
	var me := world.peoples[world.player]
	var g := world.galaxy
	var sig := (
		"%d|%d|%d|%d|%d|%s|%s" % [selected, fleet, roundi(me.gold / 200.0), g.fleets.size(), g.owned(world.player), str(g.systems[selected]), str(g.races)]
	)
	if sig == signature and not force:
		return
	signature = sig
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	_text("Галактика", 18, Palette.INK, true)
	var mine := g.owned(world.player)
	_text("Твоих систем: %d из %d. Каждая даёт казне и науке +%d%%." % [mine, g.systems.size(), roundi(Balance.STAR_BONUS * 100.0)], 12, Palette.GOLD, false)
	if not Galaxy.open_for(me):
		_text("Чтобы выйти к звёздам, изучи Варп-двигатель (эпоха Луны) и построй Космодром.", 12, Palette.DANGER, false)
	_system(g, me)
	_race(g, me)
	_fleets(g, me)
	_crusher(g, me)


func _button(title: String, note: String, enabled: bool, accent: Color, fn: Callable) -> void:
	var b := CommandPanel.CmdButton.new(title, note, enabled, accent)
	b.custom_minimum_size = Vector2(WIDE, 40)
	b.pressed.connect(
		func() -> void:
			fn.call()
			acted.emit()
			refresh(true)
	)
	list.add_child(b)


func _race(g: Galaxy, me: People) -> void:
	var owner := int(g.systems[selected]["owner"])
	if not StarRaces.is_race(owner):
		return
	var r := owner - StarRaces.BASE
	var race: Dictionary = g.races[r]
	var trait_def: Array = StarRaces.TRAITS[race["trait"]]
	_text("Раса %s: %s" % [race["name"], trait_def[0]], 14, GalaxyView.owner_color(owner), true)
	_text(
		"%s. Сила %d. С тобой: %s." % [trait_def[1], roundi(race["power"]), StarRaces.STANDING[StarRaces.standing(g, r, me.season)]],
		11,
		Palette.INK_SOFT,
		false
	)
	var pb := StarRaces.pact_block(world, g, r, me.season)
	_button(
		"Звёздный договор",
		"+%d%% казны и науки" % roundi(Balance.PACT_BONUS * 100.0) if pb == "" else pb,
		pb == "",
		Palette.GOOD,
		func() -> void: Actions.request(world, "race_pact", [r])
	)
	if not StarRaces.at_war(g, r, me.season):
		_button("Объявить войну", "их системы можно будет захватывать", true, Palette.DANGER, func() -> void: Actions.request(world, "race_war", [r]))


func _fleets(g: Galaxy, me: People) -> void:
	var mine := g.mine(me.season)
	if mine.is_empty():
		return
	_text("Твои флотилии: выбери, затем правый клик по системе", 13, Palette.GOLD, true)
	for k: int in mine:
		var f: Dictionary = g.fleets[k]
		var where: String = g.systems[int(f["at"])]["name"]
		var route: Array = f["path"]
		var state := "летит к %s" % g.systems[int(route[-1])]["name"] if not route.is_empty() else "стоит у %s" % where
		var lit := k == fleet
		_button("%s%s" % ["> " if lit else "", Galaxy.SHIPS[f["kind"]][0]], state, not lit, Palette.PEOPLE[me.season], func() -> void: fleet = k)
	if fleet >= 0 and fleet < g.fleets.size() and int(g.fleets[fleet]["owner"]) == me.season:
		_button(
			"Отправить выбранную сюда", g.systems[selected]["name"], true, Palette.GOLD, func() -> void: Actions.request(world, "star_order", [fleet, selected])
		)


func _crusher(g: Galaxy, me: People) -> void:
	if not Galaxy.open_for(me):
		return
	var k := Crusher.own(g, me.season)
	_text("Сокрушитель миров", 14, Palette.SPACE["crystal"], true)
	if k < 0:
		var why := Crusher.build_block(world, me)
		var note := "%d золота, %d дней стройки. Все народы его испугаются" % [roundi(Crusher.COST), Crusher.BUILD_DAYS] if why == "" else why
		_button("Заложить Сокрушитель", note, why == "", Palette.SPACE["crystal"], func() -> void: Actions.request(world, "crusher_build", []))
		return
	var f: Dictionary = g.fleets[k]
	var where: String = g.systems[int(f["at"])]["name"]
	var why2 := Crusher.fire_block(world, me.season, k)
	_text("Стоит у %s. Выбери его в списке флотилий, чтобы двигать." % where, 11, Palette.INK_SOFT, false)
	_button(
		"Расколоть планету", "у %s" % where if why2 == "" else why2, why2 == "", Palette.DANGER, func() -> void: Actions.request(world, "crusher_fire", [k])
	)


func _defense(g: Galaxy, me: People) -> void:
	var sys: Dictionary = g.systems[selected]
	var owner := int(sys["owner"])
	if owner < 0:
		return
	var full := g.defense_of(world, selected)
	var lv := Landing.fort(sys)
	_text(
		"Орбита: защита %d из %d (станция ур. %d из %d, флоты хозяина)" % [roundi(Siege.left(world, g, selected)), roundi(full), lv, Balance.FORT_MAX],
		11,
		Palette.INK,
		false
	)
	_text("Планеты: гарнизон %d. Пока планеты не взяты, они строят корабли." % roundi(Landing.garrison(world, g, selected)), 11, Palette.INK, false)
	var orbit := int(sys.get("orbit", -1))
	if orbit >= 0:
		var whose: String = "твоя" if orbit == me.season else "у " + World.PEOPLE_GEN[orbit]
		_text("Орбита %s: дальше нужен десант, бомбардировщики ослабят гарнизон" % whose, 11, Palette.GOLD, true)
	if owner == me.season:
		var why := Landing.fort_block(g, me, selected)
		var note := "%d золота: защита орбиты выше" % roundi(Landing.fort_cost(sys)) if why == "" else why
		_button("Усилить станцию", note, why == "", Palette.GOOD, func() -> void: Actions.request(world, "star_fort", [selected]))
	if selected == Galaxy.CORE and not Galaxy.core_open(me):
		_text(
			"К Ядру ведёт только технология Путь к Ядру: нужно %d систем под полным контролем, у тебя %d." % [Balance.CORE_STARS, me.stars],
			11,
			Palette.DANGER,
			false
		)


func _text(t: String, fs: int, col: Color, bold: bool) -> void:
	list.add_child(UiKit.label(t, fs, col, bold, WIDE))


func _system(g: Galaxy, me: People) -> void:
	var sys: Dictionary = g.systems[selected]
	var owner := int(sys["owner"])
	_text(sys["name"] + (" (ядро галактики)" if selected == 1 else ""), 16, Palette.INK_VOID, true)
	var who := "свободна"
	if owner >= 0 and owner < 4:
		who = "у " + World.PEOPLE_GEN[owner]
	elif owner == Galaxy.GUARDS:
		who = "Хранители, защита %d" % roundi(Siege.left(world, g, selected))
	_text("Хозяин: " + who, 12, Palette.INK_SOFT, false)
	_defense(g, me)
	var open_btn := HudOverlay.TextButton.new("Открыть систему", true)
	open_btn.custom_minimum_size = Vector2(WIDE, 34)
	open_btn.pressed.connect(func() -> void: open_system.emit(selected))
	list.add_child(open_btn)
	if g.explored(selected, me.season):
		var names: PackedStringArray = []
		for planet: String in sys["planets"]:
			names.append(PLANET_NAMES.get(planet, planet))
		_text("Планеты: " + ", ".join(names), 12, Palette.INK, false)
	else:
		_text("Система не исследована: пошли разведчика.", 12, Palette.INK_SOFT, false)
	for kind: String in Galaxy.SHIPS:
		if kind == "crusher":
			continue
		var def: Array = Galaxy.SHIPS[kind]
		var to := selected if kind != "scout" else 0
		var block := g.send_block(world, me, kind, to)
		var note := "%d золота, %s" % [roundi(def[1]), def[2]] if block == "" else block
		var fight := Galaxy.POWER.has(kind) or kind == "troops"
		if kind == "troops" and block == "":
			var held := int(sys.get("orbit", -1)) == me.season
			note = (
				"%d: десант %d против гарнизона %d"
				% [roundi(def[1]), roundi(g.war_power(me) * Balance.TROOP_POWER), roundi(Landing.garrison(world, g, selected))]
			)
			if not held:
				note += ", сначала возьми орбиту"
		elif fight and block == "":
			var power := g.war_power(me) * float(Galaxy.POWER[kind])
			note = "%d: сила %d против %d" % [roundi(def[1]), roundi(power + Siege.power_at(g, me.season, selected)), roundi(Siege.left(world, g, selected))]
		var b := CommandPanel.CmdButton.new(def[0], note, block == "", Palette.DANGER if fight else Palette.GOLD)
		b.custom_minimum_size = Vector2(WIDE, 40)
		b.badge = "army" if fight else "galaxy"
		b.pressed.connect(
			func() -> void:
				Actions.request(world, "star_send", [kind, to])
				acted.emit()
				refresh(true)
		)
		list.add_child(b)
	var mine := 0
	for f in g.fleets:
		if int(f["owner"]) == me.season:
			mine += 1
	_text("Твоих кораблей в пути и на стоянке: %d" % mine, 11, Palette.INK_SOFT, false)
