@tool
class_name AudioMix
extends RefCounted

const BY_SEASON := ["forest", "fire", "wind", "ice", "void"]
const CELL := 10.0


static func tension(w: World, since_battle: float) -> float:
	var t := 0.0
	if w.wars_of(w.player) > 0:
		t += 0.45
	if since_battle < 6.0:
		t += 0.5
	if not w.threats.camps.is_empty():
		t += 0.25
	if w.galaxy.clash_at(0, w.day).size() > 0:
		t += 0.2
	return clampf(t, 0.0, 1.0)


static func ambience(d: AudioDirector, level: String) -> void:
	var goal := {}
	for kind: String in SynthKit.AMBIENCE:
		goal[kind] = 0.0
	var hud := d.get_tree().get_first_node_in_group("hud")
	if hud != null and hud.get("title") != null and hud.title.visible:
		goal["forest"] = 0.5
	elif level != "earth":
		goal["space"] = 0.8
	else:
		_earth(d, goal)
	d.amb_level = goal


static func _earth(d: AudioDirector, goal: Dictionary) -> void:
	var w := d.world
	var cam := d.get_tree().get_first_node_in_group("map_camera") as Camera2D
	if cam == null:
		return
	var center := cam.position / CELL
	var zoom := cam.zoom.x
	var counts := [0, 0, 0, 0, 0]
	var total := 0
	for dy in range(-8, 9, 4):
		for dx in range(-12, 13, 4):
			var c := Vector2i(center) + Vector2i(dx, dy)
			if w.inside(c.x, c.y):
				var ci := w.idx(c.x, c.y)
				counts[4 if w.season[ci] == World.VOID else Biomes.mood(Biomes.of(w, ci))] += 1
				total += 1
	for k in 5:
		goal[BY_SEASON[k]] = 0.65 * float(counts[k]) / maxf(1.0, total)
	var near := 0
	for p in w.peoples:
		for st in p.settlements:
			if Vector2(st.pos).distance_to(center) < 10.0:
				near += 1
	goal["city"] = clampf(near * 0.2, 0.0, 0.8) * clampf((zoom - 1.0) / 1.5, 0.0, 1.0)
	for s in w.weather.storms:
		var dist := Vector2(s["pos"]).distance_to(center)
		goal["rain"] = maxf(goal["rain"], clampf(1.0 - dist / 25.0, 0.0, 1.0) * 0.8)
	if d.clock - d.battle_at < 5.0:
		goal["battle"] = 0.6


static func fade(d: AudioDirector, delta: float) -> void:
	if not Global.sound_on:
		for p: AudioStreamPlayer in d.ambience.values():
			p.stop()
		return
	for kind: String in d.amb_level:
		var target := float(d.amb_level[kind])
		var p: AudioStreamPlayer = d.ambience.get(kind, null)
		if p == null:
			if target < 0.05:
				continue
			p = AudioStreamPlayer.new()
			p.bus = "Ambience"
			p.stream = SynthKit.ambience(kind)
			p.volume_db = -60.0
			d.add_child(p)
			d.ambience[kind] = p
		var now := db_to_linear(p.volume_db - AudioDirector.AMB_DB)
		var next := move_toward(now, target, delta * 0.4)
		p.volume_db = AudioDirector.AMB_DB + linear_to_db(maxf(next, 0.0001))
		if next > 0.01 and not p.playing:
			p.play()
		elif next <= 0.01 and p.playing:
			p.stop()
