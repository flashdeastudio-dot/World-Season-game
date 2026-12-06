class_name OrbitView
extends Control

const ICONS := {
	1: "crown", 2: "plus", 3: "people", 4: "summer", 5: "book", 6: "eye", 7: "target", 8: "stone", 9: "army", 10: "orbit", 11: "cloud", 12: "eye", 13: "winter"
}
const BAR_H := 128.0
const SIDE := 250.0
const ZOOM_MAX := 3.5

var world: World
var hud: Hud
var earth: TextureRect
var sky: Control
var grid: Control
var stars: ImageTexture
var view_s := -1
var sel := -1
var hover := -1
var time := 0.0
var since := 0.0
var bar: HBoxContainer
var fns: Array[Callable] = []
var signature := ""
var info: Label
var note := ""
var zoom := 1.0
var pan := Vector2.ZERO
var touches := {}
var pinch := 0.0


func _init(h: Hud, data: Texture2D) -> void:
	hud = h
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sky = Control.new()
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky.draw.connect(_stars)
	add_child(sky)
	earth = TextureRect.new()
	earth.texture = data
	earth.stretch_mode = TextureRect.STRETCH_SCALE
	earth.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	earth.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	earth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://view/space/globe.gdshader")
	mat.set_shader_parameter("map", data)
	earth.material = mat
	add_child(earth)
	grid = Control.new()
	grid.set_anchors_preset(Control.PRESET_FULL_RECT)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.draw.connect(_draw_grid)
	add_child(grid)
	bar = HBoxContainer.new()
	bar.add_theme_constant_override("separation", 2)
	add_child(bar)
	info = UiKit.label("", 12, Palette.INK, false, SIDE - 24.0)
	add_child(info)


func open(w: World) -> void:
	world = w
	visible = true
	if view_s < 0:
		view_s = w.player
	_layout()
	_labels()
	queue_redraw()


func _layout() -> void:
	var s := size
	var r := s.x * 0.95 * (1.0 + (zoom - 1.0) * 0.12)
	earth.size = Vector2(r * 2.0, r * 2.0)
	earth.position = Vector2(s.x * 0.5 - r + pan.x * 0.08, s.y - BAR_H - r * 0.16 + pan.y * 0.08 + (zoom - 1.0) * 40.0)
	bar.position = Vector2(12, s.y - BAR_H + 6)
	info.position = Vector2(s.x - SIDE + 12, _top() + 10.0)


func _top() -> float:
	var top := 60.0
	var row: Control = hud.level_buttons["earth"].get_parent() if hud != null and hud.level_buttons.has("earth") else null
	if row != null and row.is_visible_in_tree() and row.get_children().any(func(c: Node) -> bool: return (c as Control).visible):
		top = maxf(top, row.get_global_rect().end.y - get_global_position().y + 10.0)
	return top


func unit() -> float:
	var room := Vector2(size.x - SIDE - 40.0, size.y - BAR_H - 150.0)
	return floorf(minf(room.x / 21.0, room.y / 14.0) * zoom)


func origin() -> Vector2:
	var mid := Vector2(20.0 + (size.x - SIDE - 40.0) * 0.5, 110.0 + (size.y - BAR_H - 150.0) * 0.5)
	return (mid + pan).floor()


func slot_at(p: Vector2) -> int:
	var u := unit()
	var best := -1
	var best_d := u * 0.9
	for i in OrbitStation.N:
		var spot: Vector2 = OrbitStation.SLOTS[i][1]
		var d := (origin() + spot * u).distance_to(p)
		if d < best_d:
			best_d = d
			best = i
	return best


func _tab(k: int) -> Rect2:
	return Rect2(Vector2(180 + k * 168, 64), Vector2(160, 34))


func _st() -> OrbitStation:
	return world.plus.station


func _labels() -> void:
	if world == null:
		return
	var items := _items()
	var sig := str(items)
	if sig != signature or bar.get_child_count() != items.size():
		signature = sig
		fns.clear()
		for c in bar.get_children():
			bar.remove_child(c)
			c.queue_free()
		for k in items.size():
			var a: Array = items[k]
			var b := CommandPanel.CmdButton.new(a[0], a[1], a[2], a[3], a[4])
			b.custom_minimum_size = Vector2(92, 112)
			b.pressed.connect(_press.bind(k))
			bar.add_child(b)
			fns.append(a[5])
	_info()


func _press(k: int) -> void:
	if k < fns.size():
		fns[k].call()
	signature = ""
	_labels()


func _items() -> Array:
	var st := _st()
	var me := world.player
	var p: People = world.peoples[me]
	if view_s == me and not st.has(me):
		var why := Bodies.launch_block(world, me, "orbit")
		var n := "%d зол., %d дн." % [roundi(Bodies.cost("orbit", "earth", p)), Bodies.TRAVEL["earth"]["orbit"]] if why == "" else why
		return [["Ядро станции", n, why == "", Palette.GOLD, "crown", func() -> void: _launch()]]
	if view_s != me:
		if sel < 0 or st.at(view_s, sel) == 0:
			return [["Наша станция", "вернуться", true, Palette.INK, "orbit", func() -> void: _show(me)]]
		var why2 := st.attack_block(world, me, view_s, sel)
		var aim := "Удар: %s" % OrbitStation.name_of(st.at(view_s, sel))
		return [
			[aim, why2 if why2 != "" else "турели: %d" % st.count(me, 7), why2 == "", Palette.DANGER, "target", func() -> void: _attack()],
			["Наша станция", "вернуться", true, Palette.INK, "orbit", func() -> void: _show(me)],
		]
	if sel < 0:
		return [["Выберите место", "рамка на станции", false, Palette.INK, "plus", func() -> void: pass]]
	var k0 := st.at(me, sel)
	if k0 != 0:
		var can := sel > 0 and st.children(sel).all(func(j: int) -> bool: return st.at(me, j) == 0)
		return [["Разобрать", "вернёт половину" if can else "сначала внешние модули", can, Palette.DANGER, "minus", func() -> void: _drop()]]
	var out: Array = []
	for k: int in OrbitStation.ORDER:
		if not OrbitStation.fits(k, sel):
			continue
		var why3 := st.block(world, me, k, sel)
		var note := "%d зол." % roundi(OrbitStation.cost(k)) if why3 == "" else why3
		out.append([OrbitStation.name_of(k), note, why3 == "", Palette.GOLD, ICONS[k], func() -> void: _build(k)])
	return out


func _show(s: int) -> void:
	view_s = s
	sel = -1
	note = ""
	_labels()


func _launch() -> void:
	var why := Bodies.launch_block(world, world.player, "orbit")
	note = "Ракета с ядром в пути" if why == "" else why
	if why == "":
		Actions.request(world, "launch", ["orbit", Vector2i.ZERO])


func _build(k: int) -> void:
	var why := _st().block(world, world.player, k, sel)
	note = why if why != "" else "Построено: %s" % OrbitStation.name_of(k)
	if why == "":
		Actions.request(world, "orbit_place", [k, sel])


func _drop() -> void:
	note = "Модуль разобран" if Actions.request(world, "orbit_drop", [sel]) else "Сначала снимите внешние модули"
	sel = -1


func _attack() -> void:
	var why := _st().attack_block(world, world.player, view_s, sel)
	note = why if why != "" else "Лазеры бьют по станции %s" % World.PEOPLE_GEN[view_s]
	if why == "":
		Actions.request(world, "orbit_attack", [view_s, sel])


func _info() -> void:
	var st := _st()
	var s := view_s
	var lines := PackedStringArray()
	var mine := s == world.player
	lines.append(
		("Наша станция" if mine else "Станция %s" % World.PEOPLE_GEN[s]) + (": модулей %d" % int(st.stats[s].get("blocks", 0)) if st.has(s) else ": нет")
	)
	if st.has(s):
		var i: Dictionary = st.stats[s]
		lines.append("Энергия: %d из %d" % [int(i.get("e_in", 0)), int(i.get("e_out", 0))])
		lines.append("Экипаж: %d из %d" % [int(i.get("crew", 0)), int(i.get("need", 0))])
		lines.append("Тепло: %d, охлаждение %d" % [int(i.get("heat", 0)), int(i.get("cool", 0))])
		lines.append("Работает на %d%%" % roundi(float(i.get("eff", 0.0)) * 100.0))
		lines.append("Реакция: %d%%" % roundi(float(i.get("reaction", 0.0)) * 100.0))
		lines.append("Турели %d, щиты %d" % [st.count(s, 7), st.count(s, 8)])
		if mine:
			var left := st.launch[s] - world.day
			lines.append(
				(
					"Запуск модуля: %s, окно раз в %d г."
					% ["готов" if left <= 0 else "через " + OrbitStation.wait_text(left), OrbitStation.years(world.peoples[s])]
				)
			)
		if mine and st.cooled[s] > world.day:
			lines.append("Турели остынут через %d дн." % (st.cooled[s] - world.day))
	if sel >= 0 and st.at(s, sel) != 0:
		var k := st.at(s, sel)
		lines.append("")
		lines.append("%s: %d%%" % [OrbitStation.name_of(k), roundi(st.life(s, sel) * 100.0)])
		lines.append(String(OrbitStation.MODULES[k][7]))
	if note != "":
		lines.append("")
		lines.append(note)
	lines.append("")
	lines.append(_legend(mine))
	info.text = "\n".join(lines)


func _legend(mine: bool) -> String:
	if not mine:
		return (
			"Чужая станция. В войну выберите модуль и ударьте турелями. "
			+ "Щиты и реакция врага гасят часть ударов, разрушенный модуль уносит всё, что к нему пристыковано."
		)
	return (
		"Станция растёт как МКС: от ядра узлы и модули, на лабораторный модуль ложится ферма с радиаторами, турелями и солнечными крыльями."
		+ " Выберите рамку и модуль внизу. Вкладки сверху: станции других народов."
	)


func _process(delta: float) -> void:
	if not visible or world == null:
		return
	time += delta
	since += delta
	(earth.material as ShaderMaterial).set_shader_parameter("spin", fmod(time * 0.002 + world.day * 0.001, 1.0))
	(earth.material as ShaderMaterial).set_shader_parameter("night", DayNight.darkness(world.day) / DayNight.DEEP)
	if since > 0.25:
		since = 0.0
		_labels()
		sky.queue_redraw()
	grid.queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var mm := event as InputEventMouseMotion
	if mm != null:
		hover = slot_at(mm.position)
	if mm != null and (mm.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE)) != 0:
		pan += mm.relative
		_layout()
		return
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_zoom_at(1.18 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.18, mb.position)
		accept_event()
		return
	if _touch(event):
		accept_event()
		return
	var at := UiKit.press_point(event)
	if at.x < 0.0:
		return
	for k in 4:
		if _tab(k).has_point(at):
			_show(k)
			accept_event()
			return
	var i := slot_at(at)
	if i < 0:
		return
	accept_event()
	sel = i
	note = ""
	signature = ""
	_labels()


func _zoom_at(f: float, at: Vector2) -> void:
	if f < 1.0 and zoom <= 1.001:
		hud.fly.tug(1, absf(log(f)) * 1.2)
		return
	var before := (at - origin()) / unit()
	zoom = clampf(zoom * f, 1.0, ZOOM_MAX)
	pan += at - (origin() + before * unit())
	if zoom <= 1.001:
		pan = Vector2.ZERO
	_layout()


func _touch(event: InputEvent) -> bool:
	var t := event as InputEventScreenTouch
	if t != null:
		if t.pressed:
			touches[t.index] = t.position
		else:
			touches.erase(t.index)
		pinch = 0.0
		return touches.size() >= 2
	var d := event as InputEventScreenDrag
	if d == null or not touches.has(d.index):
		return false
	touches[d.index] = d.position
	if touches.size() < 2:
		return false
	var ks := touches.keys()
	var a: Vector2 = touches[ks[0]]
	var b: Vector2 = touches[ks[1]]
	var dist := a.distance_to(b)
	if pinch > 0.0 and dist > 0.0:
		_zoom_at(dist / pinch, (a + b) * 0.5)
	pan += d.relative * 0.5
	pinch = dist
	return true


func _draw_grid() -> void:
	if world == null:
		return
	if earth.size.x <= 0.0:
		_layout()
	var st := _st()
	var u := unit()
	var o := origin()
	for k in 4:
		var r := _tab(k)
		var on := k == view_s
		grid.draw_rect(r, Color(Palette.PEOPLE[k], 0.35 if on else 0.12))
		grid.draw_rect(r, Palette.PEOPLE[k], false, 2.0 if on else 1.0)
		var label: String = ("Наша" if k == world.player else World.NAMES[k]) + (": %d" % int(st.stats[k].get("blocks", 0)) if st.has(k) else ": нет")
		grid.draw_string(Palette.sans_bold(), r.position + Vector2(0, 22), Lang.t(label), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 13, Palette.INK)
	if st.has(view_s) or view_s == world.player:
		OrbitArt.station(grid, st, view_s, o, u, time, view_s == world.player, sel)
		OrbitArt.hits(grid, st, view_s, o, u, world.day, time, Vector2(size.x - SIDE, 0))
	if not st.has(view_s):
		var t := "У народа нет станции" if view_s != world.player else "Станции пока нет: отправьте ракету с ядром"
		grid.draw_string(Palette.sans_bold(), o + Vector2(-260, 0), Lang.t(t), HORIZONTAL_ALIGNMENT_CENTER, 520, 18, Palette.INK_SOFT)
	if hover >= 0 and (st.at(view_s, hover) != 0 or view_s == world.player and st.open(view_s, hover)):
		var k2 := st.at(view_s, hover)
		var name := OrbitStation.name_of(k2) if k2 != 0 else "свободно: %s" % _slot_name(hover)
		grid.draw_string(
			Palette.sans(), o + OrbitStation.SLOTS[hover][1] * u + Vector2(-80, -u * 0.9), Lang.t(name), HORIZONTAL_ALIGNMENT_CENTER, 160, 12, Palette.GOLD
		)
	HudWidgets.panel(grid, Rect2(Vector2(size.x - SIDE, _top()), Vector2(SIDE - 8, size.y - BAR_H - 10.0 - _top())), Palette.GOLD)


static func _slot_name(i: int) -> String:
	return {
		"node": "узел",
		"pres": "гермомодуль",
		"port": "порт",
		"rad": "радиатор",
		"hard": "оружие или радар",
		"wing": "солнечное крыло",
		"sat": "спутник",
		"core": "ядро"
	}[OrbitStation.SLOTS[i][0]]


func _stars() -> void:
	sky.draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.015, 0.05), true)
	for k in 140:
		var p := Vector2(fmod(k * 197.3, size.x), fmod(k * 113.7, size.y * 0.8))
		var tw := 0.4 + 0.6 * absf(sin(time * (0.5 + float(k % 7) * 0.2) + k))
		sky.draw_rect(Rect2(p.floor(), Vector2(1, 1) * (2.0 if k % 11 == 0 else 1.0)), Color(0.85, 0.9, 1.0, tw))
	var c := earth.position + earth.size * 0.5
	var r := earth.size.x * 0.5
	for k in 5:
		sky.draw_circle(c, r + 6.0 + k * 7.0, Color(0.35, 0.6, 1.0, 0.09 - k * 0.015), true, -1.0, false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and earth != null:
		_layout()
