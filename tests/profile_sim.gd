extends Node

var spent := {}


func _ready() -> void:
	var w := World.new()
	w.auto_research = true
	w.auto_choices = true
	w.generate(777)
	for t in 1500:
		w.tick()
		if w.day % 8 == 0:
			for s in 4:
				SeasonAI.think(w, s)
	var days := 400
	for t in days:
		w.day += 1
		_time("borders", func() -> void: Borders.update(w))
		_time("void.step", func() -> void: w.void_spread.step(w))
		_time("grow", func() -> void: _each(w, "grow"))
		_time("units", func() -> void: _each(w, "update_units"))
		_time("combat", func() -> void: Combat.field_battles(w))
		_time("nukes", func() -> void: Nukes.update(w))
		_time("creatures", func() -> void: w.void_spread.update_creatures(w))
		_time("happiness", func() -> void: _every(w, 10, func() -> void: _each(w, "update_happiness")))
		_time("relations", func() -> void: _every(w, 20, w._update_relations))
		_time("weather", func() -> void: w.weather.update(w))
		_time("events", func() -> void: w.world_events.update(w))
		_time("ai", func() -> void: _think(w))
		_time("take_dirty", func() -> void: w.take_dirty())
	var total := 0.0
	for k: String in spent:
		total += spent[k]
	var keys := spent.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return spent[a] > spent[b])
	for k: String in keys:
		print("%-12s %7.3f ms/day %5.1f%%" % [k, spent[k] / days / 1000.0, 100.0 * spent[k] / total])
	print("PROFILE total %.3f ms/day" % (total / days / 1000.0))
	get_tree().quit(0)


func _each(w: World, method: String) -> void:
	for p in w.peoples:
		p.call(method, w)


func _every(w: World, days: int, fn: Callable) -> void:
	if w.day % days == 0:
		fn.call()


func _think(w: World) -> void:
	if w.day % 8 == 0:
		for s in 4:
			SeasonAI.think(w, s)


func _time(key: String, fn: Callable) -> void:
	var t0 := Time.get_ticks_usec()
	fn.call()
	spent[key] = float(spent.get(key, 0.0)) + Time.get_ticks_usec() - t0
