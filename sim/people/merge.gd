@tool
class_name Merge
extends RefCounted


static func update(w: World) -> void:
	if w.day % Balance.MERGE_EVERY != 3:
		return
	for p in w.peoples:
		for st in p.settlements:
			var lv := People.level(st.pop)
			if lv > st.top or lv < st.top - 1:
				st.top = lv if lv > st.top else lv + 1
		var k := 0
		while k < p.settlements.size():
			if not _absorb_near(w, p, k):
				k += 1


static func close(a: Settlement, b: Settlement) -> bool:
	var reach := (float(Balance.CITY_HALF[a.shown()]) + float(Balance.CITY_HALF[b.shown()])) * Balance.MERGE_TOUCH
	return maxi(absi(a.pos.x - b.pos.x), absi(a.pos.y - b.pos.y)) <= maxf(Balance.MERGE_GAP, reach)


static func _absorb_near(w: World, p: People, k: int) -> bool:
	var a: Settlement = p.settlements[k]
	for j in range(k + 1, p.settlements.size()):
		var b: Settlement = p.settlements[j]
		if not close(a, b):
			continue
		var keep := a if a.pop >= b.pop else b
		var gone := b if keep == a else a
		join(keep, gone, p.pop_cap())
		w.remove_settlement(p, p.settlements.find(gone))
		if p.season == w.player:
			w.log_event("Два поселения %s срослись в один город" % World.PEOPLE_GEN[p.season])
		return true
	return false


static func join(keep: Settlement, gone: Settlement, cap: float) -> void:
	keep.pop = minf(cap, keep.pop + gone.pop)
	for id: Variant in gone.b:
		var v: Variant = gone.b[id]
		if v is int:
			keep.b[id] = maxi(int(keep.b.get(id, 0)), v)
		elif v is float:
			keep.b[id] = maxf(float(keep.b.get(id, 0.0)), v)
	keep.dmg = maxf(keep.dmg, gone.dmg)
	keep.top = maxi(keep.top, gone.top)
