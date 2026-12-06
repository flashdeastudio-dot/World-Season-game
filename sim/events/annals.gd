@tool
class_name Annals
extends RefCounted

const CAP := 240
const KINDS := {
	"dawn": "Начало",
	"era": "Новая эпоха",
	"wonder": "Чудо света",
	"war": "Война",
	"fall": "Падение",
	"omen": "Знамение",
	"law": "Совет народов",
	"goal": "Цель эпохи",
	"ruler": "Правитель",
	"sea": "Море",
	"crusher": "Сокрушитель",
	"victory": "Победа",
	"crisis": "Кризис",
}


static func add(w: WorldCore, kind: String, s: int, text: String, id: String = "") -> void:
	var list: Array[Dictionary] = w.plus.annals
	var era := w.peoples[s].era if s >= 0 and s < w.peoples.size() else 0
	list.append({"d": w.day, "k": kind, "s": s, "t": text, "id": id, "e": era})
	if list.size() > CAP:
		list.remove_at(1)


static func year(day: int) -> int:
	return Calendar.year(day)


static func of_kind(w: WorldCore, kind: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in w.plus.annals:
		if e["k"] == kind or kind == "":
			out.append(e)
	return out
