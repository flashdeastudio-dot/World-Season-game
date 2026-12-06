@tool
class_name ChoiceEvents
extends RefCounted

var active := {}
var next_day := Balance.CHOICE_FIRST_DAY
var flags := {}
var seen := {}
var last_id := ""
var queue := {}
var remote := {}


static func auto(w: World) -> bool:
	return w.auto_choices


func update(w: World) -> void:
	_remote(w)
	if not active.is_empty():
		if auto(w):
			choose(w, int(EventBook.find(active["id"]).get("ai", 0)))
		return
	for id: String in queue:
		if w.day >= int(queue[id]):
			queue.erase(id)
			active = {"id": id, "day": w.day, "s": w.player}
			if auto(w):
				choose(w, int(EventBook.find(id).get("ai", 0)))
			return
	var act := Story.next(w)
	if act != "":
		active = {"id": act, "day": w.day, "s": w.player}
		if auto(w):
			choose(w, 0)
		return
	if w.day < next_day:
		return
	next_day = w.day + w.rng.randi_range(Balance.CHOICE_GAP_MIN, Balance.CHOICE_GAP_MAX)
	var pool: Array[String] = []
	for e: Dictionary in EventBook.all():
		if not e.get("queued", false) and _eligible(w, e):
			pool.append(e["id"])
	if pool.is_empty():
		return
	active = {"id": pool[w.rng.randi() % pool.size()], "day": w.day, "s": w.player}
	if auto(w):
		choose(w, int(EventBook.find(active["id"]).get("ai", 0)))


func mine(w: World) -> Dictionary:
	if remote.has(w.player):
		return remote[w.player]
	return active if int(active.get("s", w.player)) == w.player else {}


func mine_event(w: World) -> Dictionary:
	var m := mine(w)
	return {} if m.is_empty() else EventBook.find(m["id"])


func choose_as(w: World, idx: int) -> void:
	if not remote.has(w.player):
		choose(w, idx)
		return
	var saved := active
	active = remote[w.player]
	remote.erase(w.player)
	choose(w, idx)
	active = saved


func _remote(w: World) -> void:
	if not w.net:
		return
	var host := w.player
	for s: int in w.humans:
		if s == host or s < 0 or s > 3 or w.peoples[s].fallen:
			continue
		w.player = s
		if remote.has(s):
			if w.day - int(remote[s]["day"]) > 90:
				choose_as(w, int(EventBook.find(remote[s]["id"]).get("ai", 0)))
		elif w.day >= Balance.CHOICE_FIRST_DAY and w.day % 45 == (s * 11) % 45:
			var pool: Array[String] = []
			for e: Dictionary in EventBook.all():
				if not e.get("queued", false) and _eligible(w, e):
					pool.append(e["id"])
			if not pool.is_empty():
				remote[s] = {"id": pool[w.rng.randi() % pool.size()], "day": w.day, "s": s}
		w.player = host


func event() -> Dictionary:
	return {} if active.is_empty() else EventBook.find(active["id"])


func choose(w: World, idx: int) -> void:
	var e := event()
	if e.is_empty():
		active = {}
		return
	var opts: Array = e["opts"]
	var opt: Dictionary = opts[clampi(idx, 0, opts.size() - 1)]
	seen[e["id"]] = true
	last_id = e["id"]
	active = {}
	Outcomes.apply(w, opt["e"])
	Moods.on_choice(w, opt["e"], String(e["id"]))
	w.log_event("%s: %s" % [e["title"], opt["t"]])


func _eligible(w: World, e: Dictionary) -> bool:
	if e["id"] == last_id or (seen.has(e["id"]) and not e.get("repeat", false)):
		return false
	var me: People = w.peoples[w.player]
	if me.settlements.is_empty():
		return false
	for req: String in e["req"]:
		if not _check(w, me, req):
			return false
	return true


func _check(w: World, me: People, req: String) -> bool:
	var parts := req.split(":")
	if parts.size() == 2:
		match parts[0]:
			"flag":
				return flags.has(parts[1])
			"lacks":
				return not Deposits.has(me, parts[1])
	for op in [">="]:
		if req.contains(op):
			var kv := req.split(op)
			return _number(w, me, kv[0]) >= float(kv[1])
	return _state(w, me, req)


func _number(w: World, me: People, key: String) -> float:
	var values := {"day": w.day, "era": me.era, "gold": me.gold, "cycle": w.void_spread.cycle, "stars": me.stars}
	return float(values.get(key, 0))


func _state(w: World, me: People, key: String) -> bool:
	var ok := false
	match key:
		"war":
			ok = w.wars_of(me.season) > 0
		"peace":
			ok = w.wars_of(me.season) == 0 and not w.truce
		"golden":
			ok = me.golden
		"unrest":
			ok = me.happiness < Balance.HAPPY_UNREST + 10.0
		"void_near":
			var k := me.capital_index()
			ok = k >= 0 and w.find_nearby(me.settlements[k].pos, 10, World.VOID, false) != null
		"silo":
			ok = Nukes.silo_of(me) >= 0
		"orbit":
			ok = not me.orbit.is_empty()
	return ok


func to_dict() -> Dictionary:
	return {"active": active, "next_day": next_day, "flags": flags, "seen": seen, "last_id": last_id, "queue": queue, "remote": remote}


func from_dict(d: Dictionary) -> void:
	active = d.get("active", {})
	next_day = int(d.get("next_day", Balance.CHOICE_FIRST_DAY))
	flags = d.get("flags", {})
	seen = d.get("seen", {})
	last_id = str(d.get("last_id", ""))
	queue = d.get("queue", {})
	remote = d.get("remote", {})
