@tool
class_name Galaxy
extends RefCounted

const GUARDS := 9
const SIZE := Vector2(1000, 600)
const PLANETS := ["rocky", "ocean", "desert", "ice", "gas", "garden", "toxic"]
const LIVABLE := ["rocky", "ocean", "desert", "ice", "garden"]
const NAMES := [
	"Солнце",
	"Ядро",
	"Вега",
	"Альтаир",
	"Денеб",
	"Капелла",
	"Ригель",
	"Сириус",
	"Антарес",
	"Арктур",
	"Поллукс",
	"Кастор",
	"Спика",
	"Альдебаран",
	"Бетельгейзе",
	"Процион",
	"Фомальгаут",
	"Регул",
	"Мира",
	"Тубан",
	"Алькор",
	"Мицар",
	"Мерак",
	"Дубхе",
	"Хадар",
	"Шедар",
	"Мирфак",
	"Эльнат",
	"Беллатрикс",
	"Саиф",
	"Минтака",
	"Альнилам",
	"Ахернар",
	"Канопус",
	"Толиман",
	"Альхена",
]
const SHIPS := {
	"scout": ["Разведчик", 1000.0, "исследует системы сам"],
	"colony": ["Корабль колонистов", 4000.0, "садится на планету и делает систему твоей"],
	"war": ["Военный флот", 6000.0, "захватывает системы врагов и хранителей"],
	"corvette": ["Корветы", 3000.0, "быстрые и дешёвые, но слабые"],
	"carrier": ["Авианосец", 11000.0, "истребители, крепко держит систему"],
	"battleship": ["Линкор", 14000.0, "медленный и самый сильный"],
	"bomber": ["Бомбардировщики", 8000.0, "бомбят планеты, чтобы те не строили новых кораблей"],
	"troops": ["Десант", 5000.0, "садится на планеты и берёт систему, когда орбита твоя"],
	"crusher": ["Сокрушитель миров", 60000.0, "раскалывает планеты"],
}
const POWER := {"war": 1.0, "corvette": 0.45, "carrier": 1.7, "battleship": 2.6, "bomber": 0.6, "crusher": 30.0}
const SPEED := {"scout": 1.4, "colony": 0.9, "war": 1.0, "corvette": 1.9, "carrier": 0.85, "battleship": 0.6, "bomber": 0.9, "troops": 1.1, "crusher": 0.35}
const CORE := 1
const HOLD := {"carrier": 1.5}

var systems: Array[Dictionary] = []
var lanes: Array[Vector2i] = []
var fleets: Array[Dictionary] = []
var races: Array[Dictionary] = []
var clashes: Array[Dictionary] = []
var forge := {}
var rng := RandomNumberGenerator.new()
var ended := false


static func mult(p: People, _kind: String) -> float:
	return 1.0 + Balance.STAR_BONUS * p.stars + Balance.PACT_BONUS * p.star_pacts


func name_of(k: int) -> String:
	if k < NAMES.size():
		return NAMES[k]
	return "%s %s" % [StarRaces.SYL_A[k % StarRaces.SYL_A.size()] + StarRaces.SYL_B[(k * 7) % StarRaces.SYL_B.size()], ["Прайм", "Бета", "Нова", "Тау"][k % 4]]


static func open_for(p: People) -> bool:
	return p.techs.has("warp") and p.spaceport_index() >= 0


func generate(seed_value: int) -> void:
	rng.seed = seed_value + 77
	systems.clear()
	lanes.clear()
	fleets.clear()
	ended = false
	forge = {}
	clashes.clear()
	_add(0, Vector2(110, 470), -1, 0.0)
	_add(1, SIZE * 0.5, GUARDS, Balance.CORE_DEFENSE)
	var k := 2
	var tries := 0
	while k < Balance.STAR_SYSTEMS and tries < 6000:
		tries += 1
		var arm := k % 3
		var r := rng.randf_range(70.0, 460.0)
		var a := arm * TAU / 3.0 + r * 0.011 + rng.randf_range(-0.35, 0.35)
		var pos := SIZE * 0.5 + Vector2(cos(a) * r, sin(a) * r * 0.6)
		if pos.x < 24 or pos.y < 24 or pos.x > SIZE.x - 24 or pos.y > SIZE.y - 24 or _too_close(pos):
			continue
		var guarded := rng.randf() < 0.15 + 0.35 * (1.0 - r / 460.0)
		var defense := (Balance.GUARD_DEFENSE * (1.5 - r / 440.0)) if guarded else 0.0
		_add(k, pos, GUARDS if guarded else -1, defense)
		k += 1
	_link()
	StarRaces.generate(self)


func _add(k: int, pos: Vector2, owner: int, defense: float) -> void:
	var planets: Array = []
	for n in rng.randi_range(1, 5):
		planets.append(PLANETS[rng.randi() % PLANETS.size()])
	if k == 0:
		planets = ["rocky", "ocean", "rocky", "gas"]
	systems.append(
		{"name": name_of(k), "pos": pos, "star": rng.randi() % 4, "planets": planets, "owner": owner, "defense": defense, "explored": 15 if k == 0 else 0}
	)


func _too_close(pos: Vector2) -> bool:
	for s in systems:
		if Vector2(s["pos"]).distance_to(pos) < 52.0:
			return true
	return false


func _link() -> void:
	for i in range(1, systems.size()):
		var best := -1
		var best_d := 1e9
		for j in i:
			var d := Vector2(systems[i]["pos"]).distance_to(systems[j]["pos"])
			if d < best_d:
				best_d = d
				best = j
		lanes.append(Vector2i(best, i))
	for i in systems.size():
		for j in range(i + 1, systems.size()):
			var d := Vector2(systems[i]["pos"]).distance_to(systems[j]["pos"])
			if d < 130.0 and not lanes.has(Vector2i(i, j)) and not lanes.has(Vector2i(j, i)):
				lanes.append(Vector2i(i, j))


func neighbors(i: int) -> Array[int]:
	var out: Array[int] = []
	for l in lanes:
		if l.x == i:
			out.append(l.y)
		elif l.y == i:
			out.append(l.x)
	return out


func path(from: int, to: int, core := true) -> Array[int]:
	var prev := {from: -1}
	if not core and to != CORE:
		prev[CORE] = -1
	var queue: Array[int] = [from]
	while not queue.is_empty():
		var cur: int = queue.pop_front()
		if cur == to:
			break
		for n in neighbors(cur):
			if not prev.has(n):
				prev[n] = cur
				queue.append(n)
	var out: Array[int] = []
	if not prev.has(to):
		return out
	var at := to
	while at != from:
		out.push_front(at)
		at = prev[at]
	return out


func explored(i: int, s: int) -> bool:
	return int(systems[i]["explored"]) & (1 << s) != 0


func livable(i: int) -> bool:
	for planet: String in systems[i]["planets"]:
		if planet in LIVABLE:
			return true
	return false


func defense_of(w: World, i: int) -> float:
	var sys := systems[i]
	var owner := int(sys["owner"])
	if owner == GUARDS:
		return Landing.fortified(sys, float(sys["defense"]))
	if StarRaces.is_race(owner):
		return Landing.fortified(sys, StarRaces.defense(self, i) * (Balance.RACE_RALLY if Siege.besieged(self, i) else 1.0))
	if owner < 0:
		return 0.0
	var d := Balance.COLONY_DEFENSE
	for f in fleets:
		if int(f["owner"]) == owner and int(f["at"]) == i and POWER.has(f["kind"]) and f["path"].is_empty():
			d += float(f["power"]) * float(HOLD.get(f["kind"], 1.0))
	return Landing.fortified(sys, d * (1.0 + 0.25 * Space.level(w.peoples[owner], "orbit", "shield")))


static func core_open(p: People) -> bool:
	return TechTree.knows(p, "core_path")


func war_power(p: People) -> float:
	return Balance.WARFLEET_POWER * (1.0 + 0.2 * Space.level(p, "orbit", "laser")) * TechTree.bonus(p, "army")


func send_block(w: World, p: People, kind: String, to: int) -> String:
	var reason := ""
	if kind == "crusher":
		reason = "строится на верфи"
	elif not open_for(p):
		reason = "нужен Варп-двигатель и космодром"
	elif p.gold < float(SHIPS[kind][1]):
		reason = "казна %d" % roundi(SHIPS[kind][1])
	elif to < 0 or to >= systems.size():
		reason = "выбери систему"
	elif to == CORE and not core_open(p):
		reason = "нужна технология Путь к Ядру"
	elif path(0, to, core_open(p)).is_empty() and to != 0:
		reason = "нет пути"
	elif kind == "colony":
		reason = _colony_block(p, to)
	elif POWER.has(kind) or kind == "troops":
		var owner := int(systems[to]["owner"])
		if owner == p.season or owner == -1:
			reason = "некого захватывать"
		elif StarRaces.is_race(owner) and not StarRaces.at_war(self, owner - StarRaces.BASE, p.season):
			reason = "нет войны с расой"
		elif owner < 4 and not w.at_war(p.season, owner):
			reason = "нет войны с хозяином"
	return reason


func _colony_block(p: People, to: int) -> String:
	var reason := ""
	if not explored(to, p.season):
		reason = "сначала разведка"
	elif int(systems[to]["owner"]) >= 0:
		reason = "система занята"
	elif not livable(to):
		reason = "нет пригодных планет"
	return reason


func send(w: World, p: People, kind: String, to: int) -> bool:
	if send_block(w, p, kind, to) != "":
		return false
	p.gold -= float(SHIPS[kind][1])
	var power := war_power(p) * float(POWER.get(kind, Balance.TROOP_POWER if kind == "troops" else 0.0))
	var port := port_for(p.season, to, core_open(p))
	fleets.append({"owner": p.season, "kind": kind, "at": port, "path": path(port, to, core_open(p)), "leg": 0.0, "power": power})
	if kind != "scout" and fleets[-1]["path"].is_empty() and _arrive(w, fleets[-1]):
		fleets.pop_back()
	w.count_stat("star_" + kind)
	if p.season == w.player:
		w.log_event("Галактика: %s летит к %s" % [SHIPS[kind][0], systems[to]["name"]])
	return true


func port_for(s: int, to: int, core := true) -> int:
	var best := 0
	var best_d := 1e9
	for i in systems.size():
		if (int(systems[i]["owner"]) == s or i == 0) and not path(i, to, core).is_empty() or i == to and int(systems[i]["owner"]) == s:
			var d := Vector2(systems[i]["pos"]).distance_to(systems[to]["pos"])
			if d < best_d:
				best_d = d
				best = i
	return best


func mine(s: int) -> Array[int]:
	var out: Array[int] = []
	for k in fleets.size():
		if int(fleets[k]["owner"]) == s:
			out.append(k)
	return out


func order(w: World, s: int, k: int, to: int) -> bool:
	if k < 0 or k >= fleets.size() or int(fleets[k]["owner"]) != s:
		return false
	var route := path(int(fleets[k]["at"]), to, core_open(w.peoples[s]))
	if route.is_empty() or to == CORE and not core_open(w.peoples[s]):
		return false
	fleets[k]["path"] = route
	fleets[k]["leg"] = 0.0
	fleets[k]["hold"] = true
	if s == w.player:
		w.log_event("Галактика: флот летит к %s" % systems[to]["name"])
	return true


func update(w: World) -> void:
	for k in range(fleets.size() - 1, -1, -1):
		var f: Dictionary = fleets[k]
		var route: Array = f["path"]
		if route.is_empty():
			if f["kind"] == "scout" and not f.get("hold", false):
				_wander(f, core_open(w.peoples[int(f["owner"])]))
			f.erase("hold")
			continue
		var from := Vector2(systems[int(f["at"])]["pos"])
		var to := Vector2(systems[int(route[0])]["pos"])
		f["leg"] = float(f["leg"]) + Balance.STAR_SPEED * float(SPEED.get(f["kind"], 1.0)) / maxf(1.0, from.distance_to(to))
		if float(f["leg"]) < 1.0:
			continue
		f["leg"] = 0.0
		f["at"] = route.pop_front()
		if _arrive(w, f):
			fleets.remove_at(k)
	StarRaces.update(w, self)
	Siege.update(w, self)
	Crusher.update(w, self)
	if w.day % 20 == 0:
		for p in w.peoples:
			if not w.is_human(p.season):
				_ai(w, p)
				Crusher.ai(w, self, p)


func _arrive(w: World, f: Dictionary) -> bool:
	var i := int(f["at"])
	var s := int(f["owner"])
	var p: People = w.peoples[s]
	var sys := systems[i]
	if f["kind"] == "scout":
		for n in neighbors(i) + [i]:
			StarRaces.meet(w, self, n, s)
		if not explored(i, s):
			sys["explored"] = int(sys["explored"]) | (1 << s)
			if rng.randf() < Balance.ANOMALY_CHANCE:
				p.progress += 0.3 * TechTree.cost_of(p, p.research if p.research != "" else TechTree.auto_pick(p))
				if s == w.player:
					w.announce("Разведчик нашёл аномалию у %s: учёные в восторге" % sys["name"])
		return false
	if not f["path"].is_empty():
		return false
	if f["kind"] == "colony":
		var settled := int(sys["owner"]) == -1 and livable(i)
		if settled:
			take(w, i, s)
			return true
		return not _resettle(f, core_open(p))
	return false


func clash_at(i: int, day: int) -> Dictionary:
	for k in range(clashes.size() - 1, -1, -1):
		if int(clashes[k]["i"]) == i and day - int(clashes[k]["day"]) < 30:
			return clashes[k]
	return {}


func lose_fleets(i: int, owner: int) -> void:
	for k in range(fleets.size() - 1, -1, -1):
		if int(fleets[k]["owner"]) == owner and int(fleets[k]["at"]) == i and fleets[k]["path"].is_empty():
			fleets.remove_at(k)


func take(w: World, i: int, s: int) -> void:
	var sys := systems[i]
	var was := int(sys["owner"])
	sys["owner"] = s
	Landing.captured(sys)
	if StarRaces.is_race(was):
		StarRaces.lose(w, self, was - StarRaces.BASE)
	sys["explored"] = int(sys["explored"]) | (1 << s)
	sync(w)
	w.add_glory(s, 0.5)
	if was == GUARDS or StarRaces.is_race(was):
		w.peoples[s].gold += 1500.0
		w.luna.crystals[s] += 1.0
	if i == 1:
		w.add_glory(s, Balance.GLORY_VICTORY)
		w.announce("%s захватил Ядро галактики!" % World.PEOPLE[s])
		if s == w.player and not ended:
			ended = true
			w.scene("ending")
	elif s == w.player or was == w.player:
		w.announce("%s: система %s теперь у %s" % ["Галактика", sys["name"], World.PEOPLE_GEN[s]])


func sync(w: World) -> void:
	StarRaces.sync(w, self)
	for p in w.peoples:
		p.stars = 0
	for sys in systems:
		var o := int(sys["owner"])
		if o >= 0 and o < 4 and int(sys.get("orbit", o)) == o:
			w.peoples[o].stars += 1


func owned(s: int) -> int:
	var n := 0
	for sys in systems:
		if int(sys["owner"]) == s:
			n += 1
	return n


func _resettle(f: Dictionary, core: bool) -> bool:
	var s := int(f["owner"])
	var best: Array[int] = []
	var best_d := 1e9
	for i in systems.size():
		if int(systems[i]["owner"]) != -1 or not livable(i) or not explored(i, s):
			continue
		var route := path(int(f["at"]), i, core)
		if not route.is_empty() and route.size() < best_d:
			best_d = route.size()
			best = route
	f["path"] = best
	return not best.is_empty()


func _wander(f: Dictionary, core: bool) -> void:
	var s := int(f["owner"])
	for n in neighbors(int(f["at"])):
		if not explored(n, s) and (core or n != CORE):
			f["path"] = [n]
			return
	var best := -1
	var best_d := 1e9
	for i in systems.size():
		if not explored(i, s) and (core or i != CORE) and not path(int(f["at"]), i, core).is_empty():
			var d := Vector2(systems[i]["pos"]).distance_to(systems[int(f["at"])]["pos"])
			if d < best_d:
				best_d = d
				best = i
	if best >= 0:
		f["path"] = path(int(f["at"]), best, core)


func _ai(w: World, p: People) -> void:
	if not open_for(p):
		return
	var scouts := 0
	for f in fleets:
		if int(f["owner"]) == p.season and f["kind"] == "scout":
			scouts += 1
	if scouts < 2 and send(w, p, "scout", 0):
		return
	var best := -1
	var best_d := 1e9
	for i in systems.size():
		var d := Vector2(systems[i]["pos"]).distance_to(systems[0]["pos"])
		if d < best_d and send_block(w, p, "colony", i) == "" and not Landing.heading(self, p.season, i, "colony"):
			best_d = d
			best = i
	if best >= 0 and p.gold > float(SHIPS["colony"][1]) * 1.5:
		send(w, p, "colony", best)
		return
	StarAi.war(w, self, p)


func to_dict() -> Dictionary:
	return {"systems": systems, "lanes": lanes, "fleets": fleets, "races": races, "seed": rng.seed, "state": rng.state, "ended": ended, "forge": forge}


func from_dict(d: Dictionary, seed_value: int) -> void:
	if not d.has("systems"):
		generate(seed_value)
		return
	systems.assign(d["systems"])
	lanes.assign(d["lanes"])
	fleets.assign(d["fleets"])
	races.assign(d.get("races", []))
	rng.seed = int(d["seed"])
	rng.state = int(d["state"])
	ended = bool(d.get("ended", false))
	forge = d.get("forge", {})
