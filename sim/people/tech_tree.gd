@tool
class_name TechTree
extends RefCounted

const TECHS := {
	"agriculture": ["Земледелие", 0, 30.0, []],
	"masonry": ["Каменная кладка", 0, 30.0, []],
	"hunting": ["Охота", 0, 25.0, []],
	"pottery": ["Гончарство", 0, 35.0, []],
	"mysticism": ["Сказания", 0, 40.0, []],
	"harbors": ["Гавани", 0, 40.0, []],
	"caravans": ["Караваны", 0, 45.0, ["hunting"]],
	"bronze": ["Бронза", 1, 80.0, ["masonry"]],
	"faith": ["Единство", 1, 70.0, ["agriculture"]],
	"writing": ["Письменность", 1, 90.0, ["agriculture"]],
	"horses": ["Верховая езда", 1, 80.0, ["hunting"]],
	"philosophy": ["Философия", 1, 110.0, ["writing"]],
	"mathematics": ["Математика", 1, 100.0, ["masonry", "pottery"]],
	"bridges": ["Мосты", 1, 95.0, ["masonry"]],
	"piers": ["Причалы", 1, 75.0, ["harbors"]],
	"tactics": ["Тактика", 1, 100.0, ["bronze"]],
	"steam": ["Паровая машина", 2, 220.0, ["bronze", "writing"]],
	"gunpowder": ["Порох", 2, 200.0, ["bronze"]],
	"banking": ["Банки", 2, 200.0, ["writing"]],
	"printing": ["Книгопечатание", 2, 260.0, ["philosophy", "banking"]],
	"medicine": ["Медицина", 2, 240.0, ["philosophy"]],
	"theology": ["Обычаи", 2, 230.0, ["faith", "mysticism"]],
	"flight": ["Полёт", 3, 500.0, ["steam"]],
	"radar": ["Радар", 3, 480.0, ["steam", "gunpowder"]],
	"rocketry": ["Ракетостроение", 3, 600.0, ["gunpowder", "steam"]],
	"nuclear": ["Ядерный распад", 3, 800.0, ["rocketry"]],
	"electricity": ["Электричество", 3, 560.0, ["steam", "mathematics"]],
	"railways": ["Железные дороги", 3, 520.0, ["steam"]],
	"spaceflight": ["Космонавтика", 4, 1200.0, ["rocketry"]],
	"computers": ["Компьютеры", 4, 1000.0, ["radar"]],
	"shields": ["Противоракетная оборона", 4, 1100.0, ["radar", "rocketry"]],
	"internet": ["Всемирная сеть", 4, 1300.0, ["computers", "electricity"]],
	"genetics": ["Генетика", 4, 1250.0, ["computers", "medicine"]],
	"orbital": ["Орбитальная станция", 5, 2200.0, ["spaceflight"]],
	"lasers": ["Орбитальные лазеры", 5, 2600.0, ["orbital", "computers"]],
	"fusion": ["Термоядерный синтез", 5, 2400.0, ["computers"]],
	"robotics": ["Робототехника", 5, 2600.0, ["computers", "railways"]],
	"ai_mind": ["Разум машин", 5, 3000.0, ["robotics", "internet"]],
	"moonbase": ["Лунная база", 6, 4000.0, ["orbital"]],
	"helium3": ["Гелий-3", 6, 4500.0, ["moonbase", "fusion"]],
	"massdriver": ["Лунная катапульта", 6, 5200.0, ["moonbase", "lasers"]],
	"terraform": ["Терраформинг", 6, 5000.0, ["moonbase", "genetics"]],
	"mars_ship": ["Марсианский корабль", 7, 7000.0, ["helium3", "massdriver"]],
	"mars_colony": ["Колонии Марса", 7, 8000.0, ["mars_ship", "terraform"]],
	"mars_terra": ["Оживление Марса", 7, 9500.0, ["mars_colony"]],
	"time_engine": ["Машина времени", 7, 11000.0, ["mars_colony", "ai_mind"]],
	"drones": ["Дроны", 4, 1200.0, ["computers", "flight"]],
	"warp": ["Варп-двигатель", 6, 5000.0, ["orbital", "fusion"]],
	"humanism": ["Гуманизм", 1, 120.0, ["writing"]],
	"iron_will": ["Железная воля", 1, 120.0, ["bronze"]],
	"free_thought": ["Свобода мысли", 2, 280.0, ["philosophy"]],
	"theocracy": ["Народное собрание", 2, 280.0, ["faith", "philosophy"]],
	"peace_doctrine": ["Доктрина мира", 3, 600.0, ["printing"]],
	"total_war": ["Тотальная война", 3, 600.0, ["gunpowder"]],
	"cyborgs": ["Киборги", 4, 1400.0, ["drones"]],
	"gene_craft": ["Генное ремесло", 4, 1400.0, ["genetics"]],
	"quantum": ["Квантовые щиты", 5, 2800.0, ["fusion"]],
	"orbital_bombard": ["Орбитальная бомбардировка", 5, 2800.0, ["lasers"]],
	"exodus": ["Исход к звёздам", 6, 5200.0, ["moonbase"]],
	"earth_first": ["Земля прежде всего", 6, 5200.0, ["terraform"]],
	"fishing": ["Рыболовство", 0, 30.0, []],
	"weaving": ["Ткачество", 0, 35.0, []],
	"fire_rites": ["Огненные праздники", 0, 35.0, ["mysticism"]],
	"currency": ["Монета", 1, 90.0, ["pottery", "writing"]],
	"roads": ["Дороги", 1, 85.0, ["horses"]],
	"astronomy": ["Астрономия", 1, 110.0, ["mathematics", "mysticism"]],
	"navigation": ["Навигация", 2, 240.0, ["astronomy", "banking"]],
	"chemistry": ["Химия", 2, 250.0, ["medicine", "mathematics"]],
	"architecture": ["Архитектура", 2, 230.0, ["mathematics", "printing"]],
	"radio": ["Радио", 3, 540.0, ["electricity"]],
	"antibiotics": ["Антибиотики", 3, 560.0, ["medicine", "electricity"]],
	"steel": ["Сталь", 3, 520.0, ["railways"]],
	"satellites": ["Спутники связи", 4, 1200.0, ["spaceflight", "computers"]],
	"biotech": ["Биотехнологии", 4, 1250.0, ["genetics"]],
	"cyber": ["Кибербезопасность", 4, 1150.0, ["internet"]],
	"nanotech": ["Нанотехнологии", 5, 2700.0, ["robotics", "fusion"]],
	"vr_world": ["Виртуальные миры", 5, 2600.0, ["ai_mind"]],
	"space_elevator": ["Космический лифт", 5, 2900.0, ["orbital", "robotics"]],
	"lunar_farms": ["Лунные фермы", 6, 4800.0, ["moonbase", "biotech"]],
	"dark_matter": ["Тёмная материя", 6, 5400.0, ["fusion", "helium3"]],
	"mars_cities": ["Города Марса", 7, 9000.0, ["mars_colony"]],
	"mind_link": ["Мыслесвязь", 7, 10000.0, ["ai_mind", "mars_ship"]],
	"planet_shield": ["Планетарный щит", 7, 9500.0, ["fusion", "mars_ship"]],
	"hyperlanes": ["Гиперпути", 8, 15000.0, ["warp", "mars_ship"]],
	"xenology": ["Ксенология", 8, 16000.0, ["hyperlanes"]],
	"core_path": ["Путь к Ядру", 8, 22000.0, ["hyperlanes"]],
	"star_forge": ["Звёздная кузня", 8, 17000.0, ["hyperlanes", "nanotech"]],
	"arcology": ["Аркологии", 8, 16500.0, ["mars_cities"]],
	"galactic_net": ["Галактическая сеть", 8, 18000.0, ["xenology", "mind_link"]],
	"dyson": ["Сфера Дайсона", 8, 20000.0, ["star_forge", "dark_matter"]],
	"uplift": ["Возвышение", 9, 26000.0, ["galactic_net"]],
	"pocket_worlds": ["Карманные миры", 9, 30000.0, ["dyson"]],
	"matter_song": ["Песнь материи", 9, 32000.0, ["star_forge", "arcology"]],
	"time_lords": ["Власть над временем", 9, 34000.0, ["time_engine", "dyson"]],
	"eternal_peace": ["Вечный мир", 9, 36000.0, ["uplift"]],
	"ascension": ["Возвышение", 9, 40000.0, ["time_lords", "uplift"]],
	"sails": ["Парус и киль", 1, 85.0, ["harbors"]],
	"shipyards": ["Верфи", 2, 230.0, ["navigation"]],
	"ironclads": ["Броненосцы", 3, 540.0, ["shipyards", "steel"]],
	"submarines": ["Подводные лодки", 4, 1150.0, ["ironclads"]],
	"carriers": ["Авианосцы", 5, 2500.0, ["submarines", "flight"]],
	"sea_domes": ["Подводные купола", 7, 9000.0, ["carriers"]],
	"palisade": ["Частокол и праща", 0, 30.0, ["hunting"]],
	"ballista": ["Баллисты", 1, 90.0, ["palisade", "mathematics"]],
	"catapult": ["Катапульты", 1, 110.0, ["ballista"]],
	"trebuchet": ["Требушеты", 2, 210.0, ["catapult"]],
	"bombard": ["Бомбарды", 2, 250.0, ["trebuchet", "gunpowder"]],
	"bastions": ["Бастионы", 2, 260.0, ["bombard", "architecture"]],
	"rifled_guns": ["Нарезные орудия", 3, 540.0, ["bombard", "steel"]],
	"coast_guns": ["Береговые батареи", 3, 520.0, ["rifled_guns", "harbors"]],
	"rocket_arty": ["Реактивная артиллерия", 4, 1150.0, ["rifled_guns", "rocketry"]],
	"precision": ["Высокоточные снаряды", 5, 2500.0, ["rocket_arty", "computers"]],
	"railgun": ["Рельсотроны", 6, 5000.0, ["precision", "fusion"]],
	"rods": ["Жезлы с орбиты", 7, 9500.0, ["railgun", "orbital"]],
	"relativistic": ["Релятивистские снаряды", 8, 17000.0, ["rods", "warp"]],
	"star_lance": ["Звёздное копьё", 9, 30000.0, ["relativistic", "dyson"]],
}
const RIVALS := {
	"humanism": "iron_will",
	"iron_will": "humanism",
	"free_thought": "theocracy",
	"theocracy": "free_thought",
	"peace_doctrine": "total_war",
	"total_war": "peace_doctrine",
	"cyborgs": "gene_craft",
	"gene_craft": "cyborgs",
	"quantum": "orbital_bombard",
	"orbital_bombard": "quantum",
	"exodus": "earth_first",
	"earth_first": "exodus",
}
const GIVEN := {"harbors": 1, "caravans": 1, "bridges": 2, "piers": 2, "tactics": 2}
const UNLOCKS := {
	"agriculture": "Поля",
	"harbors": "порты, морская торговля, посадка войск в порту",
	"caravans": "караваны между городами",
	"bridges": "мосты через узкие реки",
	"piers": "армия строит причал на берегу",
	"tactics": "армии сами вступают в бой в поле",
	"masonry": "Стены",
	"hunting": "лучники",
	"bronze": "Казармы, мечники",
	"faith": "Дом общины",
	"writing": "Мастерская",
	"horses": "рыцари",
	"steam": "заводы, армии за реку",
	"gunpowder": "стрелки и пушки",
	"banking": "казна +25%",
	"flight": "Аэродром",
	"radar": "ПВО",
	"rocketry": "ракеты",
	"nuclear": "Ракетная шахта",
	"spaceflight": "Космодром",
	"computers": "наука +25%",
	"shields": "Щит ПРО",
	"orbital": "модули орбиты",
	"lasers": "лазер с орбиты по земле",
	"fusion": "энергия орбиты",
	"moonbase": "лунная база",
	"helium3": "шахты гелия-3",
	"massdriver": "удары с Луны",
	"pottery": "казна +10%",
	"mysticism": "единство +25%",
	"philosophy": "наука +15%",
	"mathematics": "защита +10%",
	"printing": "наука +15%",
	"medicine": "рост +15%",
	"theology": "единство +35%",
	"electricity": "казна +15%",
	"railways": "армии +10%",
	"internet": "наука +20%",
	"genetics": "рост +20%",
	"robotics": "армии +20%",
	"ai_mind": "наука +25%",
	"terraform": "рост +15%",
	"mars_ship": "Марсианский флот",
	"mars_colony": "колонии и фермы Марса",
	"mars_terra": "оживление Марса",
	"time_engine": "кристалл времени раз в 60 дней",
	"drones": "рои дронов в армиях, Ангар дронов",
	"warp": "межзвёздные корабли, галактика",
	"core_path": "флоты летят к Ядру галактики; нужно 20 систем под полным контролем",
	"humanism": "довольство +8, рост +10%",
	"iron_will": "армии +20%",
	"free_thought": "наука +20%",
	"theocracy": "единство +50%",
	"peace_doctrine": "казна +20%",
	"total_war": "армии +25%",
	"cyborgs": "армии +20%, больше дронов",
	"gene_craft": "рост +25%",
	"quantum": "Квантовый щит для городов",
	"orbital_bombard": "флот бомбит города и высаживает десант",
	"exodus": "космос дешевле на 30%",
	"earth_first": "защита +25%",
	"fishing": "рост +5%",
	"weaving": "казна +5%",
	"fire_rites": "единство +15%",
	"currency": "казна +10%",
	"roads": "армии +5%",
	"astronomy": "наука +10%",
	"navigation": "казна +10%",
	"chemistry": "наука +10%",
	"architecture": "защита +10%",
	"radio": "наука +10%",
	"antibiotics": "рост +15%",
	"steel": "армии +10%",
	"satellites": "казна +10%",
	"biotech": "рост +10%",
	"cyber": "защита +15%",
	"nanotech": "армии +10%",
	"vr_world": "наука +10%",
	"space_elevator": "казна +15%",
	"lunar_farms": "рост +10%",
	"dark_matter": "наука +15%",
	"mars_cities": "рост +15%",
	"mind_link": "наука +20%",
	"planet_shield": "защита +20%",
	"hyperlanes": "казна +15%",
	"xenology": "казна +10%",
	"star_forge": "армии +20%",
	"arcology": "рост +20%",
	"galactic_net": "наука +20%",
	"dyson": "наука +25%",
	"uplift": "рост +20%",
	"pocket_worlds": "казна +20%",
	"matter_song": "армии +25%",
	"time_lords": "наука +30%",
	"eternal_peace": "защита +30%",
	"ascension": "единство +50%, народ становится легендой",
	"sails": "войска плывут быстрее, корабли крепче",
	"shipyards": "войска плывут быстрее, корабли крепче",
	"ironclads": "броня кораблей с войсками",
	"submarines": "войска плывут быстрее, корабли крепче",
	"carriers": "корабли почти не топятся",
	"sea_domes": "флот быстрее и крепче",
	"palisade": "города стреляют по врагу на своей земле, оборона +15%",
	"ballista": "дальше и сильнее огонь городов, осада +10%",
	"catapult": "огонь городов и осада сильнее",
	"trebuchet": "огонь городов и осада сильнее",
	"bombard": "огонь городов и осада сильнее",
	"bastions": "крепости: оборона городов +30%",
	"rifled_guns": "огонь городов и осада сильнее",
	"coast_guns": "береговые батареи топят корабли и десант",
	"rocket_arty": "огонь городов и осада сильнее",
	"precision": "огонь городов и осада сильнее",
	"railgun": "огонь городов и осада сильнее",
	"rods": "огонь городов и осада сильнее",
	"relativistic": "огонь городов и осада сильнее",
	"star_lance": "огонь городов и осада сильнее",
}
const BONUS := {
	"pottery": ["gold", 0.1],
	"mysticism": ["faith", 0.25],
	"philosophy": ["science", 0.15],
	"mathematics": ["defense", 0.1],
	"printing": ["science", 0.15],
	"medicine": ["growth", 0.15],
	"theology": ["faith", 0.35],
	"electricity": ["gold", 0.15],
	"railways": ["army", 0.1],
	"internet": ["science", 0.2],
	"genetics": ["growth", 0.2],
	"robotics": ["army", 0.2],
	"ai_mind": ["science", 0.25],
	"terraform": ["growth", 0.15],
	"humanism": ["happy", 0.08],
	"iron_will": ["army", 0.2],
	"free_thought": ["science", 0.2],
	"theocracy": ["faith", 0.5],
	"peace_doctrine": ["gold", 0.2],
	"total_war": ["army", 0.25],
	"cyborgs": ["army", 0.2],
	"gene_craft": ["growth", 0.25],
	"earth_first": ["defense", 0.25],
	"fishing": ["growth", 0.05],
	"weaving": ["gold", 0.05],
	"fire_rites": ["faith", 0.15],
	"currency": ["gold", 0.1],
	"roads": ["army", 0.05],
	"astronomy": ["science", 0.1],
	"navigation": ["gold", 0.1],
	"chemistry": ["science", 0.1],
	"architecture": ["defense", 0.1],
	"radio": ["science", 0.1],
	"antibiotics": ["growth", 0.15],
	"steel": ["army", 0.1],
	"satellites": ["gold", 0.1],
	"biotech": ["growth", 0.1],
	"cyber": ["defense", 0.15],
	"nanotech": ["army", 0.1],
	"vr_world": ["science", 0.1],
	"space_elevator": ["gold", 0.15],
	"lunar_farms": ["growth", 0.1],
	"dark_matter": ["science", 0.15],
	"mars_cities": ["growth", 0.15],
	"mind_link": ["science", 0.2],
	"planet_shield": ["defense", 0.2],
	"hyperlanes": ["gold", 0.15],
	"xenology": ["gold", 0.1],
	"star_forge": ["army", 0.2],
	"arcology": ["growth", 0.2],
	"galactic_net": ["science", 0.2],
	"dyson": ["science", 0.25],
	"uplift": ["growth", 0.2],
	"pocket_worlds": ["gold", 0.2],
	"matter_song": ["army", 0.25],
	"time_lords": ["science", 0.3],
	"eternal_peace": ["defense", 0.3],
	"ascension": ["faith", 0.5],
}
const FUTURE := "future"
const FUTURE_COST := 45000.0
const FUTURE_GROWTH := 1.15


static func bonus(p: People, kind: String) -> float:
	var key := p.techs.size() * 16 + p.era
	if p.bonus_key != key:
		p.bonus_key = key
		p.bonus_cache.clear()
	if p.bonus_cache.has(kind):
		return p.bonus_cache[kind]
	var m := 1.0
	for id: String in BONUS:
		if BONUS[id][0] == kind and p.techs.has(id):
			m += float(BONUS[id][1])
	p.bonus_cache[kind] = m
	return m


static func name_of(id: String) -> String:
	if id == FUTURE:
		return "Будущая технология"
	return TECHS[id][0]


static func cost_of(p: People, id: String) -> float:
	if id == FUTURE:
		return FUTURE_COST * pow(FUTURE_GROWTH, p.future_level)
	return TECHS[id][2]


static func closed(p: People, id: String) -> bool:
	return RIVALS.has(id) and p.techs.has(RIVALS[id])


static func available(p: People, id: String) -> bool:
	if p.techs.has(id) or closed(p, id):
		return false
	if id == "core_path" and p.stars < Balance.CORE_STARS:
		return false
	for req: String in TECHS[id][3]:
		if not p.techs.has(req):
			return false
	return true


static func options(p: People) -> Array[String]:
	var out: Array[String] = []
	for id: String in TECHS:
		if available(p, id):
			out.append(id)
	if out.is_empty():
		out.append(FUTURE)
	return out


static func auto_pick(p: People) -> String:
	var best := ""
	var best_cost := 1e12
	for id in options(p):
		var c := cost_of(p, id) * (0.8 if TECHS.get(id, ["", 0])[1] > p.era else 1.0)
		if c < best_cost:
			best_cost = c
			best = id
	return best


static func update(w: World, p: People, points: float) -> void:
	if p.research != "" and p.research != FUTURE and not available(p, p.research):
		p.research = ""
	TechBranches.next(p)
	if p.research == "" and picks_itself(w, p):
		p.research = auto_pick(p)
	p.progress += points
	if p.research == "":
		return
	var cost := cost_of(p, p.research)
	if p.progress < cost:
		return
	if Realm.bot_wait(w, p, p.research):
		p.progress = minf(p.progress, cost)
		for id in options(p):
			if not Realm.bot_wait(w, p, id):
				p.research = id
				break
		return
	p.progress -= cost
	var done := p.research
	p.research = ""
	if done == FUTURE:
		p.future_level += 1
		if p.season == w.player:
			w.log_event("Будущая технология %d изучена" % p.future_level)
		return
	p.techs[done] = true
	if p.season == w.player:
		w.choices.flags["learned_" + done] = w.day
	var col: int = TECHS[done][1]
	if p.season == w.player:
		w.cue("research")
	if RIVALS.has(done):
		w.announce("%s выбрал путь: %s. Путь «%s» закрыт навсегда." % [World.PEOPLE[p.season], TECHS[done][0], TECHS[RIVALS[done]][0]])
		if p.season == w.player:
			w.scene("doctrine")
	if p.season == w.player:
		w.log_event("Изучено: %s (%s)" % [TECHS[done][0], UNLOCKS[done]])
	if col > p.era:
		p.era = col
		Pioneers.on_era(w, p, col)
		if p.season == w.player:
			w.scene("era")
			if Pioneers.first_of(w, col) != p.season:
				Annals.add(w, "era", p.season, "%s вступил в эпоху %s." % [World.PEOPLE[p.season], People.ERA_GEN[col]], str(col))
		w.announce("%s вступил в эпоху %s!" % [World.PEOPLE[p.season], People.ERA_GEN[col]])


static func picks_itself(w: World, p: People) -> bool:
	return p.season != w.player or w.auto_research or w.day < Balance.FIRST_RESEARCH_CHOICE


static func knows(p: People, id: String) -> bool:
	return id == "" or p.techs.has(id)


static func migrate(p: People) -> void:
	for id: String in GIVEN:
		if p.era >= int(GIVEN[id]) and not p.techs.is_empty():
			p.techs[id] = true
	if not p.techs.is_empty():
		return
	for id: String in TECHS:
		if int(TECHS[id][1]) <= p.era:
			p.techs[id] = true
