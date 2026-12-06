@tool
class_name Victory
extends RefCounted

const TYPES := {
	"conquest": ["Завоевание", "все другие народы пали"],
	"domination": ["Господство", "половина мира под твоей стихией"],
	"science": ["Наука", "лунная колония: база 3, обсерватория 2, шахта гелия"],
	"faith": ["Единство", "%d дней подряд народ счастлив" % Balance.FAITH_GOAL_DAYS],
	"void": ["Победа над Безвременьем", "разбить Сердце %d раза" % Balance.VOID_WINS],
	"wonders": ["Чудеса", "владеть %d чудесами света" % Balance.WONDER_WINS],
	"mars": ["Новый дом", "Марс: 5 колоний и оживление 3"],
	"galaxy": ["Галактика", "захватить Ядро галактики"],
	"legend": ["Легенда стихий", "набрать %d славы в состязаниях" % roundi(Balance.LEGEND_GLORY)],
}


static func progress(w: World, type: String) -> float:
	var me: People = w.peoples[w.player]
	match type:
		"conquest":
			var fallen := 0
			for p in w.peoples:
				if p != me and (p.fallen or p.settlements.is_empty()):
					fallen += 1
			return fallen / 3.0
		"domination":
			return w.land_share(me.season) / Balance.DOMINATION_SHARE
		"science":
			return (mini(Space.level(me, "moon", "base"), 3) + mini(Space.level(me, "moon", "observatory"), 2) + mini(Space.level(me, "moon", "mine"), 1)) / 6.0
		"faith":
			return float(w.faith_days) / Balance.FAITH_GOAL_DAYS
		"void":
			return float(w.heart_broken) / Balance.VOID_WINS
		"wonders":
			return Wonders.owned(me).size() / float(Balance.WONDER_WINS)
		"mars":
			return (mini(Space.level(me, "mars", "colony"), 5) + mini(Space.level(me, "mars", "terra"), 3)) / 8.0
		"legend":
			return w.glory[me.season] / Balance.LEGEND_GLORY
		"galaxy":
			return 1.0 if int(w.galaxy.systems[1]["owner"]) == me.season else w.galaxy.owned(me.season) / float(w.galaxy.systems.size())
	return 0.0


static func update(w: World) -> void:
	if w.day % 10 != 0:
		return
	var me: People = w.peoples[w.player]
	w.faith_days = w.faith_days + 10 if me.happiness >= Balance.FAITH_HAPPY and not me.settlements.is_empty() else 0
	for type: String in TYPES:
		if not w.victories.has(type) and progress(w, type) >= 1.0:
			w.victories[type] = w.day
			w.add_glory(me.season, Balance.GLORY_VICTORY)
			w.notice = {"kind": "victory", "type": type}
			w.announce("Победа: %s! Мир живёт дальше." % TYPES[type][0])
			Annals.add(w, "victory", me.season, "Победа: %s." % TYPES[type][0], type)
