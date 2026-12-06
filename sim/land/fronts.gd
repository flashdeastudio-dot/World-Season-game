@tool
class_name Fronts
extends RefCounted


static func update(w: World) -> void:
	var wx := w.weather
	if w.day >= wx.next_front and wx.fronts.size() < Balance.FRONT_MAX:
		wx.next_front = w.day + w.rng.randi_range(Balance.FRONT_GAP_MIN, Balance.FRONT_GAP_MAX)
		_spawn(w)
	var drift := wx.wind() * Balance.FRONT_SPEED
	for k in range(wx.fronts.size() - 1, -1, -1):
		var f: Dictionary = wx.fronts[k]
		f["pos"] = Vector2(f["pos"]) + drift + Vector2(f["vel"])
		f["ttl"] = int(f["ttl"]) - 1
		var pos: Vector2 = f["pos"]
		var r := float(f["r"])
		if int(f["ttl"]) <= 0 or pos.x < -r * 1.5 or pos.y < -r * 1.5 or pos.x > World.W + r * 1.5 or pos.y > World.H + r * 1.5:
			wx.fronts.remove_at(k)
			continue
		if f["k"] == "thunder" and w.rng.randf() < Balance.FRONT_BOLT:
			_bolt(w, f)


static func _spawn(w: World) -> void:
	var wx := w.weather
	var thunder := w.rng.randf() < 0.4
	var r := w.rng.randf_range(Balance.FRONT_R_MIN, Balance.FRONT_R_MAX)
	var back := -wx.wind().normalized() if wx.wind().length() > 0.01 else Vector2.LEFT
	var centre := Vector2(World.W, World.H) * 0.5
	var pos := centre + back * Vector2(World.W, World.H).length() * 0.45 + back.orthogonal() * w.rng.randf_range(-30.0, 30.0)
	var ttl := w.rng.randi_range(Balance.FRONT_DAYS_MIN, Balance.FRONT_DAYS_MAX)
	var vel := -back * w.rng.randf_range(0.08, 0.18)
	wx.fronts.append({"pos": pos, "r": r, "k": "thunder" if thunder else "rain", "ttl": ttl, "max": ttl, "vel": vel, "ang": w.rng.randf() * PI})
	if thunder and w.day > Balance.STORM_START_DAY:
		w.announce("Грозовой фронт идёт на мир: ливни и молнии")


static func _bolt(w: World, f: Dictionary) -> void:
	var at := Vector2(f["pos"]) + Vector2.from_angle(w.rng.randf() * TAU) * sqrt(w.rng.randf()) * float(f["r"]) * 0.8
	var cell := Vector2i(at.floor())
	if not w.inside(cell.x, cell.y):
		return
	w.fx_add("bolt", at, 8, World.VOID, 1.0)
	if w.terrain[w.idx(cell.x, cell.y)] != World.WATER and w.rng.randf() < Balance.FRONT_FIRE:
		Fires.ignite(w, cell, 0.5)


static func covers(w: WorldCore, at: Vector2) -> float:
	var best := 0.0
	for f in w.weather.fronts:
		var d := Vector2(f["pos"]).distance_to(at) / float(f["r"])
		if d < 1.0:
			best = maxf(best, 1.0 - d * d)
	return best
