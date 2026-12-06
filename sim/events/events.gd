@tool
class_name WorldEvents
extends RefCounted

var next_day := 160


func update(w: World) -> void:
	if w.day < next_day:
		return
	next_day = w.day + w.rng.randi_range(Balance.EVENT_MIN_GAP, Balance.EVENT_MAX_GAP)
	var options: Array[String] = ["harvest", "golden", "pilgrims", "comet", "discovery"]
	if w.awake():
		options.append("plague")
	if w.day > 250 and w.awake():
		options.append("rift")
		options.append("prophet")
	if w.day > 600:
		options.append("eclipse")
	if not w.truce:
		options.append("alliance")
		if w.awake():
			options.append("border")
	for t in 5:
		if _run(w, options[w.rng.randi() % options.size()]):
			return


func _alive(w: World) -> Array[People]:
	var out: Array[People] = []
	for p in w.peoples:
		if not p.settlements.is_empty():
			out.append(p)
	return out


func _pick(w: World) -> People:
	var alive := _alive(w)
	if alive.is_empty():
		return null
	return alive[w.rng.randi() % alive.size()]


func _by_happiness(w: World, happiest: bool) -> People:
	var best: People = null
	for p in _alive(w):
		if best == null or (p.happiness > best.happiness) == happiest:
			best = p
	return best


func _run(w: World, kind: String) -> bool:
	match kind:
		"harvest":
			var p := _pick(w)
			if p == null:
				return false
			for st in p.settlements:
				st.pop = minf(p.pop_cap(), st.pop * 1.25)
			p.blessing += 10.0
			w.announce("Урожайный год у %s: жителей +25%%" % World.PEOPLE_GEN[p.season])
		"plague":
			var p := _by_happiness(w, false)
			if p == null:
				return false
			for st in p.settlements:
				st.pop = maxf(1.0, st.pop * 0.7)
			p.grief += 10.0
			w.announce("Мор у %s: несчастный народ болеет, жителей −30%%" % World.PEOPLE_GEN[p.season])
		"golden":
			var p := _by_happiness(w, true)
			if p == null:
				return false
			p.tech += 150.0
			p.blessing += 10.0
			w.announce("Великие учёные %s: технологии +150" % World.PEOPLE_GEN[p.season])
		"pilgrims":
			var p := w.peoples[w.player]
			if p.settlements.is_empty():
				return false
			p.blessing += 15.0
			w.announce("Гости хвалят общину, %s: единство народа растёт" % World.NAMES[w.player])
		"comet":
			var p := _pick(w)
			if p == null:
				return false
			var k := p.capital_index()
			var cap_pos: Vector2i = p.settlements[k].pos
			var at := Vector2(cap_pos) + Vector2(w.rng.randf_range(-12, 12), w.rng.randf_range(-8, 8))
			w.weather.spawn_meteor(w, at, 2.0)
			p.tech += 100.0
			w.announce("Метеорит с редким металлом падает у %s: технологии +100" % World.PEOPLE_GEN[p.season])
		"discovery":
			var p := _pick(w)
			if p == null:
				return false
			p.tech += 80.0
			w.announce("%s сделал открытие: технологии +80" % World.PEOPLE[p.season])
		"rift":
			var best := Vector2.ZERO
			var best_st := 2.0
			for t in 30:
				var x := w.rng.randi_range(6, World.W - 7)
				var y := w.rng.randi_range(5, World.H - 6)
				var i := w.idx(x, y)
				if w.season[i] != World.VOID and w.strength[i] < best_st and Vector2(x, y).distance_to(Vector2(w.void_spread.core)) > 20.0:
					best_st = w.strength[i]
					best = Vector2(x + 0.5, y + 0.5)
			if best_st > 1.5:
				return false
			w.void_spread.open_rift(w, best)
			w.announce("Разлом! Безвременье прорвалось там, где земля была слабой.")
		"prophet":
			var p := _by_happiness(w, false)
			if p == null or p.happiness > 45.0:
				return false
			for k in 3:
				w.void_spread.spawn_creature(w)
			p.grief += 8.0
			w.announce("Глашатай Пустоты смутил %s: из тьмы вышли порождения" % World.PEOPLE_GEN[p.season])
		"eclipse":
			w.eclipse_until = w.day + 100
			w.announce("Затмение! 100 дней Безвременье растёт вдвое быстрее.")
		"alliance":
			for t in 6:
				var a := w.rng.randi() % 4
				var b := w.rng.randi() % 4
				if a != b and w.at_war(a, b):
					w.ally(a, b, 400)
					w.announce("Великий союз: %s и %s помирились на 400 дней" % [World.PEOPLE[a], World.PEOPLE[b]])
					return true
			return false
		"border":
			for t in 6:
				var a := w.rng.randi() % 4
				var b := w.rng.randi() % 4
				if a == b or w.at_war(a, b) or w.day < w.ally_until[w.pair(a, b)]:
					continue
				if w.peoples[a].settlements.is_empty() or w.peoples[b].settlements.is_empty():
					continue
				w.declare_war(a, b)
				w.announce("Пограничный спор: %s объявил войну %s" % [World.PEOPLE[a], World.PEOPLE_DAT[b]])
				return true
			return false
		_:
			return false
	return true
