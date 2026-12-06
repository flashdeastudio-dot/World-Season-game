class_name Alerts
extends VBoxContainer

signal jump(cell: Vector2)

const MAX := 4

var world: World
var since := 0.0
var shown := ""


func _init() -> void:
	position = Vector2(126, 58)
	add_theme_constant_override("separation", 4)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	since += delta
	if since > 1.0:
		since = 0.0
		refresh()


func refresh() -> void:
	if world == null or world.peoples.is_empty():
		return
	var list := collect(world)
	var sig := str(list)
	if sig == shown:
		return
	shown = sig
	for c in get_children():
		c.queue_free()
	for item: Array in list:
		var b := Button.new()
		b.text = "  " + String(item[0])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(300, 30)
		b.add_theme_font_size_override("font_size", 13)
		b.add_theme_color_override("font_color", item[2])
		var style := StyleBoxFlat.new()
		style.bg_color = Color(Palette.PAPER, 0.92)
		style.border_color = item[2]
		style.border_width_left = 3
		style.corner_radius_top_right = 4
		style.corner_radius_bottom_right = 4
		b.add_theme_stylebox_override("normal", style)
		b.add_theme_stylebox_override("hover", style)
		b.add_theme_stylebox_override("pressed", style)
		var cell: Vector2 = item[1]
		b.pressed.connect(func() -> void: jump.emit(cell))
		b.tooltip_text = "Нажми, чтобы показать на карте"
		add_child(b)


static func collect(w: World) -> Array:
	var me := w.peoples[w.player]
	var out := []
	if me.settlements.is_empty():
		return out
	var cap := me.capital_index()
	var home := Vector2(me.settlements[maxi(0, cap)].pos) + Vector2(0.5, 0.5)
	for p in w.peoples:
		if p == me or not w.at_war(me.season, p.season):
			continue
		for a in p.armies:
			var near := _nearest(me, Vector2(a.pos))
			if near.distance_to(Vector2(a.pos)) < 10.0:
				out.append(["Армия %s идёт к нашему городу" % World.PEOPLE_GEN[p.season], Vector2(a.pos), Palette.DANGER])
				break
	for s in w.plus.sea.ships:
		if s["k"] == "pirate" and _nearest(me, Vector2(s["pos"])).distance_to(Vector2(s["pos"])) < 9.0:
			out.append(["Пираты у наших берегов", Vector2(s["pos"]), Palette.DANGER])
			break
	if me.wood <= 5.0:
		out.append(["Кончается дерево: города растут медленнее", home, Palette.GOLD])
	if me.gold <= 1.0 and Economy.upkeep(me, w) > 0.5:
		out.append(["Казна пуста: армии разбегаются", home, Palette.GOLD])
	if me.happiness < Balance.HAPPY_UNREST:
		out.append(["Народ недоволен: возможен бунт", home, Palette.GOLD])
	if not w.plus.session.is_empty() and w.choices.queue.has("council_" + String(w.plus.session["law"])):
		out.append(["Совет народов ждёт твоего голоса", home, Palette.FAITH])
	return out.slice(0, MAX)


static func _nearest(p: People, at: Vector2) -> Vector2:
	var best := Vector2(1e6, 1e6)
	for st in p.settlements:
		var c := Vector2(st.pos) + Vector2(0.5, 0.5)
		if c.distance_to(at) < best.distance_to(at):
			best = c
	return best
