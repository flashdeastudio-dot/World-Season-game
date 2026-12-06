@tool
class_name Smooth
extends RefCounted

const KEY := "_vis"
const SNAP := 6.0
const RATE := 9.0


static func pos(d: Dictionary, dt: float) -> Vector2:
	var target: Vector2 = d["pos"]
	var v := follow(d.get(KEY, target), target, dt)
	d[KEY] = v
	return v


static func army(a: Army, dt: float) -> Vector2:
	a.vis = follow(a.pos if is_nan(a.vis.x) else a.vis, a.pos, dt)
	return a.vis


static func follow(v: Vector2, target: Vector2, dt: float) -> Vector2:
	if v.distance_to(target) > SNAP:
		return target
	return v.lerp(target, 1.0 - exp(-dt * RATE))
