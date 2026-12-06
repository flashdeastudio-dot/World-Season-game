@tool
class_name Deposits
extends RefCounted

const KINDS := {
	"iron": ["Железо", 1, 12, "без него армии слабее на 25%"],
	"oil": ["Нефть", 2, 9, "без неё армии слабее и самолёты не летают"],
	"uranium": ["Уран", 3, 6, "без него нет ядерных ракет"],
}


static func generate(w: WorldCore) -> void:
	w.deposits.clear()
	for kind: String in KINDS:
		var placed := 0
		var tries := 0
		while placed < int(KINDS[kind][2]) and tries < 600:
			tries += 1
			var cell := Vector2i(w.rng.randi_range(2, WorldCore.W - 3), w.rng.randi_range(2, WorldCore.H - 3))
			var i := w.idx(cell.x, cell.y)
			if w.terrain[i] == WorldCore.WATER or w.season[i] == WorldCore.VOID or _crowded(w, cell):
				continue
			w.deposits.append({"pos": cell, "kind": kind})
			placed += 1


static func _crowded(w: WorldCore, cell: Vector2i) -> bool:
	for d in w.deposits:
		if Vector2(d["pos"]).distance_to(Vector2(cell)) < Balance.DEPOSIT_MIN_GAP:
			return true
	return false


static func owner_of(w: WorldCore, d: Dictionary) -> People:
	var at := Vector2(d["pos"])
	var best: People = null
	var best_d := Balance.DEPOSIT_RANGE + 0.01
	for p in w.peoples:
		for st in p.settlements:
			var dist := Vector2(st.pos).distance_to(at)
			if dist < best_d:
				best_d = dist
				best = p
	return best


static func update(w: WorldCore, pay: bool) -> void:
	for p in w.peoples:
		p.res = {}
	for d in w.deposits:
		var p := owner_of(w, d)
		if p != null:
			p.res[d["kind"]] = int(p.res.get(d["kind"], 0)) + 1
			if pay:
				p.gold += Balance.DEPOSIT_GOLD


static func has(p: People, kind: String) -> bool:
	return int(p.res.get(kind, 0)) > 0


static func needs(p: People, kind: String) -> bool:
	return p.era >= int(KINDS[kind][1])


static func army_mult(p: People) -> float:
	var m := 1.0
	if needs(p, "iron") and not has(p, "iron"):
		m *= Balance.MISSING_IRON
	if needs(p, "oil") and not has(p, "oil"):
		m *= Balance.MISSING_OIL
	return m * Realm.army_mult(p)


static func envy(pa: People, pb: People) -> float:
	var e := 0.0
	for kind: String in KINDS:
		if needs(pa, kind) and not has(pa, kind) and has(pb, kind):
			e += Balance.RESOURCE_ENVY
	return e


static func summary(p: People) -> String:
	var parts: PackedStringArray = []
	for kind: String in KINDS:
		parts.append("%s %d" % [KINDS[kind][0], int(p.res.get(kind, 0))])
	return ", ".join(parts)
