@tool
class_name SystemView
extends Control

const LOW := Vector2i(248, 180)
const PX := 4.0
const SUN := Vector2(124, 98)
const SUN_SIZE := 30
const PORTRAIT := 56
const ROMAN := ["I", "II", "III", "IV", "V", "VI"]
const SIZE_OF := {"gas": 22, "garden": 13, "ocean": 14, "ice": 11, "desert": 12, "rocky": 9, "toxic": 12}
const NOTE := {
	"rocky": "Скалы: руда и шахты, жить тяжело",
	"ocean": "Океан: города на воде, много еды",
	"desert": "Пустыня: солнце и редкие оазисы",
	"ice": "Лёд: вода под коркой, холодно",
	"gas": "Газовый гигант: топливо для флота, жить нельзя",
	"garden": "Сад: лучшая планета для колонии",
	"toxic": "Ядовитая атмосфера: жить нельзя",
}

var world: World
var index := 0
var scene: Node2D
var marks: Control
var time := 0.0
var clock := 0.0
var hover := -1
var picked := 0
var back: ImageTexture
var back_for := -1
var images: Array[Image] = []
var textures: Array[ImageTexture] = []
var sun_img: Image
var sun_tex: ImageTexture
var face_img: Image
var face_tex: ImageTexture
var face_clock := 0.0


func _init() -> void:
	position = Vector2.ZERO
	size = Vector2(992, 720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	visible = false
	scene = Node2D.new()
	scene.draw.connect(_paint)
	PixelScreen.make(self, LOW, scene)
	marks = Control.new()
	marks.set_anchors_preset(Control.PRESET_FULL_RECT)
	marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marks.draw.connect(_labels)
	add_child(marks)
	sun_img = Image.create(SUN_SIZE, SUN_SIZE, false, Image.FORMAT_RGBA8)
	sun_tex = ImageTexture.create_from_image(sun_img)
	face_img = Image.create(PORTRAIT, PORTRAIT, false, Image.FORMAT_RGBA8)
	face_tex = ImageTexture.create_from_image(face_img)


func open(w: World, i: int) -> void:
	world = w
	index = i
	picked = 0
	hover = -1
	images.clear()
	textures.clear()
	for kind: String in _sys()["planets"]:
		var s: int = SIZE_OF.get(kind, 10)
		var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
		images.append(img)
		textures.append(ImageTexture.create_from_image(img))
	visible = true
	grab_focus()


func _sys() -> Dictionary:
	return world.galaxy.systems[index]


func _seen() -> bool:
	return world.galaxy.explored(index, world.player) or int(_sys()["owner"]) == world.player


func _process(delta: float) -> void:
	if not visible or world == null:
		return
	time += delta
	clock += delta
	face_clock += delta
	var fps: float = [8.0, 15.0, 24.0][GfxLevel.q()]
	if clock < 1.0 / fps:
		return
	clock = 0.0
	_render_bodies()
	scene.queue_redraw()
	marks.queue_redraw()


func _render_bodies() -> void:
	var sys := _sys()
	var list: Array = sys["planets"]
	var col: Color = GalaxyDraw.STARS[int(sys["star"])]
	PlanetArt.star(sun_img, col, time)
	sun_tex.update(sun_img)
	var colony := _colony_color()
	for k in mini(list.size(), images.size()):
		var light := (SUN - planet_pos(k)).normalized()
		var lights := colony if k == _home_planet() else Color(0, 0, 0, 0)
		PlanetArt.render(images[k], list[k], index * 7 + k, _spin(k), light, lights)
		textures[k].update(images[k])
	var show := hover if hover >= 0 else picked
	if face_clock > 0.08 and show >= 0 and show < list.size() and _seen():
		face_clock = 0.0
		var lights2 := colony if show == _home_planet() else Color(0, 0, 0, 0)
		PlanetArt.render(face_img, list[show], index * 7 + show, _spin(show), Vector2(0.7, -0.3), lights2)
		face_tex.update(face_img)


func _spin(k: int) -> float:
	return time * (0.35 + 0.12 * (k % 3)) + k


func _colony_color() -> Color:
	var owner := int(_sys()["owner"])
	return GalaxyView.owner_color(owner) if owner >= 0 and owner < 4 else Color(0, 0, 0, 0)


func orbit_a(k: int) -> float:
	return 34.0 + k * 18.0


func planet_pos(k: int) -> Vector2:
	var a := orbit_a(k)
	var ang := time * (0.22 / (k + 1.0)) + k * 1.9 + index
	return (SUN + Vector2(cos(ang) * a, sin(ang) * a * 0.4)).floor()


func _gui_input(event: InputEvent) -> void:
	if world == null:
		return
	var key := event as InputEventKey
	if key != null and key.pressed and key.keycode in [KEY_ESCAPE, KEY_BACKSPACE]:
		visible = false
		accept_event()
		return
	var mm := event as InputEventMouseMotion
	if mm != null:
		hover = _planet_at(mm.position / PX)
		return
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed:
		return
	accept_event()
	if mb.button_index == MOUSE_BUTTON_RIGHT or Rect2(Vector2(70, 142), Vector2(236, 36)).has_point(mb.position):
		visible = false
		return
	var k := _planet_at(mb.position / PX)
	if k >= 0:
		picked = k


func _planet_at(low: Vector2) -> int:
	if not _seen():
		return -1
	var list: Array = _sys()["planets"]
	for k in list.size():
		if planet_pos(k).distance_to(low) < SIZE_OF.get(list[k], 10) * 0.5 + 3.0:
			return k
	return -1


func _paint() -> void:
	if world == null:
		return
	var a := EventArt.Art.new(scene, Vector2.ZERO, 1.0)
	var sys := _sys()
	var col: Color = GalaxyDraw.STARS[int(sys["star"])]
	if back == null or back_for != index:
		back = ImageTexture.create_from_image(SystemScene.bake(index, col, SUN))
		back_for = index
	scene.draw_texture(back, Vector2.ZERO)
	SystemScene.twinkle(a, time, index)
	var list: Array = sys["planets"]
	var seen := _seen()
	for k in list.size():
		SystemScene.orbit(a, SUN, orbit_a(k), k == picked)
	if list.size() >= 2 and index % 3 == 0:
		SystemScene.belt(a, SUN, (orbit_a(0) + orbit_a(1)) * 0.5, time)
	for n in int(sys.get("ruins", 0)):
		SystemScene.ruins(a, SUN, minf(orbit_a(list.size() + n), 112.0), time + n * 2.0)
	var order: Array = range(list.size())
	order.sort_custom(func(p: int, q: int) -> bool: return planet_pos(p).y < planet_pos(q).y)
	for k: int in order:
		if planet_pos(k).y < SUN.y:
			_planet(a, k, list[k], seen)
	SystemScene.sun(scene, a, SUN, sun_tex, col, time)
	for k: int in order:
		if planet_pos(k).y >= SUN.y:
			_planet(a, k, list[k], seen)
	_owner(a, sys)
	SystemScene.fleets(scene, world, index, SUN, time)
	if not seen:
		SystemScene.fog(a, LOW)


func _planet(a: EventArt.Art, k: int, kind: String, seen: bool) -> void:
	var at := planet_pos(k)
	var s: int = SIZE_OF.get(kind, 10)
	var moons := 2 if kind == "gas" else (1 if k % 2 == 1 else 0)
	for m in moons:
		if SystemScene.moon_behind(time, k, m):
			SystemScene.moon(a, at, s, time, Vector2i(k, m))
	var ringed := kind == "gas" and k % 2 == 0 and seen
	if ringed:
		SystemScene.ring(a, at, s * 0.5, true)
	if seen and k < textures.size():
		var glow: Color = PlanetArt.LOOKS.get(kind, PlanetArt.LOOKS["rocky"])[4]
		scene.draw_circle(at, s * 0.5 + 1.5, Color(glow, 0.14), true, -1.0, false)
		scene.draw_texture(textures[k], (at - Vector2(s, s) * 0.5).floor())
	else:
		a.disc(at, s * 0.5, Color("2a2d3c"))
	if ringed:
		SystemScene.ring(a, at, s * 0.5, false)
	for m in moons:
		if not SystemScene.moon_behind(time, k, m):
			SystemScene.moon(a, at, s, time, Vector2i(k, m))
	if k == picked or k == hover:
		SystemScene.brackets(a, at, s * 0.5 + 3.0, Palette.GOLD if k == picked else Color(1, 1, 1, 0.6))


func _home_planet() -> int:
	var list: Array = _sys()["planets"]
	for k in list.size():
		if Galaxy.LIVABLE.has(list[k]):
			return k
	return 0


func _owner(a: EventArt.Art, sys: Dictionary) -> void:
	var owner := int(sys["owner"])
	if owner == -1:
		return
	if owner == Galaxy.GUARDS:
		SystemScene.guards(a, SUN, float(sys["defense"]), time)
		return
	var col := GalaxyView.owner_color(owner)
	var station := SystemScene.station(a, SUN, col, time)
	var list: Array = sys["planets"]
	if not list.is_empty():
		SystemScene.traffic(scene, [planet_pos(_home_planet()), station], col, time)
		if list.size() > 2:
			SystemScene.traffic(scene, [station, planet_pos(list.size() - 1)], col, time + 3.0)


func _labels() -> void:
	if world == null:
		return
	var sys := _sys()
	var owner := int(sys["owner"])
	HudWidgets.panel(marks, Rect2(Vector2(70, 64), Vector2(420, 70)), Palette.GOLD)
	marks.draw_string(Palette.sans_bold(), Vector2(84, 94), Lang.t("Система %s" % sys["name"]), HORIZONTAL_ALIGNMENT_LEFT, 400, 20, Palette.INK)
	var who := "ничья"
	if owner >= 0 and owner < 4:
		who = World.PEOPLE[owner]
	elif owner == Galaxy.GUARDS:
		who = "Хранители, защита %d" % roundi(Siege.left(world, world.galaxy, index))
	elif StarRaces.is_race(owner):
		who = "раса %s" % world.galaxy.races[owner - StarRaces.BASE]["name"]
	var wcol := GalaxyView.owner_color(owner) if owner != -1 else Palette.INK_SOFT
	marks.draw_string(Palette.sans(), Vector2(84, 120), Lang.t("Хозяин: %s" % who), HORIZONTAL_ALIGNMENT_LEFT, 400, 13, wcol)
	HudWidgets.panel(marks, Rect2(Vector2(70, 142), Vector2(236, 36)), Palette.PANEL_EDGE)
	marks.draw_string(Palette.sans_bold(), Vector2(70, 166), Lang.t("Назад к галактике (Esc)"), HORIZONTAL_ALIGNMENT_CENTER, 236, 13, Palette.INK)
	var list: Array = sys["planets"]
	var show := hover if hover >= 0 else picked
	if not _seen():
		_info("Система не исследована", "Пошли разведчика, чтобы увидеть планеты.", false)
	elif show >= 0 and show < list.size():
		var kind: String = list[show]
		var title := "%s %s: %s" % [sys["name"], ROMAN[mini(show, ROMAN.size() - 1)], GalaxyPanel.PLANET_NAMES.get(kind, kind)]
		var extra := ""
		if show == _home_planet() and owner >= 0 and owner < 4:
			extra = " Здесь колония %s: ночью видны огни городов." % World.PEOPLE_GEN[owner]
		_info(title, NOTE.get(kind, "") + "." + extra, true)
	if _seen():
		for k in list.size():
			var p := planet_pos(k) * PX
			var off: float = SIZE_OF.get(list[k], 10) * 0.5 * PX + 14.0
			marks.draw_string(Palette.sans(), p + Vector2(-30, off), Lang.t(ROMAN[mini(k, 5)]), HORIZONTAL_ALIGNMENT_CENTER, 60, 11, Palette.INK_SOFT)


func _info(title: String, text: String, portrait: bool) -> void:
	var r := Rect2(Vector2(70, 540), Vector2(620, 136))
	HudWidgets.panel(marks, r, Palette.PANEL_EDGE)
	var tx := r.position.x + 14.0
	if portrait:
		marks.draw_rect(Rect2(r.position + Vector2(10, 10), Vector2(116, 116)), Color(0.02, 0.03, 0.08))
		marks.draw_texture_rect(face_tex, Rect2(r.position + Vector2(12, 12), Vector2(112, 112)), false)
		tx += 124.0
	marks.draw_string(Palette.sans_bold(), Vector2(tx, r.position.y + 34), Lang.t(title), HORIZONTAL_ALIGNMENT_LEFT, 460, 16, Palette.GOLD)
	marks.draw_multiline_string(Palette.sans(), Vector2(tx, r.position.y + 62), Lang.t(text), HORIZONTAL_ALIGNMENT_LEFT, 460, 13, 3, Palette.INK)
