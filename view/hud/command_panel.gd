@tool
class_name CommandPanel
extends Control

signal acted
signal focus(cell: Vector2)

const ICONS := {
	"Призвать": "crown",
	"Гранты": "book",
	"Праздник": "flame",
	"К городу": "crown",
	"К армии": "army",
	"Советник": "council",
	"Стоп всем": "pause",
	"Наука": "tech",
	"События": "scroll",
	"Уклон": "gear",
	"Советы": "goal",
	"Казна": "coin",
	"Знания": "book",
	"Оборона": "stone",
	"Особые": "orbit",
	"Чудо": "trophy",
	"Армия": "army",
	"Ядерный удар": "nuke",
	"Стоять": "pause",
	"Распустить": "people",
	"Снять выбор": "minus",
}
const BUILD_ICONS := {
	"farm": "summer",
	"market": "coin",
	"hospital": "plus",
	"workshop": "hammer",
	"university": "book",
	"temple": "people",
	"walls": "stone",
	"barracks": "army",
	"aa": "target",
	"dronehub": "orbit",
	"shield": "eye",
	"qshield": "galaxy",
	"airfield": "cloud",
	"silo": "nuke",
	"spaceport": "orbit",
}
const TABS := {
	"advice": ["Советы", "что строить сейчас", []],
	"growth": ["Казна", "поля, рынки, лечебницы", ["farm", "market", "hospital"]],
	"mind": ["Знания", "мастерские, университеты, дома общины", ["workshop", "university", "temple"]],
	"defense": ["Оборона", "стены, казармы, щиты", ["walls", "barracks", "aa", "dronehub", "shield", "qshield"]],
	"special": ["Особые", "аэродром, шахта, космодром, чудо", ["airfield", "silo", "spaceport"]],
}

var world: World
var control: PlayerControl
var title: Label
var info: Label
var grid: GridContainer

var portrait: TextureRect
var city_tab := "advice"
var portrait_key := ""
var narrow := false
var signature := ""
var fns: Array[Callable] = []
var box: PanelContainer
var bottom := 600.0
var left := 192.0
var page := ""


class CmdButton:
	extends BaseButton
	var text := ""
	var note := ""
	var icon := ""
	var badge := "orbit"
	var col := Palette.INK

	func _init(t: String, n: String, enabled: bool, accent: Color, ic: String = "") -> void:
		set_face(t, n, enabled, accent, ic)
		custom_minimum_size = Vector2(90, 112) if ic != "" else Vector2(182, 44)
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func set_face(t: String, n: String, enabled: bool, accent: Color, ic: String = "") -> void:
		text = t
		note = n
		icon = ic
		tooltip_text = n
		disabled = not enabled
		col = accent
		queue_redraw()

	static func fit(font: Font, t: String, fs: int, w: float) -> String:
		if font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= w:
			return t
		while t.length() > 1 and font.get_string_size(t + "..", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w:
			t = t.left(-1)
		return t.strip_edges() + ".."

	func _draw() -> void:
		if icon == "":
			_draw_flat()
			return
		var hot := is_hovered() and not disabled
		var base := minf(32.0, size.x / 2.0 - 6.0)
		var c := Vector2(size.x / 2.0, 36.0)
		var r := base + (2.0 if hot else 0.0)
		var face := col if not disabled else Palette.PANEL_EDGE
		draw_circle(c + Vector2(0, 3), r + 3.0, Palette.SHADOW)
		draw_circle(c, r + 3.0, Palette.OUTLINE)
		draw_circle(c, r, face.lightened(0.15) if hot else face)
		draw_arc(c, r * 0.8, PI * 1.1, PI * 1.5, 10, Color(1, 1, 1, 0.45 if not disabled else 0.15), 3.0)
		var ink := Palette.OUTLINE if not disabled else Palette.INK_SOFT.darkened(0.3)
		PixelIcons.draw(self, icon, c, floorf(base * 0.112 * 4.0) / 4.0, ink, face.darkened(0.35))
		var font := Palette.sans_bold()
		var shown := CmdButton.fit(font, Lang.t(text), 13, size.x - 4.0)
		var tc := Palette.INK if not disabled else Palette.INK_SOFT
		draw_string_outline(font, Vector2(0, 86), shown, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, 4, Palette.OUTLINE)
		draw_string(font, Vector2(0, 86), shown, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, tc)
		var small := CmdButton.fit(Palette.sans(), Lang.t(note), 11, size.x - 4.0)
		draw_string(Palette.sans(), Vector2(0, 103), small, HORIZONTAL_ALIGNMENT_CENTER, size.x, 11, Palette.GOLD if not disabled else Palette.INK_SOFT)

	func _draw_flat() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var face := Palette.PAPER_DARK if not is_hovered() or disabled else Palette.PANEL_EDGE
		draw_rect(r, face)
		draw_rect(r, Color(col, 0.9 if not disabled else 0.3), false, 1.5)
		var ink := Palette.INK if not disabled else Palette.INK_SOFT
		var c := Vector2(22, size.y / 2.0)
		var bf := col if not disabled else Palette.PANEL_EDGE
		draw_circle(c, 17.0, Palette.OUTLINE)
		draw_circle(c, 15.0, bf)
		PixelIcons.draw(self, badge, c, 2.0, Palette.OUTLINE if not disabled else Palette.INK_SOFT.darkened(0.3), bf.darkened(0.35))
		var w := size.x - 50.0
		draw_string(Palette.sans_bold(), Vector2(44, 18), CmdButton.fit(Palette.sans_bold(), Lang.t(text), 13, w), HORIZONTAL_ALIGNMENT_LEFT, w, 13, ink)
		var small := CmdButton.fit(Palette.sans(), Lang.t(note), 11, w)
		draw_string(Palette.sans(), Vector2(44, 35), small, HORIZONTAL_ALIGNMENT_LEFT, w, 11, Palette.GOLD if not disabled else Palette.INK_SOFT)


func _init() -> void:
	custom_minimum_size = Vector2(770, 0)
	size = Vector2(770, 150)
	box = PanelContainer.new()
	box.add_theme_stylebox_override("panel", UiKit.PaperBox.new(10.0, Palette.GOLD))
	add_child(box)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	box.add_child(vb)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	vb.add_child(top)
	portrait = TextureRect.new()
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.custom_minimum_size = Vector2(128, 88)
	portrait.visible = false
	top.add_child(portrait)
	var texts := VBoxContainer.new()
	top.add_child(texts)
	title = _label(texts, 16, Palette.INK, true)
	info = _label(texts, 12, Palette.INK_SOFT, false)
	grid = GridContainer.new()
	grid.columns = 8
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 2)
	vb.add_child(grid)


func _label(parent: Node, fs: int, col: Color, bold: bool) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", Palette.sans_bold() if bold else Palette.sans())
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(746, 0)
	parent.add_child(l)
	return l


func refresh(force: bool = false) -> void:
	if world == null or control == null:
		return
	visible = control.mode == "people"
	if not visible:
		return
	var me := world.peoples[world.player]
	var actions := _actions(me)
	var sig := str(actions) + title.text
	if sig == signature and not force:
		return
	signature = sig
	fns.clear()
	for a: Array in actions:
		fns.append(a[4])
	if grid.get_child_count() == actions.size():
		for k in actions.size():
			var a: Array = actions[k]
			var old: CmdButton = grid.get_child(k)
			old.set_face(a[0], a[1], a[2], a[3], _icon(a))
		_place.call_deferred()
		return
	for c in grid.get_children():
		grid.remove_child(c)
		c.queue_free()
	for k in actions.size():
		var a: Array = actions[k]
		var b := CmdButton.new(a[0], a[1], a[2], a[3], _icon(a))
		b.pressed.connect(_press.bind(k))
		grid.add_child(b)
	_place.call_deferred()


func _icon(a: Array) -> String:
	if a.size() > 5:
		return a[5]
	var t := String(a[0]).trim_prefix("> ")
	for key: String in ICONS:
		if t.begins_with(key):
			return ICONS[key]
	return "hammer"


func _press(k: int) -> void:
	if k < fns.size():
		fns[k].call()
	acted.emit()
	refresh(true)


func _fit() -> void:
	var width := (560.0 if narrow else 746.0) - (138.0 if portrait.visible else 0.0)
	for l in [title, info]:
		l.custom_minimum_size.x = width


func set_narrow(on: bool) -> void:
	left = 532.0 if on else 192.0
	position.x = left
	narrow = on
	_fit()
	box.reset_size()
	_place.call_deferred()


func _place() -> void:
	var n := maxi(1, grid.get_child_count())
	grid.columns = n
	var w := clampf(floorf((Hud.ui_w - left - 44.0) / n) - 4.0, 60.0, 90.0)
	for c: Control in grid.get_children():
		c.custom_minimum_size.x = w
	grid.reset_size()
	box.size = Vector2.ZERO
	box.reset_size()
	position.y = bottom - box.size.y
	position.x = maxf(left, floorf((Hud.ui_w - box.size.x) * 0.5))


func _actions(me: People) -> Array:
	portrait.visible = control.sel_city != null
	if portrait.visible:
		var st := control.sel_city
		var key := CityArt.signature(me, st, me.settlements.find(st) == me.capital_index(), world)
		if key != portrait_key:
			portrait_key = key
			portrait.texture = ImageTexture.create_from_image(CityArt.render(me, st, me.settlements.find(st) == me.capital_index(), world))
	_fit()
	info.visible = control.sel_city != null or control.sel_army != null
	if control.sel_city != null:
		return _city_actions(me, control.sel_city)
	if control.sel_army != null:
		return _army_actions(me, control.sel_army)
	if page == "war":
		return _war_actions(me)
	title.text = (
		"%s: казна %s, жалованье %d в день, армий %d, городов %d"
		% [World.PEOPLE[me.season], Hud.short_num(me.gold), roundi(Economy.upkeep(me)), me.armies.size(), me.settlements.size()]
	)
	info.text = (
		"%s. Ресурсы: %s. Товары: %s. Климат: %d%%. Караванов: %d."
		% [Seasons.trait_of(me.season)[0], Deposits.summary(me), Goods.summary(world, me.season), roundi(world.climate), _caravans(me)]
	)
	var gb := Economy.grant_block(me)
	var fb := Economy.festival_block(me)
	var grant_note := "%s в науку" % Hud.short_num(me.gold * Balance.GRANT_SHARE) if gb == "" else gb
	var fest_note := "%d золота" % roundi(Economy.festival_cost(me)) if fb == "" else fb
	var out: Array = []
	for k in me.greats.size():
		var who: Dictionary = me.greats[k]
		var kind: String = who["kind"]
		out.append(
			[
				"Призвать: %s %s" % [Realm.GREATS[kind][0], who["name"]],
				Realm.GREATS[kind][1],
				true,
				Palette.GOLD,
				func() -> void: Actions.request(world, "great", [k])
			]
		)
	return (
		SpaceBar.general(self)
		+ out
		+ [
			["Гранты", grant_note, gb == "", Palette.SPACE["lab"], func() -> void: Actions.request(world, "grant", [])],
			["Праздник", fest_note, fb == "", Palette.FAITH, func() -> void: Actions.request(world, "festival", [])],
			["К городу", "Tab", true, Palette.INK, func() -> void: focus.emit(control.cycle("city"))],
			["К армии", "R", not me.armies.is_empty(), Palette.INK, func() -> void: focus.emit(control.cycle("army"))],
			["Стратегия", Strategy.NAMES[Strategy.of(me)], true, Palette.DANGER, func() -> void: page = "war", "army"],
			["Советник", "войска: вкл" if world.advisor else "войска: выкл", true, Palette.GOOD, func() -> void: world.advisor = not world.advisor],
			["Стоп всем", "оборона", not me.armies.is_empty(), Palette.INK, func() -> void: _hold_all(me)],
			["Наука", "сама" if world.auto_research else "выбираю я", true, Palette.GOLD, func() -> void: world.auto_research = not world.auto_research],
			["События", "сами" if world.auto_choices else "решаю я", true, Palette.GOLD, func() -> void: Global.set_auto_events(world, not world.auto_choices)],
		]
	)


func _war_actions(me: People) -> Array:
	title.text = "Стратегия войны: %s. Сейчас: %s" % [World.PEOPLE[me.season], Strategy.NAMES[Strategy.of(me)]]
	var arty := Strategy.arty(me)
	info.visible = true
	var tail := ", береговые батареи" if me.techs.has("coast_guns") else ""
	info.text = "Стратегией правит советник войск. Артиллерия: уровень %d%s. " % [arty, tail]
	info.text += "За морем без города, порта или пристани армия слабеет. В окружении войска тают, при слабом единстве сдаются."
	var icons := {"mass": "army", "free": "flame", "land": "target", "cities": "stone"}
	var out: Array = []
	for kind: String in Strategy.KINDS:
		var on := Strategy.of(me) == kind
		out.append(
			[
				Strategy.NAMES[kind],
				"выбрано" if on else Strategy.HINTS[kind],
				true,
				Palette.GOLD if on else Palette.DANGER,
				func() -> void:
					Actions.request(world, "stance", [kind])
					world.advisor = true,
				icons[kind]
			]
		)
	out.append(["Назад", "к народу", true, Palette.INK, func() -> void: page = "", "minus"])
	return out


func _caravans(me: People) -> int:
	var n := 0
	for c in world.caravans:
		if int(c["o"]) == me.season:
			n += 1
	return n


func _city_actions(me: People, st: Settlement) -> Array:
	var lv := People.level(st.pop)
	title.text = (
		"%s: %d жит. | казна %s, дерево %d, камень %d" % [People.LEVEL_NAMES[lv], roundi(st.pop), Hud.short_num(me.gold), roundi(me.wood), roundi(me.stone)]
	)
	var built: PackedStringArray = []
	for id: String in Buildings.ORDER:
		if Buildings.level_of(st, id) > 0:
			built.append("%s %d" % [Buildings.NAMES[id], Buildings.level_of(st, id)])
	var wonder := Wonders.in_city(st)
	if wonder != "":
		built.append("чудо: " + Wonders.LIST[wonder][0])
	info.text = "%s. Построено: " % CityNames.of(st, me.season) + (", ".join(built) if not built.is_empty() else "пока ничего")
	var out: Array = []
	var focus: Array = CityFocus.LIST[CityFocus.of(st)]
	out.append(["Уклон", String(focus[0]), true, Palette.GOLD, func() -> void: Actions.request(world, "focus", [st.pos])])
	for tab: String in TABS:
		var lit := tab == city_tab
		out.append([TABS[tab][0], TABS[tab][1], not lit, Palette.INK_SOFT, func() -> void: city_tab = tab])
	var ids: Array = CityPlanner.advice(world, me, st, 3) if city_tab == "advice" else TABS[city_tab][2]
	for id: String in ids:
		var reason := Buildings.block_reason(me, st, id)
		if reason == "предел" or reason.begins_with("нужно") or reason.begins_with("нужен") or reason == "одно на народ" or reason == "не здесь":
			continue
		var next := Buildings.level_of(st, id) + 1
		var name: String = Buildings.NAMES[id] + (" %d" % next if next > 1 else "")
		var price := "%d зол., %d дер., %d кам." % [roundi(Buildings.cost(st, id)), roundi(Timber.wood_cost(st, id)), roundi(Timber.stone_cost(st, id))]
		var note := price if reason == "" else "нужно %s; %s" % [reason, price]
		out.append([name, note, reason == "", Palette.GOLD, func() -> void: Actions.request(world, "build", [st.pos, id]), BUILD_ICONS.get(id, "hammer")])
	if city_tab in ["advice", "special"]:
		_wonder_offer(me, st, out)
		_army_offer(me, st, out)
	return out + SpaceBar.city(self, st)


func _wonder_offer(me: People, st: Settlement, out: Array) -> void:
	for id: String in Wonders.LIST:
		var wr := Wonders.block_reason(world, me, st, id)
		if wr == "" or wr.begins_with("казна"):
			var def: Array = Wonders.LIST[id]
			out.append(
				[
					"Чудо: " + def[0],
					"%d золота, %s" % [roundi(def[2]), def[3]] if wr == "" else wr,
					wr == "",
					Palette.INK_VOID,
					func() -> void: Actions.request(world, "wonder", [st.pos, id])
				]
			)
			return


func _army_offer(me: People, st: Settlement, out: Array) -> void:
	var rr := Command.recruit_block(world, st)
	out.append(
		[
			"Армия",
			"%d золота" % roundi(Balance.RECRUIT_COST) if rr == "" else rr,
			rr == "",
			Palette.DANGER,
			func() -> void: control.select_army(Actions.recruit(world, st))
		]
	)
	if Nukes.silo_of(me) >= 0:
		var nr := Nukes.block_reason(me)
		out.append(["Ядерный удар", "выбери цель" if nr == "" else nr, nr == "", Palette.DANGER, func() -> void: control.start_aim("nuke")])


func _army_actions(me: People, a: Army) -> Array:
	var squad := control.squad
	var men := 0.0
	for x in squad:
		men += x.size
	if squad.size() > 1:
		title.text = "Отряд: %d армий, %d воинов" % [squad.size(), CitySiege.men(men)]
	else:
		title.text = "%s: %d воинов, %s" % [Balance.UNIT_NAMES[a.kind], CitySiege.men(a.size), _status(a)]
	info.text = "Нажми на карту: марш строем, на чужой город: атака. Shift и рамка мышью или кнопка Рамка: выбрать несколько армий."
	var many := squad.size() > 1
	var big := a.size >= Squad.SPLIT_MIN
	return [
		["Стоять", "держать позицию", true, Palette.INK, func() -> void: control.squad_order("hold"), "pause"],
		["Охрана", "к границе у врага", true, Palette.GOOD, func() -> void: control.squad_order("guard"), "stone"],
		["Домой", "к своему городу", true, Palette.INK, func() -> void: control.squad_order("home"), "home"],
		["В атаку", "ближайший враг", true, Palette.DANGER, func() -> void: control.squad_order("charge"), "target"],
		["Рядом", "армии вокруг", me.armies.size() > 1, Palette.GOLD, func() -> void: control.pick_near(6.0), "eye"],
		["Все армии", "%d" % me.armies.size(), me.armies.size() > 1, Palette.GOLD, func() -> void: control.pick_all(), "army"],
		["Рамка", "выбрать рамкой", me.armies.size() > 1, Palette.GOLD, func() -> void: control.box.arm(), "plus"],
		["Объединить", "в одну армию", many, Palette.INK, func() -> void: control.squad_order("merge"), "handshake"],
		["Разделить", "на две" if big else "мало воинов", big, Palette.INK, func() -> void: control.squad_order("split"), "people"],
		["Распустить", "жители вернутся", true, Palette.INK_SOFT, func() -> void: control.squad_order("disband"), "skull"],
		["Снять выбор", "Esc", true, Palette.INK_SOFT, func() -> void: control.clear(), "minus"],
	]


func _status(a: Army) -> String:
	if a.fight > 0:
		return "сражается"
	if a.target != Command.NO_TARGET:
		return "идёт в бой"
	if a.post:
		return "на охране"
	return "на марше" if Vector2(a.pos).distance_to(Command.goal_of(a)) > 0.5 else "стоит"


func _hold_all(me: People) -> void:
	for a in me.armies:
		Command.order(world, a, a.pos)
