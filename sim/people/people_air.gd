@tool
class_name PeopleAir
extends RefCounted


static func update(w: World, p: People) -> void:
	_launch_planes(w, p)
	_update_planes(w, p)
	_update_ships(w, p)


static func _launch_planes(w: World, p: People) -> void:
	if p.era < 3 or not Deposits.has(p, "oil"):
		return
	for st in p.settlements:
		var cd: int = st.cd
		if cd > 0:
			st.cd = cd - 1
			continue
		if not p.has_airfield(st) or p.planes.size() >= 6:
			continue
		var pos: Vector2i = st.pos
		var home := Vector2(pos) + Vector2(0.5, 0.5)
		var prey: Variant = w.void_spread.nearest_creature(home, 40.0)
		if prey != null:
			p.planes.append({"pos": home, "dest": prey, "mode": "hunt", "target": Vector2i(-1, -1), "home": home})
			st.cd = Balance.PLANE_COOLDOWN
			continue
		if w.truce:
			continue
		var target: Variant = w.nearest_enemy_settlement(p.season, home, 70.0)
		if target != null:
			var tv: Vector2i = target
			p.planes.append({"pos": home, "dest": Vector2(tv) + Vector2(0.5, 0.5), "mode": "bomb", "target": tv, "home": home})
			st.cd = Balance.PLANE_COOLDOWN


static func _update_planes(w: World, p: People) -> void:
	for i in range(p.planes.size() - 1, -1, -1):
		var pl: Dictionary = p.planes[i]
		var pos: Vector2 = pl["pos"]
		var dest: Vector2 = pl["dest"]
		var mode: String = pl["mode"]
		if mode == "bomb" and _shot_down(w, p, pos):
			p.planes.remove_at(i)
			continue
		pos = pos.move_toward(dest, Balance.PLANE_SPEED)
		pl["pos"] = pos
		if pos.distance_to(dest) > 0.5:
			continue
		if mode == "back":
			p.planes.remove_at(i)
			continue
		if mode == "hunt":
			w.void_spread.kill_near(w, dest, 3.0)
		else:
			var target: Vector2i = pl["target"]
			var victim := w.owner_of(target)
			if victim != null and w.at_war(p.season, victim.season):
				var st := w.settlement_at(target)
				if st != null:
					st.pop = maxf(1.0, st.pop * 0.8)
					victim.grief = maxf(victim.grief, 6.0)
		w.fx_add("bomb", dest, 14, p.season, 2.5)
		Blast.strike(w, "bomb", dest, 2.5)
		pl["mode"] = "back"
		pl["dest"] = pl.get("home", dest)


static func _shot_down(w: World, p: People, plane_pos: Vector2) -> bool:
	for o in w.peoples:
		if not w.at_war(p.season, o.season):
			continue
		for st in o.settlements:
			if not o.has_aa(st):
				continue
			var spos: Vector2i = st.pos
			var c := Vector2(spos) + Vector2(0.5, 0.5)
			if c.distance_to(plane_pos) <= Balance.AA_RANGE and w.rng.randf() < Balance.AA_HIT:
				w.fx_add("shot", c, 6, o.season, 0.0, plane_pos)
				w.fx_add("boom", plane_pos, 8, p.season, 1.5)
				return true
		for a in o.armies:
			if a.kind in Balance.FIELD_AA and a.pos.distance_to(plane_pos) <= Balance.FIELD_AA_RANGE and w.rng.randf() < Balance.AA_HIT:
				w.fx_add("shot", a.pos, 6, o.season, 0.0, plane_pos)
				w.fx_add("boom", plane_pos, 8, p.season, 1.5)
				return true
	return false


static func _update_ships(w: World, p: People) -> void:
	if p.era >= 4 and p.ship_cd > 0:
		p.ship_cd -= 1
	if p.era >= 4 and p.ship_cd <= 0 and w.counts[World.VOID] > 0:
		var k := p.spaceport_index()
		if k >= 0:
			var pos: Vector2i = p.settlements[k].pos
			p.ships.append({"pos": Vector2(pos) + Vector2(0.5, 0.5), "t": 0})
			p.ship_cd = Balance.SHIP_COOLDOWN
			if p.season == w.player:
				w.log_event("Ваш космический корабль стартовал!")
	for i in range(p.ships.size() - 1, -1, -1):
		var sh: Dictionary = p.ships[i]
		var t: int = sh["t"]
		sh["t"] = t + 1
		var pos: Vector2 = sh["pos"]
		sh["pos"] = pos + Vector2(0.0, -0.9 - t * 0.05)
		if t >= 30:
			_orbital_strike(w, p)
			p.ships.remove_at(i)


static func _orbital_strike(w: World, p: People) -> void:
	var core := Vector2(w.void_spread.core) + Vector2(0.5, 0.5)
	w.void_spread.damage_core(w, Balance.ORBITAL_CORE_DMG)
	w.fx_add("beam", core, 14, p.season, 3.0)
	var k := p.capital_index()
	if k >= 0:
		var cap_pos: Vector2i = p.settlements[k].pos
		var spot: Variant = w.find_nearby(cap_pos, 30, World.VOID, false)
		if spot != null:
			var sp: Vector2 = spot
			for i in w.cells_in(sp, Balance.ORBITAL_PURGE_RADIUS):
				if w.season[i] == World.VOID:
					w.set_season(i, p.season, 0.6)
			w.void_spread.kill_near(w, sp, Balance.ORBITAL_PURGE_RADIUS)
			w.fx_add("beam", sp, 14, p.season, Balance.ORBITAL_PURGE_RADIUS)
	w.announce("%s нанёс орбитальный удар по Безвременью!" % World.PEOPLE[p.season])
