@tool
class_name ChroniclePanel
extends Control

const WIDE := 368.0
const CHART := 112.0
const CHARTS := [["land", "Земля стихий, % мира"], ["pop", "Жители"], ["glory", "Слава"]]

var world: World
var time := 0.0
var since := 0.0


func _init() -> void:
	visible = false
	custom_minimum_size = Vector2(WIDE, CHARTS.size() * (CHART + 34.0) + 340.0)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	time += delta
	since += delta
	if since > 0.12:
		since = 0.0
		queue_redraw()


func refresh() -> void:
	queue_redraw()


func _draw() -> void:
	if world == null:
		return
	var hist := world.rivalry.history
	var y := _replay()
	if hist.size() < 2:
		draw_string(
			Palette.sans(), Vector2(0, y + 16), Lang.t("Летопись пишется: первые записи через 50 дней."), HORIZONTAL_ALIGNMENT_LEFT, WIDE, 12, Palette.INK_SOFT
		)
		y += 30.0
	else:
		for def: Array in CHARTS:
			_chart(Rect2(Vector2(0, y + 18), Vector2(WIDE, CHART)), def[0], def[1])
			y += CHART + 34.0
	_summary(y)


func _replay() -> float:
	var frames := world.replay
	draw_string(Palette.sans_bold(), Vector2(0, 13), Lang.t("Повтор истории: границы стихий"), HORIZONTAL_ALIGNMENT_LEFT, WIDE, 12, Palette.INK)
	var gw := World.W / Realm.REPLAY_STEP
	var gh := World.H / Realm.REPLAY_STEP
	var cell := floorf(WIDE / gw)
	var r := Rect2(Vector2(0, 20), Vector2(gw, gh) * cell)
	draw_rect(r, Palette.PAPER_DARK)
	if frames.is_empty():
		draw_string(
			Palette.sans(), r.position + Vector2(8, 24), Lang.t("Первый кадр появится на 50 день."), HORIZONTAL_ALIGNMENT_LEFT, WIDE, 12, Palette.INK_SOFT
		)
		return r.end.y + 16.0
	var k := int(time * 6.0) % (frames.size() + 8)
	k = mini(k, frames.size() - 1)
	var shot: PackedByteArray = frames[k]
	for y in gh:
		for x in gw:
			var s := shot[y * gw + x]
			var col: Color = Palette.PEOPLE[s] if s < 4 else Palette.VOID
			draw_rect(Rect2(r.position + Vector2(x, y) * cell, Vector2(cell, cell)), col.darkened(0.15))
	var bar := Rect2(Vector2(r.position.x, r.end.y + 4), Vector2(r.size.x * float(k + 1) / frames.size(), 3))
	draw_rect(bar, Palette.GOLD)
	draw_string(
		Palette.sans(), Vector2(0, r.end.y + 20), Lang.t("кадр %d из %d" % [k + 1, frames.size()]), HORIZONTAL_ALIGNMENT_LEFT, WIDE, 11, Palette.INK_SOFT
	)
	return r.end.y + 30.0


func _chart(r: Rect2, key: String, label: String) -> void:
	var hist := world.rivalry.history
	draw_string(Palette.sans_bold(), r.position + Vector2(0, -5), Lang.t(label), HORIZONTAL_ALIGNMENT_LEFT, WIDE, 12, Palette.INK)
	draw_rect(r, Palette.PAPER_DARK)
	var top := 0.0
	for h in hist:
		for v: float in h[key]:
			top = maxf(top, v)
		if key == "land":
			top = maxf(top, float(h["void"]))
	top = maxf(top, 0.001)
	for g in 3:
		var gy := r.position.y + r.size.y * (g + 1) / 4.0
		draw_line(Vector2(r.position.x, gy), Vector2(r.end.x, gy), Color(Palette.RULE, 0.35), 1.0)
	var top_text := "%d%%" % roundi(top * 100.0) if key == "land" else Hud.short_num(top)
	draw_string(Palette.sans(), r.position + Vector2(4, 12), Lang.t(top_text), HORIZONTAL_ALIGNMENT_LEFT, 80, 10, Palette.INK_SOFT)
	var series := 5 if key == "land" else 4
	for s in series:
		var pts := PackedVector2Array()
		for k in hist.size():
			var v: float = float(hist[k]["void"]) if s == 4 else float(hist[k][key][s])
			pts.append(Vector2(r.position.x + r.size.x * k / (hist.size() - 1.0), r.end.y - 2.0 - (r.size.y - 4.0) * v / top))
		var col: Color = Palette.VOID if s == 4 else Palette.PEOPLE[s]
		draw_polyline(pts, col, 3.0 if s == world.player else 1.5)
	draw_string(
		Palette.sans(), Vector2(r.position.x, r.end.y + 13), Lang.t("день %d" % int(hist[0]["d"])), HORIZONTAL_ALIGNMENT_LEFT, 100, 10, Palette.INK_SOFT
	)
	draw_string(
		Palette.sans(), Vector2(r.position.x, r.end.y + 13), Lang.t("день %d" % int(hist[-1]["d"])), HORIZONTAL_ALIGNMENT_RIGHT, WIDE, 10, Palette.INK_SOFT
	)


func _summary(y: float) -> void:
	draw_string(Palette.sans_bold(), Vector2(0, y + 16), Lang.t("Итоги к дню %d" % world.day), HORIZONTAL_ALIGNMENT_LEFT, WIDE, 13, Palette.GOLD)
	for s in 4:
		var p := world.peoples[s]
		var line := (
			"%s: чудес %d, побед в состязаниях %d, технологий %d, побед %s"
			% [World.PEOPLE[s], Wonders.owned(p).size(), world.rivalry.wins_of(s), p.techs.size(), str(world.victories.size()) if s == world.player else "-"]
		)
		draw_string(Palette.sans(), Vector2(0, y + 36 + s * 17), Lang.t(line), HORIZONTAL_ALIGNMENT_LEFT, WIDE, 11, Palette.INK_SEASON[s])
