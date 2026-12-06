@tool
class_name Actions
extends RefCounted

static var relay := Callable()


static func request(w: World, name: String, args: Array) -> bool:
	if relay.is_valid():
		relay.call(name, args)
	return run(w, w.player, name, args)


static func _city(p: People, pos: Vector2i) -> Settlement:
	for st in p.settlements:
		if st.pos == pos:
			return st
	return null


static func relay_only(_w: World, name: String, args: Array) -> void:
	if relay.is_valid():
		relay.call(name, args)


static func diplo(w: World, target: int, kind: String) -> String:
	relay_only(w, "diplo", [target, kind])
	return DiplomacyActions.act(w, target, kind)


static func recruit(w: World, st: Settlement) -> Army:
	relay_only(w, "recruit", [st.pos])
	return Command.recruit(w, st)


static func run(w: World, s: int, name: String, args: Array) -> bool:
	if s < 0 or s >= w.peoples.size():
		return false
	var saved := w.player
	w.player = s
	var ok := _dispatch(w, w.peoples[s], name, args)
	w.player = saved
	return ok


static func _dispatch(w: World, p: People, name: String, args: Array) -> bool:
	var s := p.season
	var ok := true
	match name:
		"ability":
			ok = w.use_ability(s, args[0])
		"launch":
			ok = Bodies.launch(Bodies.root(w), s, args[0], args[1]) == ""
		"orbit_place":
			ok = Bodies.root(w).plus.station.place(Bodies.root(w), s, args[0], args[1]) == ""
		"orbit_drop":
			ok = Bodies.root(w).plus.station.dismantle(Bodies.root(w), s, args[0])
		"orbit_attack":
			ok = Bodies.root(w).plus.station.attack(Bodies.root(w), s, args[0], args[1]) == ""
		"gun":
			ok = Bodies.fire(Bodies.root(w), s, args[0], args[1], args[2]) == ""
		"build":
			var st := _city(p, args[0])
			ok = st != null and Buildings.build(w, p, st, args[1])
		"wonder":
			var st2 := _city(p, args[0])
			ok = st2 != null and Wonders.build(w, p, st2, args[1])
		"research":
			ok = TechBranches.order(p, args[0])
		"focus":
			var st3 := _city(p, args[0])
			ok = st3 != null
			if ok:
				CityFocus.next(st3)
		"grant":
			ok = Economy.grant(w, p) > 0.0
		"festival":
			ok = Economy.festival(w, p)
		"power":
			ok = Powers.cast(w, p, args[0], args[1])
		"nuke":
			ok = Nukes.launch(w, p, args[0])
		"fire":
			ok = Space.fire(w, p, args[0], args[1])
		"space":
			ok = Space.build(w, p, args[0], args[1])
		"fleet":
			ok = Fleet.order(w, p, args[0], args[1])
		"drop":
			ok = Fleet.drop(w, p, args[0])
		"star_send":
			ok = w.galaxy.send(w, p, args[0], args[1])
		"star_order":
			ok = w.galaxy.order(w, s, args[0], args[1])
		"star_fort":
			ok = Landing.fort_up(w, w.galaxy, p, args[0])
		"army":
			ok = _army(w, p, args)
		"squad":
			ok = Squad.send(w, p, args[0], args[1])
		"squad_cmd":
			ok = Squad.order(w, p, args[0], args[1])
		"recruit":
			ok = _city(p, args[0]) != null and Command.recruit(w, _city(p, args[0])) != null
		"diplo":
			DiplomacyActions.act(w, args[0], args[1])
		"luna_power":
			ok = w.luna.use_power(w, p, args[0])
		"race_pact":
			ok = StarRaces.pact(w, w.galaxy, args[0], s)
		"choose":
			w.choices.choose_as(w, args[0])
		"crusher_build":
			ok = Crusher.build(w, p)
		"crusher_fire":
			ok = Crusher.fire(w, s, args[0])
		"great":
			ok = Realm.use_great(w, p, args[0])
		"spy":
			ok = Realm.spy(w, p, args[0], args[1])
		"claim":
			ok = Claims.claim(w, p, args[0])
		"found":
			ok = Claims.found(w, p, args[0])
		"stance":
			ok = Strategy.set_stance(w, p, args[0])
		"first_city":
			ok = FirstCity.place(w, p, args[0])
		"bubble":
			ok = Claims.collect(p, args[0])
		"race_war":
			StarRaces.declare(w, w.galaxy, args[0], s)
		_:
			ok = false
	return ok


static func _army(w: World, p: People, args: Array) -> bool:
	var k: int = args[0]
	if k < 0 or k >= p.armies.size():
		return false
	var a: Army = p.armies[k]
	var at: Vector2 = args[1]
	var cell := Vector2i(at.floor())
	var victim := w.owner_of(cell)
	a.ctrl = true
	a.retry = 0
	if w.threats.camp_at(cell) >= 0 or (victim != null and victim != p and not w.truce):
		if victim != null and not w.at_war(p.season, victim.season):
			w.declare_war(p.season, victim.season)
		a.target = cell
	else:
		a.target = Command.NO_TARGET
		a.dest = at
	return true
