@tool
class_name DiplomacyActions
extends RefCounted

const LABELS := {
	"peace": "Мир",
	"oath": "Клятва",
	"war": "Война",
	"alliance": "Союз",
	"trade": "Торговля",
	"gift": "Подарок %d" % roundi(Balance.GIFT_GOLD),
	"tribute": "Дань",
}


static func block(w: World, s: int, kind: String) -> String:
	var me: People = w.peoples[w.player]
	var other: People = w.peoples[s]
	if other.fallen or other.settlements.is_empty():
		return "народ пал"
	if not Contact.met(w, me.season, s):
		return "мы ещё не встречались"
	var at_war := w.at_war(me.season, s)
	var pact := Diplomacy.pact_of(w, me.season, s)
	var reason := ""
	match kind:
		"peace":
			reason = WarWeary.peace_block(w, me.season, s) if at_war else "нет войны"
		"war":
			reason = "перемирие" if w.truce else ("уже война" if at_war else WarWeary.war_block(w, me.season, s))
		"alliance":
			reason = "идёт война" if at_war else ("уже союз" if pact == Diplomacy.ALLIANCE else "")
		"trade":
			reason = "идёт война" if at_war else ("уже договор" if pact != Diplomacy.NONE else "")
		"gift":
			reason = "казна %d" % roundi(Balance.GIFT_GOLD) if me.gold < Balance.GIFT_GOLD else ""
		"tribute":
			reason = "идёт война" if at_war else ""
		"oath":
			reason = "идёт война" if at_war else ("клятва уже есть" if Relations.oath(w, me.season, s) else "")
	return reason


static func act(w: World, s: int, kind: String) -> String:
	var reason := block(w, s, kind)
	if reason != "":
		return reason
	var me: People = w.peoples[w.player]
	var other: People = w.peoples[s]
	var op := Diplomacy.opinion(w, s, me.season)
	var name := Leaders.title(other)
	var result := ""
	match kind:
		"peace":
			result = _peace(w, me, other, op)
		"oath":
			if op >= 0.0:
				Relations.swear(w, me.season, s)
				result = "%s клянётся не нападать 10 лет" % name
			else:
				Relations.note(w, s, me.season, -2.0, "навязчивые просьбы")
				result = "%s не доверяет нам: %d" % [name, roundi(op)]
		"war":
			w.declare_war(me.season, s)
			w.announce("%s объявил войну %s!" % [World.PEOPLE[me.season], World.PEOPLE_DAT[s]])
			result = "Война объявлена"
		"alliance":
			result = _pact(w, me, other, op, Diplomacy.ALLIANCE, Balance.ALLY_OPINION - (10.0 if Leaders.trait_of(other) == "sage" else 0.0))
		"trade":
			result = _pact(w, me, other, op, Diplomacy.TRADE, Balance.TRADE_OPINION - (20.0 if Leaders.trait_of(other) == "merchant" else 0.0))
		"gift":
			me.gold -= Balance.GIFT_GOLD
			other.gold += Balance.GIFT_GOLD
			Relations.note(w, s, me.season, Balance.GIFT_OPINION, "подарок")
			w.opinion[s * 4 + me.season] = minf(100.0, w.opinion[s * 4 + me.season] + Balance.GIFT_OPINION)
			result = "%s благодарит за подарок" % name
		"tribute":
			result = _tribute(w, me, other, op)
	return result


static func _pact(w: World, me: People, other: People, op: float, kind: int, need: float) -> String:
	var name := Leaders.title(other)
	if op < need:
		Relations.note(w, other.season, me.season, -3.0, "навязчивые просьбы")
		return "%s отказывает: отношение %d, нужно %d" % [name, roundi(op), roundi(need)]
	Diplomacy.set_pact(w, me.season, other.season, kind)
	var what := "союз" if kind == Diplomacy.ALLIANCE else "торговый договор"
	w.announce("%s и %s заключили %s" % [World.PEOPLE[me.season], World.PEOPLE[other.season], what])
	return "%s согласен на %s" % [name, what]


static func _peace(w: World, me: People, other: People, op: float) -> String:
	var losing := Diplomacy.strength(other) < Diplomacy.strength(me) * 0.8
	var weary := w.day - w.war_since[w.pair(me.season, other.season)] > 200 or other.happiness < 35.0
	var easy := Leaders.trait_of(other) in ["cautious", "merchant"]
	if losing or weary or easy or op > 0.0:
		w.ally(me.season, other.season, WarWeary.PEACE_LOCK)
		w.announce("%s и %s заключили мир" % [World.PEOPLE[me.season], World.PEOPLE[other.season]])
		return "Мир заключён"
	var price := roundf(clampf(Diplomacy.strength(other) * 0.1, 50.0, 400.0))
	if me.gold >= price:
		me.gold -= price
		other.gold += price
		w.ally(me.season, other.season, WarWeary.PEACE_LOCK)
		w.announce("%s купил мир у %s за %d золота" % [World.PEOPLE[me.season], World.PEOPLE_GEN[other.season], roundi(price)])
		return "Мир за %d золота" % roundi(price)
	return "%s хочет %d золота за мир" % [Leaders.title(other), roundi(price)]


static func _tribute(w: World, me: People, other: People, op: float) -> String:
	if Diplomacy.strength(me) >= Diplomacy.strength(other) * Balance.TRIBUTE_RATIO and op < 60.0:
		var paid := roundf(minf(other.gold * Balance.TRIBUTE_SHARE, 400.0))
		other.gold -= paid
		me.gold += paid
		Relations.note(w, other.season, me.season, -25.0, "взял с нас дань")
		return "%s платит дань: %d золота" % [Leaders.title(other), roundi(paid)]
	Relations.note(w, other.season, me.season, -35.0, "требовал дань")
	w.tension[w.pair(me.season, other.season)] += 0.5
	if Leaders.trait_of(other) == "warlike" and not w.truce:
		w.declare_war(other.season, me.season)
		w.announce("%s ответил на требование войной!" % World.PEOPLE[other.season])
	return "%s отказывается платить" % Leaders.title(other)
