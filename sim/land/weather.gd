@tool
class_name Weather
extends RefCounted

const STORMS := {
	"hurricane": [0.36, 6.5, 230, 1.0, "Ураган поднялся у края мира"],
	"typhoon": [0.28, 10.0, 330, 1.6, "Тайфун идёт на мир! Сила стихии в его глазу рассеет его."],
	"cyclone": [0.22, 13.0, 380, 0.7, "Огромный циклон закрывает небо: дожди и ветер на много дней"],
}

var wind_angle := 0.0
var wind_power := 0.5
var storms: Array[Dictionary] = []
var meteors: Array[Dictionary] = []
var next_storm := Balance.STORM_START_DAY
var next_meteor := Balance.METEOR_START_DAY
var next_quake := Balance.QUAKE_START_DAY
var quakes: Array[Dictionary] = []
var waves: Array[Dictionary] = []
var fronts: Array[Dictionary] = []
var next_front := Balance.FRONT_START_DAY


func wind() -> Vector2:
	return Vector2.from_angle(wind_angle) * wind_power


func update(w: World) -> void:
	wind_angle = wrapf(wind_angle + w.rng.randf_range(-0.04, 0.04), -PI, PI)
	wind_power = clampf(wind_power + w.rng.randf_range(-0.02, 0.02), 0.2, 1.0)

	if not w.awake():
		next_storm = maxi(next_storm, w.day + 30)
		next_meteor = maxi(next_meteor, w.day + 30)
	if w.day >= next_storm:
		next_storm = w.day + w.rng.randi_range(Balance.STORM_GAP_MIN, Balance.STORM_GAP_MAX)
		var roll := w.rng.randf()
		spawn_storm(w, "typhoon" if roll < 0.3 else ("cyclone" if roll < 0.55 else "hurricane"))
	if w.day >= next_meteor:
		next_meteor = w.day + w.rng.randi_range(Balance.METEOR_GAP_MIN, Balance.METEOR_GAP_MAX)
		if w.rng.randf() < 0.2:
			spawn_meteor(w, _random_spot(w), Balance.METEOR_BIG)
			w.announce("Гигантский метеорит летит к земле!")
		else:
			var at := _random_spot(w)
			var n := w.rng.randi_range(3, 6)
			for k in n:
				spawn_meteor(w, at + Vector2(w.rng.randf_range(-10, 10), w.rng.randf_range(-7, 7)), w.rng.randf_range(1.2, 2.2))
			w.announce("Звездопад: %d метеоров падают на мир" % n)

	_update_storms(w)
	_update_meteors(w)
	Disasters.update(w)
	Fronts.update(w)


func _random_spot(w: World) -> Vector2:
	return Vector2(w.rng.randf_range(8, World.W - 8), w.rng.randf_range(6, World.H - 6))


func spawn_storm(w: World, kind: String) -> void:
	var side := w.rng.randi() % 4
	var pos := Vector2.ZERO
	match side:
		0:
			pos = Vector2(-4, w.rng.randf_range(8, World.H - 8))
		1:
			pos = Vector2(World.W + 4, w.rng.randf_range(8, World.H - 8))
		2:
			pos = Vector2(w.rng.randf_range(10, World.W - 10), -4)
		_:
			pos = Vector2(w.rng.randf_range(10, World.W - 10), World.H + 4)
	var center := Vector2(World.W, World.H) * 0.5 + Vector2(w.rng.randf_range(-25, 25), w.rng.randf_range(-12, 12))
	var cfg: Array = STORMS[kind]
	var vel := (center - pos).normalized() * float(cfg[0])
	var ttl := int(cfg[2])
	storms.append({"pos": pos, "vel": vel, "radius": float(cfg[1]), "ttl": ttl, "max": ttl, "kind": kind, "spin": 1.0 if w.rng.randf() < 0.5 else -1.0})
	w.announce(String(cfg[4]))


func _update_storms(w: World) -> void:
	for k in range(storms.size() - 1, -1, -1):
		var st: Dictionary = storms[k]
		var ttl: int = st["ttl"]
		var pos: Vector2 = st["pos"]
		var vel: Vector2 = st["vel"]
		var r: float = st["radius"]
		if ttl <= 0 or pos.x < -15 or pos.y < -15 or pos.x > World.W + 15 or pos.y > World.H + 15:
			storms.remove_at(k)
			continue
		st["ttl"] = ttl - 1
		vel = vel.rotated(0.003 * float(st["spin"]))
		st["vel"] = vel
		st["pos"] = pos + vel + wind() * 0.08
		if w.day % 2 != 0:
			continue
		var force := float(STORMS.get(st["kind"], STORMS["hurricane"])[3])
		Disasters.storm_harm(w, pos, r, force)
		for t in 30:
			var c := Vector2i((pos + Vector2.from_angle(w.rng.randf() * TAU) * sqrt(w.rng.randf()) * r).floor())
			if w.inside(c.x, c.y):
				var i := w.idx(c.x, c.y)
				if w.season[i] != World.VOID:
					w.set_strength(i, w.strength[i] * (1.0 - 0.12 * force))
		for e in w.settlements_near(pos, r):
			var s: Settlement = e["st"]
			s.pop = maxf(1.0, s.pop * (1.0 - 0.006 * force))
			var p: People = e["people"]
			p.grief = maxf(p.grief, 4.0 * force)
		for e in w.armies_near(pos, r):
			var a: Army = e["army"]
			a.size = a.size * (1.0 - 0.01 * force)
		for p in w.peoples:
			for i in range(p.planes.size() - 1, -1, -1):
				var pp: Vector2 = p.planes[i]["pos"]
				if pp.distance_to(pos) < r and w.rng.randf() < 0.15 * force:
					w.fx_add("boom", pp, 10, p.season, 1.5)
					p.planes.remove_at(i)


func dissipate_near(w: World, c: Vector2, r: float) -> void:
	for st in storms:
		var pos: Vector2 = st["pos"]
		if pos.distance_to(c) <= r + float(st["radius"]) * 0.5:
			var ttl: int = st["ttl"]
			if ttl > 12:
				st["ttl"] = 12
				w.announce("Сила стихии рассеяла бурю!")


func spawn_meteor(w: World, target: Vector2, size: float) -> void:
	target.x = clampf(target.x, 2, World.W - 3)
	target.y = clampf(target.y, 2, World.H - 3)
	var fall := 16 if size >= Balance.METEOR_BIG else 12
	meteors.append({"target": target, "t": 0, "fall": fall + w.rng.randi_range(0, 6), "size": size})


func _update_meteors(w: World) -> void:
	for k in range(meteors.size() - 1, -1, -1):
		var m: Dictionary = meteors[k]
		var t: int = m["t"]
		var fall: int = m["fall"]
		if t < fall:
			m["t"] = t + 1
			continue
		_impact(w, m["target"], m["size"])
		meteors.remove_at(k)


func _impact(w: World, at: Vector2, size: float) -> void:
	var big := size >= Balance.METEOR_BIG
	var cell := Vector2i(at.floor())
	if w.terrain[w.idx(cell.x, cell.y)] == World.WATER:
		Disasters.sea_wave(w, at, clampf(size / 2.5, 0.6, 1.8))
		w.fx_add("splash", at, 20, World.VOID, size * 2.5)
		w.announce("Метеорит рухнул в море: идёт цунами!")
		return
	for i in w.cells_in(at, size * 1.2):
		if w.season[i] != World.VOID and w.terrain[i] != World.WATER:
			w.set_strength(i, 0.0)
	for e in w.settlements_near(at, size * 1.6):
		var s: Settlement = e["st"]
		s.pop = maxf(1.0, s.pop * (0.35 if big else 0.75))
		var p: People = e["people"]
		p.grief = maxf(p.grief, 15.0 if big else 6.0)
		if p.season == w.player:
			w.log_event("Метеорит ударил по вашему поселению!")
	for e in w.armies_near(at, size * 1.3):
		var a: Army = e["army"]
		a.size = 0.0
	w.void_spread.kill_near(w, at, size * 1.5)
	var core := Vector2(w.void_spread.core) + Vector2(0.5, 0.5)
	if at.distance_to(core) < 5.0 + size:
		w.void_spread.damage_core(w, 120.0 * size)
		w.announce("Метеорит ударил прямо в Сердце Безвременья!")
	elif big and w.rng.randf() < 0.5:
		w.void_spread.open_rift(w, at)
		w.announce("Гигантский метеорит пробил разлом в Безвременье!")
	w.fx_add("impact", at, 26 if big else 16, World.VOID, size * (2.2 if big else 1.6))
	Blast.strike(w, "impact", at, size * 1.6)


func to_dict() -> Dictionary:
	return {
		"wind_angle": wind_angle,
		"wind_power": wind_power,
		"storms": storms,
		"meteors": meteors,
		"next_storm": next_storm,
		"next_meteor": next_meteor,
		"next_quake": next_quake,
		"quakes": quakes,
		"waves": waves,
		"fronts": fronts,
		"next_front": next_front,
	}


func from_dict(d: Dictionary) -> void:
	wind_angle = d["wind_angle"]
	wind_power = d["wind_power"]
	storms.assign(d["storms"])
	meteors.assign(d["meteors"])
	next_storm = d["next_storm"]
	next_meteor = d["next_meteor"]
	next_quake = int(d.get("next_quake", Balance.QUAKE_START_DAY))
	quakes.assign(d.get("quakes", []))
	waves.assign(d.get("waves", []))
	fronts.assign(d.get("fronts", []))
	next_front = int(d.get("next_front", Balance.FRONT_START_DAY))
