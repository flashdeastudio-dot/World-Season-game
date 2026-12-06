class_name Keys
extends RefCounted

const EXTRA := {"open_book": KEY_B, "open_goals": KEY_G, "open_council": KEY_N}
const NAMES := {
	"toggle_mode": "Народ или силы стихии",
	"ability": "Сила стихии",
	"open_tech": "Технологии",
	"open_armies": "Армии",
	"open_diplomacy": "Дипломатия",
	"open_rivalry": "Соперники",
	"open_victory": "Пути к победе",
	"open_saga": "Сага",
	"open_chronicle": "Летопись мира",
	"open_book": "Книга летописи",
	"open_goals": "Цели эпохи",
	"open_council": "Совет народов",
	"pause_game": "Пауза",
	"speed_up": "Скорость",
	"hide_ui": "Скрыть интерфейс",
	"toggle_music": "Музыка",
	"next_city": "Следующий город",
	"next_army": "Следующая армия",
}
const PAD := {
	"toggle_mode": JOY_BUTTON_Y,
	"open_tech": JOY_BUTTON_X,
	"ability": JOY_BUTTON_A,
	"cancel": JOY_BUTTON_B,
	"pause_game": JOY_BUTTON_START,
	"open_book": JOY_BUTTON_BACK,
	"zoom_in": JOY_BUTTON_RIGHT_SHOULDER,
	"zoom_out": JOY_BUTTON_LEFT_SHOULDER,
	"next_city": JOY_BUTTON_DPAD_RIGHT,
	"next_army": JOY_BUTTON_DPAD_LEFT,
	"open_goals": JOY_BUTTON_DPAD_UP,
	"open_council": JOY_BUTTON_DPAD_DOWN,
}
const DEAD := 0.2


static func setup() -> void:
	for action: String in EXTRA:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var ev := InputEventKey.new()
			ev.physical_keycode = EXTRA[action]
			InputMap.action_add_event(action, ev)
	for action: String in PAD:
		if InputMap.has_action(action):
			var jb := InputEventJoypadButton.new()
			jb.button_index = PAD[action]
			InputMap.action_add_event(action, jb)
	var custom: Dictionary = Global.legacy.get("keys", {})
	for action: String in custom:
		_assign(action, int(custom[action]))


static func _assign(action: String, code: int) -> void:
	if not InputMap.has_action(action):
		return
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			InputMap.action_erase_event(action, ev)
	var key := InputEventKey.new()
	key.physical_keycode = code as Key
	InputMap.action_add_event(action, key)


static func rebind(action: String, code: int) -> void:
	_assign(action, code)
	var custom: Dictionary = Global.legacy.get("keys", {})
	custom[action] = code
	Global.legacy["keys"] = custom
	Global.save_settings()


static func reset() -> void:
	Global.legacy["keys"] = {}
	Global.save_settings()


static func label(action: String) -> String:
	if not InputMap.has_action(action):
		return "-"
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			var k := ev as InputEventKey
			return OS.get_keycode_string(k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode)
	return "-"


static func stick() -> Vector2:
	var v := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	return v if v.length() > DEAD else Vector2.ZERO


static func zoom_axis() -> float:
	var v := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) - Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT)
	return v if absf(v) > DEAD else 0.0
