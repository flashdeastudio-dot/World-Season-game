@tool
class_name SpaceView
extends Control

signal aim(kind: String)
signal acted
signal step(dir: int)
signal tug(dir: int, amount: float)
signal level_pick(level: String)

const PX := 4.0
const FRAME := 1.0 / 15.0

var world: World:
	set(v):
		world = v
		scene.world = v
		panel.world = v
var layer := "orbit"
var vp: SubViewport
var scene: SpaceScene
var screen: TextureRect
var marks: Control
var panel: SpacePanel
var clock := 0.0
var touches := {}
var pinch := 0.0


func _init(data: Texture2D) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	vp = SubViewport.new()
	SpaceScene.frame = ScreenFit.wide(Vector2i(320, 180))
	vp.size = SpaceScene.frame
	vp.disable_3d = true
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	scene = SpaceScene.new(data)
	vp.add_child(scene)
	screen = TextureRect.new()
	screen.texture = vp.get_texture()
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen.stretch_mode = TextureRect.STRETCH_SCALE
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen)
	marks = Control.new()
	marks.set_anchors_preset(Control.PRESET_FULL_RECT)
	marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marks.draw.connect(_draw_marks)
	add_child(marks)
	panel = SpacePanel.new()
	panel.aim.connect(func(kind: String) -> void: aim.emit(kind))
	panel.acted.connect(func() -> void: acted.emit())
	panel.picked.connect(func(i: int) -> void: scene.selected = i)
	add_child(panel)
	visibility_changed.connect(_on_visibility)


func show_layer(l: String) -> void:
	layer = l
	visible = true
	scene.set_layer(l)
	panel.layer = l
	panel.refresh(true)
	marks.queue_redraw()


func _on_visibility() -> void:
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if visible else SubViewport.UPDATE_DISABLED


func _process(delta: float) -> void:
	if not visible:
		return
	clock += delta
	if clock >= FRAME:
		scene.tick(clock)
		clock = 0.0
		marks.queue_redraw()


func refresh() -> void:
	if world != null and visible:
		panel.refresh(false)


func _gui_input(event: InputEvent) -> void:
	if _zoom_input(event):
		accept_event()
		return
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	_solar_click(mb.position / PX)


func _zoom_input(event: InputEvent) -> bool:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_push(1.25 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8)
		return true
	var mg := event as InputEventMagnifyGesture
	if mg != null:
		_push(mg.factor)
		return true
	var t := event as InputEventScreenTouch
	if t != null:
		if t.pressed:
			touches[t.index] = t.position
		else:
			touches.erase(t.index)
		pinch = 0.0
		return touches.size() >= 2
	var d := event as InputEventScreenDrag
	if d != null and touches.has(d.index):
		touches[d.index] = d.position
		if touches.size() >= 2:
			var ks := touches.keys()
			var dist: float = Vector2(touches[ks[0]]).distance_to(touches[ks[1]])
			if pinch > 0.0 and dist > 0.0:
				_push(dist / pinch)
			pinch = dist
			return true
	return false


func _push(factor: float) -> void:
	if absf(factor - 1.0) > 0.001:
		tug.emit(1 if factor < 1.0 else -1, absf(log(factor)) * 1.1)


func _solar_click(at: Vector2) -> void:
	for body: String in ["earth", "moon", "mars"]:
		if SpaceScene.solar_pos(body, scene.day()).distance_to(at) < 7.0:
			level_pick.emit(body if body != "earth" else "orbit")
			return


func _label(text: String, at: Vector2, fs: int, col: Color) -> void:
	var f := Palette.sans_bold()
	marks.draw_string(f, at + Vector2(1, 1), Lang.t(text), HORIZONTAL_ALIGNMENT_CENTER, 200, fs, Palette.OUTLINE)
	marks.draw_string(f, at, Lang.t(text), HORIZONTAL_ALIGNMENT_CENTER, 200, fs, col)


func _draw_marks() -> void:
	if world == null:
		return
	_label("Солнце", SolarDraw.SUN * PX + Vector2(-100, -40), 13, Palette.GOLD)
	for body: String in SolarDraw.BODIES:
		var at := SpaceScene.solar_pos(body, scene.day()) * PX
		var r := float(SolarDraw.BODIES[body][2]) * PX
		var mine := body in ["earth", "mars"]
		_label(SolarDraw.BODIES[body][4], at + Vector2(-100, -r - 8), 12, Palette.INK if mine else Palette.INK_SOFT)
		if mine:
			_label(SolarDraw.status(world, body), at + Vector2(-100, r + 18), 10, Palette.GOLD)
	var moon := SpaceScene.solar_pos("moon", scene.day()) * PX
	_label("Луна: " + SolarDraw.status(world, "moon"), moon + Vector2(-100, 34), 10, Palette.INK_SOFT)
	_label("Колесо или щипок: ближе и дальше", Vector2(SolarDraw.SUN.x * PX - 100, size.y - 18), 11, Palette.INK_SOFT)
