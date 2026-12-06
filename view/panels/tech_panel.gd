@tool
class_name TechPanel
extends Control

signal closed

const NODE := Vector2(176, 56)
const COL_W := 236.0
const ERA_W := COL_W * TechLayout.SUBS
const ROW_H := 62.0
const TOP := 196.0
const ART_H := 64.0
const LEFT := 214.0
const LABEL_W := 196.0
const CLOSE := Rect2(Vector2(1160, 20), Vector2(100, 34))
const SPACE_ICON := {
	"spaceflight": "orbit",
	"orbital": "orbit",
	"lasers": "orbit",
	"moonbase": "moon",
	"helium3": "moon",
	"massdriver": "moon",
	"mars_ship": "mars",
	"mars_colony": "mars",
	"mars_terra": "mars",
	"warp": "galaxy",
	"time_engine": "crystal",
}
const WAR_ICON := ["hunting", "bronze", "horses", "gunpowder", "rocketry", "nuclear", "drones", "orbital_bombard", "total_war", "iron_will", "cyborgs"]

var world: World
var places := {}
var pan := Vector2.ZERO
var hover := ""
var dragging := ""
var drag_from := Vector2.ZERO
var span := Vector2.ZERO
var headers: Array[Control] = []
var art_time := 0.0
var art_clock := 0.0
var lanes: Array = []


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	focus_mode = Control.FOCUS_ALL
	_layout()
	for e in Balance.ERA_NAMES.size():
		var h := Control.new()
		h.clip_contents = true
		h.size = Vector2(ERA_W - 16.0, ART_H)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.draw.connect(_paint_art.bind(h, e))
		add_child(h)
		headers.append(h)


func _process(delta: float) -> void:
	if not visible:
		return
	art_time += delta
	art_clock += delta
	if art_clock > 0.1:
		art_clock = 0.0
		var screen := get_viewport_rect()
		for h in headers:
			if h.is_visible_in_tree() and h.get_global_rect().intersects(screen):
				h.queue_redraw()


func _paint_art(h: Control, e: int) -> void:
	var season := world.player if world != null else 0
	var a := EventArt.Art.new(h, Vector2(-10.0, -34.0), 1.5)
	a.clip = 92.0
	CutsceneEra.scene(a, art_time, season, e)
	var me_era := world.peoples[world.player].era if world != null else 0
	if e > me_era:
		h.draw_rect(Rect2(Vector2.ZERO, h.size), Color(0.02, 0.03, 0.07, 0.55))
	h.draw_rect(Rect2(Vector2.ZERO, h.size), Palette.ERA[e], false, 2.0)


func show_era() -> void:
	if world == null:
		return
	grab_focus()
	_scroll_to(-(LEFT + maxi(0, world.peoples[world.player].era - 1) * ERA_W), 0.0)


func _layout() -> void:
	var plan := TechLayout.solve()
	var slot: Dictionary = plan["slot"]
	var col: Dictionary = plan["col"]
	lanes = plan["lanes"]
	for id: String in slot:
		places[id] = Vector2(LEFT + int(col[id]) * COL_W, TOP + float(slot[id]) * ROW_H)
	var rows: int = plan["rows"]
	places[TechTree.FUTURE] = Vector2(LEFT + Balance.ERA_NAMES.size() * ERA_W, TOP + float(lanes[TechBranches.MIND][0]) * ROW_H)
	span = Vector2(LEFT + Balance.ERA_NAMES.size() * ERA_W + COL_W + 20.0, TOP + rows * ROW_H + 60.0)


func _rect(id: String) -> Rect2:
	return Rect2(places[id] + pan, NODE)


func _bar() -> Rect2:
	return Rect2(Vector2(30, size.y - 22), Vector2(size.x - 60.0, 14))


func _thumb() -> Rect2:
	var bar := _bar()
	var w := bar.size.x * clampf(size.x / span.x, 0.08, 1.0)
	var f := -pan.x / maxf(1.0, span.x - size.x)
	return Rect2(Vector2(bar.position.x + (bar.size.x - w) * f, bar.position.y), Vector2(w, bar.size.y))


func _scroll_to(x: float, y: float) -> void:
	pan = Vector2(clampf(x, minf(0.0, size.x - span.x), 0.0), clampf(y, minf(0.0, size.y - 30.0 - span.y), 0.0))
	queue_redraw()


func _thumb_to(mx: float) -> void:
	var bar := _bar()
	var w := _thumb().size.x
	var f := clampf((mx - bar.position.x - w * 0.5) / maxf(1.0, bar.size.x - w), 0.0, 1.0)
	_scroll_to(-f * (span.x - size.x), pan.y)


func _era_chip(e: int) -> Rect2:
	var w := (size.x - 60.0) / Balance.ERA_NAMES.size()
	return Rect2(Vector2(30 + e * w, size.y - 48), Vector2(w - 6, 22))


func _gui_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed:
		var step := {
			KEY_LEFT: Vector2(160, 0),
			KEY_RIGHT: Vector2(-160, 0),
			KEY_UP: Vector2(0, 80),
			KEY_DOWN: Vector2(0, -80),
			KEY_A: Vector2(160, 0),
			KEY_D: Vector2(-160, 0)
		}
		if step.has(key.keycode):
			_scroll_to(pan.x + step[key.keycode].x, pan.y + step[key.keycode].y)
			accept_event()
		return
	var mm := event as InputEventMouseMotion
	if mm != null:
		if dragging == "map":
			_scroll_to(pan.x + mm.relative.x, pan.y + mm.relative.y)
		elif dragging == "bar":
			_thumb_to(mm.position.x)
		hover = "" if dragging != "" else _hit(mm.position)
		queue_redraw()
		accept_event()
		return
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and mb.pressed:
		var d := 90.0 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -90.0
		if mb.shift_pressed or mb.ctrl_pressed:
			_scroll_to(pan.x, pan.y + d)
		else:
			_scroll_to(pan.x + d * 1.6, pan.y)
		accept_event()
		return
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed:
			drag_from = mb.position
			dragging = "map"
			if _bar().grow(6.0).has_point(mb.position):
				dragging = "bar"
				_thumb_to(mb.position.x)
			for e in Balance.ERA_NAMES.size():
				if _era_chip(e).has_point(mb.position):
					dragging = "chip"
					_scroll_to(-(LEFT + e * ERA_W) + 40.0, pan.y)
		else:
			if dragging == "map" and mb.position.distance_to(drag_from) < 6.0:
				_click(mb.position)
			dragging = ""
		accept_event()


func _hit(at: Vector2) -> String:
	for id: String in places:
		if _rect(id).has_point(at):
			return id
	return ""


func _click(at: Vector2) -> void:
	if CLOSE.has_point(at):
		visible = false
		closed.emit()
		return
	var id := _hit(at)
	var me := world.peoples[world.player]
	if id != "" and (id == TechTree.FUTURE or (not me.techs.has(id) and not TechTree.closed(me, id))):
		Actions.request(world, "research", [id])
	queue_redraw()


func _chain(id: String) -> Dictionary:
	var out := {}
	var todo: Array[String] = [id]
	while not todo.is_empty():
		var cur: String = todo.pop_back()
		if cur == TechTree.FUTURE or not TechTree.TECHS.has(cur):
			continue
		for r: String in TechTree.TECHS[cur][3]:
			if not out.has(r):
				out[r] = true
				todo.append(r)
	return out


func _draw() -> void:
	if world == null:
		return
	var me := world.peoples[world.player]
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.07, 1.0))
	var chain := _chain(hover) if hover != "" else {}
	for e in headers.size():
		var hp := Vector2(LEFT + e * ERA_W + pan.x - 12.0, TOP - 34.0 - ART_H - 6.0 + pan.y)
		headers[e].position = hp
		headers[e].visible = hp.y > 76.0 and hp.x > -ERA_W and hp.x < size.x
	for e in Balance.ERA_NAMES.size():
		var x := LEFT + e * ERA_W + pan.x - 12.0
		var y := TOP - 34 + pan.y
		draw_rect(Rect2(Vector2(x, y), Vector2(ERA_W - 16, span.y - TOP + 10)), Color(Palette.ERA[e], 0.05))
		draw_rect(Rect2(Vector2(x, y), Vector2(ERA_W - 16, 3)), Palette.ERA[e])
		draw_string(
			Palette.sans_bold(), Vector2(x + 8, y + 22), Lang.t("%d. %s" % [e + 1, Balance.ERA_NAMES[e]]), HORIZONTAL_ALIGNMENT_LEFT, ERA_W, 15, Palette.ERA[e]
		)
	_lanes(me)
	for id: String in TechTree.TECHS:
		for req: String in TechTree.TECHS[id][3]:
			if TechBranches.of(req) == TechBranches.of(id):
				_link(me, req, id, chain.has(req) and (chain.has(id) or id == hover))
	for id: String in TechTree.RIVALS:
		if id < TechTree.RIVALS[id]:
			_rivals(id, TechTree.RIVALS[id])
	for id: String in places:
		_node(me, id, chain.has(id))
	_labels(me)
	_header(me)
	if hover != "":
		_card(me, hover)


func _header(me: People) -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, 78)), Color(0.02, 0.03, 0.07, 0.98))
	draw_string(Palette.sans_bold(), Vector2(30, 44), Lang.t("Технологии: %s" % World.PEOPLE[me.season]), HORIZONTAL_ALIGNMENT_LEFT, 600, 24, Palette.INK)
	var cur := me.research
	var line := (
		"Изучается: %s, %d из %d" % [TechTree.name_of(cur), roundi(me.progress), roundi(TechTree.cost_of(me, cur))] if cur != "" else "Выбери, что изучать"
	)
	if not me.queue.is_empty():
		line += ". Очередь: ещё %d, цель: %s" % [me.queue.size(), TechTree.name_of(me.queue.back())]
	draw_string(Palette.sans(), Vector2(30, 68), Lang.t(line), HORIZONTAL_ALIGNMENT_LEFT, 640, 15, Palette.GOLD)
	var count := "%d из %d изучено. Нажми на далёкую технологию: весь путь к ней встанет в очередь." % [me.techs.size(), TechTree.TECHS.size()]
	draw_string(Palette.sans(), Vector2(680, 44), Lang.t(count), HORIZONTAL_ALIGNMENT_LEFT, 460, 12, Palette.INK_SOFT)
	draw_string(
		Palette.sans(),
		Vector2(680, 66),
		Lang.t("Точки в углу: что нужно из других веток. ИЛИ: выбор навсегда."),
		HORIZONTAL_ALIGNMENT_LEFT,
		460,
		12,
		Palette.FAITH
	)
	HudWidgets.panel(self, CLOSE, Palette.PANEL_EDGE)
	draw_string(Palette.sans_bold(), CLOSE.position + Vector2(0, 22), Lang.t("Закрыть (T)"), HORIZONTAL_ALIGNMENT_CENTER, CLOSE.size.x, 12, Palette.INK)
	_scrollbar(me)


func _scrollbar(me: People) -> void:
	draw_rect(Rect2(Vector2(0, size.y - 54), Vector2(size.x, 54)), Color(0.02, 0.03, 0.07, 0.97))
	for e in Balance.ERA_NAMES.size():
		var r := _era_chip(e)
		var mine := me.era >= e
		draw_rect(r, Color(Palette.ERA[e], 0.35 if mine else 0.12))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), Palette.ERA[e])
		var label := "%d. %s" % [e + 1, Balance.ERA_NAMES[e]]
		draw_string(
			Palette.sans_bold(),
			r.position + Vector2(0, 16),
			Lang.t(label),
			HORIZONTAL_ALIGNMENT_CENTER,
			r.size.x,
			11,
			Palette.INK if mine else Palette.INK_SOFT
		)
	var bar := _bar()
	draw_rect(bar, Color(1, 1, 1, 0.08))
	var th := _thumb()
	draw_rect(th, Palette.GOLD if dragging == "bar" else Palette.INK_SOFT)
	draw_rect(Rect2(th.position + Vector2(th.size.x * 0.5 - 6, 4), Vector2(12, 1)), Palette.PANEL_EDGE)
	draw_rect(Rect2(th.position + Vector2(th.size.x * 0.5 - 6, 8), Vector2(12, 1)), Palette.PANEL_EDGE)


func _lanes(_me: People) -> void:
	for b in lanes.size():
		var y := TOP + float(lanes[b][0]) * ROW_H + pan.y - 4.0
		var h := float(lanes[b][1]) * ROW_H
		var col: Color = TechLayout.COLORS[b]
		draw_rect(Rect2(Vector2(0, y), Vector2(size.x, h)), Color(col, 0.035 if b % 2 == 0 else 0.06))
		draw_rect(Rect2(Vector2(0, y), Vector2(size.x, 1)), Color(col, 0.3))


func _labels(me: People) -> void:
	var cap := maxf(78.0, TOP - 4.0 + pan.y)
	draw_rect(Rect2(Vector2(0, 78), Vector2(LABEL_W, cap - 78.0)), Color(0.03, 0.04, 0.09, 1.0))
	if cap > 110.0:
		draw_string(Palette.sans_bold(), Vector2(14, cap - 14.0), Lang.t("Ветки и навыки"), HORIZONTAL_ALIGNMENT_LEFT, LABEL_W - 18, 16, Palette.INK)
	for b in lanes.size():
		var y := TOP + float(lanes[b][0]) * ROW_H + pan.y - 4.0
		var h := float(lanes[b][1]) * ROW_H
		if y + h < 80.0 or y > size.y:
			continue
		var col: Color = TechLayout.COLORS[b]
		var r := Rect2(Vector2(0, y), Vector2(LABEL_W, h - 2.0))
		draw_rect(r, Color(0.03, 0.04, 0.09, 1.0))
		draw_rect(Rect2(r.position, Vector2(5, r.size.y)), col)
		var lvl := TechBranches.level(me, b)
		var total: int = TechBranches.MEMBERS[b].size() if b != TechBranches.MIND else TechTree.TECHS.size() - _others()
		var top := y + clampf(h * 0.5 - 26.0, 4.0, 40.0)
		draw_string(Palette.sans_bold(), Vector2(14, top + 16), Lang.t(TechBranches.NAMES[b]), HORIZONTAL_ALIGNMENT_LEFT, LABEL_W - 18, 15, col)
		draw_string(
			Palette.sans_bold(), Vector2(14, top + 34), Lang.t("уровень %d из %d" % [lvl, total]), HORIZONTAL_ALIGNMENT_LEFT, LABEL_W - 18, 12, Palette.GOLD
		)
		draw_rect(Rect2(Vector2(14, top + 40), Vector2(LABEL_W - 30, 4)), Color(1, 1, 1, 0.08))
		draw_rect(Rect2(Vector2(14, top + 40), Vector2((LABEL_W - 30) * lvl / maxf(1.0, total), 4)), col)
		if h > 70.0:
			draw_string(Palette.sans(), Vector2(14, top + 60), Lang.t(TechBranches.HINTS[b]), HORIZONTAL_ALIGNMENT_LEFT, LABEL_W - 18, 11, Palette.INK_SOFT)


func _others() -> int:
	var n := 0
	for b in TechBranches.MEMBERS.size():
		n += TechBranches.MEMBERS[b].size()
	return n


func _cross(me: People, id: String, r: Rect2) -> void:
	var k := 0
	for req: String in TechTree.TECHS[id][3]:
		var b := TechBranches.of(req)
		if b == TechBranches.of(id):
			continue
		var at := r.position + Vector2(NODE.x - 10.0 - k * 13.0, 10.0)
		var col: Color = TechLayout.COLORS[b]
		if me.techs.has(req):
			draw_circle(at, 4.5, col)
		else:
			draw_arc(at, 4.5, 0.0, TAU, 16, col, 1.5)
		k += 1
	var q := me.queue.find(id)
	if q >= 0 or me.research == id and not me.queue.is_empty():
		var c := r.position + Vector2(-2, -2)
		draw_circle(c, 10.0, Palette.GOLD)
		draw_string(Palette.sans_bold(), c + Vector2(-10, 5), str(q + 2 if q >= 0 else 1), HORIZONTAL_ALIGNMENT_CENTER, 20, 12, Palette.PAPER)


func _link(me: People, from: String, to: String, lit: bool) -> void:
	var a := _rect(from).position + Vector2(NODE.x, NODE.y * 0.5)
	var b := _rect(to).position + Vector2(0, NODE.y * 0.5)
	var done := me.techs.has(from)
	var col := Palette.GOLD if lit else (Color(Palette.GOOD, 0.75) if done else Color(Palette.RULE, 0.55))
	var pts := PackedVector2Array()
	var mid := (a.x + b.x) * 0.5
	for k in 13:
		pts.append(a.bezier_interpolate(Vector2(mid, a.y), Vector2(mid, b.y), b, k / 12.0))
	draw_polyline(pts, col, 3.0 if lit else (2.0 if done else 1.2), true)
	draw_colored_polygon(PackedVector2Array([b, b + Vector2(-6, -4), b + Vector2(-6, 4)]), col)


func _rivals(a_id: String, b_id: String) -> void:
	var a := _rect(a_id).get_center()
	var b := _rect(b_id).get_center()
	var x := _rect(a_id).end.x + 8.0
	draw_line(Vector2(x, a.y), Vector2(x, b.y), Palette.FAITH, 2.0)
	draw_line(Vector2(x - 6, a.y), Vector2(x, a.y), Palette.FAITH, 2.0)
	draw_line(Vector2(x - 6, b.y), Vector2(x, b.y), Palette.FAITH, 2.0)
	draw_string(Palette.sans_bold(), Vector2(x + 3, (a.y + b.y) * 0.5 + 4), Lang.t("ИЛИ"), HORIZONTAL_ALIGNMENT_LEFT, 40, 10, Palette.FAITH)


func _icon(id: String) -> Array:
	if SPACE_ICON.has(id):
		return [SPACE_ICON[id], Palette.SPACE["lab"]]
	if TechTree.BONUS.has(id):
		var chip: Array = Icons.EFFECT.get(TechTree.BONUS[id][0], ["book", "soft"])
		return [chip[0], Icons.tint(chip[1])]
	if id in WAR_ICON:
		return ["sword", Palette.DANGER]
	if id == TechTree.FUTURE:
		return ["laurel", Palette.GOLD]
	return ["book", Palette.INK]


func _node(me: People, id: String, in_chain: bool) -> void:
	var r := _rect(id)
	if r.end.x < 0.0 or r.position.x > size.x:
		return
	var known := me.techs.has(id)
	var future := id == TechTree.FUTURE
	var avail := future or TechTree.available(me, id)
	var current := me.research == id
	var era: int = 7 if future else int(TechTree.TECHS[id][1])
	var edge: Color = Palette.GOOD if known else (Palette.GOLD if current or in_chain or id == hover else (Palette.ERA[era] if avail else Palette.RULE))
	draw_rect(Rect2(r.position + Vector2(3, 4), r.size), Palette.SHADOW)
	draw_rect(r, Palette.PAPER_DARK if avail or known else Palette.PAPER)
	if avail and not known:
		draw_rect(r.grow(2.0), Color(edge, 0.25), false, 2.0)
	if current:
		var frac := clampf(me.progress / TechTree.cost_of(me, id), 0.0, 1.0)
		draw_rect(Rect2(r.position, Vector2(r.size.x * frac, r.size.y)), Color(Palette.GOLD, 0.22))
	draw_rect(r, edge, false, 2.0 if current or known or in_chain else 1.0)
	if not future:
		draw_rect(Rect2(r.position, Vector2(3, r.size.y)), TechLayout.COLORS[TechBranches.of(id)])
		_cross(me, id, r)
	var icon := _icon(id)
	draw_circle(r.position + Vector2(22, 28), 15, Color(0, 0, 0, 0.35))
	var icol: Color = icon[1] if avail or known else Palette.RULE
	if PixelIcons.has(icon[0]):
		PixelIcons.draw(self, icon[0], r.position + Vector2(22, 28), 2.0, icol, Palette.PAPER_DARK)
	else:
		Icons.draw(self, icon[0], r.position + Vector2(22, 28), 9.0, icol, Palette.PAPER_DARK)
	var name := TechTree.name_of(id) + (" %d" % (me.future_level + 1) if future else "")
	draw_string(
		Palette.sans_bold(),
		r.position + Vector2(44, 20),
		Lang.t(name),
		HORIZONTAL_ALIGNMENT_LEFT,
		NODE.x - 50,
		13,
		Palette.INK if avail or known else Palette.INK_SOFT
	)
	var sub: String = "+5% наука и рост" if future else TechTree.UNLOCKS[id]
	draw_string(Palette.sans(), r.position + Vector2(44, 36), Lang.t(sub), HORIZONTAL_ALIGNMENT_LEFT, NODE.x - 50, 10, Palette.INK_SOFT)
	var tail := "изучено" if known else "%d очков" % roundi(TechTree.cost_of(me, id))
	if not future and TechTree.closed(me, id):
		tail = "путь закрыт"
		draw_rect(r, Color(0, 0, 0, 0.5))
		draw_line(r.position, r.end, Palette.DANGER, 1.5)
	draw_string(
		Palette.sans_bold(), r.position + Vector2(44, 51), Lang.t(tail), HORIZONTAL_ALIGNMENT_LEFT, NODE.x - 50, 10, Palette.GOOD if known else Palette.GOLD
	)


func _card(me: People, id: String) -> void:
	var r := _rect(id)
	var lines: PackedStringArray = []
	if id != TechTree.FUTURE:
		lines.append("ветка: " + TechBranches.NAMES[TechBranches.of(id)])
		for req: String in TechTree.TECHS[id][3]:
			var other := TechBranches.of(req) != TechBranches.of(id)
			lines.append(
				("+ " if me.techs.has(req) else "- ") + TechTree.name_of(req) + (" (" + TechBranches.NAMES[TechBranches.of(req)] + ")" if other else "")
			)
		if TechTree.RIVALS.has(id):
			lines.append("навсегда закроет: " + TechTree.name_of(TechTree.RIVALS[id]))
	var missing := 0
	for k: String in _chain(id):
		if not me.techs.has(k):
			missing += 1
	lines.append("осталось изучить до неё: %d" % missing)
	var h := 40.0 + lines.size() * 16.0
	var at := Vector2(r.end.x + 10.0, clampf(r.position.y, 90.0, size.y - h - 20.0))
	if at.x + 290.0 > 1270.0:
		at.x = r.position.x - 290.0
	HudWidgets.panel(self, Rect2(at, Vector2(280, h)), Palette.GOLD)
	draw_string(
		Palette.sans_bold(),
		at + Vector2(10, 22),
		Lang.t("Нужно изучить:" if id != TechTree.FUTURE else "Повторяется бесконечно"),
		HORIZONTAL_ALIGNMENT_LEFT,
		260,
		13,
		Palette.INK
	)
	for k in lines.size():
		var col := Palette.GOOD if lines[k].begins_with("+") else (Palette.DANGER if lines[k].begins_with("-") else Palette.FAITH)
		draw_string(Palette.sans(), at + Vector2(10, 42 + k * 16), Lang.t(lines[k]), HORIZONTAL_ALIGNMENT_LEFT, 260, 12, col)
