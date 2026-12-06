@tool
class_name Leaders
extends RefCounted

const NAMES := [
	["Ветла", "Цвета", "Ярина", "Любомир", "Злата"],
	["Ярослав", "Солнцеслава", "Жар", "Купава", "Дажень"],
	["Листава", "Рябина", "Велимир", "Златоус", "Ольха"],
	["Мороз", "Снежана", "Студень", "Белояр", "Инея"],
]
const TRAITS := {
	"warlike": ["Воинственный", -10.0, 1.5, "легко начинает войны, требует дани"],
	"merchant": ["Торговец", 10.0, 1.0, "любит торговлю, мирится за золото"],
	"sage": ["Мудрец", 5.0, 0.9, "ценит союзы и науку"],
	"pious": ["Добрый", 0.0, 1.0, "уважает счастливые народы"],
	"cautious": ["Осторожный", 0.0, 0.7, "не любит воевать, не идёт в чужие войны"],
}


static func generate(w: WorldCore) -> void:
	var keys := TRAITS.keys()
	for p in w.peoples:
		var names: Array = NAMES[p.season]
		p.leader = {"name": names[w.rng.randi() % names.size()], "trait": keys[w.rng.randi() % keys.size()]}


static func trait_of(p: People) -> String:
	return str(p.leader.get("trait", "cautious"))


static func title(p: People) -> String:
	if p.leader.is_empty():
		return World.PEOPLE[p.season]
	return "%s (%s)" % [p.leader["name"], str(TRAITS[trait_of(p)][0]).to_lower()]


static func base_opinion(p: People) -> float:
	return float(TRAITS[trait_of(p)][1])


static func war_temper(p: People) -> float:
	return float(TRAITS[trait_of(p)][2])
