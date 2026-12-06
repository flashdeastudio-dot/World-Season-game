@tool
class_name SeasonAI
extends RefCounted

const SIDES := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]


static func think(w: World, s: int) -> void:
	var me: People = w.peoples[s]
	if me.settlements.is_empty():
		return
	_siege(w, me)
	if w.cooldowns[s] <= 0:
		var at := _target(w, s)
		if at.x >= 0.0 and _worth(w, s, at):
			w.use_ability(s, at)


static func assault_mode(w: World) -> bool:
	var frac := w.void_spread.core_hp / w.void_spread.max_hp
	return w.void_spread.core_hp > 0.0 and (w.truce or frac < 0.5 or w.share(World.VOID) > 0.22)


static func _siege(w: World, me: People) -> void:
	if not assault_mode(w) or (w.day + me.season * 13) % 48 != 0 or me.armies.is_empty():
		return
	var core := Vector2(w.void_spread.core) + Vector2(0.5, 0.5)
	var best: Army = null
	for a in me.armies:
		if a.target == Command.NO_TARGET and a.size > (30.0 if best == null else best.size):
			best = a
	if best != null:
		best.dest = core + SIDES[me.season] * 2.0
		best.ctrl = true


static func _target(w: World, s: int) -> Vector2:
	var me: People = w.peoples[s]
	var core := Vector2(w.void_spread.core) + Vector2(0.5, 0.5)
	if assault_mode(w) and Borders.reach(w, s, core, Balance.ABILITY_REACH):
		return core
	for p in w.peoples:
		if p == me:
			continue
		for a in p.armies:
			var target: Vector2i = a.target
			if w.owner_of(target) == me and Vector2(a.pos).distance_to(Vector2(target)) < 15.0:
				return a.pos
	for cr in w.void_spread.creatures:
		var ct: Vector2i = cr["target"]
		if w.owner_of(ct) == me and Vector2(cr["pos"]).distance_to(Vector2(ct)) < 12.0:
			return cr["pos"]
	for a in me.armies:
		if a.wait > 0:
			return a.pos
	for st in me.settlements:
		var v: Variant = w.find_nearby(st.pos, 6, World.VOID, false)
		if v != null:
			return v
	var st2: Settlement = me.settlements[w.rng.randi() % me.settlements.size()]
	var p2: Vector2i = st2.pos
	if w.wars_of(s) > 0:
		var enemy: Variant = w.nearest_enemy_settlement(s, Vector2(p2), Balance.ABILITY_REACH)
		if enemy != null:
			return Vector2(enemy) + Vector2(0.5, 0.5)
	return Vector2(p2) + Vector2(0.5, 0.5)


static func _worth(w: World, s: int, c: Vector2) -> bool:
	var me: People = w.peoples[s]
	var r := Balance.ABILITY_RADIUS
	var core := Vector2(w.void_spread.core) + Vector2(0.5, 0.5)
	if assault_mode(w) and c.distance_to(core) <= Balance.CORE_REACH:
		return true
	var own := 0
	var enemy := 0
	for e in w.settlements_near(c, r):
		if e["people"] == me:
			own += 1
		elif w.at_war(s, e["people"].season):
			enemy += 1
	var enemy_armies := 0
	var own_waiting := false
	for e in w.armies_near(c, r):
		if e["people"] == me:
			own_waiting = own_waiting or int(e["army"]["wait"]) > 0
		else:
			enemy_armies += 1
	var creatures_near := w.void_spread.nearest_creature(c, r) != null
	var voids := 0
	for i in w.cells_in(c, r):
		if w.season[i] == World.VOID:
			voids += 1
	match s:
		World.SPRING:
			return own >= 2 or creatures_near
		World.SUMMER:
			return enemy >= 1 or creatures_near
		World.AUTUMN:
			return voids > 25 or enemy_armies >= 1 or creatures_near
	return own_waiting or enemy_armies >= 1 or creatures_near
