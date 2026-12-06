@tool
class_name DiplomacyOffers
extends RefCounted


static func make(w: World) -> void:
	var me: People = w.peoples[w.player]
	if me.settlements.is_empty():
		return
	var start := w.rng.randi() % 4
	for k in 4:
		var s := (start + k) % 4
		var other: People = w.peoples[s]
		if s == w.player or other.fallen or other.settlements.is_empty():
			continue
		var kind := _kind_for(w, me, other)
		if kind != "":
			var gold := roundf(clampf(me.gold * 0.25, 60.0, 300.0)) if kind == "tribute" else 0.0
			w.offers.append({"from": s, "kind": kind, "gold": gold})
			w.log_event("%s: %s" % [World.PEOPLE[s], Diplomacy.OFFER_TEXT[kind][0]])
			return


static func _kind_for(w: World, me: People, other: People) -> String:
	var op := Diplomacy.opinion(w, other.season, me.season)
	var pact := Diplomacy.pact_of(w, other.season, me.season)
	var kind := ""
	if w.at_war(other.season, me.season):
		if Diplomacy.strength(other) < Diplomacy.strength(me) * 0.8 or other.happiness < 35.0:
			kind = "peace"
	elif Leaders.trait_of(other) == "warlike" and Diplomacy.strength(other) > Diplomacy.strength(me) * Balance.TRIBUTE_RATIO:
		kind = "tribute"
	elif pact == Diplomacy.NONE and op >= 20.0:
		kind = "trade"
	elif pact == Diplomacy.TRADE and op >= 50.0:
		kind = "alliance"
	return kind


static func current(w: World) -> Dictionary:
	return {} if w.offers.is_empty() else w.offers[0]


static func text(w: World, offer: Dictionary) -> Array[String]:
	var s: int = offer["from"]
	var kind: String = offer["kind"]
	var who: String = Leaders.title(w.peoples[s]) + ", " + World.PEOPLE[s]
	var body: String = Diplomacy.OFFER_TEXT[kind][1] % ([who, roundi(offer["gold"])] if kind == "tribute" else [who])
	return [Diplomacy.OFFER_TEXT[kind][0], body]


static func advisor_accepts(w: World) -> bool:
	var offer := current(w)
	if offer.is_empty():
		return false
	if offer["kind"] != "tribute":
		return true
	var me: People = w.peoples[w.player]
	return Diplomacy.strength(w.peoples[int(offer["from"])]) > Diplomacy.strength(me) * 1.5 and me.gold >= float(offer["gold"])


static func answer(w: World, accept: bool) -> void:
	var offer := current(w)
	if offer.is_empty():
		return
	w.offers.remove_at(0)
	var s: int = offer["from"]
	var me: People = w.peoples[w.player]
	match offer["kind"]:
		"trade", "alliance":
			if accept:
				Diplomacy.set_pact(w, s, me.season, Diplomacy.TRADE if offer["kind"] == "trade" else Diplomacy.ALLIANCE)
				w.announce("%s и %s заключили %s" % [World.PEOPLE[me.season], World.PEOPLE[s], "договор" if offer["kind"] == "trade" else "союз"])
			else:
				Relations.note(w, s, me.season, -5.0, "отверг наше предложение")
		"peace":
			if accept:
				w.ally(s, me.season, 100)
				w.announce("%s и %s заключили мир" % [World.PEOPLE[me.season], World.PEOPLE[s]])
		"tribute":
			_tribute(w, s, me, accept and me.gold >= float(offer["gold"]), float(offer["gold"]))


static func _tribute(w: World, s: int, me: People, pay: bool, gold: float) -> void:
	if pay:
		me.gold -= gold
		w.peoples[s].gold += gold
		Relations.note(w, s, me.season, 10.0, "заплатил дань")
		w.log_event("Дань выплачена: %d золота" % roundi(gold))
	elif not w.truce:
		w.declare_war(s, me.season)
		w.announce("%s объявил войну %s за отказ платить!" % [World.PEOPLE[s], World.PEOPLE_DAT[me.season]])
