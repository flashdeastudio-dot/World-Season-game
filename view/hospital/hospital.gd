@tool
class_name Hospital
extends Control

signal done

const LEVEL := 1280.0
const FLOOR := 140.0
const DOORS := [240.0, 980.0]
const PC := 1224.0
const WET := Vector2(440, 500)
const SPOTS := [
	["window", 45.0],
	["bed", 85.0],
	["mobile", 112.0],
	["monitor", 146.0],
	["drawings", 205.0],
	["nurse", 300.0],
	["calendar", 336.0],
	["fish", 400.0],
	["tv", 504.0],
	["heart", 560.0],
	["oldman", 624.0],
	["vending", 715.0],
	["books", 762.0],
	["doctor", 830.0],
	["rug", 1040.0],
	["cartridge", 1108.0],
]
const SPOT_SOUND := {"vending": "clunk", "cat": "meow", "monitor": "beep", "bed": "coin", "cartridge": "coin"}
const EGGS := ["window", "mobile", "drawings", "calendar", "fish", "tv", "heart", "oldman", "books", "cat", "rug", "cartridge"]
static var frame := Vector2i(320, 180)

var scene: Node2D
var world: World
var phase := "walk"
var x := 90.0
var v := 0.0
var face := 1.0
var cam := 0.0
var time := 0.0
var phase_time := 0.0
var stride := 0.0
var opened := [false, false]
var have := {}
var found := {}
var talks := {}
var cat_x := 905.0
var cat_face := -1.0
var cat_moving := false
var city: ImageTexture
var box: PanelContainer
var line: Label
var counter: Label
var said := ""
var said_ttl := 0.0


func _init() -> void:
	frame = ScreenFit.wide(Vector2i(320, 180))
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	visible = false
	scene = Node2D.new()
	scene.draw.connect(_paint)
	PixelScreen.make(self, frame, scene)
	box = PanelContainer.new()
	box.add_theme_stylebox_override("panel", UiKit.PaperBox.new(12.0, Palette.GOLD))
	box.position = Vector2(190, 600)
	add_child(box)
	line = UiKit.label("", 17, Palette.INK, false, 880.0)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(line)
	counter = UiKit.label("", 14, Palette.GOLD, true, 300.0)
	counter.position = Vector2(960, 16)
	add_child(counter)


func open(w: World) -> void:
	world = w
	phase = "walk"
	x = 90.0
	v = 0.0
	cam = 0.0
	opened = [false, false]
	have = {}
	found = {}
	talks = {}
	cat_x = 905.0
	time = 0.0
	visible = true
	grab_focus()
	_say("Где я? Голова кружится... Надо найти, где здесь компьютер.")
	var me := w.peoples[w.player]
	var k := me.capital_index()
	if k >= 0:
		city = ImageTexture.create_from_image(CityArt.render(me, me.settlements[k], true))


func _process(delta: float) -> void:
	if not visible:
		return
	time += delta
	phase_time += delta
	said_ttl -= delta
	if phase == "walk":
		_move(delta)
	_cat(delta)
	cam = lerpf(cam, clampf(x - frame.x * 0.5 + face * 30.0, 0.0, LEVEL - frame.x), minf(1.0, delta * 4.0))
	line.text = said if said_ttl > 0.0 else _hint()
	box.visible = line.text != ""
	box.reset_size()
	box.position.x = (size.x - box.size.x) * 0.5
	counter.text = "Секреты: %d из %d" % [found.size(), EGGS.size()]
	if phase == "zoom" and phase_time > 3.2:
		visible = false
		done.emit()
	scene.queue_redraw()


func _move(delta: float) -> void:
	var dir := Input.get_axis("ui_left", "ui_right")
	if Input.is_physical_key_pressed(KEY_A):
		dir = -1.0
	if Input.is_physical_key_pressed(KEY_D):
		dir = 1.0
	var wet := x > WET.x and x < WET.y
	var grip := 1.2 if wet else 10.0
	v = lerpf(v, dir * 62.0, minf(1.0, delta * grip))
	var nx := x + v * delta
	for k in DOORS.size():
		if not opened[k] and absf(nx - DOORS[k]) < 7.0 and signf(DOORS[k] - x) == signf(v):
			nx = x
			v = 0.0
	x = clampf(nx, 16.0, LEVEL - 16.0)
	if dir != 0.0:
		face = signf(dir)
	var before := int(stride / PI)
	stride = stride + delta * 11.0 if absf(v) > 8.0 and not wet else 0.0
	if int(stride / PI) != before and stride > 0.0:
		Sfx.play(self, "step", -2.0)
	if wet and absf(v) > 30.0 and absf(dir) < 0.1 and said_ttl <= 0.0:
		_say("Ой! Мокрый пол. Не зря стоит жёлтая табличка.")


func _cat(delta: float) -> void:
	var target := cat_x
	if have.has("cat"):
		target = x - face * 14.0
	elif fmod(time, 9.0) < 3.0:
		target = 905.0 + sin(time * 0.7) * 30.0
	var d := target - cat_x
	cat_moving = absf(d) > 2.0
	if cat_moving:
		cat_face = signf(d)
		cat_x += clampf(d, -1.0, 1.0) * delta * (70.0 if have.has("cat") else 18.0)


func _say(text: String) -> void:
	said = text
	said_ttl = 2.5 + text.length() * 0.045


func _hint() -> String:
	if phase == "sit":
		return "E: продолжить игру"
	if phase != "walk":
		return ""
	var spot := _near()
	if spot == "":
		return "A и D: идти, E: осмотреть" if x < 140.0 else ""
	return "E: %s" % _verb(spot)


func _verb(spot: String) -> String:
	match spot:
		"door0", "door1":
			return "открыть дверь"
		"pc":
			return "сесть за компьютер"
		"nurse", "doctor", "oldman":
			return "поговорить"
		"cat":
			return "погладить кота"
		"vending":
			return "автомат с кофе"
	return "осмотреть"


func _near() -> String:
	for k in DOORS.size():
		if not opened[k] and absf(x - DOORS[k]) < 20.0:
			return "door%d" % k
	if absf(x - PC) < 22.0:
		return "pc"
	if absf(x - cat_x) < 14.0:
		return "cat"
	var best := ""
	var best_d := 16.0
	for s: Array in SPOTS:
		var d := absf(x - float(s[1]))
		if d < best_d:
			best_d = d
			best = s[0]
	return best


func _gui_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode in [KEY_E, KEY_SPACE, KEY_ENTER]:
		accept_event()
		_use()


func _use() -> void:
	if phase == "sit":
		phase = "zoom"
		phase_time = 0.0
		return
	if phase != "walk":
		return
	var spot := _near()
	if spot.begins_with("door"):
		_door(int(spot.substr(4)))
	elif spot == "pc":
		phase = "sit"
		phase_time = 0.0
		x = PC - 52.0
		face = 1.0
		_finish_secrets()
	elif spot != "":
		_say(HospitalLines.text(self, spot))
		Sfx.play(self, SPOT_SOUND.get(spot, ""), 0.0)
		if EGGS.has(spot) and not found.has(spot):
			found[spot] = true
			var audio := get_tree().get_first_node_in_group("audio")
			if audio != null:
				audio.call("play", "chime", -6.0)
		talks[spot] = int(talks.get(spot, 0)) + 1


func _door(k: int) -> void:
	if k == 1 and not have.has("key"):
		_say("Заперто. На табличке: «Игровая. Ключ у доктора».")
		return
	opened[k] = true
	Sfx.play(self, "door", 0.0)
	_say("Дверь со скрипом открылась." if k == 0 else "Ключ подошёл. Внутри тихо светится экран.")


func _finish_secrets() -> void:
	Global.legacy["dreams"] = int(Global.legacy.get("dreams", 0)) + 1
	Global.legacy["secrets"] = maxi(int(Global.legacy.get("secrets", 0)), found.size())
	Global.save_settings()


func _paint() -> void:
	if phase == "zoom":
		_zoom_out()
		return
	var a := EventArt.Art.new(scene, Vector2(-roundf(cam), 0), 1.0)
	HospitalArt.back(a, cam, time)
	HospitalArt.window(a, scene, roundf(cam), Rect2(20, 26, 52, 40), city, time)
	HospitalArt.window(a, scene, roundf(cam), Rect2(800, 26, 60, 36), city, time)
	HospitalArt.ward(a, time, have)
	HospitalArt.corridor(a, time, HospitalLines.ticker(world))
	HospitalArt.cafe(a, time, have.has("coin") and not have.has("coffee"))
	HospitalArt.playroom(a, time, have)
	for k in DOORS.size():
		HospitalArt.door(a, DOORS[k], opened[k], k == 1 and not have.has("key"))
	HospitalFolk.nurse(a, 300, FLOOR, time)
	HospitalFolk.old_man(a, 624, FLOOR, time)
	HospitalFolk.doctor(a, 830, FLOOR, time, have.has("key"))
	HospitalFolk.kid(a, 1030, FLOOR + 4, time, Palette.PEOPLE[0])
	HospitalFolk.kid(a, 1062, FLOOR + 4, time + 1.3, Palette.PEOPLE[3])
	HospitalFolk.cat(a, cat_x, FLOOR + 1, cat_face, time, cat_moving)
	HospitalFolk.boy(a, x, FLOOR + 1, face, stride, phase == "sit")
	_items(EventArt.Art.new(scene, Vector2.ZERO, 1.0))
	if phase == "sit":
		_screen_glow()


func _items(a: EventArt.Art) -> void:
	var cols := {"coin": Palette.GOLD, "coffee": Palette.ART["wood"], "key": Palette.DANGER, "cartridge": Palette.SPACE["steel"][1]}
	var k := 0
	for id: String in cols:
		if have.has(id):
			a.rect(6 + k * 12, 6, 10, 10, Color(0, 0, 0, 0.45))
			a.rect(8 + k * 12, 8, 6, 6, cols[id])
			k += 1


func _screen_glow() -> void:
	var a := EventArt.Art.new(scene, Vector2.ZERO, 1.0)
	var f := clampf(phase_time / 1.5, 0.0, 1.0)
	a.rect(0, 0, frame.x, frame.y, Color(Palette.SPACE["sky"][0], 0.6 * f))
	if f < 1.0:
		return
	_center(a, "ПРОДОЛЖИТЬ?", 64, 2, Palette.GOLD)
	if found.size() >= EGGS.size():
		_center(a, "ВСЕ СЕКРЕТЫ НАЙДЕНЫ", 96, 1, Palette.GOOD)
		_center(a, "НОВЫЙ МИР ЗАПОМНИТ ЭТОТ СОН", 108, 1, Palette.GOOD)
	else:
		_center(a, "СЕКРЕТЫ: %d/%d" % [found.size(), EGGS.size()], 96, 1, Palette.INK_SOFT)


func _center(a: EventArt.Art, text: String, y: int, cell: int, col: Color) -> void:
	PixelFont.write(a, text, Vector2i((frame.x - PixelFont.width(text, cell)) / 2, y), cell, col)


func _zoom_out() -> void:
	var t := CutsceneArt.smooth(phase_time / 2.8)
	scene.draw_rect(Rect2(Vector2.ZERO, Vector2(frame)), Palette.ART["night"][1])
	if city == null:
		return
	var scale := lerpf(16.0, 1.6, t)
	var sz := Vector2(city.get_size()) * scale
	var c := Vector2(frame) * 0.5
	scene.draw_texture_rect(city, Rect2(c - sz * Vector2(0.5, 0.56), sz), false)
	var cross := c + Vector2(0, -2) * scale
	var arm := maxf(1.0, scale * 0.5)
	scene.draw_rect(Rect2(cross - Vector2(arm * 0.5, arm * 1.5), Vector2(arm, arm * 3.0)), Palette.CITY_COMMON["heal"])
	scene.draw_rect(Rect2(cross - Vector2(arm * 1.5, arm * 0.5), Vector2(arm * 3.0, arm)), Palette.CITY_COMMON["heal"])
	var a := EventArt.Art.new(scene, Vector2.ZERO, 1.0)
	if t > 0.6:
		_center(a, "БОЛЬНИЦА СТОЛИЦЫ", 150, 1, Palette.GOLD)
	var fade := clampf((phase_time - 2.4) / 0.8, 0.0, 1.0)
	scene.draw_rect(Rect2(Vector2.ZERO, Vector2(frame)), Color(0, 0, 0, fade))
