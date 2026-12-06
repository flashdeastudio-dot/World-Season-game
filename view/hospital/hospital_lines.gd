@tool
class_name HospitalLines
extends RefCounted

const FIXED := {
	"mobile": "Игрушечный глобус над кроватью: пустыни, леса и льды. Совсем как мир из сна.",
	"drawings": "Четыре рисунка: лес, пламя, ветер и лёд. Подпись кривая, но твоя.",
	"fish": "Четыре рыбки: зелёная, рыжая, жёлтая и голубая. Пятая, чёрная, сидит в центре и не шевелится.",
	"heart": "Картина «Сердце». На табличке: «Не смотреть дольше трёх циклов».",
	"rug": "Ковёр с картой: четыре цвета по углам и тёмное пятно посередине. Кто-то здесь уже играл.",
	"monitor": "Монитор пищит. Если прислушаться, это мелодия из игры.",
}
const OLD_MAN := [
	"Старик: Я тоже однажды дошёл до Луны. Потом меня разбудили к обеду.",
	"Старик: Шах. Чёрные фигуры всегда ходят из центра доски, запомни.",
	"Старик: В мои времена великаны спускались с гор каждую зиму.",
]


static func text(h: Hospital, spot: String) -> String:
	var w := h.world
	var n := int(h.talks.get(spot, 0))
	match spot:
		"window":
			return "За окном ночь, внизу огни столицы %s. Они горят так же, как в игре." % World.PEOPLE_GEN[w.player]
		"bed":
			if not h.have.has("coin"):
				h.have["coin"] = true
				return "Под кроватью блестит монетка. Теперь она твоя."
			return "Кровать ещё тёплая. Можно было бы поспать ещё пару эпох."
		"calendar":
			return "Календарь исчёркан крестиками. Ты спал %d дней." % w.day
		"tv":
			return "В новостях: %s" % (w.events[0] if not w.events.is_empty() else "ничего не случилось")
		"oldman":
			return OLD_MAN[n % OLD_MAN.size()]
		"books":
			return "На полке книга «%s». На обложке твоё имя, внутри %d глав." % [Global.TITLE, w.rivalry.history.size()]
		"cartridge":
			h.have["cartridge"] = true
			return "Картридж «%s 2». На наклейке от руки: «скоро»." % Global.TITLE
		"cat":
			h.have["cat"] = true
			return "Кот мурлычет. На ошейнике написано «Безвременье». Теперь он ходит за тобой."
		"nurse":
			return _nurse(h, n)
		"doctor":
			return _doctor(h)
		"vending":
			return _vending(h)
	return FIXED.get(spot, "")


static func _nurse(h: Hospital, n: int) -> String:
	if h.have.has("key"):
		return "Медсестра: Только недолго, тебе нужен отдых."
	if n == 0:
		return "Медсестра: Проснулся! Мы уже не надеялись. Ты всё время что-то шептал про четыре народа."
	return "Медсестра: Компьютер в игровой, но там заперто. Ключ у доктора, он в столовой."


static func _doctor(h: Hospital) -> String:
	if h.have.has("key"):
		return "Доктор: Иди уже. И не засиживайся до утра."
	if h.have.has("coffee"):
		h.have["key"] = true
		h.have.erase("coffee")
		return "Доктор: О, кофе! Держи ключ от игровой. Пять минут, не больше."
	return "Доктор: Ключ от игровой? Сначала кофе. Без кофе я не доктор, а просто человек в халате."


static func _vending(h: Hospital) -> String:
	if h.have.has("key") or h.have.has("coffee"):
		return "Автомат мигает: «Спасибо за покупку»."
	if h.have.has("coin"):
		h.have.erase("coin")
		h.have["coffee"] = true
		return "Автомат прожевал монетку и выдал стакан кофе «Пламя». Горячо!"
	return "Автомат хочет монетку. Может, что-то закатилось под кровать?"


static func ticker(w: World) -> String:
	if w == null or w.events.is_empty():
		return "НОВОСТИ: ВСЁ СПОКОЙНО"
	var s: String = w.events[0].to_upper()
	var out := ""
	for k in s.length():
		out += s[k] if PixelFont.GLYPHS.has(s[k]) else " "
	return "НОВОСТИ: " + out
