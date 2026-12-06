@tool
class_name ChoiceDialog
extends Control

signal acted
signal open_tree
signal open_tab(tab: String)

const WIDE := 700.0
const ART_PX := 3.0

var world: World
var kicker: Label
var title: Label
var body: Label
var art: Control
var art_kind := "saga"
var list: VBoxContainer
var signature := ""
var time := 0.0
var since := 0.0


class OptionCard:
	extends BaseButton
	var text := ""
	var note := ""
	var chips: Array = []
	var accent := Palette.INK

	func _init(t: String, n: String, c: Array, col: Color) -> void:
		text = t
		note = n
		chips = c
		accent = col
		custom_minimum_size = Vector2(WIDE, 48)
		UiKit.hoverable(self)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Palette.PANEL_EDGE if is_hovered() else Palette.PAPER_DARK)
		draw_rect(Rect2(Vector2.ZERO, Vector2(4, size.y)), accent)
		draw_rect(r, Color(accent, 0.7), false, 1.0)
		var room := size.x - 24 - chips.size() * 30
		draw_string(Palette.sans_bold(), Vector2(16, 21), Lang.t(text), HORIZONTAL_ALIGNMENT_LEFT, room, 15, Palette.INK)
		draw_string(Palette.sans(), Vector2(16, 39), Lang.t(note), HORIZONTAL_ALIGNMENT_LEFT, room, 12, Palette.GOLD)
		for k in chips.size():
			var chip: Array = chips[k]
			var c := Vector2(size.x - 22 - k * 30, size.y * 0.5)
			draw_circle(c, 12, Color(0, 0, 0, 0.35))
			draw_arc(c, 12, 0.0, TAU, 20, Palette.GOOD if chip[2] else Palette.DANGER, 1.5, true)
			Icons.draw(self, chip[0], c, 7.0, chip[1], Palette.PAPER_DARK)


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.PaperBox.new(18.0, Palette.GOLD))
	center.add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	vb.add_child(top)
	art = Control.new()
	art.custom_minimum_size = Vector2(EventArt.SIZE) * ART_PX
	art.draw.connect(_draw_art)
	top.add_child(art)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 6)
	top.add_child(text)
	var width := WIDE - art.custom_minimum_size.x - 16
	kicker = UiKit.label("", 12, Palette.GOLD, true, width)
	title = UiKit.label("", 24, Palette.INK, true, width)
	body = UiKit.label("", 15, Palette.INK_SOFT, false, width)
	for l in [kicker, title, body]:
		text.add_child(l)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	vb.add_child(list)


func _process(delta: float) -> void:
	if not visible:
		return
	time += delta
	since += delta
	if since > 0.1:
		since = 0.0
		art.queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.05, 0.6))


func _draw_art() -> void:
	if world == null:
		return
	EventArt.paint(art, art_kind, Vector2.ZERO, ART_PX, time, world.player)
	art.draw_rect(Rect2(Vector2.ZERO, art.size), Palette.GOLD, false, 2.0)


func refresh(blocked: bool) -> void:
	if world == null:
		return
	var mode := "" if blocked else _mode()
	visible = mode != ""
	if not visible:
		signature = ""
		return
	var sig := mode + str(world.offers) + str(world.choices.mine(world)) + str(world.notice) + world.peoples[world.player].research
	if sig == signature:
		return
	signature = sig
	if mode == "event":
		Sfx.play(self, "talk", -4.0)
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	match mode:
		"victory":
			_victory()
		"contest":
			_contest()
		"event":
			_event()
		"offer":
			_offer()
		"research":
			_research()
	art.queue_redraw()


func _mode() -> String:
	var me := world.peoples[world.player]
	if not world.notice.is_empty():
		return "contest" if world.notice.get("kind", "") == "contest" else "victory"
	var advisor := ChoiceEvents.auto(world)
	if not world.choices.mine(world).is_empty() and not advisor:
		return "event"
	if not world.offers.is_empty() and not advisor:
		return "offer"
	if me.research == "" and not world.auto_research and not me.settlements.is_empty() and world.day >= Balance.FIRST_RESEARCH_CHOICE:
		return "research"
	return ""


func _button(text: String, note: String, accent: Color, chips: Array, fn: Callable) -> void:
	var b := OptionCard.new(text, note, chips, accent)
	b.pressed.connect(
		func() -> void:
			fn.call()
			signature = ""
			acted.emit()
	)
	list.add_child(b)


func _head(kick: String, kind: String, t: String, b: String) -> void:
	kicker.text = kick
	art_kind = kind
	title.text = t
	body.text = b


func _victory() -> void:
	var type: String = world.notice["type"]
	var goal: String = Victory.TYPES[type][1].capitalize()
	_head("ПОБЕДА", "games", Victory.TYPES[type][0], "%s. Мир не кончается: можно добиваться других побед, строить и состязаться дальше." % goal)
	_button("Открыть летопись мира", "графики земли, жителей и славы", Palette.GOLD, [["chart", Palette.GOLD, true]], func() -> void: _close_to("chronicle"))
	_button("Продолжить", "мир живёт дальше", Palette.INK_SOFT, [], func() -> void: world.notice = {})


func _contest() -> void:
	var id: String = world.notice["id"]
	var def: Array = Rivalry.CONTESTS[id]
	var text := "Цель была %s, и твой народ справился лучше всех. Слава растёт, казна получила награду, соперники запомнили этот год." % def[1]
	_head("СОСТЯЗАНИЕ СТИХИЙ", "games", "%s: твоя победа!" % def[0], text)
	_button("К таблице славы", "кто впереди и что дальше", Palette.GOLD, [["laurel", Palette.GOLD, true]], func() -> void: _close_to("rivalry"))
	_button("Продолжить", "следующее состязание скоро", Palette.INK_SOFT, [], func() -> void: world.notice = {})


func _close_to(tab: String) -> void:
	world.notice = {}
	open_tab.emit(tab)


func _event() -> void:
	var e := world.choices.mine_event(world)
	var id: String = e.get("id", "")
	var kick := "ГЛАВА САГИ" if id.begins_with(Story.PREFIX) else ("ЛУНА" if id.begins_with(Luna.PREFIX) else "СОБЫТИЕ")
	if e.get("queued", false):
		kick = "ПОСЛЕДСТВИЯ ВЫБОРА"
	_head(kick, EventArt.kind_of(e), e["title"], e["text"])
	var opts: Array = e["opts"]
	for k in opts.size():
		var opt: Dictionary = opts[k]
		_button(opt["t"], opt["d"], Palette.INK_SEASON[world.player], Icons.chips(opt["e"]), func() -> void: Actions.request(world, "choose", [k]))
	_auto_button()


func _auto_button() -> void:
	var note := "советник выберет сейчас и дальше будет решать сам; вернуть можно в меню паузы"
	_button("Пусть советник решает за меня", note, Palette.INK_SOFT, [], func() -> void: Global.set_auto_events(world, true))


func _offer() -> void:
	var offer := DiplomacyOffers.current(world)
	var lines := DiplomacyOffers.text(world, offer)
	var op := Diplomacy.opinion(world, int(offer["from"]), world.player)
	_head("ПОСОЛ", "envoy", lines[0], "%s Отношение к тебе: %+d." % [lines[1], roundi(op)])
	var yes := "Заплатить %d" % roundi(offer["gold"]) if offer["kind"] == "tribute" else "Принять"
	var no_note := "это война" if offer["kind"] == "tribute" else "отношение немного хуже"
	var me_gold := "казна %d" % roundi(world.peoples[world.player].gold)
	_button(yes, me_gold, Palette.GOOD, [["dove", Palette.GOOD, true]], func() -> void: DiplomacyOffers.answer(world, true))
	_button("Отказать", no_note, Palette.DANGER, [["sword", Palette.DANGER, false]], func() -> void: DiplomacyOffers.answer(world, false))
	_auto_button()


func _research() -> void:
	var me := world.peoples[world.player]
	var line := "Очков науки накоплено: %d. Изучено %d из %d технологий." % [roundi(me.progress), me.techs.size(), TechTree.TECHS.size()]
	_head("ИССЛЕДОВАНИЕ", "scholar", "Что изучаем дальше?", line)
	var opts := TechTree.options(me)
	opts.sort_custom(func(a: String, b: String) -> bool: return TechTree.cost_of(me, a) < TechTree.cost_of(me, b))
	for id in opts.slice(0, 4):
		var unlock: String = "+5% наука и рост" if id == TechTree.FUTURE else TechTree.UNLOCKS[id]
		if TechTree.RIVALS.has(id):
			unlock += "; навсегда закроет «%s»" % TechTree.name_of(TechTree.RIVALS[id])
		var chips: Array = [["flask", Palette.SPACE["lab"], true]]
		if TechTree.BONUS.has(id):
			chips = Icons.chips({TechTree.BONUS[id][0]: 1.0})
		_button(
			TechTree.name_of(id),
			"%s, %d очков" % [unlock, roundi(TechTree.cost_of(me, id))],
			Palette.GOLD,
			chips,
			func() -> void: Actions.request(world, "research", [id])
		)
	var all := "все %d технологий и связи между ними" % TechTree.TECHS.size()
	_button("Открыть дерево технологий (T)", all, Palette.INK_SOFT, [], func() -> void: open_tree.emit())
	_button("Пусть выбирает советник", "можно вернуть в панели народа", Palette.INK_SOFT, [], func() -> void: world.auto_research = true)
