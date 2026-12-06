@tool
class_name Buildings
extends RefCounted

const ORDER := [
	"farm",
	"walls",
	"temple",
	"market",
	"workshop",
	"barracks",
	"hospital",
	"university",
	"aa",
	"airfield",
	"dronehub",
	"silo",
	"shield",
	"qshield",
	"spaceport",
	"dome",
	"he3_mine",
	"observatory",
	"moon_gun",
	"terraformer",
	"mars_gun",
	"sat_array",
	"orbital_shield",
	"hangar_bay"
]
const SPACE_ONLY := ["dome", "he3_mine", "observatory", "moon_gun", "terraformer", "mars_gun", "sat_array", "orbital_shield", "hangar_bay"]
const PLACES := {
	"moon": ["walls", "barracks", "dome", "he3_mine", "observatory", "moon_gun"],
	"mars": ["walls", "barracks", "dome", "terraformer", "mars_gun"],
	"orbit": ["walls", "dome", "sat_array", "orbital_shield", "hangar_bay"],
}
const NAMES := {
	"farm": "Поля",
	"walls": "Стены",
	"temple": "Дом общины",
	"workshop": "Мастерская",
	"barracks": "Казармы",
	"aa": "ПВО",
	"airfield": "Аэродром",
	"silo": "Ракетная шахта",
	"shield": "Щит ПРО",
	"spaceport": "Космодром",
	"market": "Рынок",
	"hospital": "Лечебница",
	"university": "Университет",
	"dronehub": "Ангар дронов",
	"qshield": "Квантовый щит",
	"dome": "Купол жизни",
	"he3_mine": "Шахта гелия-3",
	"observatory": "Обсерватория",
	"moon_gun": "Лунная пушка",
	"terraformer": "Терраформер",
	"mars_gun": "Марсианская пушка",
	"sat_array": "Спутниковая решётка",
	"orbital_shield": "Орбитальный щит",
	"hangar_bay": "Ангар флота",
}
const HINTS := {
	"farm": "рост жителей +25% за уровень",
	"walls": "защита города +25% за уровень",
	"temple": "держит землю стихии, довольство",
	"workshop": "технологии +15% за уровень",
	"barracks": "армии крупнее и сильнее",
	"aa": "сбивает чужие самолёты",
	"airfield": "самолёты-охотники и бомбардировщики",
	"silo": "ядерные ракеты",
	"shield": "сбивает ракеты рядом",
	"spaceport": "корабли бьют по Сердцу с орбиты",
	"market": "казна +10% за уровень",
	"hospital": "рост +15% за уровень, город быстрее отстраивается",
	"university": "наука +15% за уровень",
	"dronehub": "защита +15%, армии из дронов",
	"qshield": "гасит ракеты, удары с орбиты и бомбардировку",
	"dome": "воздух и тепло: рост +35% за уровень",
	"he3_mine": "гелий-3: казна народа растёт",
	"observatory": "наука народа растёт",
	"moon_gun": "бьёт по Земле и орбите сильнее ядерной ракеты, снаряд летит 2 недели",
	"terraformer": "оживляет пыль вокруг города, Марс зеленеет",
	"mars_gun": "бьёт по Луне, Земле и орбите, самый мощный удар",
	"sat_array": "связь и наука, довольство народа",
	"orbital_shield": "смягчает ядерные удары по нашим городам",
	"hangar_bay": "боевые корабли на орбите",
}
const AI_PRIORITY := [
	["farm", "walls"],
	["temple", "farm", "market", "walls", "barracks", "workshop"],
	["workshop", "hospital", "university", "walls", "barracks", "market", "farm", "temple"],
	["aa", "airfield", "workshop", "university", "silo", "walls"],
	["spaceport", "shield", "dronehub", "aa", "workshop", "silo"],
	["spaceport", "qshield", "shield", "dronehub", "workshop", "aa", "farm"],
	["spaceport", "qshield", "shield", "workshop", "farm", "walls"],
]


static func damage(w: WorldCore, st: Settlement, v: float) -> float:
	if level_of(st, "qshield") > 0 and st.qs >= 0.25:
		st.qs -= 0.25
		w.fx_add("wave", Vector2(st.pos) + Vector2(0.5, 0.5), 12, 4, 3.0)
		return 0.2
	st.dmg = clampf(st.dmg + v, 0.0, 1.0)
	return 1.0


static func repair(st: Settlement) -> void:
	var fix := Balance.DAMAGE_REPAIR * (1.0 + level_of(st, "hospital"))
	if st.dmg > 0.0:
		st.dmg = maxf(0.0, st.dmg - fix)
	if level_of(st, "qshield") > 0:
		st.qs = minf(1.0, st.qs + Balance.QSHIELD_RECHARGE)


static func share(p: People, id: String) -> float:
	return total(p, id) / maxf(1.0, p.settlements.size())


static func level_of(st: Settlement, id: String) -> int:
	var b: Dictionary = st.b
	return int(b.get(id, 0))


static func cost(st: Settlement, id: String) -> float:
	var def: Array = Balance.BUILDINGS[id]
	return float(def[1]) * (1.0 + level_of(st, id))


static func block_reason(p: People, st: Settlement, id: String) -> String:
	var def: Array = Balance.BUILDINGS[id]
	if level_of(st, id) >= int(def[2]):
		return "предел"
	if (p.body == "earth" and id in SPACE_ONLY) or (p.body != "earth" and not id in PLACES.get(p.body, [])):
		return "не здесь"
	if not TechTree.knows(p, Balance.BUILD_TECH[id]):
		return "нужно: %s" % TechTree.name_of(Balance.BUILD_TECH[id])
	if People.level(st.pop) < int(def[3]):
		return "нужен %s" % People.LEVEL_NAMES[int(def[3])].to_lower()
	if id in ["silo", "spaceport", "shield"] and _count(p, id) >= 1 and level_of(st, id) == 0:
		return "одно на народ"
	if p.gold < cost(st, id):
		return "казна %d" % roundi(cost(st, id))
	return Timber.block(p, st, id)


static func build(w: WorldCore, p: People, st: Settlement, id: String) -> bool:
	if block_reason(p, st, id) != "":
		return false
	Timber.pay(p, st, id)
	p.gold -= cost(st, id)
	if p.season == w.player:
		w.cue("build")
	if not true:
		st.b = {}
	var b: Dictionary = st.b
	b[id] = level_of(st, id) + 1
	if p.season == w.player:
		w.log_event("Построено: %s (ур. %d)" % [NAMES[id], b[id]])
	return true


static func total(p: People, id: String) -> int:
	var n := 0
	for st in p.settlements:
		n += level_of(st, id)
	return n


static func _count(p: People, id: String) -> int:
	var n := 0
	for st in p.settlements:
		if level_of(st, id) > 0:
			n += 1
	return n


static func migrate(p: People, k: int, fresh: bool) -> void:
	var st: Settlement = p.settlements[k]
	if not fresh:
		return
	var b := {}
	var lv := People.level(st.pop)
	var h := People.cell_hash(st.pos)
	if p.era >= 1 and lv >= 1 and h % 3 == 0:
		b["temple"] = 1
	if p.era >= 3 and lv >= 2:
		b["aa"] = 1
	if p.era >= 3 and lv >= 3 and h % 2 == 0:
		b["airfield"] = 1
	if p.era >= 1 and lv >= 2:
		b["walls"] = 1
	st.b = b
