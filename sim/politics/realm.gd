@tool
class_name Realm
extends RefCounted

const GREATS := {
	"scientist": ["Учёный", "половина текущего исследования сразу"],
	"general": ["Полководец", "армии сильнее на 15% на 300 дней"],
	"merchant": ["Купец", "большой караван золота в казну"],
	"builder": ["Зодчий", "дерево и камень для стройки"],
	"prophet": ["Оратор", "много единства"],
}
const NAMES := ["Ария", "Борей", "Велена", "Гордей", "Дарина", "Елисей", "Злата", "Ирий", "Ладомир", "Мирослава", "Нега", "Остромир", "Радмила", "Светозар"]
const SPY := {
	"steal": ["Украсть чертежи", 300.0, "четверть текущего исследования"],
	"sabotage": ["Диверсия", 400.0, "повредить чужой город"],
	"unrest": ["Посеять смуту", 250.0, "довольство врага падает"],
}
const DIFFICULTY := ["Лёгкая", "Обычная", "Трудная"]
const DIFF_MULT := [0.82, 1.0, 1.22]
const BOT_SCIENCE := [0.5, 0.72, 1.0]
const CATCH_UP := Calendar.YEAR * 5
const MAPS := {
	"continents": "Два материка",
	"pangaea": "Единый материк",
	"archipelago": "Архипелаг",
	"highlands": "Горный край",
	"ring": "Кольцо земель",
	"inland": "Внутреннее море",
}
const CLIMATE_MARKS := [30.0, 60.0, 90.0]
const CLIMATE_TEXT := ["Лето стало жарче: заводы меняют климат.", "Засухи и бури: урожаи падают.", "Климат на грани: земля почти не родит."]
const REPLAY_STEP := 4


static func update(w: World) -> void:
	_caravans(w)
	_climate(w)
	Moods.update(w)
	if w.day % 5 == 0:
		for p in w.peoples:
			if not p.fallen:
				_greats(w, p)
	if w.day % 30 == 0:
		for k in w.memory.size():
			w.memory[k] *= 0.985
		_ai_spies(w)
	if w.day % 50 == 0:
		sample(w)


static func diff_mult(w: World, p: People) -> float:
	if w.is_human(p.season):
		return 1.0
	return DIFF_MULT[clampi(int(w.options.get("difficulty", 1)), 0, 2)]


static func growth_mult(w: World, p: People) -> float:
	return diff_mult(w, p) * (1.0 - maxf(0.0, w.climate - 30.0) * 0.006) * CityFocus.mult(p, "growth")


static func science_mult(w: World, p: People) -> float:
	var m := diff_mult(w, p) * Pioneers.science_mult(w, p) * CityFocus.mult(p, "science") * Rulers.mult(p, "science")
	if not w.is_human(p.season):
		m *= BOT_SCIENCE[clampi(int(w.options.get("difficulty", 1)), 0, 2)]
	m *= 1.1 if Council.has(w, "science_pact") else 1.0
	if w.options.get("dream", false) and w.is_human(p.season):
		m *= 1.1
	return m


static func army_mult(p: People) -> float:
	return (
		(1.15 if int(p.buffs.get("general", 0)) > 0 else 1.0)
		* Omens.army_mult(p)
		* Wonders.mult(p, "army")
		* CityFocus.mult(p, "army")
		* Rulers.mult(p, "army")
	)


static func _caravans(w: World) -> void:
	for k in range(w.caravans.size() - 1, -1, -1):
		var c: Dictionary = w.caravans[k]
		c["t"] = float(c["t"]) + float(c["v"])
		var owner: People = w.peoples[int(c["o"])]
		if float(c["t"]) >= 1.0:
			owner.gold += float(c["g"]) * owner.gold_mult()
			_settle(w, owner, c)
			if owner.season == w.player:
				w.cue("coin")
			if int(c.get("p", -1)) >= 0:
				w.peoples[int(c["p"])].gold += float(c["g"]) * 0.5
			w.caravans.remove_at(k)
		elif _robbed(w, c):
			if w.is_human(owner.season):
				w.log_event("Враги разграбили караван %s" % World.PEOPLE_GEN[owner.season])
			w.caravans.remove_at(k)
	if w.day % 8 != 0:
		return
	for p in w.peoples:
		if p.fallen or p.era < 1 or p.settlements.size() < 2 or not TechTree.knows(p, "caravans"):
			continue
		var mine := w.caravans.filter(func(c: Dictionary) -> bool: return int(c["o"]) == p.season and not c.get("f", false)).size()
		if mine >= 2 + p.settlements.size() / 3:
			continue
		if not Migrants.send(w, p):
			_spawn(w, p)


static func _spawn(w: World, p: People) -> void:
	if not TechTree.knows(p, "caravans"):
		return
	var k := w.rng.randi() % p.settlements.size()
	var a: Vector2i = p.settlements[k].pos
	var best := -1
	var best_d := 16.0
	for j in p.settlements.size():
		var d := Vector2(a).distance_to(Vector2(p.settlements[j].pos))
		if j != k and d < best_d:
			best_d = d
			best = j
	if best < 0:
		return
	var b: Vector2i = p.settlements[best].pos
	if not Roads.linked(w, a, b):
		return
	var pact := false
	for o in 4:
		pact = pact or (o != p.season and Diplomacy.pact_of(w, p.season, o) >= 1)
	var gold := best_d * Balance.CARAVAN_GOLD * (1.0 + 0.3 * p.era) * (1.6 if pact else 1.0)
	w.caravans.append({"o": p.season, "a": a, "b": b, "t": 0.0, "v": 1.0 / maxf(4.0, best_d * 2.0), "g": gold, "p": -1})


static func _settle(w: World, p: People, c: Dictionary) -> void:
	var men := float(c.get("m", 0.0))
	if men <= 0.0:
		return
	if c.get("f", false):
		var cell: Vector2i = c["b"]
		if w.can_settle(cell) and p.settlements.size() < Balance.MAX_SETTLEMENTS:
			w.add_settlement(p, cell, men)
			if p.season == w.player:
				w.log_event("Переселенцы дошли и основали новое поселение")
		elif p.season == w.player:
			w.log_event("Переселенцы не смогли осесть: место занято")
		return
	for st in p.settlements:
		if st.pos == c["b"]:
			st.pop += men
			if p.season == w.player:
				w.log_event("Переселенцы пришли в поселение: +%d жителей" % roundi(men))
			return


static func caravan_pos(c: Dictionary) -> Vector2:
	return Vector2(c["a"]).lerp(Vector2(c["b"]), float(c["t"])) + Vector2(0.5, 0.5)


static func _robbed(w: World, c: Dictionary) -> bool:
	var at := caravan_pos(c)
	var o := int(c["o"])
	for p in w.peoples:
		if p.season == o or not w.at_war(o, p.season):
			continue
		for army in p.armies:
			if Vector2(army.pos).distance_to(at) < 2.5:
				return true
	return false


static func _greats(w: World, p: People) -> void:
	for key: String in p.buffs.keys():
		p.buffs[key] = int(p.buffs[key]) - 5
		if int(p.buffs[key]) <= 0:
			p.buffs.erase(key)
	p.great_pts += 1.0 + p.era * 0.6 + p.settlements.size() * 0.08 + p.happiness / 80.0
	if p.great_pts < p.great_need:
		return
	p.great_pts = 0.0
	p.great_need *= 1.45
	var kinds: Array = GREATS.keys()
	var kind: String = kinds[w.rng.randi() % kinds.size()]
	var who := {"kind": kind, "name": NAMES[w.rng.randi() % NAMES.size()]}
	p.greats.append(who)
	if w.is_human(p.season):
		w.cue("great")
		w.announce("Родился великий человек: %s %s. Призови его в панели города." % [GREATS[kind][0], who["name"]])
	if p.auto(w) or p.greats.size() > 3:
		use_great(w, p, 0)


static func use_great(w: World, p: People, k: int) -> bool:
	if k < 0 or k >= p.greats.size():
		return false
	var who: Dictionary = p.greats[k]
	p.greats.remove_at(k)
	match String(who["kind"]):
		"scientist":
			if p.research != "":
				p.progress += TechTree.cost_of(p, p.research) * 0.5
			else:
				p.gold += 300.0
		"general":
			p.buffs["general"] = 300
		"merchant":
			p.gold += 300.0 + p.era * 160.0
		"builder":
			p.wood += 160.0
			p.stone += 90.0
		"prophet":
			p.faith += 60.0
	if w.is_human(p.season):
		w.log_event("%s %s служит народу" % [GREATS[who["kind"]][0], who["name"]])
	return true


static func spy_block(w: World, p: People, target: int, op: String) -> String:
	if not SPY.has(op) or target < 0 or target > 3 or target == p.season:
		return "нет цели"
	if w.peoples[target].fallen or w.peoples[target].settlements.is_empty():
		return "народа больше нет"
	if p.era < 1:
		return "нужна эпоха Королевств"
	if p.spy_cd > w.day:
		return "шпионы вернутся через %d дн." % (p.spy_cd - w.day)
	if p.gold < float(SPY[op][1]):
		return "нужно %d золота" % roundi(SPY[op][1])
	return ""


static func spy(w: World, p: People, target: int, op: String) -> bool:
	if spy_block(w, p, target, op) != "":
		return false
	var t: People = w.peoples[target]
	p.gold -= float(SPY[op][1])
	p.spy_cd = w.day + 60
	var chance := clampf(0.6 + 0.06 * (p.era - t.era), 0.25, 0.9)
	var ok := w.rng.randf() < chance
	if ok:
		match op:
			"steal":
				var gain := TechTree.cost_of(p, p.research) * 0.25 if p.research != "" else 150.0
				p.progress += gain
			"sabotage":
				var st: Settlement = t.settlements[w.rng.randi() % t.settlements.size()]
				Buildings.damage(w, st, 0.35)
			"unrest":
				t.happiness = maxf(0.0, t.happiness - 15.0)
	var caught := w.rng.randf() < (0.25 if ok else 0.6)
	if caught:
		hurt(w, target, p.season, 18.0)
	if w.is_human(p.season) or w.is_human(target):
		w.cue("spy")
		var what := "удалась" if ok else "провалилась"
		w.log_event(
			"Шпионская операция %s против %s %s%s" % [World.PEOPLE_GEN[p.season], World.PEOPLE_GEN[target], what, ", шпионов поймали" if caught else ""]
		)
	return ok


static func _ai_spies(w: World) -> void:
	var leader := 0
	for s in 4:
		if w.glory[s] > w.glory[leader]:
			leader = s
	for p in w.peoples:
		if not p.auto(w) or p.fallen or p.era < 2 or p.gold < 900.0 or w.rng.randf() > 0.12:
			continue
		var target := leader if leader != p.season else (p.season + 1 + w.rng.randi() % 3) % 4
		var ops: Array = SPY.keys()
		spy(w, p, target, ops[w.rng.randi() % ops.size()])


static func hurt(w: WorldCore, victim: int, culprit: int, amount: float, why: String = "причинил нам вред") -> void:
	if victim < 0 or victim > 3 or culprit < 0 or culprit > 3 or victim == culprit:
		return
	w.memory[victim * 4 + culprit] = minf(80.0, w.memory[victim * 4 + culprit] + amount)
	if why != "":
		Relations.note(w, victim, culprit, -amount, why)


static func coalition(w: World, b: int) -> float:
	var total := 0.0
	for s in 4:
		total += w.glory[s]
	var avg := total / 4.0
	return 15.0 if avg > 50.0 and w.glory[b] > avg * 1.6 else 0.0


static func _climate(w: World) -> void:
	var gas := 0.0
	for p in w.peoples:
		if p.era >= 2 and not p.fallen:
			gas += p.settlements.size() * 0.0005 * (p.era - 1) * (0.3 if p.techs.has("fusion") else 1.0)
	w.climate = clampf(w.climate + gas - 0.004, 0.0, 100.0)
	for k in CLIMATE_MARKS.size():
		if w.climate >= CLIMATE_MARKS[k] and w.climate_mark <= k:
			w.climate_mark = k + 1
			w.announce(CLIMATE_TEXT[k])


static func sample(w: World) -> void:
	var gw := World.W / REPLAY_STEP
	var gh := World.H / REPLAY_STEP
	var shot := PackedByteArray()
	shot.resize(gw * gh)
	for y in gh:
		for x in gw:
			shot[y * gw + x] = w.season[w.idx(x * REPLAY_STEP + 1, y * REPLAY_STEP + 1)]
	w.replay.append(shot)
	if w.replay.size() > 120:
		var kept: Array[PackedByteArray] = []
		for k in w.replay.size():
			if k % 2 == 0:
				kept.append(w.replay[k])
		w.replay = kept


static func bot_wait(w: World, p: People, id: String) -> bool:
	if w.is_human(p.season) or int(w.options.get("difficulty", 1)) >= 2 or id == TechTree.FUTURE or not TechTree.TECHS.has(id):
		return false
	var me: People = w.peoples[w.player] if w.player >= 0 and w.player < 4 else null
	if me == null:
		return false
	if int(TechTree.TECHS[id][1]) > me.era:
		return true
	return w.day < int(w.choices.flags.get("learned_" + id, -CATCH_UP)) + CATCH_UP and me.techs.has(id)
