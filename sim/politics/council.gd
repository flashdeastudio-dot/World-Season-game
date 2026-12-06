@tool
class_name Council
extends RefCounted

const FIRST := 600
const EVERY := 320
const VOTE_DAYS := 14
const LAW_DAYS := 960
const PRICE := 300.0
const LAWS := {
	"nuke_ban": ["Запрет ядерного оружия", "ядерные ракеты под запретом, нарушителя ждёт война со всеми"],
	"free_trade": ["Свободная торговля", "караваны и торговые корабли приносят на 25% больше"],
	"science_pact": ["Союз учёных", "наука всех народов +10%"],
	"embargo": ["Эмбарго агрессору", "казна самого воинственного народа -25%"],
	"open_seas": ["Открытое море", "пиратов меньше и они реже появляются"],
	"void_crusade": ["Поход на Безвременье", "Сердце получает на 30% больше урона"],
	"arms_limit": ["Ограничение армий", "содержание армий дороже на 30%"],
}


static func has(w: WorldCore, id: String) -> bool:
	return w.day < int(w.plus.laws.get(id, -1))


static func events() -> Array:
	var out := []
	for id: String in LAWS:
		var def: Array = LAWS[id]
		(
			out
			. append(
				{
					"id": "council_" + id,
					"title": "Совет народов: %s" % def[0],
					"text": "Послы четырёх стихий собрались в Зале Совета. Предложен закон: %s. Голосование идёт %d дней." % [def[1], VOTE_DAYS],
					"req": [],
					"queued": true,
					"ai": 0,
					"art": "temple",
					"opts":
					[
						{"t": "Голосовать за", "d": "наш голос за закон", "e": {"flag": "council_yes"}},
						{"t": "Голосовать против", "d": "наш голос против", "e": {"flag": "council_no"}},
						{"t": "Купить голоса за", "d": "-%d золота, два лишних голоса за" % PRICE, "e": {"flag": "council_buy", "gold": -PRICE}},
						{"t": "Сорвать закон", "d": "-%d золота, два лишних голоса против" % PRICE, "e": {"flag": "council_block", "gold": -PRICE}},
					],
				}
			)
		)
	return out


static func update(w: World) -> void:
	var plus := w.plus
	if not plus.session.is_empty():
		if w.day >= int(plus.session["day"]) + VOTE_DAYS:
			_resolve(w)
		return
	if w.day < plus.council_next:
		return
	plus.council_next = w.day + EVERY
	var open: Array[String] = []
	for id: String in LAWS:
		if not has(w, id):
			open.append(id)
	if open.is_empty():
		return
	var law: String = open[w.rng.randi() % open.size()]
	plus.session = {"law": law, "day": w.day, "target": aggressor(w)}
	for k: String in ["council_yes", "council_no", "council_buy", "council_block"]:
		w.choices.flags.erase(k)
	w.announce("Совет народов собрался: голосуют за закон «%s»." % LAWS[law][0])
	if not w.peoples[w.player].settlements.is_empty():
		w.choices.queue["council_" + law] = w.day + 1


static func aggressor(w: World) -> int:
	var best := -1
	var most := 0
	for p in w.peoples:
		if w.wars_of(p.season) > most:
			most = w.wars_of(p.season)
			best = p.season
	return best


static func ai_vote(w: World, p: People, law: String, target: int) -> bool:
	var leader := Leaders.trait_of(p)
	match law:
		"nuke_ban":
			return Nukes.silo_of(p) < 0 or leader == "cautious"
		"free_trade":
			return leader != "warlike"
		"embargo":
			return p.season != target and target >= 0
		"arms_limit":
			return p.armies.size() <= 2 or leader == "cautious"
		"open_seas":
			return Sea.ports(w, p).size() > 0
	return People.cell_hash(Vector2i(p.season * 7 + law.length(), int(w.plus.session.get("day", 0)))) % 100 < 65


static func _resolve(w: World) -> void:
	var plus := w.plus
	var law: String = plus.session["law"]
	var target := int(plus.session.get("target", -1))
	var yes := 0.0
	var no := 0.0
	var total := 0.0
	for g in w.glory:
		total += g
	for p in w.peoples:
		if p.fallen:
			continue
		var weight := 1.0 + (w.glory[p.season] / total * 2.0 if total > 0.0 else 0.0)
		var vote := ai_vote(w, p, law, target)
		if p.season == w.player:
			vote = w.choices.flags.has("council_yes") or w.choices.flags.has("council_buy")
		if vote:
			yes += weight
		else:
			no += weight
	yes += 2.0 if w.choices.flags.has("council_buy") else 0.0
	no += 2.0 if w.choices.flags.has("council_block") else 0.0
	var name: String = LAWS[law][0]
	if yes > no:
		plus.laws[law] = w.day + LAW_DAYS
		plus.embargo = target if law == "embargo" else plus.embargo
		w.announce("Совет принял закон «%s»: %s." % [name, LAWS[law][1]])
		Annals.add(w, "law", w.player, "Совет народов принял закон «%s»." % name, law)
	else:
		w.announce("Совет отверг закон «%s»." % name)
	plus.session = {}


static func embargoed(w: World, p: People) -> bool:
	return has(w, "embargo") and w.plus.embargo == p.season


static func on_nuke(w: World, p: People) -> void:
	if not has(w, "nuke_ban"):
		return
	for q in w.peoples:
		if q != p and not q.fallen and not w.at_war(p.season, q.season):
			w.set_war(p.season, q.season, true)
	w.announce("%s нарушил запрет Совета! Все народы объявили ему войну." % World.PEOPLE[p.season])
