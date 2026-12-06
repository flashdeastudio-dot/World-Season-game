@tool
class_name CityNames
extends RefCounted

const ROOTS := [
	["Дубр", "Берез", "Ольх", "Лип", "Клён", "Ясен", "Рябин", "Мох", "Цвет", "Роз"],
	["Жар", "Огн", "Искр", "Зно", "Солн", "Пламен", "Ярил", "Светл", "Злат", "Колос"],
	["Вихр", "Ветр", "Бор", "Стриж", "Облак", "Гул", "Шорох", "Свист", "Лист", "Туман"],
	["Снеж", "Мороз", "Лед", "Инеев", "Хлад", "Сугроб", "Бел", "Стуж", "Метел", "Кристал"],
]
const ENDS := ["ов", "ец", "ино", "ица", "ск", "ье", "ань", "ополь"]


static func of(st: Settlement, season: int) -> String:
	var h := People.cell_hash(st.pos)
	var roots: Array = ROOTS[clampi(season, 0, 3)]
	return String(roots[h % roots.size()]) + String(ENDS[(h / 7) % ENDS.size()])
