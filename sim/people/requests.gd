@tool
class_name PeopleRequests
extends RefCounted

const TEXTS := {
	"rain": "Поселение просит дождя: призови силу стихии над ним",
	"power": "Порождения у поселения: ударь силой рядом",
	"purge": "Пустота у поселения: очисти землю вокруг",
	"build": "Народ просит построить: %s",
}

var active := {}
var next_day := 90


func update(w: World) -> void:
	if active.is_empty():
		if w.day >= next_day:
			_create(w)
		return
	var kind: String = active["kind"]
	var pos: Vector2i = active["pos"]
	var c := Vector2(pos) + Vector2(0.5, 0.5)
	if w.owner_of(pos) != w.peoples[w.player] and kind != "build":
		_finish(w, false)
		return
	match kind:
		"purge":
			if w.find_nearby(pos, 5, World.VOID, false) == null:
				active["have"] = active["need"]
		"build":
			if Buildings.total(w.peoples[w.player], active["what"]) > int(active["base"]):
				active["have"] = active["need"]
	if int(active["have"]) >= int(active["need"]):
		_finish(w, true)
	elif w.day >= int(active["until"]):
		_finish(w, false)


func on_ability(w: World, s: int, c: Vector2) -> void:
	if s != w.player or active.is_empty() or not active["kind"] in ["power", "rain"]:
		return
	var pos: Vector2i = active["pos"]
	if c.distance_to(Vector2(pos) + Vector2(0.5, 0.5)) <= Balance.ABILITY_RADIUS + 2.0:
		active["have"] = active["need"]


func text() -> String:
	if active.is_empty():
		return ""
	var kind: String = active["kind"]
	if kind == "build":
		return TEXTS["build"] % Buildings.NAMES[active["what"]]
	return TEXTS[kind]


func progress() -> float:
	if active.is_empty():
		return 0.0
	return clampf(float(active["have"]) / maxf(1.0, float(active["need"])), 0.0, 1.0)


func _create(w: World) -> void:
	var me: People = w.peoples[w.player]
	next_day = w.day + w.rng.randi_range(Balance.REQUEST_GAP_MIN, Balance.REQUEST_GAP_MAX)
	if me.settlements.is_empty():
		return
	var st: Settlement = me.settlements[w.rng.randi() % me.settlements.size()]
	var pos: Vector2i = st.pos
	var kind := "rain"
	var near_creature := w.void_spread.nearest_creature(Vector2(pos), 14.0) != null
	if near_creature:
		kind = "power"
	elif w.find_nearby(pos, 6, World.VOID, false) != null:
		kind = "purge"
	elif w.rng.randf() < 0.35:
		kind = "build"
	active = {"kind": kind, "pos": pos, "have": 0, "need": 1, "until": w.day + Balance.REQUEST_DAYS}
	if kind == "build":
		var options: Array[String] = []
		for id: String in Buildings.ORDER:
			if Buildings.level_of(st, id) < int(Balance.BUILDINGS[id][2]) and TechTree.knows(me, Balance.BUILD_TECH[id]):
				options.append(id)
		if options.is_empty():
			active["kind"] = "rain"
		else:
			var what: String = options[w.rng.randi() % options.size()]
			active["what"] = what
			active["base"] = Buildings.total(me, what)
	w.announce(text())


func _finish(w: World, ok: bool) -> void:
	var me: People = w.peoples[w.player]
	if ok:
		me.blessing = maxf(me.blessing, Balance.REQUEST_BLESSING)
		me.gold += Balance.REQUEST_GOLD
		w.cooldowns[w.player] = 0
		w.announce("Народ благодарит общину: единство растёт, сила готова")
	else:
		me.grief = maxf(me.grief, Balance.REQUEST_GRIEF)
		w.log_event("Народ разочарован: просьба не исполнена")
	active = {}


func to_dict() -> Dictionary:
	return {"active": active, "next_day": next_day}


func from_dict(d: Dictionary) -> void:
	active = d.get("active", {})
	next_day = int(d.get("next_day", 90))
