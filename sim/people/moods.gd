@tool
class_name Moods
extends RefCounted

const PRIORITY := ["plague", "attack", "riot", "mourn", "hide", "fear", "protest", "hunger", "feast", "fair", "prayer", "rain"]
const DAYS := {
	"rain": 6, "feast": 20, "fair": 15, "mourn": 15, "hide": 6, "hunger": 10, "plague": 25, "prayer": 8, "attack": 5, "riot": 10, "fear": 6, "protest": 10
}
const RUMORS := {
	"rain": "жители пляшут под дождём, который ты им послал",
	"feast": "на площадях праздник: столы, музыка, флажки",
	"fair": "ярмарка, купцы раскинули шатры",
	"mourn": "город в трауре, флаги приспущены",
	"hide": "жители прячутся за стенами, враг рядом",
	"hunger": "в городе голодно, очереди за хлебом",
	"plague": "мор: люди ходят в повязках, лекари без сна",
	"prayer": "жители собираются на сход и благодарят общину",
	"attack": "враг у стен: горожане бегут в укрытия, ополчение берёт копья",
	"riot": "в городе бунт: толпа с факелами и вилами на площади",
	"fear": "жители в страхе: рядом Безвременье или буря",
	"protest": "горожане недовольны и вышли с плакатами",
}
const CURSE := {"quake": 12.0, "plague": 20.0, "meteor": 25.0}


static func of(st: Settlement) -> String:
	return st.mood


static func set_mood(w: World, s: int, st: Settlement, kind: String) -> void:
	var now := of(st)
	if now != "" and PRIORITY.find(now) < PRIORITY.find(kind):
		return
	st.mood = kind
	st.mood_until = w.day + int(DAYS[kind])
	if s == w.player and w.day >= int(w.choices.flags.get("rumor_" + kind, 0)):
		w.choices.flags["rumor_" + kind] = w.day + 60
		w.log_event("Слухи: " + RUMORS[kind])


static func everywhere(w: World, p: People, kind: String) -> void:
	for st in p.settlements:
		set_mood(w, p.season, st, kind)


static func update(w: World) -> void:
	if w.day % 5 != 0:
		return
	for p in w.peoples:
		for st in p.settlements:
			_city(w, p, st)


static func _city(w: World, p: People, st: Settlement) -> void:
	if of(st) != "" and w.day >= st.mood_until:
		st.mood = ""
	var pop := st.pop
	if pop < (pop if is_nan(st.lp) else st.lp) * 0.88:
		set_mood(w, p.season, st, "mourn")
	st.lp = pop
	var at := Vector2(st.pos) + Vector2(0.5, 0.5)
	var cell: Vector2i = st.pos
	if w.season[w.idx(cell.x, cell.y)] == World.VOID or (p.wood <= 0.0 and p.happiness < Balance.HAPPY_UNREST):
		set_mood(w, p.season, st, "hunger")
	var threat := _danger(w, p, at)
	if threat != "":
		set_mood(w, p.season, st, threat)
	if p.happiness < Balance.HAPPY_UNREST:
		set_mood(w, p.season, st, "riot")
	elif p.happiness < Balance.HAPPY_UNREST + Balance.HAPPY_PROTEST:
		set_mood(w, p.season, st, "protest")
	if Calendar.part(w.day) == Calendar.AUTUMN and w.day % Calendar.PART < 8:
		set_mood(w, p.season, st, "rain")


static func _danger(w: World, p: People, at: Vector2) -> String:
	for q in w.peoples:
		if q == p or not w.at_war(p.season, q.season):
			continue
		for a in q.armies:
			if Vector2(a.pos).distance_to(at) < 4.0:
				return "attack"
	for cr in w.void_spread.creatures:
		if Vector2(cr["pos"]).distance_to(at) < 4.0:
			return "fear"
	for s in w.weather.storms:
		if Vector2(s["pos"]).distance_to(at) < float(s["radius"]):
			return "fear"
	return ""


static func on_choice(w: World, effects: Dictionary, id: String) -> void:
	var p := w.peoples[w.player]
	if id.contains("plague"):
		everywhere(w, p, "plague")
		return
	var kind := ""
	if float(effects.get("pop", 0.0)) < 0.0 or float(effects.get("grief", 0.0)) > 0.0:
		kind = "mourn"
	elif effects.has("peace") or float(effects.get("blessing", 0.0)) > 0.0:
		kind = "feast"
	elif float(effects.get("gold", 0.0)) > 0.0:
		kind = "fair"
	elif float(effects.get("faith", 0.0)) > 0.0:
		kind = "prayer"
	var k := p.capital_index()
	if kind != "" and k >= 0:
		set_mood(w, p.season, p.settlements[k], kind)


static func on_power(w: World, p: People, id: String, at: Vector2, r: float) -> void:
	for q in w.peoples:
		var hit := 0
		for st in q.settlements:
			if (Vector2(st.pos) + Vector2(0.5, 0.5)).distance_to(at) <= r + 1.0:
				hit += 1
				set_mood(w, q.season, st, _reaction(id, q == p))
		if hit == 0 or q == p:
			continue
		if CURSE.has(id):
			Realm.hurt(w, q.season, p.season, float(CURSE[id]), "проклятие стихии")
			if p.season == w.player or q.season == w.player:
				w.log_event("%s проклинает %s за силу «%s»" % [World.PEOPLE[q.season], World.PEOPLE_GEN[p.season], Powers.LIST[id][0]])
		elif w.grudge.size() == 16:
			Relations.note(w, q.season, p.season, 8.0, "помог силой стихии")
			if p.season == w.player:
				w.log_event("%s благодарит тебя за дар" % World.PEOPLE[q.season])


static func _reaction(id: String, own: bool) -> String:
	if id == "plague":
		return "plague"
	if id in ["quake", "meteor"]:
		return "mourn"
	return "prayer" if own else "feast"
