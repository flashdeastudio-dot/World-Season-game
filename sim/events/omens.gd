@tool
class_name Omens
extends RefCounted

const FIRST_DAY := 320
const GAP := [520, 900]
const KINDS := {
	"eclipse": ["Затмение", 4, "Луна закрыла солнце. Народы в тревоге, армии в страхе."],
	"aurora": ["Небесное сияние", 8, "Над миром переливаются зелёные огни. Жители выходят на улицы."],
	"starfall": ["Звездопад", 6, "Ночь за ночью с неба падают звёзды. Одна упала совсем рядом."],
}
const DREAD := 0.85
const EVENTS := [
	{
		"id": "omen_eclipse",
		"title": "Затмение",
		"text":
		"Днём наступила ночь. Чёрный диск закрыл солнце, вокруг него горит белая корона. Старейшины кричат о гневе небес, звездочёты спокойно что-то считают.",
		"req": [],
		"queued": true,
		"ai": 0,
		"art": "comet",
		"opts":
		[
			{"t": "Собраться всем народом", "d": "единство сильно растёт", "e": {"blessing": 22.0, "faith": 30.0}},
			{"t": "Слушать звездочётов", "d": "наука +40%", "e": {"science": 0.4}},
		],
	},
	{
		"id": "omen_aurora",
		"title": "Небесное сияние",
		"text": "Ночное небо горит зелёным и лиловым. Дети не спят, старики вспоминают легенды, а купцы уже продают сияние в бутылках.",
		"req": [],
		"queued": true,
		"ai": 0,
		"art": "comet",
		"opts":
		[
			{"t": "Праздник огней", "d": "-60 золота, жители счастливы", "e": {"gold": -60.0, "blessing": 18.0}},
			{"t": "Записать в летопись", "d": "слава народа растёт", "e": {"glory": 25.0}},
		],
	},
	{
		"id": "omen_starfall",
		"title": "Упавшая звезда",
		"text": "За холмами упала звезда. В воронке лежит камень, тёплый, как хлеб из печи, и тяжёлый, как железо.",
		"req": [],
		"queued": true,
		"ai": 0,
		"art": "comet",
		"opts":
		[
			{"t": "Добыть небесный металл", "d": "новое месторождение железа", "e": {"deposit": "iron", "gold": 60.0}},
			{"t": "Загадать желание", "d": "+250 золота и немного единства", "e": {"gold": 250.0, "blessing": 8.0}},
		],
	},
]


static func active(w: WorldCore) -> String:
	return String(w.omen.get("kind", ""))


static func strength(w: WorldCore) -> float:
	if active(w) == "":
		return 0.0
	var total := float(int(w.omen["until"]) - int(w.omen["start"]))
	var f := float(w.day - int(w.omen["start"])) / maxf(1.0, total)
	return clampf(minf(f * 4.0, (1.0 - f) * 4.0), 0.0, 1.0)


static func update(w: World) -> void:
	if active(w) != "":
		if w.day >= int(w.omen["until"]):
			w.omen = {}
		return
	if w.day < w.omen_next:
		return
	w.omen_next = w.day + w.rng.randi_range(GAP[0], GAP[1])
	var keys: Array = KINDS.keys()
	start(w, String(keys[w.rng.randi() % keys.size()]))


static func start(w: World, kind: String) -> void:
	var def: Array = KINDS[kind]
	w.omen = {"kind": kind, "start": w.day, "until": w.day + int(def[1])}
	w.count_stat("omens")
	Annals.add(w, "omen", -1, "%s. %s" % [def[0], def[2]], kind)
	w.announce("%s! %s" % [def[0], def[2]])
	for p in w.peoples:
		if p.fallen:
			continue
		Moods.everywhere(w, p, "prayer" if kind == "eclipse" else "feast")
		if kind == "eclipse" and w.wars_of(p.season) > 0:
			p.buffs["dread"] = 5
		if kind == "aurora":
			p.blessing = maxf(p.blessing, 6.0)
	if not w.peoples[w.player].settlements.is_empty():
		w.choices.queue["omen_" + kind] = w.day + 1
	if not w.scenes_seen.has(kind):
		w.scenes_seen[kind] = true
		w.scene(kind)
	w.cue("great")


static func army_mult(p: People) -> float:
	return DREAD if int(p.buffs.get("dread", 0)) > 0 else 1.0
