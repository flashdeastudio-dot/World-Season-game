@tool
class_name Pollute
extends RefCounted


static func ensure(w: WorldCore) -> void:
	if w.plus.smog.size() != WorldCore.N:
		w.plus.smog.resize(WorldCore.N)
	if w.plus.soil.size() != WorldCore.N:
		w.plus.soil.resize(WorldCore.N)


static func smog_at(w: WorldCore, c: Vector2i) -> float:
	if w.plus.smog.size() != WorldCore.N or not w.inside(c.x, c.y):
		return 0.0
	return w.plus.smog[w.idx(c.x, c.y)] / 255.0


static func spent_at(w: WorldCore, c: Vector2i) -> float:
	if w.plus.soil.size() != WorldCore.N or not w.inside(c.x, c.y):
		return 0.0
	return w.plus.soil[w.idx(c.x, c.y)] / 255.0


static func growth(w: WorldCore, st: Settlement) -> float:
	return 1.0 - Balance.SOIL_HARM * spent_at(w, st.pos) - Balance.SMOG_HARM * smog_at(w, st.pos)


static func update(w: World) -> void:
	ensure(w)
	_fade(w, w.day % Balance.SMOG_EVERY)
	if w.day % Balance.SMOG_EVERY != 0:
		return
	var smog := w.plus.smog
	var soil := w.plus.soil
	for p in w.peoples:
		var dirt: float = Balance.ERA_SMOG[mini(p.era, Balance.ERA_SMOG.size() - 1)]
		for st in p.settlements:
			var lv := People.level(st.pop)
			var c := Vector2(st.pos) + Vector2(0.5, 0.5)
			if dirt > 0.0 and lv >= 1:
				smog = _emit(w, smog, [c, 1.5 + lv * 0.6, dirt * lv])
			var farm := Buildings.level_of(st, "farm")
			if farm > 0 or lv >= 2:
				for i in w.cells_in(c, 1.5 + lv * 0.5):
					if w.terrain[i] == World.LAND:
						soil[i] = mini(255, soil[i] + Balance.SOIL_USE * (1 + farm))
	for f in w.fallout:
		smog = _emit(w, smog, [f["pos"], float(f["radius"]), Balance.SMOG_FALLOUT])
	w.plus.smog = smog
	w.plus.soil = soil
	_wither(w)


static func _fade(w: World, part: int) -> void:
	var smog := w.plus.smog
	var soil := w.plus.soil
	var cut := w.cut
	var from := part * WorldCore.N / Balance.SMOG_EVERY
	var to := (part + 1) * WorldCore.N / Balance.SMOG_EVERY
	for i in range(from, to):
		var s := smog[i]
		if cut[i] == Timber.QUARRY:
			s = mini(255, s + Balance.SMOG_QUARRY)
		if s > 0:
			s = maxi(0, s - Balance.SMOG_DECAY - s * Balance.SMOG_FADE / 100 - (Balance.SMOG_FOREST if Timber.forest(w, i) else 0))
			smog[i] = s
		if soil[i] > 0:
			soil[i] = maxi(0, soil[i] - Balance.SOIL_REST - soil[i] * Balance.SOIL_FADE / 100)
	w.plus.smog = smog
	w.plus.soil = soil


static func _emit(w: World, smog: PackedByteArray, a: Array) -> PackedByteArray:
	var c: Vector2 = a[0]
	var r: float = a[1]
	var amount: float = a[2]
	for i in w.cells_in(c, r):
		var d := (Vector2(i % World.W, i / World.W) + Vector2(0.5, 0.5)).distance_to(c) / r
		smog[i] = mini(255, smog[i] + int(amount * (1.0 - d * 0.7)))
	return smog


static func _wither(w: World) -> void:
	for k in Balance.SMOG_PROBES:
		var i := w.rng.randi_range(0, WorldCore.N - 1)
		if w.plus.smog[i] >= Balance.SMOG_KILL and Timber.forest(w, i):
			w.cut[i] = Timber.STUMP
			w.cut_list.append(i)
			w.mark(i)
