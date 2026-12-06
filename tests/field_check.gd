class_name FieldCheck
extends CheckBase


func run() -> void:
	_engage()
	_ranged()
	_air()
	_posts()
	_fx_strip()
	_fronts()
	_cities()
	_guards()
	_sea()
	_roads_and_smog()
	_techs()


func _pair(w: World) -> Array:
	var a := w.peoples[(w.player + 1) % 4]
	var b := w.peoples[(w.player + 2) % 4]
	w.set_war(a.season, b.season, true)
	return [a, b]


func _spot(w: World) -> Vector2:
	for i in World.N:
		var x := i % World.W
		if x > 10 and x < World.W - 10 and w.terrain[i] == World.LAND and w.terrain[i + 4] == World.LAND and w.terrain[i + 2] == World.LAND:
			return Vector2(x, i / World.W) + Vector2(0.5, 0.5)
	return Vector2(20.5, 20.5)


func _engage() -> void:
	var w := fresh()
	var pp := _pair(w)
	var at := _spot(w)
	var big := Army.make(at, Command.NO_TARGET, 200.0, "sword", 1.0)
	big.post = true
	big.dest = at
	var small := Army.make(at + Vector2(3.2, 0), Command.NO_TARGET, 40.0, "spear", 1.0)
	small.ctrl = true
	small.dest = small.pos
	pp[0].armies.assign([big])
	pp[1].armies.assign([small])
	Field.update(w)
	check(not is_nan(big.foe.x), "a strong army moves to meet an enemy that passes near")
	check(is_nan(small.foe.x), "a weak army does not charge a much stronger one")
	var copy := Army.from_dict(big.to_dict())
	check(copy.post and not is_nan(copy.foe.x), "posts and pursuits survive a save")


func _ranged() -> void:
	var w := fresh()
	var pp := _pair(w)
	var at := _spot(w)
	var archers := Army.make(at, Command.NO_TARGET, 100.0, "archer", 1.0)
	archers.post = true
	archers.dest = at
	var foot := Army.make(at + Vector2(2.2, 0), Command.NO_TARGET, 100.0, "spear", 1.0)
	foot.post = true
	foot.dest = foot.pos
	pp[0].armies.assign([archers])
	pp[1].armies.assign([foot])
	for t in 4:
		w.day += 1
		Field.update(w)
	check(foot.size < 100.0 and archers.size == 100.0, "archers shoot from a distance without taking losses")
	check(archers.fight > 0 and is_nan(archers.foe.x), "ranged troops hold and fire instead of closing in")


func _air() -> void:
	var w := fresh()
	var pp := _pair(w)
	var at := _spot(w)
	var guard := Army.make(at, Command.NO_TARGET, 100.0, "tank", 1.0)
	pp[1].armies.assign([guard])
	pp[1].settlements.clear()
	var down := false
	for t in 200:
		down = down or PeopleAir._shot_down(w, pp[0], at + Vector2(1, 0))
	check(down, "troops in the field shoot down planes")


func _posts() -> void:
	var w := fresh()
	var p := w.peoples[(w.player + 1) % 4]
	var foe := w.peoples[(w.player + 2) % 4]
	w.set_war(p.season, foe.season, true)
	var home := Vector2(p.settlements[0].pos) + Vector2(0.5, 0.5)
	p.armies.clear()
	for k in 4:
		p.armies.append(Army.make(home, Vector2i(foe.settlements[0].pos), 30.0 + k * 10.0, "spear", 1.0))
	w.day = Field.POST_EVERY
	Field.update(w)
	var posts := 0
	for a in p.armies:
		if a.post:
			posts += 1
			check(a.target == Command.NO_TARGET and a.has_dest() and p._army_has_goal(w, a), "a border post stands in the field")
	check(posts == 1, "a bot at war sends one army to guard the border")


func _fx_strip() -> void:
	var w := fresh()
	w.fx.clear()
	var at := Vector2(30, 30)
	w.fx_add("bomb", at, 14, 1, 2.0)
	w.fx_add("bomb", at + Vector2(2, 0), 14, 1, 2.0)
	w.fx_add("bomb", at + Vector2(4, 0), 14, 1, 2.0)
	check(w.fx.size() == 1 and w.fx[0].get("strip", false), "close bombs join into one strip of blasts")
	w.fx_add("bomb", at + Vector2(30, 0), 14, 1, 2.0)
	check(w.fx.size() == 2, "far bombs stay apart")


func _fronts() -> void:
	var w := fresh()
	var wx := w.weather
	wx.fronts.clear()
	wx.next_front = w.day
	Fronts.update(w)
	check(wx.fronts.size() == 1 and float(wx.fronts[0]["r"]) >= Balance.FRONT_R_MIN, "a weather front covers a wide area")
	var f: Dictionary = wx.fronts[0]
	f["pos"] = Vector2(World.W, World.H) * 0.5
	check(
		Fronts.covers(w, f["pos"]) > 0.9 and Fronts.covers(w, Vector2(f["pos"]) + Vector2(float(f["r"]) * 0.7, 0)) > 0.0,
		"the rain reaches far from the front centre"
	)
	check(Fires._rain(w, Vector2i(Vector2(f["pos"]))) > 0.0, "front rain puts out fires")
	var before: Vector2 = f["pos"]
	Fronts.update(w)
	check(Vector2(f["pos"]) != before, "fronts drift")
	var copy := World.new()
	copy.from_dict(w.to_dict())
	check(copy.weather.fronts.size() == wx.fronts.size(), "fronts survive a save")


func _cities() -> void:
	var w := fresh()
	var p := w.peoples[(w.player + 1) % 4]
	var st: Settlement = p.settlements[0]
	st.pop = 200.0
	w.day = 3
	Merge.update(w)
	st.pop = 110.0
	check(st.shown() == 2, "a city keeps its size on the map after raising an army")
	var a := Settlement.make(Vector2i(10, 10), 200.0, 0)
	var b := Settlement.make(Vector2i(14, 11), 200.0, 0)
	check(
		Merge.close(a, b) and not Merge.close(Settlement.make(Vector2i(10, 10), 10.0, 0), Settlement.make(Vector2i(14, 11), 10.0, 0)),
		"big cities that touch merge, small ones do not"
	)
	var victim: People = null
	for o in w.peoples:
		if victim == null and o.settlements.size() > 1:
			victim = o
	if victim == null:
		return
	var hit: Settlement = victim.settlements[victim.settlements.size() - 1]
	Blast.strike(w, "impact", Vector2(hit.pos) + Vector2(0.5, 0.5), 3.0)
	check(not victim.settlements.has(hit), "a meteor wipes out the city it hits")


func _guards() -> void:
	var w := fresh()
	var p := w.peoples[(w.player + 1) % 4]
	p.era = 2
	p.armies.clear()
	var near: Settlement = null
	for o in w.peoples:
		if o != p and near == null and not o.settlements.is_empty():
			near = o.settlements[0]
	p.settlements[0].pop = 300.0
	p.gold = 5000.0
	var spot := near.pos + Vector2i(12, 0)
	w.settle_grid[w.idx(p.settlements[0].pos.x, p.settlements[0].pos.y)] = -1
	p.settlements[0].pos = Vector2i(clampi(spot.x, 2, World.W - 3), spot.y)
	w.day = Field.POST_EVERY
	Field.update(w)
	check(p.armies.size() == 1 and p.armies[0].post, "a people keeps a guard post on the border in peace too")
	var pl := {"pos": Vector2(20, 20), "dest": Vector2(20.2, 20), "mode": "bomb", "target": Vector2i(-1, -1), "home": Vector2(30, 20)}
	p.planes.assign([pl])
	PeopleAir._update_planes(w, p)
	check(p.planes.size() == 1 and pl["mode"] == "back", "planes fly home after a raid")


func _sea() -> void:
	var w := fresh()
	var at := Vector2(-1, -1)
	for i in World.N:
		if at.x < 0 and w.terrain[i] == World.WATER and w.height[i] < MapGen.DEEP + 0.01:
			at = Vector2(i % World.W, i / World.W) + Vector2(0.5, 0.5)
	w.weather.waves.clear()
	w.plus.craters.clear()
	w.weather._impact(w, at, 2.0)
	check(w.weather.waves.size() == 1 and w.plus.craters.is_empty(), "a meteor in the sea raises a tsunami and leaves no crater")
	var low := Vector2i(-1, -1)
	var high := Vector2i(-1, -1)
	for i in World.N:
		var c := Vector2i(i % World.W, i / World.W)
		if w.terrain[i] != World.LAND or not Disasters._coastal(w, c):
			continue
		if low.x < 0 and w.height[i] < Disasters.runup(0.5):
			low = c
		if high.x < 0 and w.height[i] > Disasters.runup(1.0):
			high = c
	check(low.x >= 0 and Disasters.flooded(w, low, 0.5), "a tsunami floods low shores")
	check(high.x < 0 or not Disasters.flooded(w, high, 1.0), "high cliffs stop a tsunami")


func _roads_and_smog() -> void:
	var w := fresh()
	var p := w.peoples[(w.player + 1) % 4]
	var st: Settlement = p.settlements[0]
	var far := Vector2i(-1, -1)
	for i in World.N:
		var c := Vector2i(i % World.W, i / World.W)
		if far.x < 0 and w.terrain[i] == World.WATER and w.height[i] < MapGen.DEEP + 0.01:
			far = c
	check(not Roads.linked(w, st.pos, far), "no road runs into open sea")
	if p.settlements.size() > 1:
		check(Roads.linked(w, st.pos, st.pos) and RoadNet.edges(w, p).size() <= p.settlements.size() - 1, "roads join a people's cities as a tree")
	p.era = 3
	st.pop = 400.0
	w.day = Balance.SMOG_EVERY
	Pollute.update(w)
	check(Pollute.smog_at(w, st.pos) > 0.0, "industrial cities pollute the land around them")
	for k in 30:
		for d in Balance.SMOG_EVERY:
			w.day += 1
			Pollute.update(w)
	check(Pollute.spent_at(w, st.pos) > 0.0 and Pollute.growth(w, st) < 1.0, "farmed land wears out and slows growth")
	p.era = 9
	for k in 60:
		for d in Balance.SMOG_EVERY:
			w.day += 1
			Pollute.update(w)
	check(Pollute.smog_at(w, st.pos) < 0.1, "smog clears once industry is gone")
	var copy := World.new()
	copy.from_dict(w.to_dict())
	check(copy.plus.smog.size() == World.N and copy.plus.soil == w.plus.soil, "pollution and soil survive a save")


func _techs() -> void:
	var w := fresh()
	var p := w.peoples[(w.player + 1) % 4]
	for st in p.settlements:
		st.pop = 200.0
	var had := Sea.ports(w, p).size()
	p.techs.erase("harbors")
	check(Sea.ports(w, p).is_empty(), "no ports without the Harbors technology")
	p.techs["harbors"] = true
	check(Sea.ports(w, p).size() == had, "Harbors opens ports again")
	var old := People.new(p.season)
	old.era = 3
	old.techs["agriculture"] = true
	TechTree.migrate(old)
	check(old.techs.has("bridges") and old.techs.has("tactics"), "old saves get the new logistics technologies")
