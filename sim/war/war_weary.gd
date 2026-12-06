@tool
class_name WarWeary
extends RefCounted

const PER_WAR := 0.08
const CALM := 0.25
const LOST_CITY := 8.0
const WON_CITY := 2.0
const HAPPY := 0.4
const REVOLT := 55.0
const REVOLT_HAPPY := 30.0
const MIN_WAR := 60
const MEMORY := Calendar.YEAR * 10
const PEACE_LOCK := MEMORY


static func update(w: World, p: People) -> void:
	var wars := w.wars_of(p.season)
	if wars > 0:
		p.weary = minf(100.0, p.weary + PER_WAR * wars)
	else:
		p.weary = maxf(0.0, p.weary - CALM)
	var calm := w.day - int(w.choices.flags.get("revolt_%d" % p.season, -MEMORY)) >= MEMORY
	if calm and (w.day + p.season * 5) % 20 == 0 and wars > 0 and p.weary > REVOLT and p.happiness < REVOLT_HAPPY and p.settlements.size() > 2:
		_revolt(w, p)


static func on_capture(_w: WorldCore, att: People, defender: People) -> void:
	defender.weary = minf(100.0, defender.weary + LOST_CITY)
	att.weary = maxf(0.0, att.weary - WON_CITY)


static func peace_block(w: WorldCore, a: int, b: int) -> String:
	var days := w.day - w.war_since[w.pair(a, b)]
	return "" if days >= MIN_WAR else "война идёт %d дн., мир можно через %d" % [days, MIN_WAR - days]


static func war_block(w: WorldCore, a: int, b: int) -> String:
	var left := w.ally_until[w.pair(a, b)] - w.day
	return "" if left <= 0 else "мир ещё %d дн." % left


static func made_peace(w: WorldCore, a: int, b: int) -> void:
	var k: int = w.pair(a, b)
	w.ally_until[k] = maxi(w.ally_until[k], w.day + PEACE_LOCK)


static func _revolt(w: World, p: People) -> void:
	var foe: People = null
	for o in w.peoples:
		if o != p and w.at_war(p.season, o.season) and not o.settlements.is_empty() and (foe == null or o.settlements.size() > foe.settlements.size()):
			foe = o
	if foe == null:
		return
	var cap := p.capital_index()
	var pick := -1
	var best := 1e9
	for k in p.settlements.size():
		if k == cap:
			continue
		var d: Variant = w.nearest_enemy_settlement(p.season, Vector2(p.settlements[k].pos), 999.0)
		var dist := Vector2(d).distance_to(Vector2(p.settlements[k].pos)) if d != null else 999.0
		if dist < best:
			best = dist
			pick = k
	if pick < 0:
		return
	var name: String = World.PEOPLE_GEN[p.season]
	w.transfer_settlement(p, pick, foe)
	w.choices.flags["revolt_%d" % p.season] = w.day
	p.weary = maxf(0.0, p.weary - 20.0)
	w.announce("Восстание! Город %s устал от проигранной войны и перешёл к %s" % [name, World.PEOPLE_DAT[foe.season]])
