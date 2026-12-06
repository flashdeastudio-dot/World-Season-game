@tool
class_name Goals
extends RefCounted

const LIST := [
	[["g0a", "Основать 4 города", "cities", 4], ["g0b", "Поставить 3 поля", "build:farm", 3], ["g0c", "Собрать 300 золота", "gold", 300]],
	[["g1a", "Построить 2 дома общины", "build:temple", 2], ["g1b", "Довести народ до 600 жителей", "pop", 600], ["g1c", "Построить чудо света", "wonders", 1]],
	[["g2a", "Открыть 2 порта", "ports", 2], ["g2b", "Поставить 3 мастерские", "build:workshop", 3], ["g2c", "Заключить союз", "allies", 1]],
	[["g3a", "Построить университет", "build:university", 1], ["g3b", "Спустить 2 военных корабля", "navy", 2], ["g3c", "Набрать 60 славы", "glory", 60]],
	[["g4a", "Построить космодром", "build:spaceport", 1], ["g4b", "Изучить 45 технологий", "techs", 45], ["g4c", "Три торговых корабля в пути", "trade", 3]],
	[["g5a", "Собрать 4 модуля на орбите", "modules", 4], ["g5b", "Довести народ до 3000 жителей", "pop", 3000], ["g5c", "Владеть 3 чудесами", "wonders", 3]],
	[["g6a", "Собрать 10 000 золота", "gold", 10000], ["g6b", "Иметь 4 боевых звездолёта", "fleet", 4], ["g6c", "Набрать 200 славы", "glory", 200]],
	[["g7a", "Изучить 70 технологий", "techs", 70], ["g7b", "Основать 12 городов", "cities", 12], ["g7c", "Держать довольство выше 80", "happy", 80]],
	[
		["g8a", "Владеть 3 звёздными системами", "systems", 3],
		["g8b", "Владеть 5 чудесами", "wonders", 5],
		["g8c", "Довести народ до 8000 жителей", "pop", 8000]
	],
	[["g9a", "Изучить 90 технологий", "techs", 90], ["g9b", "Владеть 6 звёздными системами", "systems", 6], ["g9c", "Набрать 600 славы", "glory", 600]],
]


static func value(w: World, p: People, metric: String) -> float:
	if metric.begins_with("build:"):
		return Buildings.total(p, metric.substr(6))
	match metric:
		"cities":
			return p.settlements.size()
		"pop":
			return p.total_pop()
		"gold":
			return p.gold
		"wonders":
			return Wonders.owned(p).size()
		"techs":
			return p.techs.size()
		"ports":
			return Sea.ports(w, p).size()
		"navy":
			return w.plus.sea.count(p.season, "war")
		"trade":
			return w.plus.sea.count(p.season, "trade")
		"allies":
			return _allies(w, p)
		"glory":
			return w.glory[p.season]
		"modules":
			return Space.modules(p)
		"fleet":
			return Fleet.ships(p)
		"systems":
			return w.galaxy.owned(p.season)
		"happy":
			return p.happiness
	return 0.0


static func _allies(w: World, p: People) -> int:
	var n := 0
	for q in w.peoples:
		if q != p and w.day < w.ally_until[w.pair(p.season, q.season)]:
			n += 1
	return n


static func current(w: World) -> Array:
	var me := w.peoples[w.player]
	return LIST[clampi(me.era, 0, LIST.size() - 1)]


static func done(w: World, id: String) -> bool:
	return w.plus.goals.has(id)


static func reward(era: int) -> float:
	return 150.0 * (era + 1)


static func update(w: World) -> void:
	if w.day % 10 != 3:
		return
	var me := w.peoples[w.player]
	if me.settlements.is_empty():
		return
	for g: Array in current(w):
		if done(w, g[0]) or value(w, me, g[2]) < float(g[3]):
			continue
		w.plus.goals[g[0]] = w.day
		me.gold += reward(me.era)
		w.add_glory(me.season, 8.0 + me.era * 2.0)
		w.announce("Цель эпохи выполнена: %s! Награда %d золота и слава." % [g[1], roundi(reward(me.era))])
		w.cue("achieve")
		Annals.add(w, "goal", me.season, "Выполнена цель эпохи: %s." % g[1], g[0])
