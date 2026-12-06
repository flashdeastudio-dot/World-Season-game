@tool
class_name Contact
extends RefCounted

const KEY := "met"
const CITY := 24.0
const ARMY := 9.0
const EVERY := 20


static func met(w: WorldCore, a: int, b: int) -> bool:
	if a == b or a < 0 or b < 0:
		return true
	return (w.choices.flags.get(KEY, []) as Array).has(mini(a, b) * 4 + maxi(a, b))


static func update(w: World) -> void:
	if w.day % EVERY != 0:
		return
	for a in 4:
		for b in range(a + 1, 4):
			if not met(w, a, b) and _near(w.peoples[a], w.peoples[b]):
				meet(w, a, b)


static func meet(w: World, a: int, b: int) -> void:
	var list: Array = w.choices.flags.get(KEY, [])
	list.append(mini(a, b) * 4 + maxi(a, b))
	w.choices.flags[KEY] = list
	if a == w.player or b == w.player:
		var other := b if a == w.player else a
		w.announce("Мы встретили новый народ: %s" % World.PEOPLE[other])


static func _near(pa: People, pb: People) -> bool:
	for sa in pa.settlements:
		for sb in pb.settlements:
			if Vector2(sa.pos).distance_to(Vector2(sb.pos)) < CITY:
				return true
	for a in pa.armies:
		for sb in pb.settlements:
			if a.pos.distance_to(Vector2(sb.pos)) < ARMY:
				return true
	for b in pb.armies:
		for sa in pa.settlements:
			if b.pos.distance_to(Vector2(sa.pos)) < ARMY:
				return true
	return false
