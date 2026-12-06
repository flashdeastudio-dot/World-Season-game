@tool
class_name Scenarios
extends RefCounted

const LIST := {
	"": ["Свободный мир", "обычная игра без особых условий"],
	"ice": ["Ледниковый век", "1500 дней долгой зимы: урожаи скудны, Лёд сильнее"],
	"void": ["Нашествие пустоты", "Сердце Безвременья вдвое крепче, народам дано единство"],
	"mars": ["Гонка к Марсу", "старт в эпоху Авиации; кто первым войдёт в эпоху Марса, тот победил"],
	"alone": ["Один против трёх", "три народа в вечном союзе против тебя, зато казна богаче"],
	"sea": ["Владыки морей", "архипелаг, вдвое больше пиратов, морская торговля богаче"],
}
const RACE_ERA := 7


static func of(w: WorldCore) -> String:
	return String(w.options.get("scenario", ""))


static func prepare(opts: Dictionary) -> Dictionary:
	var out := opts.duplicate()
	match String(out.get("scenario", "")):
		"mars":
			out["era"] = maxi(3, int(out.get("era", 0)))
		"sea":
			out["map"] = "archipelago"
	return out


static func apply(w: World) -> void:
	match of(w):
		"ice":
			w.winter_until = 1500
			w.peoples[World.WINTER].gold += 400.0
		"void":
			w.void_spread.core_hp *= 2.0
			for p in w.peoples:
				p.faith = minf(Balance.FAITH_CAP, p.faith + 60.0)
		"alone":
			for a in 4:
				for b in range(a + 1, 4):
					if a != w.player and b != w.player:
						w.ally(a, b, 1000000)
			w.peoples[w.player].gold += 800.0


static func on_player(w: World) -> void:
	if of(w) != "alone":
		return
	for p in w.peoples:
		if p.season != w.player:
			w.tension[w.pair(p.season, w.player)] = 2.0
	for a in 4:
		for b in range(a + 1, 4):
			if a != w.player and b != w.player:
				w.ally(a, b, 1000000)


static func update(w: World) -> void:
	if of(w) != "mars" or w.plus.race_done or w.day % 10 != 1:
		return
	for p in w.peoples:
		if p.era < RACE_ERA:
			continue
		w.plus.race_done = true
		if p.season == w.player:
			w.victories["race"] = w.day
			w.add_glory(p.season, Balance.GLORY_VICTORY)
			w.announce("Победа в гонке! Народ первым вступил в эпоху Марса.")
			Annals.add(w, "victory", p.season, "%s выиграл гонку к Марсу." % World.PEOPLE[p.season], "race")
		else:
			w.announce("%s первым добрался до Марса. Гонка проиграна, но мир живёт дальше." % World.PEOPLE[p.season])
		return


static func daily_seed() -> int:
	var d := Time.get_date_dict_from_system()
	return int(d["year"]) * 10000 + int(d["month"]) * 100 + int(d["day"])


static func daily_options(date: int) -> Dictionary:
	var maps := MapGen.KINDS.keys()
	var kinds := LIST.keys()
	return {"map": maps[date % maps.size()], "scenario": kinds[(date / 7) % kinds.size()], "difficulty": 1, "daily": date, "seed": date}


static func score(w: World) -> int:
	var me := w.peoples[w.player]
	return roundi(w.glory[me.season] + me.era * 150.0 + me.settlements.size() * 25.0 + w.plus.goals.size() * 40.0)
