@tool
class_name OrbitAI
extends RefCounted

const EVERY := 6
const TASTE := {
	"warlike": [7, 7, 8, 9, 6, 3],
	"merchant": [10, 11, 3, 5, 4],
	"sage": [5, 5, 6, 3, 4],
	"pious": [11, 3, 5, 8, 4],
	"cautious": [8, 6, 7, 3, 4],
}
const PLAIN := [3, 5, 4, 7, 8, 11, 6]
const PREY := [7, 8, 6, 9, 5, 13, 4]


static func think(w: World, st: OrbitStation) -> void:
	for s in 4:
		var p: People = w.peoples[s]
		if p.fallen or w.is_human(s) or not st.has(s):
			continue
		_strike(w, st, s)
		if p.gold < 600.0:
			continue
		var k := _want(p, st, s, w)
		var i := spot(w, st, s, k)
		if i < 0 and k != 2:
			k = 2
			i = spot(w, st, s, k)
		if i >= 0:
			st.place(w, s, k, i)


static func _want(p: People, st: OrbitStation, s: int, w: World) -> int:
	var info: Dictionary = st.stats[s]
	if int(info.get("e_in", 0)) < int(info.get("e_out", 0)) + 1:
		return 4
	if int(info.get("crew", 0)) < int(info.get("need", 0)) + 1:
		return 3
	if int(info.get("heat", 0)) > int(info.get("cool", 99)):
		return 13
	var list: Array = TASTE.get(Leaders.trait_of(p), PLAIN)
	return int(list[w.rng.randi() % list.size()])


static func spot(w: World, st: OrbitStation, s: int, k: int) -> int:
	for i in OrbitStation.N:
		if st.block(w, s, k, i) == "":
			return i
	return -1


static func _strike(w: World, st: OrbitStation, s: int) -> void:
	for e in 4:
		if e == s or not st.has(e) or not w.at_war(s, e):
			continue
		for k: int in PREY:
			for i in OrbitStation.N:
				if st.at(e, i) == k and st.attack_block(w, s, e, i) == "":
					st.attack(w, s, e, i)
					return
		for i in OrbitStation.N:
			if st.at(e, i) != 0 and st.attack_block(w, s, e, i) == "":
				st.attack(w, s, e, i)
				return
