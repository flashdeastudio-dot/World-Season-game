@tool
class_name TechLayout
extends RefCounted

const SUBS := 2
const COLORS := [Color("7ed957"), Color("e0a060"), Color("ffd25e"), Color("c9b8ff"), Color("5fc8ff"), Color("ff7a8a"), Color("f4f6ff"), Color("ff8a3d")]


static func solve() -> Dictionary:
	var lanes := TechBranches.NAMES.size()
	var col_of := {}
	var grid := {}
	var ids: Array = TechTree.TECHS.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return TechTree.TECHS[a][2] < TechTree.TECHS[b][2])
	for id: String in ids:
		var e := int(TechTree.TECHS[id][1])
		var inner := false
		for r: String in TechTree.TECHS[id][3]:
			inner = inner or (int(TechTree.TECHS[r][1]) == e and TechBranches.of(r) == TechBranches.of(id))
		col_of[id] = e * SUBS + (1 if inner else 0)
		var key := Vector2i(TechBranches.of(id), int(col_of[id]))
		if not grid.has(key):
			grid[key] = []
		grid[key].append(id)
	var rows := []
	rows.resize(lanes)
	rows.fill(1)
	for key: Vector2i in grid:
		rows[key.x] = maxi(rows[key.x], grid[key].size())
	var base := []
	var at := 0
	for b in lanes:
		base.append(at)
		at += int(rows[b])
	var slot := {}
	for c in Balance.ERA_NAMES.size() * SUBS:
		for b in lanes:
			var key := Vector2i(b, c)
			if not grid.has(key):
				continue
			var col: Array = grid[key]
			col.sort_custom(func(x: String, y: String) -> bool: return _want(x, slot) < _want(y, slot))
			for k in col.size():
				slot[col[k]] = float(int(base[b]) + k)
	var lane_rows := []
	for b in lanes:
		lane_rows.append([int(base[b]), int(rows[b])])
	return {"slot": slot, "col": col_of, "lanes": lane_rows, "rows": at}


static func _want(id: String, slot: Dictionary) -> float:
	var sum := 0.0
	var n := 0
	for r: String in TechTree.TECHS[id][3]:
		if TechBranches.of(r) == TechBranches.of(id) and slot.has(r):
			sum += float(slot[r])
			n += 1
	return sum / n if n > 0 else 99.0 + float(TechTree.TECHS[id][2]) * 0.0001
