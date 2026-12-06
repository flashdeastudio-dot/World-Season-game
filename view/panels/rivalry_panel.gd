@tool
class_name RivalryPanel
extends VBoxContainer

const WIDE := 368.0

var world: World
var signature := ""
var contest_box: Control
var table: Control


func _init() -> void:
	visible = false
	custom_minimum_size = Vector2(WIDE, 0)
	add_theme_constant_override("separation", 10)


func refresh() -> void:
	if world == null or not visible:
		return
	var r := world.rivalry
	var sig := "%s|%d|%s|%s" % [r.contest.get("id", ""), r.past.size(), str(r.firsts.size()), str(world.glory)]
	if sig != signature:
		signature = sig
		_rebuild()
	if contest_box != null:
		contest_box.queue_redraw()


func _rebuild() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	contest_box = Control.new()
	contest_box.custom_minimum_size = Vector2(WIDE, 156)
	contest_box.draw.connect(_draw_contest)
	add_child(contest_box)
	add_child(UiKit.label("Таблица славы", 15, Palette.GOLD, true, WIDE))
	table = Control.new()
	table.custom_minimum_size = Vector2(WIDE, 4 * 52)
	table.draw.connect(_draw_table)
	add_child(table)
	var goal := (
		"Легенда стихий: %d славы. Слава за победы в состязаниях (+%d), рекорды эпох (+%d), захват городов и победы."
		% [roundi(Balance.LEGEND_GLORY), roundi(Balance.GLORY_WIN), roundi(Balance.GLORY_FIRST)]
	)
	add_child(UiKit.label(goal, 11, Palette.INK_SOFT, false, WIDE))
	var r := world.rivalry
	if not r.firsts.is_empty():
		add_child(UiKit.label("Рекорды эпох", 15, Palette.GOLD, true, WIDE))
		for key: String in r.firsts:
			var s := int(r.firsts[key])
			add_child(UiKit.label("%s %s" % [World.PEOPLE[s], Rivalry.FIRSTS[key][0]], 12, Palette.INK_SEASON[s], false, WIDE))
	if not r.past.is_empty():
		add_child(UiKit.label("Прошлые состязания", 15, Palette.GOLD, true, WIDE))
		for k in range(r.past.size() - 1, maxi(-1, r.past.size() - 7), -1):
			var c: Dictionary = r.past[k]
			var s := int(c["winner"])
			var who: String = World.PEOPLE[s] if s >= 0 else "никто"
			add_child(UiKit.label("%s: %s" % [Rivalry.CONTESTS[c["id"]][0], who], 12, Palette.INK_SEASON[s] if s >= 0 else Palette.INK_SOFT, false, WIDE))


func _draw_contest() -> void:
	var ci := contest_box
	var r := world.rivalry
	ci.draw_rect(Rect2(Vector2.ZERO, ci.size), Palette.PAPER_DARK)
	ci.draw_rect(Rect2(Vector2.ZERO, Vector2(ci.size.x, 3)), Palette.GOLD)
	if r.contest.is_empty():
		var wait := maxi(0, r.next_day - world.day)
		ci.draw_string(
			Palette.sans_bold(), Vector2(12, 26), Lang.t("Следующее состязание через %d дн." % wait), HORIZONTAL_ALIGNMENT_LEFT, WIDE - 24, 14, Palette.INK
		)
		for k in 2:
			var hint: String = ["Тема выпадет случайно: урожай, наука, ярмарка, земли,", "зодчие, единство или турнир полководцев."][k]
			ci.draw_string(Palette.sans(), Vector2(12, 46 + k * 16), Lang.t(hint), HORIZONTAL_ALIGNMENT_LEFT, WIDE - 24, 11, Palette.INK_SOFT)
		return
	var def: Array = Rivalry.CONTESTS[r.contest["id"]]
	ci.draw_string(Palette.sans_bold(), Vector2(12, 24), Lang.t(def[0]), HORIZONTAL_ALIGNMENT_LEFT, WIDE - 90, 15, Palette.INK)
	ci.draw_string(Palette.sans_bold(), Vector2(12, 24), Lang.t("%d дн." % r.days_left(world)), HORIZONTAL_ALIGNMENT_RIGHT, WIDE - 24, 13, Palette.GOLD)
	ci.draw_string(Palette.sans(), Vector2(12, 42), Lang.t("Цель: " + def[1]), HORIZONTAL_ALIGNMENT_LEFT, WIDE - 24, 11, Palette.INK_SOFT)
	var sc := r.scores(world)
	var order := r.standings(world)
	var top := maxf(1.0, sc[order[0]])
	for k in 4:
		var s := order[k]
		var y := 54.0 + k * 24.0
		UiKit.glyph(ci, s, Vector2(22, y + 9), 7, Palette.PEOPLE[s])
		var me := " (ты)" if s == world.player else ""
		var font := Palette.sans_bold() if s == world.player else Palette.sans()
		ci.draw_string(font, Vector2(36, y + 14), Lang.t("%d. %s%s" % [k + 1, World.PEOPLE[s], me]), HORIZONTAL_ALIGNMENT_LEFT, 170, 12, Palette.INK_SEASON[s])
		HudWidgets.bar(ci, Rect2(Vector2(200, y + 6), Vector2(110, 7)), clampf(sc[s] / top, 0.0, 1.0), Palette.PEOPLE[s])
		ci.draw_string(Palette.sans_bold(), Vector2(0, y + 14), Lang.t(Hud.short_num(sc[s])), HORIZONTAL_ALIGNMENT_RIGHT, WIDE - 10, 11, Palette.INK)


func _draw_table() -> void:
	var ci := table
	var order: Array[int] = [0, 1, 2, 3]
	order.sort_custom(func(a: int, b: int) -> bool: return world.glory[a] > world.glory[b] if world.glory[a] != world.glory[b] else a < b)
	for k in 4:
		var s := order[k]
		var p := world.peoples[s]
		var y := k * 52.0
		var mine := s == world.player
		ci.draw_rect(Rect2(Vector2(0, y), Vector2(WIDE, 46)), Palette.PANEL_EDGE if mine else Palette.PAPER_DARK)
		ci.draw_rect(Rect2(Vector2(0, y), Vector2(3, 46)), Palette.PEOPLE[s])
		if k == 0 and world.glory[s] > 0.0:
			Icons.draw(ci, "laurel", Vector2(20, y + 16), 9.0, Palette.GOLD, Palette.PAPER_DARK)
		else:
			ci.draw_string(Palette.sans_bold(), Vector2(8, y + 21), Lang.t(str(k + 1)), HORIZONTAL_ALIGNMENT_CENTER, 24, 14, Palette.INK_SOFT)
		var name: String = World.PEOPLE[s] + (" (ты)" if mine else "") + ("  пал" if p.fallen else "")
		ci.draw_string(Palette.sans_bold(), Vector2(38, y + 18), Lang.t(name), HORIZONTAL_ALIGNMENT_LEFT, 220, 13, Palette.INK_SEASON[s])
		var t := Seasons.trait_of(s)
		ci.draw_string(Palette.sans(), Vector2(38, y + 35), Lang.t("%s: %s" % [t[0], t[1]]), HORIZONTAL_ALIGNMENT_LEFT, 250, 10, Palette.INK_SOFT)
		ci.draw_string(Palette.sans_bold(), Vector2(0, y + 20), Lang.t("%d" % roundi(world.glory[s])), HORIZONTAL_ALIGNMENT_RIGHT, WIDE - 12, 18, Palette.GOLD)
		var wins := world.rivalry.wins_of(s)
		ci.draw_string(Palette.sans(), Vector2(0, y + 37), Lang.t("побед %d" % wins), HORIZONTAL_ALIGNMENT_RIGHT, WIDE - 12, 10, Palette.INK_SOFT)
