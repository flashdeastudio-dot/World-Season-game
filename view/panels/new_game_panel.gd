class_name NewGamePanel
extends CenterContainer

signal start(options: Dictionary)

const ERAS := [0, 1, 2, 4]

var opts := {"map": "continents", "difficulty": 1, "era": 0, "dream": false, "scenario": ""}
var daily: HudOverlay.TextButton
var rows := {}


func _init() -> void:
	var vb := UiKit.modal(self, 420.0, "Новый мир")
	vb.add_child(UiKit.label("Нажимай на строку, чтобы сменить вариант.", 12, Palette.INK_SOFT, false, 420.0))
	for key: String in ["map", "scenario", "difficulty", "era", "dream"]:
		var b := HudOverlay.TextButton.new("", false)
		b.custom_minimum_size = Vector2(420, 38)
		b.pressed.connect(_cycle.bind(key))
		vb.add_child(b)
		rows[key] = b
	var go := HudOverlay.TextButton.new("Создать мир", true)
	go.custom_minimum_size = Vector2(420, 42)
	go.pressed.connect(
		func() -> void:
			visible = false
			start.emit(Scenarios.prepare(opts))
	)
	vb.add_child(go)
	daily = HudOverlay.TextButton.new("", false)
	daily.custom_minimum_size = Vector2(420, 42)
	daily.pressed.connect(
		func() -> void:
			visible = false
			start.emit(Scenarios.prepare(Scenarios.daily_options(Scenarios.daily_seed())))
	)
	vb.add_child(daily)
	var back := HudOverlay.TextButton.new("Назад", false)
	back.custom_minimum_size = Vector2(420, 36)
	back.pressed.connect(func() -> void: visible = false)
	vb.add_child(back)


func open() -> void:
	visible = true
	rows["dream"].visible = int(Global.legacy.get("dreams", 0)) > 0
	_labels()


func _cycle(key: String) -> void:
	match key:
		"map":
			var keys: Array = Realm.MAPS.keys()
			opts["map"] = keys[(keys.find(opts["map"]) + 1) % keys.size()]
		"scenario":
			var kinds: Array = Scenarios.LIST.keys()
			opts["scenario"] = kinds[(kinds.find(opts["scenario"]) + 1) % kinds.size()]
		"difficulty":
			opts["difficulty"] = (int(opts["difficulty"]) + 1) % Realm.DIFFICULTY.size()
		"era":
			opts["era"] = ERAS[(ERAS.find(int(opts["era"])) + 1) % ERAS.size()]
		"dream":
			opts["dream"] = not opts["dream"]
	_labels()


func _labels() -> void:
	rows["map"].text = "Карта: %s" % Realm.MAPS[opts["map"]]
	rows["scenario"].text = "Сценарий: %s" % Scenarios.LIST[opts["scenario"]][0]
	rows["scenario"].tooltip_text = Scenarios.LIST[opts["scenario"]][1]
	var today := Scenarios.daily_seed()
	var d := Scenarios.daily_options(today)
	daily.text = "Испытание дня (рекорд %d)" % int(Global.legacy.get("daily", {}).get(str(today), 0))
	daily.tooltip_text = "Общий для всех мир на сегодня: %s, %s" % [Realm.MAPS[d["map"]], Scenarios.LIST[d["scenario"]][0]]
	daily.queue_redraw()
	rows["difficulty"].text = "Сложность ботов: %s" % Realm.DIFFICULTY[int(opts["difficulty"])]
	rows["era"].text = "Начало: эпоха %s" % Balance.ERA_NAMES[int(opts["era"])]
	rows["dream"].text = "Помнящий сон: %s (+10%% науки)" % ("да" if opts["dream"] else "нет")
	for b: Control in rows.values():
		b.queue_redraw()
