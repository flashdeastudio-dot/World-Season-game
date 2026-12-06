@tool
class_name Achievements
extends RefCounted

const LIST := [
	["cities", "Градостроитель", "десять городов у одного народа"],
	["space", "К звёздам", "дойти до эпохи Космоса"],
	["moon", "Лунный народ", "дойти до эпохи Луны"],
	["wonder", "Чудо света", "построить чудо в своём городе"],
	["heart", "Сердце разбито", "разбить Сердце Безвременья"],
	["stars", "Звёздная держава", "владеть пятью звёздными системами"],
	["galaxy", "Конец пути", "захватить Ядро галактики"],
	["crusher", "Раскалывающий миры", "расколоть планету Сокрушителем"],
	["greats", "Эпоха гениев", "дождаться трёх великих людей"],
	["rich", "Золотой век", "собрать 50 000 золота"],
	["peace", "Тысяча мирных дней", "прожить 1000 дней без единой войны"],
	["dream", "Сновидец", "найти все секреты больницы"],
	["trade", "Великий путь", "шесть своих караванов в пути одновременно"],
	["grudge", "Враг навеки", "чтобы кто-то запомнил тебе тяжёлую обиду"],
	["heat", "Жаркий мир", "довести климат до 60%"],
	["friends", "Вместе веселее", "сыграть по сети с другом"],
	["pioneer", "Первопроходец", "первым в мире войти в новую эпоху"],
	["omens", "Свидетель знамений", "увидеть затмение, сияние и звездопад"],
]
const TIPS := [
	["tip_galaxy", "Галактика: колесо мыши приближает, двойной клик открывает систему."],
	["tip_caravan", "Совет: караваны сами ходят по дорогам и приносят золото. Защищай дороги от врагов."],
	["tip_great", "Совет: родился великий человек. Призови его в панели народа (сними выбор города)."],
	["tip_spy", "Совет: в дипломатии (D) есть шпионы: чертежи, диверсия, смута."],
	["tip_climate", "Совет: климат теплеет. Термоядерный синтез почти убирает выбросы заводов."],
	["tip_crusher", "Совет: с четырьмя системами можно заложить Сокрушитель миров в панели галактики."],
	["tip_help", "Совет: F1 открывает справочник по всем механикам игры."],
]


static func unlocked(id: String) -> bool:
	var got: Dictionary = Global.legacy.get("ach", {})
	return got.has(id)


static func count() -> int:
	var got: Dictionary = Global.legacy.get("ach", {})
	return got.size()


static func _met(w: World, id: String) -> bool:
	var me := w.peoples[w.player]
	var g := w.galaxy
	match id:
		"cities":
			return me.settlements.size() >= 10
		"space":
			return me.era >= 4
		"moon":
			return me.era >= 6
		"wonder":
			return me.settlements.any(func(st: Settlement) -> bool: return Wonders.in_city(st) != "")
		"heart":
			return w.heart_broken > 0
		"stars":
			return g.owned(w.player) >= 5
		"galaxy":
			return g.ended
		"crusher":
			return Crusher.own(g, w.player) >= 0 and int(w.stats.get("worlds_broken", 0)) > 0
		"greats":
			return me.great_need >= 60.0 * pow(1.45, 3) - 1.0
		"rich":
			return me.gold >= 50000.0
		"peace":
			return w.day >= 1000 and not w.scenes_seen.has("war")
		"dream":
			return int(Global.legacy.get("secrets", 0)) >= Hospital.EGGS.size()
	return _met_more(w, id)


static func _met_more(w: World, id: String) -> bool:
	match id:
		"trade":
			return w.caravans.filter(func(c: Dictionary) -> bool: return int(c["o"]) == w.player).size() >= 6
		"grudge":
			for s in 4:
				if w.memory.size() == 16 and w.memory[s * 4 + w.player] >= 60.0:
					return true
		"heat":
			return w.climate >= 60.0
		"friends":
			return w.net and w.humans.size() >= 2
		"pioneer":
			return Pioneers.count(w, w.player) > 0
		"omens":
			return Omens.KINDS.keys().all(func(k: String) -> bool: return w.scenes_seen.has(k))
	return false


static func check(w: World) -> Array[String]:
	var out: Array[String] = []
	if w == null or Global.bench:
		return out
	var got: Dictionary = Global.legacy.get("ach", {})
	for row: Array in LIST:
		if not got.has(row[0]) and _met(w, row[0]):
			got[row[0]] = true
			out.append("Достижение: %s. %s." % [row[1], row[2]])
	if not out.is_empty():
		Global.legacy["ach"] = got
		Global.save_settings()
	return out


static func tip(w: World) -> String:
	if w == null or Global.bench:
		return ""
	var seen: Dictionary = Global.legacy.get("tips", {})
	for row: Array in TIPS:
		if not seen.has(row[0]) and _tip_due(w, row[0]):
			seen[row[0]] = true
			Global.legacy["tips"] = seen
			Global.save_settings()
			return row[1]
	return ""


static func _tip_due(w: World, id: String) -> bool:
	var me := w.peoples[w.player]
	match id:
		"tip_galaxy":
			return Galaxy.open_for(me)
		"tip_caravan":
			return w.caravans.any(func(c: Dictionary) -> bool: return int(c["o"]) == w.player)
		"tip_great":
			return not me.greats.is_empty()
		"tip_spy":
			return me.era >= 2
		"tip_climate":
			return w.climate >= 25.0
		"tip_crusher":
			return Crusher.build_block(w, me) == "" or w.galaxy.owned(w.player) >= Crusher.NEED_SYSTEMS
		"tip_help":
			return w.day >= 30
	return false
