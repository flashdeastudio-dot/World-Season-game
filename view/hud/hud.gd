@tool
class_name Hud
extends CanvasLayer

signal season_chosen(s: int)
signal speed_changed(v: float)
signal ability_pressed
signal overlay_closed(restart: bool)
signal zoom_in
signal zoom_out
signal zoom_home
signal landed
signal zoom_capital
signal mode_changed(mode: String)
signal level_changed(level: String)
signal acted
signal focus(cell: Vector2)
signal focus_capital

static var ui_w := 1280.0
static var ui_h := 720.0
static var applied_scale := 0.0

var world: World
var control: PlayerControl
var root_ui: Control
var top: HudWidgets.TopBar
var speed_buttons: Array[UiKit.IconButton] = []
var btn_people: HudWidgets.NavButton
var btn_mode: HudWidgets.NavButton
var btn_tech: HudWidgets.NavButton
var level_buttons := {}
var feed: HudWidgets.EventFeed
var minimap: HudWidgets.Minimap
var dial: UiKit.SeasonDial
var request_card: Control
var toast_box: VBoxContainer
var fly: LevelFly
var command: CommandPanel
var tech_panel: TechPanel
var army_panel: ArmyPanel
var space: SpaceView
var choice: ChoiceDialog
var victory_panel: VictoryPanel
var diplomacy: DiplomacyPanel
var saga: SagaPanel
var drawer: Drawer
var rivalry_panel: RivalryPanel
var chronicle: ChroniclePanel
var powers_bar: PowersBar
var contest_chip: ContestChip
var tutorial: Tutorial
var top_stack: VBoxContainer
var tab_buttons := {}
var galaxy: GalaxyView
var cutscene: Cutscene
var threat_chip: ThreatChip
var title: TitleMenu
var hospital: Hospital
var net_panel: NetPanel
var new_game: NewGamePanel
var handbook: Handbook
var notes_at := 0
var last_banner := ""
var overlay: CenterContainer
var overlay_title: Label
var overlay_body: Label
var overlay_ok: HudOverlay.TextButton
var overlay_cancel: HudOverlay.TextButton
var choice_box: HBoxContainer
var overlay_restarts := false
var ui_hidden := false
var level := "earth"
var earth_only: Array[Control] = []
var extra: HudExtra


static func short_num(v: float) -> String:
	if v >= 1000000.0:
		return "%.1fM" % (v / 1000000.0)
	if v >= 1000.0:
		return "%.1fK" % (v / 1000.0)
	return str(roundi(v))


func _theme() -> Theme:
	var t := Theme.new()
	t.default_font = Palette.sans()
	t.default_font_size = 15
	t.set_color("font_color", "Label", Palette.INK)
	return t


func setup(data: Texture2D, ctrl: PlayerControl) -> void:
	add_to_group("hud")
	control = ctrl
	var th := _theme()
	space = SpaceView.new(data)
	space.aim.connect(Levels.aim.bind(self))
	space.step.connect(Levels.step.bind(self))
	space.tug.connect(func(d: int, amount: float) -> void: fly.tug(d, amount))
	space.level_pick.connect(Levels.go.bind(self))
	space.acted.connect(func() -> void: acted.emit())
	add_child(space)
	galaxy = GalaxyView.new()
	galaxy.acted.connect(func() -> void: acted.emit())
	add_child(galaxy)
	fly = LevelFly.new(self)
	add_child(fly)
	var s := clampf(float(Global.gfx["ui_scale"]), 0.6, 1.0)
	Phone.on = Phone.wanted()
	if Phone.on:
		s = Phone.scale_for(ScreenFit.view())
	applied_scale = float(Global.gfx["ui_scale"])
	ScreenFit.built = ScreenFit.view()
	ui_w = ScreenFit.built.x / s
	ui_h = ScreenFit.built.y / s
	root_ui = Control.new()
	root_ui.size = Vector2(ui_w, ui_h)
	root_ui.scale = Vector2(s, s)
	root_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ui.theme = th
	add_child(root_ui)
	_build_top()
	_build_stack()
	_build_toolbar()
	_build_right(data)
	_build_bottom()
	_build_panels()
	_build_toasts()
	HudOverlay.build(self, th)
	if Phone.on:
		Phone.layout(self)


func _build_top() -> void:
	top = HudWidgets.TopBar.new()
	root_ui.add_child(top)
	top.custom_minimum_size.x = ui_w
	top.size.x = ui_w
	top.pick.connect(_on_pick)
	var hb := HBoxContainer.new()
	hb.position = Vector2(ui_w - 218, 4)
	hb.add_theme_constant_override("separation", 4)
	root_ui.add_child(hb)
	for opt: Array in [["pause", "Пауза", 0.0], ["play", "Скорость ×1", 1.0], ["play", "Скорость ×2", 2.0], ["fast", "Скорость ×4", 4.0]]:
		var b := UiKit.IconButton.new(opt[0], opt[1], 38.0)
		b.pressed.connect(func() -> void: speed_changed.emit(opt[2]))
		hb.add_child(b)
		speed_buttons.append(b)
	var gear := UiKit.IconButton.new("gear", "Меню (Esc)", 38.0)
	gear.pressed.connect(func() -> void: Signals.menu_requested.emit())
	hb.add_child(gear)


func _build_toolbar() -> void:
	var bar := VBoxContainer.new()
	bar.position = Vector2(8, 58)
	bar.add_theme_constant_override("separation", 6)
	root_ui.add_child(bar)
	btn_people = HudWidgets.NavButton.new("crown", "Народ", "Народ и города: стройка, армии, советы (Q)")
	btn_people.pressed.connect(func() -> void: set_mode("people"))
	btn_people.set_lit(true)
	btn_mode = HudWidgets.NavButton.new("flame", "Силы", "Силы стихии: тратят единство (Q)")
	btn_mode.pressed.connect(func() -> void: set_mode("powers"))
	btn_tech = HudWidgets.NavButton.new("tech", "Наука", "Дерево технологий (T)")
	btn_tech.pressed.connect(toggle_tech)
	for b in [btn_people, btn_mode, btn_tech]:
		bar.add_child(b)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	bar.add_child(gap)
	for g: String in Drawer.GROUPS:
		var def: Array = Drawer.GROUPS[g]
		var tb := HudWidgets.NavButton.new(def[0], def[1], def[2])
		tb.pressed.connect(
			func() -> void:
				drawer.world = world
				drawer.open_group(g)
		)
		bar.add_child(tb)
		tab_buttons[g] = tb
	var levels := HBoxContainer.new()
	levels.position = Vector2(ui_w - 270, 446)
	levels.add_theme_constant_override("separation", 6)
	root_ui.add_child(levels)
	for opt: Array in [
		["earth", "Земля (1)"],
		["orbit", "Орбита (2)"],
		["moon", "Луна (3)"],
		["mars", "Марс (4)"],
		["solar", "Солнечная система (5)"],
		["galaxy", "Галактика (6)"]
	]:
		var b := UiKit.IconButton.new(opt[0], opt[1], 40.0)
		b.pressed.connect(func() -> void: Levels.go(opt[0], self))
		levels.add_child(b)
		level_buttons[opt[0]] = b
	level_buttons["earth"].set_lit(true)


func _build_right(data: Texture2D) -> void:
	minimap = HudWidgets.Minimap.new(data)
	minimap.position = Vector2(ui_w - 224, 56)
	minimap.jump.connect(func(cell: Vector2) -> void: focus.emit(cell))
	root_ui.add_child(minimap)
	feed = HudWidgets.EventFeed.new()
	feed.position = Vector2(ui_w - 224, 236)
	root_ui.add_child(feed)
	var zoom := HBoxContainer.new()
	zoom.position = Vector2(ui_w - 224, 188)
	zoom.add_theme_constant_override("separation", 6)
	root_ui.add_child(zoom)
	earth_only.append_array([minimap, feed, zoom])
	for opt: Array in [["home", "Вся карта", zoom_home], ["target", "К моей столице", zoom_capital]]:
		var b := UiKit.IconButton.new(opt[0], opt[1], 40.0)
		var sig: Signal = opt[2]
		b.pressed.connect(func() -> void: sig.emit())
		zoom.add_child(b)


func _build_bottom() -> void:
	dial = UiKit.SeasonDial.new()
	dial.position = Vector2(6, ui_h - 184)
	dial.cast.connect(func() -> void: ability_pressed.emit())
	root_ui.add_child(dial)
	request_card = Control.new()
	request_card.custom_minimum_size = Vector2(460, 50)
	request_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	request_card.draw.connect(_draw_request)
	top_stack.add_child(request_card)
	earth_only.append_array([dial])
	powers_bar = PowersBar.new()
	powers_bar.position = Vector2(192, ui_h - 126)
	powers_bar.aim.connect(_on_power_aim)
	root_ui.add_child(powers_bar)


func _build_stack() -> void:
	top_stack = VBoxContainer.new()
	top_stack.position = Vector2(maxf(478.0, ui_w * 0.5 - 230.0), 56)
	top_stack.custom_minimum_size = Vector2(460, 0)
	top_stack.add_theme_constant_override("separation", 6)
	top_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ui.add_child(top_stack)
	contest_chip = ContestChip.new()
	contest_chip.opened.connect(func() -> void: open_tab("rivalry"))
	top_stack.add_child(contest_chip)
	threat_chip = ThreatChip.new()
	threat_chip.focus.connect(
		func(cell: Vector2) -> void:
			set_level("earth")
			focus.emit(cell)
	)
	top_stack.add_child(threat_chip)
	tutorial = Tutorial.new(top_stack)
	root_ui.add_child(tutorial)


func _build_panels() -> void:
	command = CommandPanel.new()
	command.position = Vector2(192, ui_h - 200)
	command.bottom = ui_h - 8.0
	command.control = control
	command.acted.connect(func() -> void: acted.emit())
	command.focus.connect(func(cell: Vector2) -> void: focus.emit(cell))
	root_ui.add_child(command)
	drawer = Drawer.new()
	drawer.tab_changed.connect(_on_tab)
	root_ui.add_child(drawer)
	army_panel = ArmyPanel.new()
	army_panel.control = control
	army_panel.focus.connect(func(cell: Vector2) -> void: focus.emit(cell))
	army_panel.acted.connect(func() -> void: acted.emit())
	diplomacy = DiplomacyPanel.new()
	diplomacy.acted.connect(
		func(msg: String) -> void:
			say(msg)
			acted.emit()
	)
	rivalry_panel = RivalryPanel.new()
	victory_panel = VictoryPanel.new()
	saga = SagaPanel.new()
	chronicle = ChroniclePanel.new()
	var pages := {"army": army_panel, "diplomacy": diplomacy, "rivalry": rivalry_panel, "victory": victory_panel, "saga": saga, "chronicle": chronicle}
	for id: String in pages:
		drawer.add_page(id, pages[id])
	extra = HudExtra.build(self)
	tech_panel = TechPanel.new()
	tech_panel.closed.connect(func() -> void: btn_tech.set_lit(false))
	add_child(tech_panel)
	choice = ChoiceDialog.new()
	choice.acted.connect(func() -> void: acted.emit())
	choice.open_tree.connect(toggle_tech)
	choice.open_tab.connect(open_tab)
	add_child(choice)
	cutscene = Cutscene.new()
	add_child(cutscene)
	hospital = Hospital.new()
	hospital.done.connect(func() -> void: focus_capital.emit())
	add_child(hospital)
	cutscene.finished.connect(
		func() -> void:
			if cutscene.last == "wake":
				hospital.open(world)
	)
	title = TitleMenu.new()
	add_child(title)
	title.visibility_changed.connect(func() -> void: root_ui.visible = not ui_hidden and not title.visible and not hospital.visible)
	net_panel = NetPanel.new()
	add_child(net_panel)
	title.net_requested.connect(net_panel.open)
	new_game = NewGamePanel.new()
	add_child(new_game)
	title.new_requested.connect(new_game.open)
	handbook = Handbook.new()
	handbook.process_mode = Node.PROCESS_MODE_ALWAYS
	handbook.add_to_group("handbook")
	add_child(handbook)
	earth_only.append_array([command])


func _build_toasts() -> void:
	toast_box = VBoxContainer.new()
	toast_box.custom_minimum_size = Vector2(460, 0)
	toast_box.add_theme_constant_override("separation", 6)
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_stack.add_child(toast_box)


func set_mode(m: String) -> void:
	if control.mode != m:
		toggle_mode()


func _on_pick(id: String) -> void:
	match id:
		"people", "powers":
			set_mode(id)
		"city":
			focus_capital.emit()
		"tech":
			toggle_tech()
		"rivalry":
			open_tab("rivalry")
		"void":
			set_level("earth")
			focus.emit(Vector2(world.void_spread.core) + Vector2(0.5, 0.5))


func toggle_mode() -> void:
	var m := "powers" if control.mode == "people" else "people"
	control.set_mode(m)
	btn_people.set_lit(m == "people")
	btn_mode.set_lit(m == "powers")
	mode_changed.emit(m)
	command.refresh(true)
	powers_bar.visible = Levels.on_map(level) and m == "powers"


func toggle_tech() -> void:
	tech_panel.world = world
	tech_panel.visible = not tech_panel.visible
	if tech_panel.visible:
		tech_panel.show_era()
	btn_tech.set_lit(tech_panel.visible)
	tech_panel.queue_redraw()


func open_tab(id: String) -> void:
	drawer.world = world
	drawer.toggle(id)


func _on_tab(tab: String) -> void:
	for g: String in tab_buttons:
		tab_buttons[g].set_lit(tab != "" and g == Drawer.group_of(tab))
	var open := tab != ""
	top_stack.position.x = 536.0 if open else maxf(478.0, ui_w * 0.5 - 230.0)
	command.set_narrow(open)
	powers_bar.set_narrow(open)


func _on_power_aim(kind: String) -> void:
	control.start_aim(kind)
	say("Выбери место на карте: %s" % Powers.LIST[kind.substr(6)][0])


func toggle_diplomacy() -> void:
	open_tab("diplomacy")


func toggle_victory() -> void:
	open_tab("victory")


func toggle_armies() -> void:
	open_tab("army")


func toggle_saga() -> void:
	open_tab("saga")


func toggle_rivalry() -> void:
	open_tab("rivalry")


func toggle_chronicle() -> void:
	open_tab("chronicle")


func set_level(l: String) -> void:
	if world != null and not Tutorial.unlocked(world, l):
		say("Откроется, когда народ доберётся туда")
		return
	level = l
	for k: String in level_buttons:
		level_buttons[k].set_lit(k == l)
	space.world = world
	for c in earth_only:
		c.visible = Levels.on_map(l) and c != command
	command.visible = Levels.on_map(l) and control.mode == "people"
	powers_bar.visible = Levels.on_map(l) and control.mode == "powers"
	Levels.orbit(self, l == "orbit")
	if Levels.on_map(l) or l == "orbit":
		space.visible = false
	elif l == "galaxy":
		space.visible = false
		galaxy.open(world)
	else:
		space.show_layer(l)
	level_changed.emit(l)


func toggle_ui() -> void:
	ui_hidden = not ui_hidden
	root_ui.visible = not ui_hidden


func _draw_request() -> void:
	if world == null or world.requests.active.is_empty():
		return
	var r := Rect2(Vector2.ZERO, request_card.size)
	HudWidgets.panel(request_card, r, Palette.GOLD)
	request_card.draw_string(Palette.sans_bold(), Vector2(12, 21), Lang.t(world.requests.text()), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 70, 14, Palette.INK)
	var left := maxi(0, int(world.requests.active["until"]) - world.day)
	request_card.draw_string(Palette.sans(), Vector2(12, 21), Lang.t("%d дн." % left), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 24, 12, Palette.INK_SOFT)
	HudWidgets.bar(request_card, Rect2(Vector2(12, 32), Vector2(r.size.x - 24, 8)), world.requests.progress(), Palette.GOLD)


func show_choice() -> void:
	HudOverlay.show_choice(self)


func show_message(title: String, body: String, button_text: String, restarts: bool, cancel: bool = false) -> void:
	HudOverlay.show_message(self, title, body, button_text, restarts, cancel)


func is_open() -> bool:
	return (
		overlay.visible
		or tech_panel.visible
		or extra.book.visible
		or choice.visible
		or cutscene.visible
		or title.visible
		or hospital.visible
		or net_panel.visible
		or new_game.visible
		or handbook.visible
	)


func _toast(text: String) -> void:
	var p := PanelContainer.new()
	var accent: Color = Palette.PEOPLE[world.player] if world != null else Palette.INK
	p.add_theme_stylebox_override("panel", UiKit.PaperBox.new(10.0, accent))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", Palette.sans_bold())
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", Palette.INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(430, 0)
	p.add_child(l)
	toast_box.add_child(p)
	while toast_box.get_child_count() > 2:
		var old := toast_box.get_child(0)
		toast_box.remove_child(old)
		old.queue_free()
	var tw := p.create_tween()
	tw.tween_interval(4.0)
	tw.tween_property(p, "modulate:a", 0.0, 0.8)
	tw.tween_callback(p.queue_free)


func say(text: String) -> void:
	if text != "":
		_toast(text)


func refresh(tick_time: float, speed: float, paused: bool) -> void:
	if world == null:
		return
	top.world = world
	top.queue_redraw()
	root_ui.visible = not ui_hidden and not title.visible and not hospital.visible
	top_stack.visible = Levels.on_map(level)
	if Time.get_ticks_msec() > notes_at and not title.visible:
		notes_at = Time.get_ticks_msec() + 2500
		for line: String in Achievements.check(world):
			say(line)
			Sfx.play(self, "achieve", 0.0)
		var tip := Achievements.tip(world)
		if tip != "":
			say(tip)
	var lit := [paused, not paused and speed < 2.0, not paused and speed >= 2.0 and speed < 4.0, not paused and speed >= 4.0]
	for k in speed_buttons.size():
		speed_buttons[k].set_lit(lit[k])
	feed.world = world
	feed.queue_redraw()
	minimap.world = world
	minimap.refresh_overlay()
	request_card.queue_redraw()
	if world.banner != last_banner and world.banner_ttl > 0:
		last_banner = world.banner
		_toast(world.banner)
	var me := world.player
	var cd := world.cooldowns[me]
	var full := maxf(1.0, float(world.ability_cooldown(me)))
	dial.world = world
	dial.cd_frac = clampf(cd / full, 0.0, 1.0)
	dial.cd_text = ("через %d с" % ceili(cd * tick_time / maxf(speed, 1.0))) if cd > 0 else "готово (пробел)"
	dial.queue_redraw()
	command.world = Levels.shown if Levels.shown != null else world
	if Levels.on_map(level):
		command.refresh()
	army_panel.world = world
	drawer.world = world
	drawer.refresh(false)
	powers_bar.world = world
	powers_bar.refresh()
	contest_chip.world = world
	contest_chip.refresh()
	tutorial.world = world
	tutorial.refresh()
	for k: String in level_buttons:
		level_buttons[k].visible = Tutorial.unlocked(world, k) and Tutorial.unlocked(world, "orbit")
	for g: String in tab_buttons:
		tab_buttons[g].visible = (Drawer.GROUPS[g][3] as Array).any(func(id: String) -> bool: return Tutorial.unlocked(world, id))
	extra.refresh(self)
	threat_chip.world = world
	threat_chip.refresh()
	galaxy.refresh()
	if not world.scenes.is_empty() and not cutscene.visible and not title.visible:
		var id: String = world.scenes.pop_front()
		if not Global.bench:
			cutscene.play(id, world.player)
	if tech_panel.visible:
		tech_panel.queue_redraw()
	space.world = world
	space.refresh()
	choice.world = world
	choice.refresh(overlay.visible or tech_panel.visible)
