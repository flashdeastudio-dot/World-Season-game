@tool
class_name Rivalry
extends RefCounted

const CONTESTS := {
	"harvest": ["Праздник урожая", "вырастить больше всех жителей", "pop"],
	"science": ["Состязание мудрецов", "набрать больше всех знаний", "tech"],
	"fair": ["Ярмарка стихий", "заработать больше всех золота", "earned"],
	"land": ["Спор о землях", "прибавить больше всех земли", "land"],
	"builders": ["Состязание зодчих", "построить больше всех", "builds"],
	"faith": ["Праздник единства", "собрать больше всех единства", "faith"],
	"tourney": ["Турнир полководцев", "иметь к концу самую сильную армию", "army"],
}
const FIRSTS := {
	"era1": ["первым построил королевство", "era", 1],
	"era2": ["первым вошёл в индустрию", "era", 2],
	"era3": ["первым поднял самолёты", "era", 3],
	"era4": ["первым вошёл в эпоху космоса", "era", 4],
	"orbit": ["первым вышел на орбиту", "orbit", 1],
	"moon": ["первым ступил на Луну", "moon", 1],
	"mars": ["первым основал колонию на Марсе", "mars", 1],
	"wonder": ["первым построил чудо света", "wonder", 1],
	"tech30": ["первым изучил 30 технологий", "techs", 30],
}

var contest := {}
var next_day := Balance.CONTEST_FIRST
var past: Array[Dictionary] = []
var firsts := {}
var history: Array[Dictionary] = []


static func measure(w: World, p: People, metric: String) -> float:
	var v := 0.0
	match metric:
		"pop":
			v = p.total_pop()
		"tech":
			v = p.tech
		"earned":
			v = p.earned
		"land":
			v = w.counts[p.season]
		"builds":
			for st in p.settlements:
				for key: String in st.b:
					v += float(st.b[key])
			v += Space.modules(p)
		"faith":
			v = p.faith_total
		"army":
			for a in p.armies:
				v += Combat.attack_of(w, p, a)
	return v


static func is_delta(metric: String) -> bool:
	return metric != "army"


func scores(w: World) -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	if contest.is_empty():
		return out
	var metric: String = CONTESTS[contest["id"]][2]
	var base: Array = contest["base"]
	for p in w.peoples:
		if p.fallen or p.settlements.is_empty():
			continue
		var v := measure(w, p, metric)
		out[p.season] = v - float(base[p.season]) if is_delta(metric) else v
	return out


func standings(w: World) -> Array[int]:
	var sc := scores(w)
	var order: Array[int] = [0, 1, 2, 3]
	order.sort_custom(func(a: int, b: int) -> bool: return sc[a] > sc[b] if sc[a] != sc[b] else a < b)
	return order


func days_left(w: World) -> int:
	return maxi(0, int(contest.get("end", w.day)) - w.day)


func update(w: World) -> void:
	if contest.is_empty() and w.day >= next_day:
		_start(w)
	elif not contest.is_empty() and w.day >= int(contest["end"]):
		_finish(w)
	if w.day % 10 == 0:
		_check_firsts(w)
	if w.day % 30 == 0:
		_absorb(w)
	if w.day % 50 == 0:
		_sample(w)


func _start(w: World) -> void:
	var ids: Array = CONTESTS.keys()
	var id: String = ids[w.rng.randi() % ids.size()]
	if not past.is_empty() and past[-1]["id"] == id:
		id = ids[(ids.find(id) + 1) % ids.size()]
	var base: Array = []
	for p in w.peoples:
		base.append(measure(w, p, CONTESTS[id][2]))
	contest = {"id": id, "start": w.day, "end": w.day + Balance.CONTEST_DAYS, "base": base}
	w.announce("Состязание стихий: %s! Цель: %s за %d дней." % [CONTESTS[id][0], CONTESTS[id][1], Balance.CONTEST_DAYS])


func _finish(w: World) -> void:
	var order := standings(w)
	var sc := scores(w)
	var winner := order[0]
	var id: String = contest["id"]
	if sc[winner] <= 0.0:
		winner = -1
	if winner >= 0:
		var p: People = w.peoples[winner]
		w.add_glory(winner, Balance.GLORY_WIN)
		w.add_glory(order[1], Balance.GLORY_SECOND)
		p.gold += 200.0 + 150.0 * p.era
		p.blessing = maxf(p.blessing, 10.0)
		w.announce("%s: победил %s! Слава +%d, награда в казну." % [CONTESTS[id][0], World.PEOPLE[winner], roundi(Balance.GLORY_WIN)])
		w.cue("fanfare" if winner == w.player else "contest")
		if winner == w.player:
			w.notice = {"kind": "contest", "id": id, "winner": winner}
	past.append({"id": id, "winner": winner, "day": w.day})
	if past.size() > 30:
		past.pop_front()
	contest = {}
	next_day = w.day + Balance.CONTEST_GAP - Balance.CONTEST_DAYS


func wins_of(s: int) -> int:
	var n := 0
	for c in past:
		if int(c["winner"]) == s:
			n += 1
	return n


func _check_firsts(w: World) -> void:
	for key: String in FIRSTS:
		if firsts.has(key):
			continue
		var def: Array = FIRSTS[key]
		for p in w.peoples:
			if not p.fallen and _reached(p, def[1], int(def[2])):
				firsts[key] = p.season
				w.add_glory(p.season, Balance.GLORY_FIRST)
				w.announce("Рекорд эпохи: %s %s! Слава +%d." % [World.PEOPLE[p.season], def[0], roundi(Balance.GLORY_FIRST)])
				break


func _reached(p: People, kind: String, v: int) -> bool:
	var have := 0
	match kind:
		"era":
			have = p.era
		"orbit":
			have = Space.level(p, "orbit", "station")
		"moon":
			have = Space.level(p, "moon", "base")
		"mars":
			have = Space.level(p, "mars", "colony")
		"wonder":
			have = Wonders.owned(p).size()
		"techs":
			have = p.techs.size()
	return have >= v


func _absorb(w: World) -> void:
	for weak in w.peoples:
		if weak.fallen or w.is_human(weak.season) or weak.settlements.is_empty():
			continue
		for strong in w.peoples:
			if strong == weak or strong.fallen or not w.at_war(strong.season, weak.season):
				continue
			if Diplomacy.strength(weak) > Diplomacy.strength(strong) * Balance.ABSORB_SHARE:
				continue
			if weak.settlements.size() > Balance.ABSORB_CITIES:
				_cede(w, weak, strong)
				return
			while not weak.settlements.is_empty():
				w.transfer_settlement(weak, 0, strong)
			weak.armies.clear()
			weak.fallen = true
			w.add_glory(strong.season, Balance.GLORY_VICTORY)
			Annals.add(w, "fall", weak.season, "%s покорил %s." % [World.PEOPLE[strong.season], World.PEOPLE[weak.season]])
			w.announce("%s покорил %s. Этот народ склонился навсегда." % [World.PEOPLE[strong.season], World.PEOPLE[weak.season]])
			return


func _cede(w: World, weak: People, strong: People) -> void:
	var k := strong.capital_index()
	var home := Vector2(strong.settlements[k].pos) if k >= 0 else Vector2.ZERO
	var best := 0
	for i in weak.settlements.size():
		if Vector2(weak.settlements[i].pos).distance_to(home) < Vector2(weak.settlements[best].pos).distance_to(home):
			best = i
	w.transfer_settlement(weak, best, strong)
	w.announce("%s уступил город %s, чтобы выжить" % [World.PEOPLE[weak.season], World.PEOPLE_DAT[strong.season]])


func _sample(w: World) -> void:
	var pop: Array = []
	var land: Array = []
	var glory: Array = []
	for p in w.peoples:
		pop.append(roundi(p.total_pop()))
		land.append(snappedf(w.land_share(p.season), 0.001))
		glory.append(w.glory[p.season])
	history.append({"d": w.day, "pop": pop, "land": land, "glory": glory, "void": snappedf(w.share(World.VOID), 0.001)})
	if history.size() > 160:
		var kept: Array[Dictionary] = []
		for k in history.size():
			if k % 2 == 0:
				kept.append(history[k])
		history = kept


func to_dict() -> Dictionary:
	return {"contest": contest, "next_day": next_day, "past": past, "firsts": firsts, "history": history}


func from_dict(d: Dictionary) -> void:
	contest = d.get("contest", {})
	next_day = int(d.get("next_day", Balance.CONTEST_FIRST))
	past.assign(d.get("past", []))
	firsts = d.get("firsts", {})
	history.assign(d.get("history", []))
