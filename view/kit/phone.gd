@tool
class_name Phone
extends Node

const HOLD := 0.5
const KEYS := "\\s*\\((?:[A-Za-z0-9]|F\\d{1,2}|Esc|Tab|Space|space|пробел|Пробел)\\)"
const ALONE := "^(?:Tab|Esc|[A-Z]|F\\d{1,2})$"
const MODES := ["auto", "pc", "phone"]

static var on := false
static var held := false
static var rx: RegEx
static var rx_alone: RegEx

var hud: Hud
var start := Vector2(-1, -1)
var timer := -1.0
var pop: Control
var zoom: Control
var levels: Control
var was_drawer := false


func _init(h: Hud = null) -> void:
	hud = h
	process_mode = Node.PROCESS_MODE_ALWAYS


static func wanted() -> bool:
	if OS.get_cmdline_user_args().has("phone"):
		return true
	match String(Global.gfx.get("layout", "auto")):
		"phone":
			return true
		"pc":
			return false
	return OS.has_feature("mobile")


static func scale_for(v: Vector2) -> float:
	var k := clampf(float(Global.gfx["ui_scale"]), 0.6, 1.0) / 0.85
	return clampf(minf(v.y / 520.0, v.x / 1090.0), 1.0, 1.6) * k


static func keyless(text: String) -> String:
	if rx == null:
		rx = RegEx.create_from_string(KEYS)
		rx_alone = RegEx.create_from_string(ALONE)
	if rx_alone.search(text) != null:
		return ""
	return rx.sub(text, "", true) if text.contains("(") else text


static func layout(h: Hud) -> void:
	var w := Hud.ui_w
	var hh := Hud.ui_h
	var p := Phone.new(h)
	h.add_child(p)
	h.top.phone = true
	h.dial.position = Vector2(w - 184, hh - 184)
	h.command.left = 132.0
	h.command.position.x = 132.0
	h.powers_bar.position.x = 132.0
	h.drawer.size.y = hh - 64.0
	h.drawer.scroll.size.y = h.drawer.size.y - 90.0
	p.levels = h.level_buttons["earth"].get_parent() as Control
	p.levels.position = Vector2(w - 280, 104)
	for c in h.earth_only:
		if c is HBoxContainer:
			p.zoom = c
	h.top_stack.position.x = minf(478.0, w - 744.0)
	p.pop = Control.new()
	p.pop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.root_ui.add_child(p.pop)
	for c: Control in [h.minimap, h.feed]:
		c.reparent(p.pop, false)
		c.visible = false
		h.earth_only.erase(c)
	h.earth_only.append(p.pop)
	h.minimap.position = Vector2(w - 224, 152)
	h.feed.position = Vector2(w - 446, 152)
	p.zoom.position = Vector2(w - 278, 56)
	for opt: Array in [["earth", "Миникарта", h.minimap], ["scroll", "Лента событий", h.feed]]:
		var b := UiKit.IconButton.new(opt[0], opt[1], 40.0)
		var target: Control = opt[2]
		b.pressed.connect(func() -> void: target.visible = not target.visible)
		p.zoom.add_child(b)
	var card := h.title.get_child(h.title.get_child_count() - 1) as Control
	card.scale = Vector2(1.35, 1.35)
	card.position = Vector2(60, 170)
	p.grow.call_deferred()


func _ready() -> void:
	get_tree().set_quit_on_go_back(false)


func grow() -> void:
	_walk(get_tree().root)


func _walk(n: Node) -> void:
	if hud != null and n == hud.root_ui:
		return
	if n is CenterContainer and not n.get_parent() is Container:
		for c in n.get_children():
			if c is PanelContainer:
				var box := n as Control
				var card := c as Control
				card.resized.connect(func() -> void: _fit(box, card))
				box.visibility_changed.connect(func() -> void: _fit(box, card))
				_fit(box, card)
				return
	for c in n.get_children():
		_walk(c)


static func _fit(box: Control, card: Control) -> void:
	var v := ScreenFit.view()
	if card.size.x <= 0.0 or card.size.y <= 0.0:
		return
	var k := clampf(minf(v.x * 0.96 / card.size.x, v.y * 0.94 / card.size.y), 1.0, 1.5)
	box.pivot_offset = v * 0.5
	box.scale = Vector2(k, k)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		var a := InputEventAction.new()
		a.action = "cancel"
		a.pressed = true
		Input.parse_input_event(a)


func _input(event: InputEvent) -> void:
	var t := event as InputEventScreenTouch
	if t != null:
		if t.index != 0:
			timer = -1.0
		elif t.pressed:
			start = t.position
			timer = HOLD
			held = false
		else:
			timer = -1.0
		return
	var d := event as InputEventScreenDrag
	if d != null and (d.index != 0 or d.position.distance_to(start) > 14.0):
		timer = -1.0


func _process(delta: float) -> void:
	if hud == null:
		return
	if hud.drawer.visible != was_drawer:
		was_drawer = hud.drawer.visible
		var earth := Levels.on_map(hud.level)
		hud.command.visible = earth and not was_drawer and hud.control.mode == "people"
		hud.powers_bar.visible = earth and not was_drawer and hud.control.mode == "powers"
		zoom.visible = earth and not was_drawer
		levels.visible = not was_drawer
		hud.top_stack.position.x = 536.0 if was_drawer else minf(478.0, Hud.ui_w - 744.0)
		if was_drawer:
			hud.minimap.visible = false
			hud.feed.visible = false
	if timer < 0.0:
		return
	timer -= delta
	if timer < 0.0:
		_hold()


func _hold() -> void:
	held = true
	for down in [true, false]:
		var r := InputEventMouseButton.new()
		r.button_index = MOUSE_BUTTON_RIGHT
		r.position = start
		r.global_position = start
		r.pressed = down
		Input.parse_input_event(r)
	if Levels.on_map(hud.level) and not hud.is_open() and hud.control != null:
		hud.control.clear()
	Input.vibrate_handheld(30)
