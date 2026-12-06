@tool
class_name GalaxyView
extends Control

signal acted

const PX := 2.0
const BASE := 0.62
const ZOOM_MIN := 1.0
const ZOOM_MAX := 7.0
const MINI := Rect2(Vector2(64, 476), Vector2(200, 120))
const BUTTONS := ["+", "-", "Дом"]
static var frame := Vector2i(640, 360)

var world: World
var vp: SubViewport
var scene: Node2D
var marks: Control
var panel: GalaxyPanel
var system_view: SystemView
var disk: ImageTexture
var far: PackedVector3Array
var borders := {}
var border_sig := ""
var time := 0.0
var clock := 0.0
var center := Galaxy.SIZE * 0.5
var zoom := 1.0
var zoom_goal := 1.0
var center_goal := Galaxy.SIZE * 0.5
var press := Vector2(-1, -1)
var panning := false
var last_click := 0
var hover := -1
var motion := GalaxyMotion.new()


static func owner_color(owner: int) -> Color:
	if owner >= 0 and owner < 4:
		return Palette.PEOPLE[owner]
	if StarRaces.is_race(owner):
		return Palette.RACES[(owner - StarRaces.BASE) % Palette.RACES.size()]
	return Palette.GOOD if owner == Galaxy.GUARDS else Color(0, 0, 0, 0)


func _init() -> void:
	frame = ScreenFit.wide(Vector2i(640, 360))
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	visible = false
	scene = Node2D.new()
	scene.draw.connect(_draw_scene)
	vp = PixelScreen.make(self, frame, scene)
	marks = Control.new()
	marks.set_anchors_preset(Control.PRESET_FULL_RECT)
	marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marks.draw.connect(_draw_marks)
	add_child(marks)
	panel = GalaxyPanel.new()
	panel.acted.connect(func() -> void: acted.emit())
	panel.open_system.connect(_open_system)
	add_child(panel)
	system_view = SystemView.new()
	add_child(system_view)


func open(w: World) -> void:
	world = w
	panel.world = w
	if disk == null:
		disk = ImageTexture.create_from_image(GalaxyDraw.bake_disk())
		far = GalaxyDraw.far_stars()
	visible = true
	grab_focus()
	panel.refresh(true)


func refresh() -> void:
	if visible and world != null:
		panel.world = world
		panel.refresh(false)
		if system_view.visible:
			system_view.world = world


func to_low(pos: Vector2) -> Vector2:
	return (Vector2(frame) * 0.5 + (pos - center) * BASE * zoom).floor()


func to_galaxy(low: Vector2) -> Vector2:
	return center + (low - Vector2(frame) * 0.5) / (BASE * zoom)


func _low_mouse(at: Vector2) -> Vector2:
	return at * Vector2(frame) / size


func _process(delta: float) -> void:
	if not visible:
		return
	time += delta
	clock += delta
	var pan := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if has_focus() and not system_view.visible:
		for pair: Array in [[KEY_A, Vector2.LEFT], [KEY_D, Vector2.RIGHT], [KEY_W, Vector2.UP], [KEY_S, Vector2.DOWN]]:
			if Input.is_physical_key_pressed(pair[0]):
				pan += pair[1]
		center_goal += pan * delta * 420.0 / zoom
	var k := minf(1.0, delta * 10.0)
	zoom = lerpf(zoom, zoom_goal, k)
	center = center.lerp(center_goal, k)
	_clamp()
	if world != null:
		motion.update(world.galaxy, delta, time)
	if clock >= 1.0 / (15.0 if GfxLevel.q() == 0 else 30.0):
		clock = 0.0
		scene.queue_redraw()
		marks.queue_redraw()


func _clamp() -> void:
	var half := Vector2(frame) * 0.5 / (BASE * zoom)
	var lo := Vector2(minf(half.x, Galaxy.SIZE.x * 0.5), minf(half.y, Galaxy.SIZE.y * 0.5)) - Vector2(80, 60)
	center_goal = center_goal.clamp(lo, Galaxy.SIZE - lo)
	center = center.clamp(lo, Galaxy.SIZE - lo)


func zoom_at(low: Vector2, factor: float) -> void:
	var before := to_galaxy(low)
	zoom_goal = clampf(zoom_goal * factor, ZOOM_MIN, ZOOM_MAX)
	center_goal = before - (low - Vector2(frame) * 0.5) / (BASE * zoom_goal)


func _draw_scene() -> void:
	if world == null:
		return
	var g := world.galaxy
	scene.draw_rect(Rect2(Vector2.ZERO, Vector2(frame)), Palette.SPACE["sky"][0])
	for s in far:
		var p := Vector2(frame) * 0.5 + (Vector2(s.x, s.y) - center) * BASE * s.z * (1.0 + zoom * 0.25)
		if Rect2(Vector2.ZERO, Vector2(frame)).has_point(p):
			scene.draw_rect(Rect2(p.floor(), Vector2.ONE), Palette.SPACE["star"][int(s.z * 10.0) % 3])
	scene.draw_texture_rect(disk, Rect2(to_low(Vector2.ZERO), Galaxy.SIZE * BASE * zoom), false)
	motion.draw_clouds(self)
	GalaxyMotion.comets(self)
	_draw_borders(g)
	_draw_lanes(g)
	for i in g.systems.size():
		_system(g, i)
	motion.draw_battles(self, g, world.day)
	for k in g.fleets.size():
		_fleet(g, k)


func _draw_borders(g: Galaxy) -> void:
	var sig := ""
	for sys in g.systems:
		sig += str(sys["owner"]) + ","
	if sig != border_sig or borders.is_empty():
		border_sig = sig
		borders = GalaxyDraw.owners_grid(g)
	scene.draw_texture_rect(borders["fill"], Rect2(to_low(Vector2.ZERO), Galaxy.SIZE * BASE * zoom), false)
	var w := 1.0 if zoom < 3.0 else 2.0
	for e: Array in borders["edges"]:
		var a := to_low(e[0])
		var b := to_low(e[1])
		if a.x < -4 or a.y < -4 or a.x > frame.x + 4 or a.y > frame.y + 4:
			continue
		scene.draw_rect(Rect2(a, Vector2(maxf(w, b.x - a.x), maxf(w, b.y - a.y))), Color(e[2], 0.75))


func _draw_lanes(g: Galaxy) -> void:
	for l in g.lanes:
		var a := to_low(g.systems[l.x]["pos"])
		var b := to_low(g.systems[l.y]["pos"])
		var oa := int(g.systems[l.x]["owner"])
		var col := Color(1, 1, 1, 0.16)
		if oa != -1 and oa == int(g.systems[l.y]["owner"]):
			col = Color(owner_color(oa), 0.45)
		scene.draw_line(a, b, col, 1.0, false)
		var n := int(a.distance_to(b) / 4.0)
		var dot := int(time * 6.0) % 4
		for k in n:
			if k % 4 == dot:
				scene.draw_rect(Rect2(a.lerp(b, float(k) / maxf(1.0, n)).floor(), Vector2.ONE), Color(col, 0.7))


func _system(g: Galaxy, i: int) -> void:
	var sys: Dictionary = g.systems[i]
	var at := to_low(sys["pos"])
	if at.x < -40 or at.y < -40 or at.x > frame.x + 40 or at.y > frame.y + 40:
		return
	var owner := int(sys["owner"])
	var seen := g.explored(i, world.player) or owner == world.player
	if i == 1:
		GalaxyDraw.core(scene, at, zoom, time)
	else:
		GalaxyDraw.star(scene, at, int(sys["star"]), zoom, time, seen)
	if seen and zoom >= 2.2 and i != 1:
		GalaxyDraw.planets(scene, at, sys, zoom, time)
	if owner != -1 and i != 1:
		var r := 4.0 + zoom * 1.6
		scene.draw_arc(at, r, 0.0, TAU, 20, owner_color(owner), 1.0, false)
		if owner >= 0 and owner < 4:
			scene.draw_rect(Rect2(at + Vector2(r - 1, -r - 4), Vector2(1, 5)), Palette.INK)
			scene.draw_rect(Rect2(at + Vector2(r, -r - 4), Vector2(4, 3)), owner_color(owner))
	if seen and owner != -1 and owner != world.player:
		_guard(g, i, at)
	if i == panel.selected or i == hover:
		var r2 := 7.0 + zoom * 2.0
		var c := Palette.GOLD if i == panel.selected else Color(1, 1, 1, 0.5)
		var pulse := 1.0 + sin(time * 4.0) if i == panel.selected else 0.0
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var p := at + corner * (r2 + pulse)
			scene.draw_rect(Rect2(p - Vector2(0 if corner.x < 0 else 3, 0 if corner.y < 0 else 0), Vector2(4, 1)), c)
			scene.draw_rect(Rect2(p - Vector2(0, 0 if corner.y < 0 else 3), Vector2(1, 4)), c)


func _guard(g: Galaxy, i: int, at: Vector2) -> void:
	var full := g.defense_of(world, i)
	if full <= 0.0:
		return
	var left := Siege.left(world, g, i)
	var col := owner_color(int(g.systems[i]["owner"]))
	var n := clampi(1 + int(left / 250.0), 1, 6)
	var r := 7.0 + zoom * 2.2
	for k in n:
		var ang := time * 0.4 + k * TAU / n
		var p := at + Vector2(cos(ang), sin(ang) * 0.55) * r
		GalaxyDraw.ship(scene, p, Vector2(-sin(ang), cos(ang) * 0.55), "corvette" if k % 2 == 0 else "war", col, maxf(zoom, 2.0) * 0.7, time + k)
	var bar := Rect2(at + Vector2(-8, r + 3), Vector2(16, 2))
	scene.draw_rect(bar, Palette.SPACE["sky"][0])
	scene.draw_rect(Rect2(bar.position, Vector2(16.0 * left / full, 2)), Palette.GOOD if left > full * 0.5 else Palette.DANGER)
	GalaxyDraw.station(scene, at + Vector2(r + 2, -r * 0.6), Landing.fort(g.systems[i]), col, time)
	var orbit := int(g.systems[i].get("orbit", -1))
	if orbit >= 0:
		var oc := owner_color(orbit)
		scene.draw_arc(at, r + 2.0, time, time + PI * 1.4, 18, oc, 1.0, false)
		GalaxyDraw.bombs(scene, at, r * 0.5, Landing.kind_at(g, orbit, i, "bomber") > 0.0, time)


func fleet_pos(g: Galaxy, k: int) -> Vector2:
	return motion.pos(k) if motion.vis.has(k) else GalaxyMotion.target(g, g.fleets[k], k, time)


func _fleet(g: Galaxy, k: int) -> void:
	var f: Dictionary = g.fleets[k]
	var at := to_low(fleet_pos(g, k))
	var route: Array = f["path"]
	var owner := int(f["owner"])
	if k == panel.fleet and owner == world.player:
		var prev := at
		for step: int in route:
			var nxt := to_low(g.systems[step]["pos"])
			var n := int(prev.distance_to(nxt) / 3.0)
			for d in n:
				scene.draw_rect(Rect2(prev.lerp(nxt, float(d) / maxf(1.0, n)).floor(), Vector2.ONE), Color(Palette.GOLD, 0.8))
			prev = nxt
		scene.draw_arc(at, 6.0 + zoom, 0.0, TAU, 16, Palette.GOLD, 1.0, false)
	motion.draw_fleet(self, g, k)


func _draw_marks() -> void:
	if world == null:
		return
	var g := world.galaxy
	var fs := 10 if zoom < 2.5 else 12
	for i in g.systems.size():
		var sys: Dictionary = g.systems[i]
		var owner := int(sys["owner"])
		var seen := g.explored(i, world.player) or owner == world.player or i <= 1
		if not seen and zoom < 2.0:
			continue
		if zoom < 1.6 and owner != world.player and i > 1 and i != panel.selected:
			continue
		var at := to_low(sys["pos"]) * PX
		if at.x < -60 or at.x > size.x + 60 or at.y < -20 or at.y > size.y + 20:
			continue
		var col := Palette.INK_SOFT
		if owner >= 0 and owner < 4:
			col = Palette.INK_SEASON[owner]
		elif owner != -1:
			col = owner_color(owner).lightened(0.3)
		var name: String = sys["name"] if seen else "?"
		var off := 18.0 + zoom * 5.0
		marks.draw_string(Palette.sans_bold(), at + Vector2(-80, off + 1), Lang.t(name), HORIZONTAL_ALIGNMENT_CENTER, 160, fs, Color(0, 0, 0, 0.7))
		marks.draw_string(Palette.sans_bold(), at + Vector2(-80, off), Lang.t(name), HORIZONTAL_ALIGNMENT_CENTER, 160, fs, col)
	_minimap(g)
	_buttons()


func _minimap(g: Galaxy) -> void:
	HudWidgets.panel(marks, MINI.grow(4.0), Palette.PANEL_EDGE)
	marks.draw_rect(MINI, Color(0.02, 0.03, 0.08, 0.95))
	var f := MINI.size / Galaxy.SIZE
	for sys in g.systems:
		var o := int(sys["owner"])
		var c := owner_color(o) if o != -1 else Color(1, 1, 1, 0.35)
		marks.draw_rect(Rect2(MINI.position + Vector2(sys["pos"]) * f - Vector2(1, 1), Vector2(3, 3)), c)
	var half := Vector2(frame) * 0.5 / (BASE * zoom)
	var view := Rect2(MINI.position + (center - half) * f, half * 2.0 * f).intersection(MINI)
	marks.draw_rect(view, Palette.GOLD, false, 1.0)


func _button_rect(k: int) -> Rect2:
	return Rect2(Vector2(MINI.end.x + 12, MINI.position.y + k * 42), Vector2(56, 34))


func _buttons() -> void:
	for k in BUTTONS.size():
		var r := _button_rect(k)
		HudWidgets.panel(marks, r, Palette.PANEL_EDGE)
		marks.draw_string(
			Palette.sans_bold(), r.position + Vector2(0, 24), Lang.t(BUTTONS[k]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 16 if k < 2 else 12, Palette.INK
		)
	var tip := "Колесо: масштаб, тяни: двигать, WASD. Двойной клик: открыть систему. Флот: клик, затем правый клик по цели."
	marks.draw_string(Palette.sans(), Vector2(64, MINI.position.y - 14), Lang.t(tip), HORIZONTAL_ALIGNMENT_LEFT, 960, 12, Palette.INK_SOFT)


func _gui_input(event: InputEvent) -> void:
	if world == null or system_view.visible:
		return
	if event is InputEventMouseMotion:
		_motion(event)
		accept_event()
	elif event is InputEventKey:
		_key(event)
	elif event is InputEventMouseButton:
		accept_event()
		grab_focus()
		_button(event)


func _motion(mm: InputEventMouseMotion) -> void:
	if press.x >= 0.0 and (panning or mm.position.distance_to(press) > 6.0):
		panning = true
		center_goal -= mm.relative * Vector2(frame) / size / (BASE * zoom)
		center = center_goal
	elif MINI.has_point(mm.position) and mm.button_mask & MOUSE_BUTTON_MASK_LEFT:
		center_goal = (mm.position - MINI.position) / MINI.size * Galaxy.SIZE
	hover = _nearest_system(_low_mouse(mm.position), 10.0)


func _key(key: InputEventKey) -> void:
	if not key.pressed:
		return
	if key.keycode in [KEY_EQUAL, KEY_KP_ADD, KEY_E]:
		zoom_at(Vector2(frame) * 0.5, 1.4)
	elif key.keycode in [KEY_MINUS, KEY_KP_SUBTRACT, KEY_Q]:
		zoom_at(Vector2(frame) * 0.5, 1.0 / 1.4)
	elif key.keycode == KEY_HOME:
		_home()


func _button(mb: InputEventMouseButton) -> void:
	var low := _low_mouse(mb.position)
	if mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		zoom_at(low, 1.2 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.2)
	elif mb.button_index == MOUSE_BUTTON_MIDDLE:
		press = mb.position if mb.pressed else Vector2(-1, -1)
		panning = mb.pressed
	elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
		var dest := _nearest_system(low, 14.0)
		if dest >= 0 and panel.fleet >= 0 and Actions.request(world, "star_order", [panel.fleet, dest]):
			Sfx.play(self, "warp", -4.0)
			panel.selected = dest
			panel.refresh(true)
	elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
		press = mb.position
		panning = false
	elif mb.button_index == MOUSE_BUTTON_LEFT:
		var was_pan := panning
		press = Vector2(-1, -1)
		panning = false
		if not was_pan:
			_click(mb.position, low)


func _click(at: Vector2, low: Vector2) -> void:
	if MINI.has_point(at):
		center_goal = (at - MINI.position) / MINI.size * Galaxy.SIZE
		return
	for k in BUTTONS.size():
		if _button_rect(k).has_point(at):
			if k == 2:
				_home()
			else:
				zoom_at(Vector2(frame) * 0.5, 1.5 if k == 0 else 1.0 / 1.5)
			return
	var g := world.galaxy
	for k: int in g.mine(world.player):
		if to_low(fleet_pos(g, k)).distance_to(low) < 6.0:
			panel.fleet = k
			panel.refresh(true)
			return
	var best := _nearest_system(low, 14.0)
	if best < 0:
		return
	var double: bool = best == panel.selected and Time.get_ticks_msec() - last_click < 400
	last_click = Time.get_ticks_msec()
	panel.selected = best
	panel.refresh(true)
	if double:
		_open_system(best)


func _home() -> void:
	zoom_goal = 1.0
	center_goal = Galaxy.SIZE * 0.5


func _open_system(i: int) -> void:
	Sfx.play(self, "whoosh", 0.0)
	system_view.open(world, i)


func _nearest_system(low: Vector2, reach: float) -> int:
	var best := -1
	var best_d := reach + zoom
	for i in world.galaxy.systems.size():
		var d := to_low(world.galaxy.systems[i]["pos"]).distance_to(low)
		if d < best_d:
			best_d = d
			best = i
	return best
