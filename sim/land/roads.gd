@tool
class_name Roads
extends RefCounted

const MARGIN := 8
const STEPS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]

static var cache := {}
static var land := PackedInt32Array()
static var land_key := ""


static func _key(w: WorldCore, a: Vector2i, b: Vector2i) -> String:
	var lo := a if a.x < b.x or (a.x == b.x and a.y <= b.y) else b
	var hi := b if lo == a else a
	var sum := 0
	for i: int in w.plus.bridges:
		sum += i
	return "%d,%d|%d,%d|%d" % [lo.x, lo.y, hi.x, hi.y, sum]


static func cells(w: WorldCore, a: Vector2i, b: Vector2i) -> PackedInt32Array:
	var key := _key(w, a, b)
	if cache.has(key):
		var hit: PackedInt32Array = cache[key]
		if hit.is_empty() or hit[0] == w.idx(a.x, a.y):
			return hit
		var back := hit.duplicate()
		back.reverse()
		return back
	if cache.size() > 2000:
		cache.clear()
	var out := _search(w, a, b)
	cache[key] = out
	return out


static func linked(w: WorldCore, a: Vector2i, b: Vector2i) -> bool:
	return a == b or not cells(w, a, b).is_empty()


static func same_land(w: WorldCore, a: Vector2i, b: Vector2i) -> bool:
	var key := "%d|%s" % [w.plus.bridges.size(), _key(w, Vector2i.ZERO, Vector2i.ZERO)]
	if key != land_key or land.size() != WorldCore.W * WorldCore.H:
		land_key = key
		_label(w)
	var la := land[w.idx(a.x, a.y)]
	return la >= 0 and la == land[w.idx(b.x, b.y)]


static func apart(w: WorldCore, a: Vector2i, b: Vector2i) -> bool:
	same_land(w, a, b)
	var la := land[w.idx(a.x, a.y)]
	var lb := land[w.idx(b.x, b.y)]
	return la >= 0 and lb >= 0 and la != lb


static func _label(w: WorldCore) -> void:
	if Native.on():
		land = Native.run("label_land", [w.terrain, Native.keys(w.plus.bridges), WorldCore.W, WorldCore.H, WorldCore.LAND])
		return
	var wide := WorldCore.W
	var n := wide * WorldCore.H
	var open := PackedByteArray()
	open.resize(n)
	var ter := w.terrain
	for i in n:
		if ter[i] == WorldCore.LAND:
			open[i] = 1
	for i: int in w.plus.bridges:
		if i >= 0 and i < n:
			open[i] = 1
	land.resize(n)
	land.fill(-1)
	var stack := PackedInt32Array()
	stack.resize(n)
	var mark := 0
	for i in n:
		if land[i] >= 0 or open[i] == 0:
			continue
		land[i] = mark
		stack[0] = i
		var top := 1
		while top > 0:
			top -= 1
			var cur := stack[top]
			var x := cur % wide
			var left := x > 0
			var right := x < wide - 1
			var up := cur >= wide
			var down := cur < n - wide
			if left and land[cur - 1] < 0 and open[cur - 1] == 1:
				land[cur - 1] = mark
				stack[top] = cur - 1
				top += 1
			if right and land[cur + 1] < 0 and open[cur + 1] == 1:
				land[cur + 1] = mark
				stack[top] = cur + 1
				top += 1
			if up and land[cur - wide] < 0 and open[cur - wide] == 1:
				land[cur - wide] = mark
				stack[top] = cur - wide
				top += 1
			if down and land[cur + wide] < 0 and open[cur + wide] == 1:
				land[cur + wide] = mark
				stack[top] = cur + wide
				top += 1
			if up and left and land[cur - wide - 1] < 0 and open[cur - wide - 1] == 1:
				land[cur - wide - 1] = mark
				stack[top] = cur - wide - 1
				top += 1
			if up and right and land[cur - wide + 1] < 0 and open[cur - wide + 1] == 1:
				land[cur - wide + 1] = mark
				stack[top] = cur - wide + 1
				top += 1
			if down and left and land[cur + wide - 1] < 0 and open[cur + wide - 1] == 1:
				land[cur + wide - 1] = mark
				stack[top] = cur + wide - 1
				top += 1
			if down and right and land[cur + wide + 1] < 0 and open[cur + wide + 1] == 1:
				land[cur + wide + 1] = mark
				stack[top] = cur + wide + 1
				top += 1
		mark += 1


static func _open(w: WorldCore, i: int) -> bool:
	return w.terrain[i] == WorldCore.LAND or w.plus.bridges.has(i)


static func _search(w: WorldCore, a: Vector2i, b: Vector2i) -> PackedInt32Array:
	if Native.on():
		return Native.run(
			"road_search",
			[
				w.terrain,
				w.height,
				Native.keys(w.plus.bridges),
				WorldCore.W,
				WorldCore.H,
				a,
				b,
				MARGIN,
				PackedInt32Array([WorldCore.LAND, WorldCore.MOUNTAIN]),
				Balance.ROAD_SLOPE,
				Balance.ROAD_MOUNTAIN
			]
		)
	var lo := Vector2i(mini(a.x, b.x) - MARGIN, mini(a.y, b.y) - MARGIN).clamp(Vector2i.ZERO, Vector2i(WorldCore.W - 1, WorldCore.H - 1))
	var hi := Vector2i(maxi(a.x, b.x) + MARGIN, maxi(a.y, b.y) + MARGIN).clamp(Vector2i.ZERO, Vector2i(WorldCore.W - 1, WorldCore.H - 1))
	var bw := hi.x - lo.x + 1
	var n := bw * (hi.y - lo.y + 1)
	var came := PackedInt32Array()
	came.resize(n)
	came.fill(-1)
	var cost := PackedInt32Array()
	cost.resize(n)
	cost.fill(1 << 30)
	var start := (a.y - lo.y) * bw + (a.x - lo.x)
	var goal := (b.y - lo.y) * bw + (b.x - lo.x)
	came[start] = start
	cost[start] = 0
	var heap := PackedInt32Array([0, start])
	while not heap.is_empty():
		var top := _pop(heap)
		var cur := top.y
		if top.x > cost[cur]:
			continue
		if cur == goal:
			break
		var cx := cur % bw
		var cy := cur / bw
		var hc := w.height[w.idx(cx + lo.x, cy + lo.y)]
		for d: Vector2i in STEPS:
			var nx := cx + d.x
			var ny := cy + d.y
			if nx < 0 or ny < 0 or nx >= bw or ny > hi.y - lo.y:
				continue
			var j := ny * bw + nx
			var wi := w.idx(nx + lo.x, ny + lo.y)
			if j != goal and not _open(w, wi):
				continue
			var step := (14 if d.x != 0 and d.y != 0 else 10) + int(absf(w.height[wi] - hc) * Balance.ROAD_SLOPE)
			if w.terrain[wi] == WorldCore.MOUNTAIN:
				step += Balance.ROAD_MOUNTAIN
			var total := cost[cur] + step
			if total < cost[j]:
				cost[j] = total
				came[j] = cur
				_push(heap, total, j)
	var out := PackedInt32Array()
	if came[goal] < 0:
		return out
	var at := goal
	while at != start:
		out.append(w.idx(at % bw + lo.x, at / bw + lo.y))
		at = came[at]
	out.append(w.idx(a.x, a.y))
	out.reverse()
	return out


static func _push(heap: PackedInt32Array, key: int, value: int) -> void:
	heap.append(key)
	heap.append(value)
	var k := heap.size() / 2 - 1
	while k > 0:
		var up := (k - 1) / 2
		if heap[up * 2] <= heap[k * 2]:
			break
		_swap(heap, k, up)
		k = up


static func _pop(heap: PackedInt32Array) -> Vector2i:
	var out := Vector2i(heap[0], heap[1])
	var last := heap.size() / 2 - 1
	_swap(heap, 0, last)
	heap.resize(last * 2)
	var k := 0
	var size := last
	while true:
		var l := k * 2 + 1
		var r := l + 1
		var best := k
		if l < size and heap[l * 2] < heap[best * 2]:
			best = l
		if r < size and heap[r * 2] < heap[best * 2]:
			best = r
		if best == k:
			break
		_swap(heap, k, best)
		k = best
	return out


static func _swap(heap: PackedInt32Array, i: int, j: int) -> void:
	var k0 := heap[i * 2]
	var v0 := heap[i * 2 + 1]
	heap[i * 2] = heap[j * 2]
	heap[i * 2 + 1] = heap[j * 2 + 1]
	heap[j * 2] = k0
	heap[j * 2 + 1] = v0
