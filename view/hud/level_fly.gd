class_name LevelFly
extends Control

const DUR := 1.15
const IDLE := 0.35
const EASE_BACK := 1.6
const BLOCKS := 12
const NEAR := {"earth": "Земля", "orbit": "орбита", "moon": "Луна", "mars": "Марс", "solar": "Солнечная система", "galaxy": "галактика"}

static var stretch := 0.0

var hud: Hud
var t := -1.0
var dir := 1
var from := "earth"
var to := "orbit"
var parts: Array[Control] = []
var looks: Array[CanvasItem] = []
var snap: ImageTexture
var pull := 0.0
var pull_dir := 1
var idle := 0.0
var resting := true
var later := Callable()


func _init(h: Hud) -> void:
	hud = h
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	parts.assign([hud.space.screen, hud.space.marks, hud.galaxy])
	looks.assign([hud.space, hud.galaxy])


func busy() -> bool:
	return t >= 0.0


func tug(d: int, amount: float) -> void:
	if busy() or hud == null:
		return
	var next := Levels.LEVELS.find(hud.level) + d
	if next < 0 or next >= Levels.LEVELS.size():
		return
	if pull > 0.0 and d != pull_dir:
		pull = maxf(0.0, pull - amount)
		idle = 0.0
		return
	pull_dir = d
	pull += amount
	idle = 0.0
	resting = false
	if pull >= 1.0:
		pull = 0.0
		Levels.step(d, hud)


func play(d: int, swap: Callable, a: String, b: String) -> void:
	if busy():
		return
	dir = d
	from = a
	to = b
	pull = 0.0
	snap = null
	if a != "earth" and a != "galaxy" and hud.space.visible:
		var img := hud.space.vp.get_texture().get_image()
		if img != null:
			snap = ImageTexture.create_from_image(img)
	t = 0.0
	resting = false
	later = Callable()
	if Levels.on_map(a) and Levels.on_map(b):
		later = swap
	else:
		swap.call()
	mouse_filter = Control.MOUSE_FILTER_STOP
	_apply()


func _process(delta: float) -> void:
	idle += delta
	if t < 0.0:
		if pull <= 0.0 and resting:
			return
		resting = pull <= 0.0
		if pull > 0.0 and idle > IDLE:
			pull = maxf(0.0, pull - delta * EASE_BACK)
		var give := pull * (1.0 if pull_dir > 0 else -1.0)
		stretch = give * 0.35 if hud != null and Levels.on_map(hud.level) else 0.0
		_scale(1.0 - 0.12 * give if give > 0.0 else 1.0 - 0.2 * give, 1.0)
		queue_redraw()
		return
	t = minf(1.0, t + delta / DUR)
	if later.is_valid() and t >= 0.5:
		var go := later
		later = Callable()
		go.call()
	_apply()
	if t >= 1.0:
		t = -1.0
		stretch = 0.0
		snap = null
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_scale(1.0, 1.0)
		hud.level_changed.emit(hud.level)
	queue_redraw()


func _apply() -> void:
	var k := smoothstep(0.0, 1.0, t)
	if Levels.on_map(from) and Levels.on_map(to):
		stretch = (0.35 + 1.2 * smoothstep(0.0, 0.5, t)) if t < 0.5 else 0.0
		_scale(1.0, 1.0)
		return
	if from == "earth" and dir > 0:
		stretch = 0.35 + 0.6 * k
	elif to == "earth":
		stretch = 0.0
	var show := smoothstep(0.25, 0.85, t) if from == "earth" else 1.0
	var grow := lerpf(3.0, 1.0, k) if dir > 0 else lerpf(0.35, 1.0, k)
	_scale(grow, show)


func _scale(s: float, alpha: float) -> void:
	for c in parts:
		if is_instance_valid(c):
			c.pivot_offset = c.size * 0.5
			c.scale = Vector2(s, s)
	for c in looks:
		if is_instance_valid(c):
			c.modulate.a = alpha


func _draw() -> void:
	if t < 0.0:
		if pull > 0.01:
			_hint()
		return
	if snap != null:
		var k := smoothstep(0.0, 1.0, t)
		var s := lerpf(1.0, 0.22, k) if dir > 0 else lerpf(1.0, 3.2, k)
		var r := Rect2(size * 0.5 * (1.0 - s), size * s)
		draw_texture_rect(snap, r, false, Color(1, 1, 1, 1.0 - smoothstep(0.35, 0.9, t)))
	var a := sin(t * PI)
	if Levels.on_map(from) and Levels.on_map(to):
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.015, 0.05, a * 0.97))
	_plate(Lang.t(NEAR.get(to, to)), Vector2(size.x * 0.5, size.y * 0.78), a)


func _plate(text: String, c: Vector2, a: float) -> void:
	if a <= 0.02:
		return
	var font := Palette.sans_bold()
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 40.0
	var r := Rect2((c - Vector2(w * 0.5, 20)).floor(), Vector2(w, 40).floor())
	draw_rect(r, Color(Palette.PAPER, 0.9 * a))
	draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), Color(Palette.GOLD, a))
	draw_rect(Rect2(r.position + Vector2(0, r.size.y - 2), Vector2(r.size.x, 2)), Color(Palette.GOLD, a))
	draw_string(font, r.position + Vector2(0, 28), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22, Color(Palette.GOLD, a))


func _hint() -> void:
	var out := pull_dir > 0
	var k := Levels.LEVELS.find(hud.level) + pull_dir
	var name: String = NEAR.get(Levels.LEVELS[clampi(k, 0, Levels.LEVELS.size() - 1)], "")
	var a := minf(1.0, pull * 4.0)
	var text := Lang.t(("Отдаление: %s" if out else "Приближение: %s") % name)
	var c := Vector2(size.x * 0.5, size.y * 0.5).floor()
	var cell := 14.0
	var bar := Vector2(BLOCKS * (cell + 4.0) + 20.0, 64.0)
	var box := Rect2(c - bar * 0.5, bar)
	draw_rect(box, Color(Palette.PAPER, 0.88 * a))
	draw_rect(Rect2(box.position, Vector2(box.size.x, 2)), Color(Palette.GOLD, a))
	draw_rect(Rect2(box.position + Vector2(0, box.size.y - 2), Vector2(box.size.x, 2)), Color(Palette.GOLD, a))
	draw_string(Palette.sans_bold(), box.position + Vector2(0, 22), text, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 14, Color(Palette.GOLD, a))
	var full := int(pull * BLOCKS)
	for i in BLOCKS:
		var at := box.position + Vector2(12.0 + i * (cell + 4.0), 34.0)
		var on := i < full
		draw_rect(Rect2(at + Vector2(2, 2), Vector2(cell, cell)), Color(Palette.OUTLINE, a))
		draw_rect(Rect2(at, Vector2(cell, cell)), Color(Palette.GOLD if on else Palette.PAPER_DARK, a))
		if on:
			draw_rect(Rect2(at, Vector2(cell, 3)), Color(1, 1, 1, 0.35 * a))
