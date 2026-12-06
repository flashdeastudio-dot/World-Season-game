@tool
class_name RoadNet
extends RefCounted

const CELL := 10.0
const SMOOTH := 2
const REACH := 26.0

static var budget := 8
static var cache := {}
static var nets := {}


static func route(w: World, a: Vector2i, b: Vector2i) -> PackedVector2Array:
	var key := Roads._key(w, a, b) + ("" if a.x < b.x or (a.x == b.x and a.y <= b.y) else "r")
	if cache.has(key):
		return cache[key]
	if budget <= 0:
		return PackedVector2Array()
	budget -= 1
	if cache.size() > 800:
		cache.clear()
	var pts := PackedVector2Array()
	for i in Roads.cells(w, a, b):
		pts.append((Vector2(i % World.W, i / World.W) + Vector2(0.5, 0.5)) * CELL)
	pts = _smooth(pts)
	cache[key] = pts
	return pts


static func edges(w: World, p: People) -> Array:
	var sig := str(p.season)
	for st in p.settlements:
		sig += ";%d,%d" % [st.pos.x, st.pos.y]
	if nets.get(p.season, [""])[0] == sig:
		return nets[p.season][1]
	var n := p.settlements.size()
	var out: Array = []
	var inside := {0: true} if n > 0 else {}
	while inside.size() < n:
		var best := [-1, -1, 1e9]
		for i: int in inside:
			for j in n:
				if inside.has(j):
					continue
				var d := Vector2(p.settlements[i].pos).distance_to(Vector2(p.settlements[j].pos))
				if d < float(best[2]):
					best = [i, j, d]
		inside[best[1]] = true
		if float(best[2]) <= REACH and Roads.linked(w, p.settlements[best[0]].pos, p.settlements[best[1]].pos):
			out.append([p.settlements[best[0]].pos, p.settlements[best[1]].pos])
	nets[p.season] = [sig, out]
	return out


static func at(pts: PackedVector2Array, t: float) -> Array:
	if pts.size() < 2:
		return [Vector2.ZERO, Vector2.RIGHT]
	var total := 0.0
	for k in range(1, pts.size()):
		total += pts[k - 1].distance_to(pts[k])
	var want := clampf(t, 0.0, 1.0) * total
	for k in range(1, pts.size()):
		var seg := pts[k - 1].distance_to(pts[k])
		if want <= seg or k == pts.size() - 1:
			return [pts[k - 1].lerp(pts[k], clampf(want / maxf(seg, 0.001), 0.0, 1.0)), (pts[k] - pts[k - 1]).normalized()]
		want -= seg
	return [pts[pts.size() - 1], Vector2.RIGHT]


static func _smooth(pts: PackedVector2Array) -> PackedVector2Array:
	var cur := pts
	for s in SMOOTH:
		if cur.size() < 3:
			return cur
		var nxt := PackedVector2Array([cur[0]])
		for k in cur.size() - 1:
			nxt.append(cur[k].lerp(cur[k + 1], 0.25))
			nxt.append(cur[k].lerp(cur[k + 1], 0.75))
		nxt.append(cur[cur.size() - 1])
		cur = nxt
	return cur
