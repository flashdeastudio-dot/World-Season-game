class_name NetPanel
extends CenterContainer

signal host_new
signal host_saved
signal begin

const W := 520.0

var list: VBoxContainer
var cards: HBoxContainer
var status: Label
var address: LineEdit
var manual: HBoxContainer


class PickCard:
	extends BaseButton
	var season := 0
	var who := ""
	var mine := false

	func _init(s: int) -> void:
		season = s
		custom_minimum_size = Vector2(122, 132)
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _draw() -> void:
		var col: Color = Palette.PEOPLE[season]
		var lift := Vector2(0, -3) if is_hovered() and not disabled else Vector2.ZERO
		HudWidgets.panel(self, Rect2(lift, size), Palette.GOLD if mine else col)
		var c := lift + Vector2(size.x * 0.5, 40)
		draw_circle(c, 30, Color(col, 0.25))
		draw_circle(c, 23, col if not disabled or mine else col.darkened(0.5))
		UiKit.glyph(self, season, c, 14, Palette.PAPER)
		draw_string(Palette.sans_bold(), lift + Vector2(0, 88), Lang.t(World.NAMES[season]), HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, Palette.INK)
		var ink := Palette.GOLD if mine else (Palette.GOOD if who == "" else Palette.INK_SOFT)
		var text := "ты" if mine else (who if who != "" else "свободно")
		draw_string(Palette.sans(), lift + Vector2(0, 112), Lang.t(text), HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, ink)


func _init() -> void:
	var vb := UiKit.modal(self, W, "Сетевая игра по Wi-Fi")
	status = UiKit.label("Все игроки должны быть в одной сети Wi-Fi.", 12, Palette.INK_SOFT, false, W)
	vb.add_child(status)
	cards = HBoxContainer.new()
	cards.add_theme_constant_override("separation", 8)
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(cards)
	for s in 4:
		var card := PickCard.new(s)
		card.pressed.connect(func() -> void: Net.pick(s))
		cards.add_child(card)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	vb.add_child(list)
	manual = HBoxContainer.new()
	manual.add_theme_constant_override("separation", 6)
	vb.add_child(manual)
	address = LineEdit.new()
	address.placeholder_text = "адрес хоста, например 192.168.1.5"
	address.custom_minimum_size = Vector2(W - 160, 38)
	manual.add_child(address)
	var go := HudOverlay.TextButton.new("Подключиться", false)
	go.custom_minimum_size = Vector2(154, 38)
	go.pressed.connect(func() -> void: Net.join(address.text.strip_edges()))
	manual.add_child(go)
	var back := HudOverlay.TextButton.new("Назад", false)
	back.custom_minimum_size = Vector2(W, 38)
	back.pressed.connect(_leave)
	vb.add_child(back)
	Net.changed.connect(refresh)


func open() -> void:
	visible = true
	Net.scan()
	refresh()


func _leave() -> void:
	if (Net.is_host() or Net.is_client()) and not Net.started:
		Net.stop()
		Net.status = ""
		refresh()
		return
	visible = false


func _button(text: String, primary: bool, fn: Callable) -> void:
	var b := HudOverlay.TextButton.new(text, primary)
	b.custom_minimum_size = Vector2(W, 38)
	b.pressed.connect(fn)
	list.add_child(b)


func _note(text: String, col: Color, bold := false) -> void:
	list.add_child(UiKit.label(text, 13, col, bold, W))


func refresh() -> void:
	if not visible:
		return
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	var lobby := Net.is_host() or Net.is_client()
	cards.visible = lobby
	manual.visible = not lobby
	status.text = Net.status if Net.status != "" else "Все игроки должны быть в одной сети Wi-Fi."
	if lobby:
		_lobby()
		return
	_button("Создать игру и ждать игроков", true, func() -> void: host_new.emit())
	if Global.read_save().get("net", false):
		_button("Продолжить сохранённую сетевую игру", false, func() -> void: host_saved.emit())
	_note("Игры рядом:", Palette.GOLD, true)
	if Net.hosts.is_empty():
		_note("Ищем игры в сети...", Palette.INK_SOFT)
	for ip: String in Net.hosts:
		_button("Войти: %s (%s)" % [Net.hosts[ip]["text"], ip], false, func() -> void: Net.join(ip))


func _lobby() -> void:
	var taken := {}
	var n := 0
	for id: int in Net.players:
		n += 1
		taken[int(Net.players[id])] = "хост" if id == 1 else "игрок %d" % n
	for card: PickCard in cards.get_children():
		card.mine = card.season == Net.my_season and Net.players.values().has(Net.my_season)
		card.who = taken.get(card.season, "")
		card.disabled = Net.started or (card.who != "" and not card.mine)
		card.queue_redraw()
	_note("Нажми на народ, чтобы играть за него. Свободными народами правит компьютер.", Palette.INK_SOFT)
	_note("Игроки в лобби: %d" % Net.players.size(), Palette.GOLD, true)
	var k := 0
	for id: int in Net.players:
		k += 1
		var s := int(Net.players[id])
		var tag := "хост" if id == 1 else "игрок %d" % k
		var me := (id == 1 and Net.is_host()) or (id != 1 and s == Net.my_season and Net.is_client())
		_note("%s%s: %s" % [tag, " (ты)" if me else "", World.PEOPLE[s]], Palette.INK_SEASON[s])
	if Net.is_host():
		if Net.started:
			_note("Игра идёт, новые игроки входят сразу.", Palette.GOOD)
		else:
			_button("Начать игру (%d %s)" % [Net.players.size(), "игрок" if Net.players.size() == 1 else "игрока"], true, func() -> void: begin.emit())
	elif not Net.started:
		_note("Ждём, пока хост нажмёт «Начать игру»...", Palette.INK_SOFT)
