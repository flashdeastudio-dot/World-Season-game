extends Node

const SAVE_PATH := "user://world.save"
const SETTINGS_PATH := "user://settings.cfg"
const AUTO := 9
const AUTO_OLD := 10
const SLOTS := [1, 2, 3, AUTO, AUTO_OLD]
const TITLE := "World Chronicle"
const RES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]

var world: World
var slot := 0
var skip_title := false
var bench := false
var paused := false
var sound_on := true
var music_on := true
var auto_events := false
var audio := {"music": 1.0, "sfx": 1.0, "ambience": 0.8}
var legacy := {"dreams": 0, "secrets": 0, "ach": {}, "tips": {}, "keys": {}, "daily": {}}
var gfx := {
	"layout": "auto",
	"ui_scale": 0.85,
	"pixel": 2,
	"fx": 1,
	"fullscreen": false,
	"res": 0,
	"vsync": true,
	"citizens": true,
	"daynight": true,
	"colorblind": 0,
	"lang": "ru"
}


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		sound_on = bool(cfg.get_value("audio", "sound", true))
		music_on = bool(cfg.get_value("audio", "music", true))
		auto_events = bool(cfg.get_value("play", "auto_events", false))
		for key: String in gfx:
			gfx[key] = cfg.get_value("gfx", key, gfx[key])
		for key: String in legacy:
			legacy[key] = cfg.get_value("legacy", key, legacy[key])
		for key: String in audio:
			audio[key] = float(cfg.get_value("mix", key, audio[key]))
	get_window().title = TITLE
	apply_window(true)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "sound", sound_on)
	cfg.set_value("audio", "music", music_on)
	cfg.set_value("play", "auto_events", auto_events)
	for key: String in gfx:
		cfg.set_value("gfx", key, gfx[key])
	for key: String in legacy:
		cfg.set_value("legacy", key, legacy[key])
	for key: String in audio:
		cfg.set_value("mix", key, audio[key])
	cfg.save(SETTINGS_PATH)


func apply_window(start := false) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if OS.has_feature("mobile"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	var mode := DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN if gfx["fullscreen"] else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if gfx["vsync"] or gfx["fullscreen"] else DisplayServer.VSYNC_DISABLED)
	if gfx["fullscreen"]:
		return
	if start:
		get_tree().create_timer(0.3).timeout.connect(apply_window)
	var room := DisplayServer.screen_get_usable_rect()
	var want: Vector2i = RES[clampi(int(gfx["res"]), 0, RES.size() - 1)]
	want = Vector2i(mini(want.x, room.size.x - 16), mini(want.y, room.size.y - 48))
	var at := DisplayServer.window_get_position()
	var now := DisplayServer.window_get_size()
	if now != want or not room.encloses(Rect2i(at, now)):
		DisplayServer.window_set_size(want)
		DisplayServer.window_set_position(room.position + (room.size - want) / 2)


func set_auto_events(w: World, on: bool) -> void:
	auto_events = on
	if w != null:
		w.auto_choices = on
	save_settings()


func path_for(k: int) -> String:
	if k == 0:
		return SAVE_PATH
	if k == AUTO_OLD:
		return "user://auto_old.save"
	return "user://auto.save" if k == AUTO else "user://slot_%d.save" % k


func has_save(k: int = -1) -> bool:
	return not bench and FileAccess.file_exists(path_for(slot if k < 0 else k))


func latest() -> int:
	var best := 0
	var best_t := -1
	for k: int in [0] + SLOTS:
		if has_save(k) and int(FileAccess.get_modified_time(path_for(k))) > best_t:
			best_t = int(FileAccess.get_modified_time(path_for(k)))
			best = k
	return best


func slot_note(k: int) -> String:
	var d := read_save(k)
	if d.is_empty():
		return "пусто"
	var when := Time.get_datetime_string_from_unix_time(int(d.get("time", 0)), true)
	return "%s, %s, %s" % [Calendar.label(int(d.get("day", 0))), World.PEOPLE[int(d.get("player", 0))], when.substr(0, 16)]


func save_world(stamp: float, k: int = -1) -> bool:
	if bench or world == null:
		return false
	var target := slot if k < 0 else k
	var path := path_for(target)
	if target == AUTO and FileAccess.file_exists(path):
		_move(path, path_for(AUTO_OLD))
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	var d := world.to_dict()
	d["time"] = stamp
	f.store_var(d)
	f.close()
	return _move(path + ".tmp", path)


func _move(from: String, to: String) -> bool:
	if FileAccess.file_exists(to):
		DirAccess.remove_absolute(to)
	return DirAccess.rename_absolute(from, to) == OK


func read_save(k: int = -1) -> Dictionary:
	if not has_save(k):
		return {}
	var f := FileAccess.open(path_for(slot if k < 0 else k), FileAccess.READ)
	if f == null:
		return {}
	var data: Variant = f.get_var()
	if typeof(data) != TYPE_DICTIONARY:
		return {}
	var d: Dictionary = data
	var version := int(d.get("v", 0))
	if version < World.SAVE_MIN_VERSION or version > World.SAVE_VERSION:
		return {}
	return d


func delete_save() -> void:
	if not bench and FileAccess.file_exists(path_for(slot)):
		DirAccess.remove_absolute(path_for(slot))
