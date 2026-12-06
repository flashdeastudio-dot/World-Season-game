@tool
class_name AudioDirector
extends Node

const FX_SOUNDS := {
	"boom": "boom",
	"beam": "laser",
	"kinetic": "kinetic",
	"nuke": "nuke",
	"impact": "impact",
	"wave": "wave",
	"shot": "shot",
	"clash": "pew",
	"bomb": "boom",
	"shell": "shot",
	"splash": "wave"
}
const LOUD := {
	"click": -14.0, "boom": -10.0, "shot": -16.0, "wave": -12.0, "laser": -10.0, "nuke": -2.0, "fanfare": -4.0, "pew": -14.0, "step": -16.0, "beep": -12.0
}
const GAP := 0.12
const MUSIC_DB := -15.0
const AMB_DB := -12.0
const BUSES := ["Music", "Sfx", "Ambience"]
const CELL := 10.0

var world: World
var enabled := true
var streams := {}
var players: Array[AudioStreamPlayer] = []
var spots: Array[AudioStreamPlayer2D] = []
var music: AudioStreamPlayer
var tense_music: AudioStreamPlayer
var ambience := {}
var amb_level := {}
var last_fx := 0
var last_cue := 0
var last_play := {}
var clock := 0.0
var mix_clock := 0.0
var music_key := -1
var task := -1
var built: Array = []
var tension := 0.0
var tension_goal := 0.0
var battle_at := -100.0


func _ready() -> void:
	enabled = not Engine.is_editor_hint() and DisplayServer.get_name() != "headless"
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("audio")
	if not enabled:
		return
	_buses()
	for k in 8:
		var p := AudioStreamPlayer.new()
		p.bus = "Sfx"
		add_child(p)
		players.append(p)
	music = _music_player()
	tense_music = _music_player()
	get_tree().node_added.connect(_on_node)
	_hook(get_tree().root)
	apply_mix()


func _music_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.volume_db = MUSIC_DB
	p.bus = "Music"
	add_child(p)
	return p


func _buses() -> void:
	for name: String in BUSES:
		if AudioServer.get_bus_index(name) < 0:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, name)
			AudioServer.set_bus_send(idx, "Master")


func apply_mix() -> void:
	var keys := {"Music": "music", "Sfx": "sfx", "Ambience": "ambience"}
	for name: String in BUSES:
		var idx := AudioServer.get_bus_index(name)
		if idx >= 0:
			var v := float(Global.audio.get(keys[name], 1.0))
			AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.0001)))
			AudioServer.set_bus_mute(idx, v <= 0.001)


func attach(w: World) -> void:
	world = w
	last_fx = w.fx_seq
	last_cue = w.cue_seq
	music_key = -1
	start_music()


func _hook(node: Node) -> void:
	_on_node(node)
	for c in node.get_children():
		_hook(c)


func _on_node(node: Node) -> void:
	var b := node as BaseButton
	if b != null and not b.pressed.is_connected(_click):
		b.pressed.connect(_click)


func _click() -> void:
	play("click", 0.0)


func _stream(name: String) -> AudioStreamWAV:
	if not streams.has(name):
		streams[name] = SynthKit.effect(name) if SynthKit.has(name) else Synth.effect(name)
	return streams[name]


func play(name: String, extra_db: float) -> void:
	if not enabled or not Global.sound_on or name == "":
		return
	if clock - float(last_play.get(name, -1.0)) < GAP:
		return
	last_play[name] = clock
	for p in players:
		if not p.playing:
			p.stream = _stream(name)
			p.volume_db = float(LOUD.get(name, -6.0)) + extra_db
			p.pitch_scale = randf_range(0.94, 1.06)
			p.play()
			return


func play_at(name: String, cell: Vector2, extra_db: float) -> void:
	var view := get_tree().get_first_node_in_group("map_view")
	if view == null or name == "" or not Global.sound_on:
		play(name, extra_db)
		return
	if clock - float(last_play.get(name, -1.0)) < GAP:
		return
	last_play[name] = clock
	if spots.is_empty():
		for k in 8:
			var p := AudioStreamPlayer2D.new()
			p.bus = "Sfx"
			p.max_distance = 2600.0
			p.attenuation = 1.4
			view.add_child(p)
			spots.append(p)
	for p in spots:
		if not p.playing:
			p.stream = _stream(name)
			p.position = cell * CELL
			p.volume_db = float(LOUD.get(name, -6.0)) + extra_db + 4.0
			p.pitch_scale = randf_range(0.92, 1.08)
			p.play()
			return


func level() -> String:
	var hud := get_tree().get_first_node_in_group("hud")
	return String(hud.get("level")) if hud != null else "earth"


func start_music() -> void:
	if not enabled or world == null or Global.bench:
		return
	if not Global.music_on:
		music.stop()
		tense_music.stop()
		music_key = -1
		return
	var s := world.player
	var band := mini(3, world.peoples[s].era / 2)
	var space := level() != "earth"
	if space:
		band = 3
	var era := clampi(world.peoples[s].era, 0, 9)
	var key := s * 100 + era * 2 + (1 if space else 0)
	if key == music_key or task >= 0:
		return
	music_key = key
	task = WorkerThreadPool.add_task(func() -> void: built = [Synth.music(s, band, false, era), Synth.music(s, band, true, era)])


func _process(delta: float) -> void:
	if not enabled:
		return
	clock += delta
	mix_clock += delta
	if task >= 0 and WorkerThreadPool.is_task_completed(task):
		WorkerThreadPool.wait_for_task_completion(task)
		task = -1
		music.stream = built[0]
		tense_music.stream = built[1]
		if Global.music_on:
			music.play()
			tense_music.play()
	if world == null:
		return
	_events()
	if mix_clock >= 0.25:
		mix_clock = 0.0
		start_music()
		tension_goal = AudioMix.tension(world, clock - battle_at)
		AudioMix.ambience(self, level())
	tension = move_toward(tension, tension_goal, delta * 0.25)
	music.volume_db = MUSIC_DB + linear_to_db(maxf(1.0 - tension, 0.0001))
	tense_music.volume_db = MUSIC_DB + linear_to_db(maxf(tension, 0.0001))
	AudioMix.fade(self, delta)


func _events() -> void:
	var cam := get_tree().get_first_node_in_group("map_camera") as Node2D
	var center := cam.position / CELL if cam != null else Vector2(-999, -999)
	var earth := level() == "earth"
	for f in world.fx:
		var id: int = f["id"]
		if id <= last_fx:
			continue
		last_fx = id
		var pos: Vector2 = f["pos"]
		var mine := int(f["season"]) == world.player
		if f["kind"] in ["boom", "clash", "nuke", "bomb"] and (mine or pos.distance_to(center) < 25.0):
			battle_at = clock
		if earth:
			play_at(FX_SOUNDS.get(f["kind"], ""), pos, 0.0 if mine else -4.0)
	for c in world.cues:
		var cid: int = c["id"]
		if cid > last_cue:
			last_cue = cid
			play(c["sound"], 0.0)


func toggle_music() -> void:
	Global.music_on = not Global.music_on
	Global.save_settings()
	if Global.music_on:
		music_key = -1
		start_music()
	elif music != null:
		music.stop()
		tense_music.stop()


func toggle_sound() -> void:
	Global.sound_on = not Global.sound_on
	Global.save_settings()
