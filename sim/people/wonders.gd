@tool
class_name Wonders
extends RefCounted

const LIST := {
	"garden": ["Великий сад", "agriculture", 600.0, "рост жителей +20% во всех городах"],
	"circle": ["Каменный круг", "faith", 750.0, "довольство +8"],
	"wall": ["Великая стена", "bronze", 900.0, "защита городов +25%"],
	"library": ["Библиотека стихий", "writing", 1050.0, "наука +25%"],
	"colossus": ["Колосс торговли", "banking", 1800.0, "казна +30%"],
	"ark": ["Ковчег", "rocketry", 3000.0, "ядерная зима не трогает народ"],
	"observatory": ["Небесная обсерватория", "computers", 3900.0, "наука +30%"],
	"clock": ["Часы мира", "spaceflight", 5250.0, "сила стихии заряжается на 30% быстрее"],
	"vault": ["Хранилище времени", "moonbase", 9000.0, "пустота слабее на 25%, Сердце получает +50% урона"],
	"lighthouse": ["Великий маяк", "navigation", 2400.0, "казна +20%"],
	"radio": ["Башня голосов", "radio", 4200.0, "наука +15%"],
	"ring": ["Орбитальное кольцо", "space_elevator", 12000.0, "рост жителей +20%"],
	"gate": ["Звёздные врата", "hyperlanes", 24000.0, "армии +25%"],
	"temple": ["Дом Вечности", "ascension", 40000.0, "наука +25% и рост +25%"],
}
const KEY := "w_"


static func owned(p: People) -> Array[String]:
	var out: Array[String] = []
	for st in p.settlements:
		var b: Dictionary = st.b
		for key: String in b:
			if key.begins_with(KEY):
				out.append(key.substr(KEY.length()))
	return out


static func has(p: People, id: String) -> bool:
	for st in p.settlements:
		if st.b.has(KEY + id):
			return true
	return false


static func owner(w: WorldCore, id: String) -> People:
	for p in w.peoples:
		if has(p, id):
			return p
	return null


static func in_city(st: Settlement) -> String:
	for key: String in st.b:
		if key.begins_with(KEY):
			return key.substr(KEY.length())
	return ""


static func block_reason(w: World, p: People, st: Settlement, id: String) -> String:
	var def: Array = LIST[id]
	var holder := owner(w, id)
	if holder != null:
		return "уже у %s" % World.PEOPLE_GEN[holder.season]
	if not TechTree.knows(p, def[1]):
		return "нужно: %s" % TechTree.name_of(def[1])
	if id == "vault" and not w.choices.flags.has("vault_known") and p.season == w.player:
		return "откроется по сюжету"
	if in_city(st) != "":
		return "в городе уже есть чудо"
	if People.level(st.pop) < 2:
		return "нужен город"
	if p.gold < float(def[2]):
		return "казна %d" % roundi(def[2])
	return ""


static func build(w: World, p: People, st: Settlement, id: String) -> bool:
	if block_reason(w, p, st, id) != "":
		return false
	p.gold -= float(LIST[id][2])
	st.b[KEY + id] = 1
	w.count_stat("wonders")
	w.cue("wonder")
	w.announce("%s построил чудо света: %s!" % [World.PEOPLE[p.season], LIST[id][0]])
	Annals.add(w, "wonder", p.season, "%s построил чудо света: %s." % [World.PEOPLE[p.season], LIST[id][0]], id)
	if p.season == w.player:
		w.scene("wonder:" + id)
	return true


static func ai_build(w: World, p: People) -> bool:
	for st in p.settlements:
		if People.level(st.pop) < 2 or in_city(st) != "":
			continue
		for id: String in LIST:
			if p.gold >= float(LIST[id][2]) * 1.5 and build(w, p, st, id):
				return true
		return false
	return false


static func mult(p: People, kind: String) -> float:
	var m := 1.0
	match kind:
		"growth":
			m += (0.2 if has(p, "garden") else 0.0) + (0.2 if has(p, "ring") else 0.0) + (0.25 if has(p, "temple") else 0.0)
		"science":
			m += (0.25 if has(p, "library") else 0.0) + (0.3 if has(p, "observatory") else 0.0)
			m += (0.15 if has(p, "radio") else 0.0) + (0.25 if has(p, "temple") else 0.0)
		"gold":
			m += (0.3 if has(p, "colossus") else 0.0) + (0.2 if has(p, "lighthouse") else 0.0)
		"army":
			m += 0.25 if has(p, "gate") else 0.0
		"defense":
			m += 0.25 if has(p, "wall") else 0.0
		"cooldown":
			m -= 0.3 if has(p, "clock") else 0.0
	return m


static func void_dampened(w: WorldCore) -> bool:
	return owner(w, "vault") != null
