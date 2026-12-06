@tool
class_name Tutorial
extends PanelContainer

const STEPS := [
	[
		"Твой народ",
		(
			"Вокруг городов лежат земли твоего народа, они окрашены в цвет стихии. Земли дают жителей, золото и место для "
			+ "новых поселений. Колесо мыши или щипок приближают карту, перетаскивай её мышью или пальцем."
		),
		"start"
	],
	[
		"Захват свободных земель",
		(
			"Нажимай на дикую землю у края своих границ. Над клеткой заполняется кольцо: после 6 нажатий земля вокруг "
			+ "становится твоей. Так народ растёт без войны."
		),
		"start"
	],
	[
		"Новые поселения",
		(
			"Внутри своих земель нажимай на место, где можно селиться: кольцо заполняется за 10 нажатий, и за золото там "
			+ "вырастает поселение. Каждое следующее дороже, зато даёт жителей и налоги."
		),
		"start"
	],
	[
		"Границы растут сами",
		(
			"Каждый город сам толкает границу вокруг себя, большой город толкает дальше. Родные биомы растут быстрее: "
			+ "приблизь карту, и панель слева покажет рост и скорость армий в этом месте."
		),
		"start"
	],
	["Кружки над городами", "Над городами всплывают кружки: золото, дерево, камень и единство. Лови их нажатием, пока они не исчезли.", "start"],
	[
		"Стройка и армии",
		"Нажми на свой город: там постройки, чудеса и набор армий. Выбери армию и нажми на цель, она пойдёт туда. Shift и рамка мышью собирают отряд.",
		"start"
	],
	[
		"Захват чужих земель",
		(
			"Чужую землю нажатием не взять. Объяви войну во вкладке «Соседи» и веди армии к городу врага: взятый город "
			+ "вместе с землями станет твоим. Горы и зима замедляют поход."
		),
		"start"
	],
	["Сила стихии", "Пробел или центр диска внизу, затем место на карте рядом со своими городами или войском. Перезарядка видна на диске.", "start"],
	["Исследования", "T открывает дерево технологий. Каждая даёт постройки, войска или бонус.", "research"],
	[
		"Времена года",
		"Каждое время года длится 10 лет. Зимой армии вязнут в снегу и реки встают, осенью собирают урожай, летом горят степи. Планируй походы на лето.",
		"winter"
	],
	[
		"Море и товары",
		"Теперь народ строит лодки: войска переплывают море, корабли возят товары. Меха, пряности, соль и вино дают золото и довольство.",
		"sail"
	],
	["Состязания стихий", "Наверху идёт состязание четырёх народов. Побеждай, копи славу и смотри таблицу (C).", "contest"],
	["Силы стихии", "Единство накопилось. Q открывает силы стихии: воодушевление, источник, землетрясение, мор, метеорит.", "faith"],
	["Совет народов", "Народы собираются на совет и голосуют за законы (N). Твой голос можно купить и продать.", "council"],
	["Космос", "Клавиши 1-5: Земля, Орбита, Луна, Марс, галактика. Там строится будущее народа.", "space"],
]
const W := 640.0
const LEVEL_ERA := {"earth": 0, "orbit": 4, "moon": 5, "mars": 6, "galaxy": 7}

var world: World
var head: Label
var body: Label
var top: Control


func _init(stack: Control = null) -> void:
	top = stack
	visible = false
	add_theme_stylebox_override("panel", UiKit.PaperBox.new(16.0, Palette.GOOD))
	custom_minimum_size = Vector2(W, 0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	add_child(vb)
	head = UiKit.label("", 21, Palette.GOOD, true, W - 32.0)
	body = UiKit.label("", 16, Palette.INK, false, W - 32.0)
	vb.add_child(head)
	vb.add_child(body)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(hb)
	var next := HudOverlay.TextButton.new("Понятно", true)
	next.custom_minimum_size = Vector2(180, 36)
	next.pressed.connect(func() -> void: _set_step(step() + 1))
	hb.add_child(next)
	var skip := HudOverlay.TextButton.new("Без обучения", false)
	skip.custom_minimum_size = Vector2(180, 36)
	skip.pressed.connect(
		func() -> void:
			world.choices.flags["tut_all"] = true
			_set_step(STEPS.size())
	)
	hb.add_child(skip)


func _process(_delta: float) -> void:
	if visible and top != null and not top.visible:
		visible = false


func step() -> int:
	return int(world.choices.flags.get("tut", 0)) if world != null else STEPS.size()


func _set_step(k: int) -> void:
	world.choices.flags["tut"] = k
	refresh()


func refresh() -> void:
	var k := step()
	var shown := top == null or top.visible
	visible = world != null and k < STEPS.size() and not Global.bench and not FirstCity.waiting(world) and shown and ready_for(world, STEPS[k][2])
	if visible:
		head.text = "Обучение %d из %d: %s" % [k + 1, STEPS.size(), STEPS[k][0]]
		body.text = STEPS[k][1]
		reset_size()
		position = Vector2((Hud.ui_w - W) * 0.5, 60)
	if top != null:
		top.position.y = 56.0 + (size.y + 8.0 if visible else 0.0)


static func ready_for(w: World, cond: String) -> bool:
	var me := w.peoples[w.player]
	match cond:
		"research":
			return w.day >= 30
		"winter":
			return Calendar.part(w.day) == Calendar.WINTER
		"sail":
			return me.era >= March.SAIL_ERA
		"contest":
			return w.day >= Balance.CONTEST_FIRST
		"faith":
			return me.faith >= 30.0
		"council":
			return w.day >= Council.FIRST
		"space":
			return me.era >= 4
	return true


static func unlocked(w: World, id: String) -> bool:
	if w == null or Global.bench or w.choices.flags.get("tut_all", false):
		return true
	var me := w.peoples[w.player]
	if LEVEL_ERA.has(id):
		return me.era >= int(LEVEL_ERA[id])
	match id:
		"council":
			return w.day >= Council.FIRST - 30
		"rivalry":
			return w.day >= Balance.CONTEST_FIRST - 20
		"galaxy_tab":
			return me.era >= 7
		"solar":
			return me.era >= 7 or (me.era >= 6 and Space.level(me, "mars", "colony") > 0)
	return true
