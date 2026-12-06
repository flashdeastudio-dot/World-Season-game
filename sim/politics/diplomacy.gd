@tool
class_name Diplomacy
extends RefCounted

const NONE := 0
const TRADE := 1
const ALLIANCE := 2
const ACTIONS := ["peace", "oath", "trade", "alliance", "gift", "tribute", "war"]
const OFFER_TEXT := {
	"trade": ["Торговый договор", "%s предлагает торговать: золото обеим сторонам на 300 дней."],
	"alliance": ["Предложение союза", "%s предлагает союз: вместе воевать и не нападать друг на друга."],
	"peace": ["Мирные переговоры", "%s просит мира."],
	"tribute": ["Требование дани", "%s требует %d золота. Отказ может стать поводом для войны."],
}


static func reset(w: WorldDiplomacy) -> void:
	w.opinion = PackedFloat32Array()
	w.opinion.resize(16)
	w.grudge = PackedFloat32Array()
	w.grudge.resize(16)
	w.pact = PackedByteArray()
	w.pact.resize(16)
	w.pact_until = PackedInt32Array()
	w.pact_until.resize(16)
	w.offers.clear()
	w.next_offer = 200
	for a in 4:
		for b in 4:
			w.opinion[a * 4 + b] = Leaders.base_opinion(w.peoples[a])


static func opinion(w: WorldDiplomacy, a: int, b: int) -> float:
	return w.opinion[a * 4 + b]


static func pact_of(w: WorldDiplomacy, a: int, b: int) -> int:
	return w.pact[w.pair(a, b)]


static func set_pact(w: WorldDiplomacy, a: int, b: int, kind: int) -> void:
	var k := w.pair(a, b)
	w.pact[k] = kind
	w.pact_until[k] = w.day + Balance.PACT_DAYS if kind != NONE else 0


static func strength(p: People) -> float:
	var s := p.total_pop()
	for a in p.armies:
		s += a.size * 0.5
	return s


static func update(w: World) -> void:
	if w.day % 10 == 0:
		_trade_income(w)
	if w.day % 20 == 0:
		_opinions(w)
		_expire(w)
		_calls_to_arms(w)
	if w.day % 40 == 0:
		_ai_pacts(w)
		Relations.ai_oaths(w)
		Relations.grievances(w)
	if w.day >= w.next_offer and w.offers.is_empty():
		w.next_offer = w.day + w.rng.randi_range(Balance.OFFER_GAP_MIN, Balance.OFFER_GAP_MAX)
		DiplomacyOffers.make(w)
	if not w.offers.is_empty() and ChoiceEvents.auto(w):
		DiplomacyOffers.answer(w, DiplomacyOffers.advisor_accepts(w))


static func _trade_income(w: World) -> void:
	for a in 4:
		for b in range(a + 1, 4):
			if pact_of(w, a, b) == TRADE:
				for s: int in [a, b]:
					var p: People = w.peoples[s]
					p.gold += Balance.TRADE_GOLD * (1.5 if Leaders.trait_of(p) == "merchant" else 1.0)


static func _opinions(w: World) -> void:
	for a in 4:
		for b in 4:
			if a == b:
				continue
			var target := Relations.target(w, a, b) - Realm.coalition(w, b)
			var k := a * 4 + b
			w.opinion[k] = clampf(w.opinion[k] + (target - w.opinion[k]) * 0.25, -100.0, 100.0)


static func _common_enemy(w: World, a: int, b: int) -> bool:
	for e in 4:
		if e != a and e != b and w.at_war(a, e) and w.at_war(b, e):
			return true
	return false


static func _expire(w: World) -> void:
	for a in 4:
		for b in range(a + 1, 4):
			var k := w.pair(a, b)
			if w.pact[k] != NONE and w.day >= w.pact_until[k]:
				var renew := opinion(w, a, b) > 20.0 and opinion(w, b, a) > 20.0 and a != w.player and b != w.player
				if renew:
					w.pact_until[k] = w.day + Balance.PACT_DAYS
				else:
					w.pact[k] = NONE
					w.log_event("Договор %s и %s истёк" % [World.PEOPLE_GEN[a], World.PEOPLE_GEN[b]])


static func _ai_pacts(w: World) -> void:
	for a in 4:
		for b in range(a + 1, 4):
			if a == w.player or b == w.player or w.at_war(a, b) or w.peoples[a].settlements.is_empty() or w.peoples[b].settlements.is_empty():
				continue
			var trust := minf(opinion(w, a, b), opinion(w, b, a))
			var pact := pact_of(w, a, b)
			var want := 6.0 * (Goods.missing(w, a, b) + Goods.missing(w, b, a))
			if pact == NONE and trust + want >= 10.0:
				set_pact(w, a, b, TRADE)
				w.log_event("%s и %s начали торговать" % [World.PEOPLE[a], World.PEOPLE[b]])
			elif pact == TRADE and trust >= 35.0:
				set_pact(w, a, b, ALLIANCE)
				w.announce("%s и %s заключили союз" % [World.PEOPLE[a], World.PEOPLE[b]])


static func _calls_to_arms(w: World) -> void:
	if w.truce:
		return
	for a in 4:
		for b in 4:
			if a == b or pact_of(w, a, b) != ALLIANCE or Leaders.trait_of(w.peoples[b]) == "cautious" or w.peoples[b].settlements.is_empty():
				continue
			for e in 4:
				if e != a and e != b and w.at_war(a, e) and Relations.aggressor(w, a, e) == e and not w.at_war(b, e) and pact_of(w, b, e) != ALLIANCE:
					w.declare_war(b, e)
					w.announce("%s вступил в войну на стороне союзника: %s" % [World.PEOPLE[b], World.PEOPLE[a]])


static func ai_war_bias(w: WorldDiplomacy, a: int, b: int) -> float:
	if pact_of(w, a, b) == ALLIANCE:
		return 0.0
	return (Leaders.war_temper(w.peoples[a]) + Leaders.war_temper(w.peoples[b])) * 0.5


static func to_dict(w: WorldDiplomacy) -> Dictionary:
	return {"opinion": w.opinion, "grudge": w.grudge, "pact": w.pact, "pact_until": w.pact_until, "offers": w.offers, "next_offer": w.next_offer}


static func from_dict(w: WorldDiplomacy, d: Dictionary) -> void:
	if d.is_empty():
		reset(w)
		return
	w.opinion = d["opinion"]
	w.grudge = d["grudge"]
	w.pact = d["pact"]
	w.pact_until = d["pact_until"]
	w.offers.assign(d["offers"])
	w.next_offer = int(d["next_offer"])
