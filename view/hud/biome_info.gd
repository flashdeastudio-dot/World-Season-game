class_name BiomeInfo
extends Control

const CELL := 10.0
const NEAR := 1.7
const SPACE := {
	13: "Реголит: без купола рост слабый, купол жизни поднимает его",
	14: "Марсианская пыль: рост слабый, терраформер превращает её в степь",
	15: "Открытый космос: здесь не построить",
}

var m: Node
var since := 0.0
var text := ""
var title := ""


func _init(main: Node) -> void:
	m = main
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(320, 0)


func _process(delta: float) -> void:
	since += delta
	if since < 0.2:
		return
	since = 0.0
	var w: World = m.view
	var show: bool = w != null and Levels.on_map(m.hud.level) and m.cam.z() >= m.cam.zoom_min * NEAR and not m.hud.is_open()
	if show:
		var c := Vector2i((m.control.cursor / CELL).floor())
		show = w.inside(c.x, c.y)
		if show:
			_compose(w, w.idx(c.x, c.y))
	visible = show
	if show:
		position = Vector2(196, Hud.ui_h - 330)
		queue_redraw()


func _compose(w: World, i: int) -> void:
	var b := Biomes.of(w, i)
	var part := Calendar.part(w.day)
	title = "%s, %s" % [Biomes.NAMES[b], Calendar.NAMES[part].to_lower()]
	var lines := PackedStringArray()
	if w.terrain[i] == WorldCore.WATER:
		title = ("Лёд, " if Calendar.frozen(w, i) else ("Космос, " if b == 15 else "Вода, ")) + Calendar.NAMES[part].to_lower()
		if Calendar.frozen(w, i):
			lines.append("Вода замёрзла: армии проходят по льду")
		elif b != 15:
			lines.append("Армии переправляются медленно, нужны корабли или мосты")
	else:
		lines.append("Рост жителей: %d%%" % roundi(Biomes.growth(b) * Calendar.growth(w.day, b) * 100.0))
		lines.append("Скорость армий: %d%%" % roundi(Biomes.speed(b) * Calendar.speed(w.day, b) * 100.0))
		if w.terrain[i] == WorldCore.MOUNTAIN:
			lines.append("Горы: армии идут медленно, высота даёт перевес в бою")
	if SPACE.has(b):
		lines.append(SPACE[b])
	elif w.body == "earth":
		for line in _season_notes(b, part):
			lines.append(line)
		for s in 4:
			if b in Biomes.NATIVE[s]:
				lines.append("Родная земля: %s растёт быстрее" % World.PEOPLE[s])
	text = "\n".join(lines)


static func _season_notes(b: int, part: int) -> PackedStringArray:
	var out := PackedStringArray()
	match part:
		Calendar.SPRING:
			out.append("Весна: всё растёт быстрее")
			if b in [Biomes.SWAMP, Biomes.PLAINS, Biomes.FOREST]:
				out.append("Распутица: дороги размыты, армии медленнее")
		Calendar.SUMMER:
			if Biomes.dry(b) and Biomes.hot(b):
				out.append("Жара: рост ниже, армии в пустыне теряют силы")
			else:
				out.append("Лето: урожай и тёплые дни")
		Calendar.AUTUMN:
			out.append("Осень: урожай собран, листва опадает")
		Calendar.WINTER:
			if Biomes.cold(b):
				out.append("Лютая зима: рост почти стоит, реки и море у берега замерзают")
			elif Biomes.hot(b):
				out.append("Мягкая зима: здесь тепло, рост не падает")
			else:
				out.append("Зима: рост ниже, армии вязнут в снегу")
	return out


func _draw() -> void:
	var f := Palette.sans_bold()
	var lines := text.split("\n")
	var h := 30.0 + lines.size() * 18.0
	HudWidgets.panel(self, Rect2(Vector2.ZERO, Vector2(330, h)), Palette.GOLD)
	draw_string(f, Vector2(12, 22), Lang.t(title), HORIZONTAL_ALIGNMENT_LEFT, 306, 15, Palette.GOLD)
	for k in lines.size():
		draw_string(Palette.sans(), Vector2(12, 42 + k * 18), Lang.t(lines[k]), HORIZONTAL_ALIGNMENT_LEFT, 306, 12, Palette.INK)
