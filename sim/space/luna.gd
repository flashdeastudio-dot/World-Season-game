@tool
class_name Luna
extends RefCounted

const PREFIX := "luna:"
const POWERS := {
	"freeze": ["Остановить время", 2, "пустота замирает на %d дней" % Balance.LUNA_FREEZE_DAYS],
	"recharge": ["Вернуть силу", 1, "сила стихии готова сразу"],
	"insight": ["Озарение", 1, "наука +60% текущего исследования"],
}
const EVENTS := [
	{
		"id": "luna:rooms",
		"title": "Комнаты без времени",
		"text": "Экспедиция вошла в ровную комнату под реголитом. Часы встали, пыль висит в воздухе. На полу лежат кристаллы, тёплые, как Сердце.",
		"ai": 0,
		"opts":
		[
			{"t": "Забрать кристаллы", "d": "+2 кристалла времени", "e": {"crystals": 2.0}},
			{"t": "Изучить на месте", "d": "наука +80%", "e": {"science": 0.8}},
		],
	},
	{
		"id": "luna:echo",
		"title": "Эхо прошлого года",
		"text": "В кратере слышен голос. Кто-то по очереди зовёт по именам все четыре стихии, и твоё имя звучит последним.",
		"ai": 0,
		"opts":
		[
			{"t": "Ответить", "d": "единство растёт, +1 кристалл", "e": {"blessing": 15.0, "crystals": 1.0}},
			{"t": "Записать и уйти", "d": "наука +50%", "e": {"science": 0.5}},
		],
	},
	{
		"id": "luna:lake",
		"title": "Озеро под льдом",
		"text": "Бур прошёл лёд и упёрся в воду. Вода в этом озере старше мира, и в ней не тонет даже свет.",
		"ai": 1,
		"opts":
		[
			{"t": "Возить воду домой", "d": "жители +8%", "e": {"pop": 1.08}},
			{"t": "Продать соседям", "d": "+600 золота", "e": {"gold": 600.0}},
		],
	},
	{
		"id": "luna:wreck",
		"title": "Чужой обломок",
		"text": "Экспедиция нашла обломок чужой ракеты. В нём лежат карты Луны, нарисованные кем-то из соседних стихий.",
		"ai": 0,
		"opts":
		[
			{"t": "Вернуть хозяевам", "d": "соседи спокойнее", "e": {"tension": -0.3, "blessing": 5.0}},
			{"t": "Оставить карты себе", "d": "наука +60%, соседи злятся", "e": {"science": 0.6, "tension": 0.2}},
		],
	},
	{
		"id": "luna:shadow",
		"title": "Тень на дне кратера",
		"text": "На дне кратера лежит тень, которая не уходит даже под солнцем. Когда экспедиция подошла ближе, тень двинулась навстречу.",
		"ai": 0,
		"opts":
		[
			{"t": "Отступить", "d": "все живы, +1 кристалл", "e": {"crystals": 1.0}},
			{"t": "Ударить по тени", "d": "Сердцу урон 300, из пустоты лезут твари", "e": {"heart": 300.0, "creatures": 2}},
		],
	},
]

var crystals := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var freeze_until := 0


static func find(id: String) -> Dictionary:
	for e: Dictionary in EVENTS:
		if e["id"] == id:
			return e
	return {}


func frozen(w: WorldCore) -> bool:
	return w.day < freeze_until


func power_block(p: People, id: String) -> String:
	if crystals[p.season] < float(POWERS[id][1]):
		return "нужно кристаллов: %d" % int(POWERS[id][1])
	return ""


func use_power(w: World, p: People, id: String) -> bool:
	if power_block(p, id) != "":
		return false
	crystals[p.season] -= float(POWERS[id][1])
	match id:
		"freeze":
			freeze_until = maxi(freeze_until, w.day) + Balance.LUNA_FREEZE_DAYS
			w.announce("%s остановил время: пустота замерла" % World.PEOPLE[p.season])
		"recharge":
			w.cooldowns[p.season] = 0
		"insight":
			var target := p.research if p.research != "" else TechTree.auto_pick(p)
			p.progress += 0.6 * TechTree.cost_of(p, target)
	w.count_stat("chrono")
	return true


func update(w: World) -> void:
	if w.day % 60 == 0:
		for p in w.peoples:
			if p.techs.has("time_engine"):
				crystals[p.season] += 1.0
	for p in w.peoples:
		var moon := Bodies.cities(w, "moon", p.season)
		if moon <= 0:
			continue
		if (w.day + p.season * 11) % Balance.LUNA_RUINS_EVERY == 0:
			crystals[p.season] += 1.0 + (1.0 if p.moon.get("observatory", 0) > 0 else 0.0)
		if (w.day + p.season * 7) % Balance.LUNA_EVENT_EVERY == 0:
			_discover(w, p)
		if (w.day + p.season * 5) % 30 == 0 and p.auto(w):
			_ai(w, p)


func _discover(w: World, p: People) -> void:
	if p.season == w.player and w.choices.active.is_empty():
		var pick: Dictionary = EVENTS[w.rng.randi() % EVENTS.size()]
		w.choices.active = {"id": pick["id"], "day": w.day, "s": w.player}
		return
	crystals[p.season] += 1.0 + (1.0 if p.season == World.AUTUMN else 0.0)


func _ai(w: World, p: People) -> void:
	if crystals[p.season] >= 2.0 and w.share(World.VOID) > 0.2 and not frozen(w):
		use_power(w, p, "freeze")
	elif crystals[p.season] >= 3.0:
		use_power(w, p, "insight")


func to_dict() -> Dictionary:
	return {"crystals": crystals, "freeze_until": freeze_until}


func from_dict(d: Dictionary) -> void:
	crystals = PackedFloat32Array(d.get("crystals", [0.0, 0.0, 0.0, 0.0]))
	freeze_until = int(d.get("freeze_until", 0))
