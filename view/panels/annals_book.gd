@tool
class_name AnnalsBook
extends Control

const BOOK := Rect2(110, 60, 1060, 600)
const ART_SCALE := 2.8
const ART := Vector2(160, 90) * ART_SCALE

var world: World
var page := 0
var time := 0.0
var since := 0.0
var lapse := false
var frames: Array[Control] = []
var heads: Array[Label] = []
var bodies: Array[Label] = []
var note: Label


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	for k in 2:
		var x := BOOK.position.x + 40.0 + k * 520.0
		var f := Control.new()
		f.position = Vector2(x + 10, BOOK.position.y + 64)
		f.size = ART
		f.clip_contents = true
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		f.draw.connect(_paint.bind(k))
		add_child(f)
		frames.append(f)
		var head := UiKit.label("", 17, Color("3a2418"), true, ART.x)
		head.position = Vector2(x + 10, BOOK.position.y + 330)
		add_child(head)
		heads.append(head)
		var body := UiKit.label("", 15, Color("4a3428"), false, ART.x)
		body.position = Vector2(x + 10, BOOK.position.y + 358)
		add_child(body)
		bodies.append(body)
	var bar := HBoxContainer.new()
	bar.position = Vector2(BOOK.position.x + 150, BOOK.end.y - 62)
	bar.add_theme_constant_override("separation", 12)
	add_child(bar)
	for opt: Array in [
		["< Назад", func() -> void: turn(-2)],
		["Вперёд >", func() -> void: turn(2)],
		["Таймлапс", _toggle_lapse],
		["Сохранить PNG", save_png],
		["Закрыть (B)", close]
	]:
		var b := HudOverlay.TextButton.new(opt[0], opt[0].begins_with("Вперёд"))
		b.custom_minimum_size = Vector2(140, 40)
		b.pressed.connect(opt[1])
		bar.add_child(b)
	note = UiKit.label("", 12, Color("6a4a38"), false, 900.0)
	note.position = Vector2(BOOK.position.x + 60, BOOK.end.y - 18)
	add_child(note)


func open(w: World) -> void:
	world = w
	visible = true
	lapse = false
	page = maxi(0, ((world.plus.annals.size() - 1) / 2) * 2)
	note.text = ""
	_fill()


func close() -> void:
	visible = false


func turn(step: int) -> void:
	if world == null:
		return
	page = clampi(page + step, 0, maxi(0, ((world.plus.annals.size() - 1) / 2) * 2))
	lapse = false
	_fill()


func _toggle_lapse() -> void:
	lapse = not lapse
	time = 0.0
	_fill()


func _fill() -> void:
	queue_redraw()
	for k in 2:
		var i := page + k
		var list: Array[Dictionary] = world.plus.annals
		if lapse and k == 0:
			heads[k].text = "Как менялся мир"
			bodies[k].text = "Границы стихий за всю историю: %d кадров летописи." % world.replay.size()
		elif i < list.size():
			var e := list[i]
			heads[k].text = "Год %d, день %d. %s" % [Annals.year(int(e["d"])), int(e["d"]), Annals.KINDS.get(e["k"], "")]
			bodies[k].text = String(e["t"])
		else:
			heads[k].text = ""
			bodies[k].text = "Страница ещё не написана." if k == 1 else ""
		frames[k].queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	time += delta
	since += delta
	if since > 0.1:
		since = 0.0
		for f in frames:
			f.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not visible or key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_LEFT:
			turn(-2)
		KEY_RIGHT:
			turn(2)
		KEY_ESCAPE, KEY_B:
			close()
		_:
			return
	get_viewport().set_input_as_handled()


func _paint(k: int) -> void:
	if world == null:
		return
	var f := frames[k]
	var a := EventArt.Art.new(f, Vector2.ZERO, ART_SCALE)
	a.clip = 92.0
	if lapse and k == 0:
		_lapse(f)
		return
	var i := page + k
	if i >= world.plus.annals.size():
		f.draw_rect(Rect2(Vector2.ZERO, ART), Color("e8d8b8"))
		return
	AnnalsArt.paint(a, world.plus.annals[i], time + k * 1.3)


func _lapse(f: Control) -> void:
	var frames_list := world.replay
	f.draw_rect(Rect2(Vector2.ZERO, ART), Color("0e1a30"))
	if frames_list.is_empty():
		return
	var shot: PackedByteArray = frames_list[int(time * 4.0) % frames_list.size()]
	var gw := World.W / Realm.REPLAY_STEP
	var gh := World.H / Realm.REPLAY_STEP
	var cell := minf(ART.x / gw, ART.y / gh)
	var off := (ART - Vector2(gw, gh) * cell) * 0.5
	for y in gh:
		for x in gw:
			var wi := world.idx(x * Realm.REPLAY_STEP + 1, y * Realm.REPLAY_STEP + 1)
			var s := int(shot[y * gw + x])
			var col: Color = Palette.VOID if s == 4 else Palette.PEOPLE[clampi(s, 0, 3)]
			if world.terrain[wi] == World.WATER and s != 3:
				col = Color("1d3f6b")
			f.draw_rect(Rect2(off + Vector2(x, y) * cell, Vector2(cell, cell)), col)
	var frac := float(int(time * 4.0) % frames_list.size()) / frames_list.size()
	f.draw_rect(Rect2(Vector2(0, ART.y - 6), Vector2(ART.x * frac, 6)), Palette.GOLD)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.05, 0.72))
	draw_rect(BOOK.grow(14.0), Color("3a1e14"))
	draw_rect(BOOK.grow(10.0), Color("5a2e1e"))
	for k in 2:
		var r := Rect2(BOOK.position + Vector2(k * BOOK.size.x * 0.5, 0), Vector2(BOOK.size.x * 0.5, BOOK.size.y))
		draw_rect(r, Color("efe2c4"))
		draw_rect(r.grow(-12.0), Color("8a6a4a"), false, 2.0)
		draw_rect(r.grow(-17.0), Color("b89a6a"), false, 1.0)
		for c in 4:
			var corner := r.grow(-12.0).position + Vector2((c % 2) * (r.size.x - 24.0), (c / 2) * (r.size.y - 24.0))
			draw_rect(Rect2(corner - Vector2(4, 4), Vector2(8, 8)), Color("8a6a4a"))
			draw_rect(Rect2(corner - Vector2(2, 2), Vector2(4, 4)), Palette.GOLD.darkened(0.3))
		var f := frames[k]
		draw_rect(Rect2(f.position - Vector2(4, 4), f.size + Vector2(8, 8)), Color("5a3a22"))
		if world != null and not world.plus.annals.is_empty():
			draw_string(
				Palette.serif(),
				r.position + Vector2(0, r.size.y - 26),
				Lang.t("%d" % (page + k + 1)),
				HORIZONTAL_ALIGNMENT_CENTER,
				r.size.x,
				14,
				Color("8a6a4a")
			)
	draw_rect(Rect2(BOOK.get_center().x - 3, BOOK.position.y, 6, BOOK.size.y), Color("c8b088"))
	draw_string(Palette.serif(), BOOK.position + Vector2(0, -22), Lang.t("Летопись мира"), HORIZONTAL_ALIGNMENT_CENTER, BOOK.size.x, 24, Palette.GOLD)


func save_png() -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("user://letopis")
	var path := "user://letopis/page_%d_day_%d.png" % [page + 1, world.day if world != null else 0]
	img.save_png(path)
	note.text = "Сохранено: " + ProjectSettings.globalize_path(path)
