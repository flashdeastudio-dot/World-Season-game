@tool
class_name Outcomes
extends RefCounted


static func apply(w: World, effects: Dictionary) -> void:
	var me: People = w.peoples[w.player]
	for key: String in effects:
		var v: Variant = effects[key]
		match key:
			"gold":
				me.gold = maxf(0.0, me.gold + float(v))
			"blessing":
				me.blessing = maxf(me.blessing, float(v))
			"grief":
				me.grief = maxf(me.grief, float(v))
			"science":
				var target := me.research if me.research != "" else TechTree.auto_pick(me)
				me.progress += float(v) * TechTree.cost_of(me, target)
			"pop":
				for st in me.settlements:
					st.pop = clampf(st.pop * float(v), 1.0, me.pop_cap())
			"army":
				_army(w, me, float(v))
			"purge":
				_purge(w, me, float(v))
			"land":
				_land(w, me, float(v))
			"peace":
				_peace(w, me)
			"war":
				_war(w, me)
			"tension":
				_tension(w, me, float(v))
			"cooldown":
				w.cooldowns[w.player] = 0
			"heart":
				w.void_spread.damage_core(w, float(v))
			"creatures":
				for k in int(v):
					w.void_spread.spawn_creature(w)
			"deposit":
				_deposit(w, me, str(v))
			"flag":
				w.choices.flags[str(v)] = true
			"crystals":
				w.luna.crystals[w.player] += float(v)
			"glory":
				w.add_glory(w.player, float(v))
			"faith":
				me.faith = minf(Balance.FAITH_CAP, me.faith + float(v))
			"later":
				var pair: Array = v
				w.choices.queue[str(pair[0])] = w.day + int(pair[1])


static func _capital(me: People) -> Vector2:
	var k := me.capital_index()
	return Vector2(-1, -1) if k < 0 else Vector2(me.settlements[k].pos) + Vector2(0.5, 0.5)


static func _army(w: World, me: People, share: float) -> void:
	var k := me.capital_index()
	if k < 0:
		return
	var st: Settlement = me.settlements[k]
	var size := st.pop * share
	st.pop = st.pop - size * 0.5
	var pos := _capital(me)
	var kind := Seasons.pick_kind(w, me)
	var a := Army.make(pos, Command.NO_TARGET, size, kind, Seasons.vet_of(me, kind))
	a.dest = pos
	a.ctrl = true
	me.armies.append(a)


static func _purge(w: World, me: People, r: float) -> void:
	var c := _capital(me)
	if c.x < 0.0:
		return
	for i in w.cells_in(c, r):
		if w.season[i] == World.VOID:
			w.set_season(i, me.season, 0.6)
	w.void_spread.kill_near(w, c, r)
	w.fx_add("wave", c, 18, me.season, r)


static func _land(w: World, me: People, delta: float) -> void:
	for st in me.settlements:
		for i in w.cells_in(Vector2(st.pos) + Vector2(0.5, 0.5), 6.0):
			if w.season[i] == me.season:
				w.set_strength(i, clampf(w.strength[i] + delta, 0.05, 1.0))


static func _peace(w: World, me: People) -> void:
	for b in 4:
		if b != me.season and w.at_war(me.season, b):
			w.ally(me.season, b, 200)
	w.announce("%s заключил мир со всеми." % World.PEOPLE[me.season])


static func _war(w: World, me: People) -> void:
	var best: People = null
	for p in w.peoples:
		if p == me or p.settlements.is_empty() or w.at_war(me.season, p.season):
			continue
		if best == null or p.total_pop() > best.total_pop():
			best = p
	if best != null and not w.truce:
		w.declare_war(me.season, best.season)
		w.announce("%s объявил войну %s!" % [World.PEOPLE[me.season], World.PEOPLE_DAT[best.season]])


static func _tension(w: World, me: People, delta: float) -> void:
	for b in 4:
		if b != me.season:
			var k := w.pair(me.season, b)
			w.tension[k] = clampf(w.tension[k] + delta, 0.0, 2.0)


static func _deposit(w: World, me: People, kind: String) -> void:
	var c := _capital(me)
	for t in 60:
		var cell := Vector2i((c + Vector2.from_angle(w.rng.randf() * TAU) * w.rng.randf_range(1.5, 3.5)).floor())
		if w.inside(cell.x, cell.y) and w.terrain[w.idx(cell.x, cell.y)] != World.WATER:
			w.deposits.append({"pos": cell, "kind": kind})
			Deposits.update(w, false)
			return
