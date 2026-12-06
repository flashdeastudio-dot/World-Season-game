@tool
class_name Cutscene
extends Control

signal finished

const LOW := Vector2i(160, 90)
const LENGTH := {
	"era": 9.0,
	"wonder": 8.0,
	"eclipse": 7.0,
	"aurora": 7.0,
	"starfall": 7.0,
	"forge": 8.0,
	"crusher": 10.0,
	"crushed": 10.0,
	"dawn": 8.0,
	"intro": 22.0,
	"war": 7.0,
	"fall": 7.0,
	"giants": 7.0,
	"aliens": 8.0,
	"doctrine": 6.0,
	"ending": 17.0,
	"wake": 16.0,
	"contact": 6.0
}
const LINES := {
	"era": ["", ""],
	"forge": ["Двести сорок дней верфи не спали ни часа.", "Сокрушитель миров открыл свой кристаллический глаз."],
	"crusher": ["Кристалл набирает силу. Луч бьёт в самое сердце планеты.", "Мир раскололся. Остались только пыль и обломки."],
	"crushed": ["Чужой Сокрушитель навёл луч на нашу колонию.", "Планеты больше нет. Мы этого не забудем."],
	"dawn": ["Над пустой землёй встаёт первое солнце.", "Четыре народа разжигают первые костры."],
	"war": ["Затрубили рога. Знамёна подняты.", "Мир кончился: начинается война."],
	"fall": ["Последний город пал. Знамя народа брошено в пыль.", "Летопись запомнит его имя."],
	"giants": ["С гор спускаются великаны.", "Они старше стихий и не помнят, кому служили."],
	"aliens": ["Небо раскололось. Над миром висят чужие корабли.", "Пришельцы пришли за городами четырёх стихий."],
	"doctrine": ["Народ выбрал свой путь.", "Другая дорога закрыта навсегда."],
	"wake": ["Писк приборов. Белый свет. Запах лекарств.", "Неужели всё это было сном? В коридоре слышны шаги."],
	"contact": ["На всех экранах чужой сигнал.", "Мы не одни в этой галактике."],
	"ending": ["Ядро галактики пало. Все звёзды теперь твои.", "Но кто всё это время смотрел на звёзды?"],
}

const SOUNDS := {
	"crusher": [[2.2, "charge"], [4.0, "beam"], [6.2, "shatter"]],
	"crushed": [[2.2, "charge"], [4.0, "beam"], [6.2, "shatter"]],
	"forge": [[0.6, "clunk"], [2.4, "clunk"], [4.2, "clunk"], [5.0, "charge"]],
	"war": [[0.3, "horn"], [4.2, "boom"], [5.0, "pew"]],
	"fall": [[0.4, "horn"], [2.6, "boom"], [4.0, "boom"]],
	"dawn": [[0.6, "birds"], [3.2, "birds"]],
	"intro": [[0.6, "great"], [2.5, "birds"], [7.2, "charge"], [12.4, "birds"], [17.2, "charge"], [19.4, "achieve"]],
	"wake": [[0.5, "beep"], [1.5, "beep"], [2.5, "beep"], [5.0, "beep"], [12.6, "door"], [13.4, "step"], [13.9, "step"]],
	"ending": [[1.0, "warp"], [12.5, "achieve"]],
	"giants": [[1.0, "boom"], [3.0, "boom"]],
	"aliens": [[0.8, "warp"], [3.0, "laser"]],
	"contact": [[0.5, "beep"], [1.0, "beep"]],
	"doctrine": [[0.5, "great"]],
	"era": [[0.8, "great"], [4.6, "achieve"]],
	"wonder": [[0.5, "clunk"], [1.5, "clunk"], [2.6, "clunk"], [4.1, "achieve"], [5.2, "boom"]],
	"eclipse": [[0.8, "charge"], [3.6, "great"]],
	"aurora": [[0.6, "great"], [3.8, "birds"]],
	"starfall": [[0.8, "warp"], [2.4, "warp"], [3.4, "boom"]],
}

var kind := ""
var era := 0
var wonder := ""
var last := ""
var time := 0.0
var season := 0
var vp: SubViewport
var scene: Node2D
var subtitle: Label
var buttons: HBoxContainer
var edge := Vector2i.ZERO


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	scene = Node2D.new()
	scene.draw.connect(_paint)
	var wide := ScreenFit.wide(LOW)
	edge = (wide - LOW) / 2
	scene.position = Vector2(edge)
	vp = PixelScreen.make(self, wide, scene)
	var pad := (ScreenFit.view() - ScreenFit.BASE) * 0.5
	subtitle = UiKit.label("", 20, Palette.INK, true, 1100.0)
	subtitle.position = Vector2(90, 630) + pad
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(subtitle)
	buttons = HBoxContainer.new()
	buttons.position = Vector2(390, 560) + pad
	buttons.add_theme_constant_override("separation", 20)
	buttons.visible = false
	add_child(buttons)
	for opt: Array in [["Продолжить игру", true], ["Выйти в меню", false]]:
		var b := HudOverlay.TextButton.new(opt[0], opt[1])
		b.custom_minimum_size = Vector2(240, 52)
		var to_menu: bool = not opt[1]
		b.pressed.connect(func() -> void: _close(to_menu))
		buttons.add_child(b)


func play(id: String, s: int) -> void:
	if id.begins_with("wonder:"):
		wonder = id.substr(7)
		id = "wonder"
	if not LENGTH.has(id):
		return
	kind = id
	season = s
	era = Global.world.peoples[s].era if Global.world != null and s < Global.world.peoples.size() else 0
	time = 0.0
	visible = true
	buttons.visible = false


func _close(to_menu: bool) -> void:
	visible = false
	last = kind
	finished.emit()
	if to_menu:
		Signals.menu_requested.emit()


func _gui_input(event: InputEvent) -> void:
	if UiKit.press_point(event).x >= 0.0 and kind != "ending":
		accept_event()
		_close(false)


func _process(delta: float) -> void:
	if not visible:
		return
	for cue: Array in SOUNDS.get(kind, []):
		if time < float(cue[0]) and time + delta >= float(cue[0]):
			Sfx.play(self, cue[1], 0.0)
	time += delta
	var lines := _lines()
	var span: float = LENGTH[kind] / lines.size()
	var part := mini(lines.size() - 1, int(time / span))
	var text: String = Lang.t(lines[part])
	subtitle.text = text.substr(0, int((time - part * span) * 30.0))
	if kind == "ending" and time > 13.0:
		subtitle.text = "Ты прошёл «%s». Спасибо, что играл!" % Global.TITLE
		if time > LENGTH[kind]:
			kind = "wake"
			time = 0.0
	elif kind != "ending" and time > LENGTH[kind]:
		_close(false)
	scene.queue_redraw()


func _lines() -> Array:
	match kind:
		"era":
			return CutsceneEra.LINES[clampi(era, 0, 9)]
		"wonder":
			return CutsceneWonder.LINES.get(wonder, ["", ""])
		"eclipse", "aurora", "starfall":
			return CutsceneOmens.LINES[kind]
		"intro":
			return CutsceneIntro.LINES
	return LINES[kind]


func _paint() -> void:
	var a := EventArt.Art.new(scene, Vector2.ZERO, 1.0)
	a.clip = LOW.y + edge.y + 2
	a.rect(-edge.x, -edge.y, LOW.x + edge.x * 2, LOW.y + edge.y * 2, Palette.SPACE["sky"][0])
	match kind:
		"era":
			CutsceneEra.draw(a, time, season, era)
		"wonder":
			CutsceneWonder.draw(a, time, season, wonder)
		"eclipse", "aurora", "starfall":
			CutsceneOmens.draw(a, time, season, kind)
		"forge":
			CutsceneCrusher.forge(a, time, Palette.PEOPLE[season])
		"crusher", "crushed":
			CutsceneCrusher.strike(a, time, kind == "crushed", Palette.PEOPLE[season] if kind == "crusher" else Palette.DANGER)
		"dawn":
			CutsceneScenes.dawn(a, time, season)
		"intro":
			CutsceneIntro.draw(a, time)
		"war":
			CutsceneScenes.war(a, time, season)
		"fall":
			CutsceneScenes.fall(a, time, season)
		"giants":
			GiantArt.scene(a, time, season)
		"aliens":
			CutsceneLate.aliens(a, time, season)
		"doctrine":
			CutsceneLate.doctrine(a, time, season)
		"ending":
			_ending(a)
		"wake":
			CutsceneWake.play(a, time, season)
		"contact":
			CutsceneLate.contact(a, time)
	var thin := kind in ["era", "wonder", "eclipse", "aurora", "starfall", "intro"]
	var bars := roundi(CutsceneArt.smooth(time / 0.6) * (6.0 if thin else 10.0))
	a.rect(-edge.x, -edge.y, LOW.x + edge.x * 2, bars + edge.y, Color.BLACK)
	a.rect(-edge.x, LOW.y - bars - (6 if thin else 4), LOW.x + edge.x * 2, bars + edge.y + (6 if thin else 4), Color.BLACK)


func _ending(a: EventArt.Art) -> void:
	CutsceneEnding.draw(a, time, season)
