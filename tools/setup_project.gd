extends SceneTree

const ACTIONS := {
	"ability": [KEY_SPACE],
	"toggle_mode": [KEY_Q],
	"open_tech": [KEY_T],
	"open_armies": [KEY_A],
	"open_victory": [KEY_V],
	"open_diplomacy": [KEY_D],
	"open_saga": [KEY_S],
	"level_earth": [KEY_1],
	"level_orbit": [KEY_2],
	"level_moon": [KEY_3],
	"level_mars": [KEY_4],
	"level_solar": [KEY_5],
	"level_galaxy": [KEY_6],
	"open_rivalry": [KEY_C],
	"open_chronicle": [KEY_L],
	"toggle_music": [KEY_M],
	"next_city": [KEY_TAB],
	"next_army": [KEY_R],
	"cancel": [KEY_ESCAPE],
	"hide_ui": [KEY_H],
	"zoom_in": [KEY_EQUAL, KEY_KP_ADD],
	"zoom_out": [KEY_MINUS, KEY_KP_SUBTRACT],
	"pause_game": [KEY_P],
	"speed_up": [KEY_F],
}
const AUTOLOADS := {"Signals": "res://globals/signals.gd", "Global": "res://globals/global.gd", "Net": "res://globals/net.gd"}


func _init() -> void:
	for action: String in ACTIONS:
		var events: Array = []
		for key: int in ACTIONS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			ev.device = -1
			events.append(ev)
		ProjectSettings.set_setting("input/" + action, {"deadzone": 0.5, "events": events})
	for name: String in AUTOLOADS:
		ProjectSettings.set_setting("autoload/" + name, "*" + AUTOLOADS[name])
	ProjectSettings.set_setting("physics/common/physics_ticks_per_second", 60)
	print("SETUP ", ProjectSettings.save())
	quit(0)
