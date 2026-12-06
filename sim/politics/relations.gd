@tool
class_name Relations
extends RefCounted

const KEY := "ledger"
const OATH := "oath_"
const AGGRESSOR := "agg_"
const MEMORY := Calendar.YEAR * 10
const CAP := 60
const STAGES := [[-50.0, "вражда"], [-15.0, "соперничество"], [20.0, "соседство"], [55.0, "дружба"], [999.0, "братство"]]
const COLORS := [Color("ff5a5a"), Color("ff9a5c"), Color("a3adcc"), Color("7ee08a"), Color("ffd25e")]
const WAR_AT := -50.0
const WAR_EDGE := 1.2


static func note(w: WorldCore, holder: int, about: int, v: float, text: String) -> void:
	if holder == about or holder < 0 or about < 0 or holder > 3 or about > 3:
		return
	var list: Array = w.choices.flags.get(KEY, [])
	for e: Dictionary in list:
		if int(e["a"]) == holder and int(e["b"]) == about and e["t"] == text and w.day - int(e["d"]) < 120:
			e["v"] = clampf(float(e["v"]) + v, -80.0, 80.0)
			e["d"] = w.day
			w.choices.flags[KEY] = list
			return
	list.append({"a": holder, "b": about, "v": v, "t": text, "d": w.day})
	while list.size() > CAP:
		list.pop_front()
	w.choices.flags[KEY] = list


static func everyone(w: WorldCore, about: int, v: float, text: String) -> void:
	for s in 4:
		note(w, s, about, v, text)


static func weight(w: WorldCore, e: Dictionary) -> float:
	return float(e["v"]) * clampf(1.0 - float(w.day - int(e["d"])) / MEMORY, 0.0, 1.0)


static func reasons(w: WorldCore, holder: int, about: int) -> Array:
	var out: Array = []
	for e: Dictionary in w.choices.flags.get(KEY, []):
		if int(e["a"]) == holder and int(e["b"]) == about:
			var v := weight(w, e)
			if absf(v) >= 1.0:
				out.append([v, String(e["t"])])
	for r: Array in situation(w, holder, about):
		out.append(r)
	out.sort_custom(func(x: Array, y: Array) -> bool: return absf(float(x[0])) > absf(float(y[0])))
	return out


static func memory(w: WorldCore, holder: int, about: int) -> float:
	var sum := 0.0
	for e: Dictionary in w.choices.flags.get(KEY, []):
		if int(e["a"]) == holder and int(e["b"]) == about:
			sum += weight(w, e)
	return sum


static func situation(w: WorldCore, a: int, b: int) -> Array:
	var out: Array = []
	var k: int = w.pair(a, b)
	if w.at_war(a, b):
		out.append([-30.0, "идёт война"])
	var pact := Diplomacy.pact_of(w, a, b) if w.pact.size() == 16 else 0
	if pact == Diplomacy.TRADE:
		out.append([15.0, "торгуем"])
	elif pact == Diplomacy.ALLIANCE:
		out.append([30.0, "союзники"])
	if oath(w, a, b):
		out.append([12.0, "клятва ненападения"])
	for e in 4:
		if e != a and e != b and w.at_war(a, e) and w.at_war(b, e):
			out.append([15.0, "общий враг"])
			break
	var friction := minf(15.0, w.tension[k] * 10.0) if w.tension.size() == 16 else 0.0
	if friction >= 2.0:
		out.append([-friction, "тесные границы"])
	var envy := minf(10.0, Deposits.envy(w.peoples[a], w.peoples[b]) * 30.0)
	if envy >= 2.0:
		out.append([-envy, "завидуем их богатствам"])
	return out


static func target(w: WorldCore, a: int, b: int) -> float:
	var t := Leaders.base_opinion(w.peoples[a]) + memory(w, a, b)
	for r: Array in situation(w, a, b):
		t += float(r[0])
	return clampf(t, -100.0, 100.0)


static func stage(v: float) -> int:
	for k in STAGES.size():
		if v < float(STAGES[k][0]):
			return k
	return STAGES.size() - 1


static func stage_name(v: float) -> String:
	return STAGES[stage(v)][1]


static func oath(w: WorldCore, a: int, b: int) -> bool:
	return int(w.choices.flags.get(OATH + str(w.pair(a, b)), -1)) > w.day


static func swear(w: World, a: int, b: int) -> void:
	w.choices.flags[OATH + str(w.pair(a, b))] = w.day + MEMORY
	note(w, a, b, 10.0, "поклялись не нападать")
	note(w, b, a, 10.0, "поклялись не нападать")
	w.announce("%s и %s поклялись не нападать друг на друга 10 лет" % [World.PEOPLE[a], World.PEOPLE[b]])


static func on_war(w: World, a: int, b: int) -> void:
	w.choices.flags[AGGRESSOR + str(w.pair(a, b))] = a
	note(w, b, a, -40.0, "объявил нам войну")
	if oath(w, a, b):
		w.choices.flags.erase(OATH + str(w.pair(a, b)))
		everyone(w, a, -30.0, "нарушил клятву")
		w.announce("%s нарушил клятву! Теперь ему не верит никто." % World.PEOPLE[a])


static func aggressor(w: WorldCore, a: int, b: int) -> int:
	return int(w.choices.flags.get(AGGRESSOR + str(w.pair(a, b)), -1))


static func ai_war(w: World, a: int, b: int) -> bool:
	var pa: People = w.peoples[a]
	var pb: People = w.peoples[b]
	if w.truce or oath(w, a, b) or not Contact.met(w, a, b) or w.day <= w.ally_until[w.pair(a, b)] or pa.weary > 40.0:
		return false
	if Diplomacy.pact_of(w, a, b) == Diplomacy.ALLIANCE or Diplomacy.opinion(w, a, b) > WAR_AT or memory(w, a, b) > -10.0:
		return false
	if Diplomacy.strength(pa) < Diplomacy.strength(pb) * WAR_EDGE:
		return false
	return w.rng.randf() < 0.25 * Leaders.war_temper(pa)


static func ai_oaths(w: World) -> void:
	for a in 4:
		for b in range(a + 1, 4):
			if a == w.player or b == w.player or oath(w, a, b) or w.at_war(a, b) or not Contact.met(w, a, b):
				continue
			if Diplomacy.opinion(w, a, b) >= 10.0 and Diplomacy.opinion(w, b, a) >= 10.0 and w.rng.randf() < 0.3:
				swear(w, a, b)


static func grievances(w: World) -> void:
	for a in 4:
		for b in range(a + 1, 4):
			if w.at_war(a, b) or not Contact.met(w, a, b) or oath(w, a, b):
				continue
			var friction: float = w.tension[w.pair(a, b)]
			if friction > 0.4:
				note(w, a, b, -4.0 * friction, "спорные земли")
				note(w, b, a, -4.0 * friction, "спорные земли")
