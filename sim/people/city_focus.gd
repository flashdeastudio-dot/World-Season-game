@tool
class_name CityFocus
extends RefCounted

const LIST := {
	"": ["Без уклона", "город развивается ровно"],
	"trade": ["Торговый", "казна народа растёт"],
	"science": ["Учёный", "наука идёт быстрее"],
	"war": ["Военный", "армии сильнее"],
	"faith": ["Дружный", "единство копится быстрее"],
	"grow": ["Хлебный", "жители прибывают быстрее"],
}
const KIND := {"gold": "trade", "science": "science", "army": "war", "faith": "faith", "growth": "grow"}
const BONUS := 0.25
const BY_TRAIT := {"warlike": "war", "merchant": "trade", "sage": "science", "pious": "faith", "cautious": "grow"}


static func of(st: Settlement) -> String:
	return st.focus


static func share(p: People, focus: String) -> float:
	if p.settlements.is_empty():
		return 0.0
	var n := 0
	for st in p.settlements:
		if of(st) == focus:
			n += 1
	return float(n) / p.settlements.size()


static func mult(p: People, kind: String) -> float:
	if not KIND.has(kind):
		return 1.0
	return 1.0 + BONUS * share(p, KIND[kind])


static func next(st: Settlement) -> String:
	var keys := LIST.keys()
	var focus: String = keys[(keys.find(of(st)) + 1) % keys.size()]
	st.focus = focus
	return focus


static func update(w: World) -> void:
	if w.day % 50 != 9:
		return
	var keys := LIST.keys()
	for p in w.peoples:
		if w.is_human(p.season):
			continue
		for k in p.settlements.size():
			var st: Settlement = p.settlements[k]
			if of(st) == "" and People.level(st.pop) >= 1:
				st.focus = BY_TRAIT.get(Leaders.trait_of(p), "grow") if k % 2 == 0 else keys[1 + People.cell_hash(st.pos) % (keys.size() - 1)]
