@tool
class_name OrbitStation
extends RefCounted

const CORE := 1
const SATS := [11, 12]
const MODULES := {
	1: ["core", "Служебный блок", 0.0, 3, 3, 120.0, "orbital", "ядро: двигатели, связь с Землёй, первый экипаж", "core", 1],
	2: ["hall", "Узел", 90.0, 0, 0, 40.0, "orbital", "стыковочный узел: к нему крепятся модули", "node", 2],
	3: ["home", "Жилой модуль", 220.0, -1, 3, 40.0, "orbital", "экипаж +3", "pres", 3],
	4: ["solar", "Солнечное крыло", 180.0, 4, 0, 24.0, "orbital", "энергия +4", "wing", 4],
	5: ["lab", "Лаборатория", 420.0, -2, -1, 40.0, "orbital", "наука народа", "pres", 3],
	6: ["radar", "Радар", 300.0, -1, -1, 30.0, "orbital", "видит удары раньше: реакция выше", "hard", 2],
	7: ["turret", "Лазерная турель", 520.0, -2, -1, 40.0, "lasers", "бьёт чужие станции и сбивает снаряды", "hard", 3],
	8: ["shield", "Щит", 650.0, -3, -1, 50.0, "lasers", "гасит удары по станции и по Земле", "hard", 2],
	9: ["hangar", "Ангар", 700.0, -2, -2, 60.0, "lasers", "боевые корабли", "pres", 1],
	10: ["dock", "Стыковочный порт", 520.0, -1, -1, 50.0, "moonbase", "полёты на Луну и Марс дешевле", "port", 2],
	11: ["comm", "Спутник связи", 180.0, 0, 0, 12.0, "orbital", "довольство народа", "sat", 3],
	12: ["spy", "Спутник-наблюдатель", 240.0, 0, 0, 12.0, "lasers", "раннее предупреждение, реакция выше", "sat", 2],
	13: ["rad", "Радиатор", 140.0, 0, 0, 24.0, "orbital", "отводит тепло: без радиаторов мощная станция перегревается", "rad", 2],
}
const ORDER := [2, 3, 5, 4, 13, 6, 7, 8, 9, 10, 11, 12]
const SLOTS := [
	["core", Vector2(0.0, 0.0), -1],
	["node", Vector2(0.0, -1.7), 0],
	["pres", Vector2(0.0, -3.4), 1],
	["node", Vector2(0.0, -5.1), 2],
	["port", Vector2(0.0, -6.6), 3],
	["pres", Vector2(-1.9, -5.1), 3],
	["pres", Vector2(1.9, -5.1), 3],
	["pres", Vector2(-1.9, -1.7), 1],
	["pres", Vector2(1.9, -1.7), 1],
	["pres", Vector2(0.0, 1.7), 0],
	["pres", Vector2(0.0, 3.4), 9],
	["port", Vector2(0.0, 4.9), 10],
	["rad", Vector2(-2.7, -3.4), 2],
	["rad", Vector2(2.7, -3.4), 2],
	["hard", Vector2(-4.1, -3.4), 2],
	["hard", Vector2(4.1, -3.4), 2],
	["wing", Vector2(-5.6, -3.4), 2],
	["wing", Vector2(5.6, -3.4), 2],
	["wing", Vector2(-7.4, -3.4), 2],
	["wing", Vector2(7.4, -3.4), 2],
	["hard", Vector2(-1.9, 1.7), 9],
	["hard", Vector2(1.9, 1.7), 9],
	["sat", Vector2(-9.6, 2.6), 0],
	["sat", Vector2(9.6, 2.6), 0],
	["sat", Vector2(-6.4, 6.2), 0],
	["sat", Vector2(6.4, 6.2), 0],
]
const N := 26
const TRUSS := 2
const ATTACK_CD := 8
const BEAM := 14.0
const COOL := 6
const DEBRIS_EVERY := 90
const WINDOWS := [["massdriver", 2], ["space_elevator", 5]]
const SLOW_YEARS := 10

var kind := PackedInt32Array()
var hp := PackedFloat32Array()
var cooled := PackedInt32Array([0, 0, 0, 0])
var launch := PackedInt32Array([0, 0, 0, 0])
var stats: Array[Dictionary] = [{}, {}, {}, {}]
var events: Array[Dictionary] = []


func _init() -> void:
	kind.resize(N * 4)
	hp.resize(N * 4)


static func name_of(k: int) -> String:
	return MODULES[k][1]


static func cost(k: int) -> float:
	return float(MODULES[k][2])


static func fits(k: int, i: int) -> bool:
	return i >= 0 and i < N and MODULES[k][8] == SLOTS[i][0]


func at(s: int, i: int) -> int:
	return kind[s * N + i]


func life(s: int, i: int) -> float:
	var k := at(s, i)
	return clampf(hp[s * N + i] / float(MODULES[k][5]), 0.0, 1.0) if k > 0 else 0.0


func has(s: int) -> bool:
	return at(s, 0) == CORE


func count(s: int, k: int) -> int:
	var n := 0
	for i in N:
		n += int(at(s, i) == k)
	return n


func open(s: int, i: int) -> bool:
	var parent: int = SLOTS[i][2]
	return has(s) and at(s, i) == 0 and (parent < 0 or at(s, parent) > 0)


func block(w: World, s: int, k: int, i: int) -> String:
	var why := ""
	if not has(s):
		why = "нужна ракета с ядром"
	elif i < 0 or i >= N or at(s, i) != 0:
		why = "место занято"
	elif not fits(k, i):
		why = "сюда этот модуль не встанет"
	elif not open(s, i):
		why = "нужна стыковка: сначала соседний модуль"
	elif count(s, k) >= int(MODULES[k][9]):
		why = "предел: %d" % int(MODULES[k][9])
	elif not TechTree.knows(w.peoples[s], MODULES[k][6]):
		why = "нужно: %s" % TechTree.name_of(MODULES[k][6])
	elif w.peoples[s].gold < cost(k):
		why = "казна %d" % roundi(cost(k))
	elif w.day < launch[s]:
		why = "окно запуска через %s" % wait_text(launch[s] - w.day)
	return why


func place(w: World, s: int, k: int, i: int) -> String:
	var why := block(w, s, k, i)
	if why != "":
		return why
	w.peoples[s].gold -= cost(k)
	launch[s] = w.day + Calendar.YEAR * years(w.peoples[s])
	_put(s, k, i)
	refresh(w, s)
	return ""


func found(w: World, s: int, _want: Vector2i = Vector2i.ZERO) -> bool:
	if has(s):
		return false
	_put(s, CORE, 0)
	refresh(w, s)
	return true


func children(i: int) -> Array[int]:
	var out: Array[int] = []
	for j in N:
		if int(SLOTS[j][2]) == i:
			out.append(j)
	return out


func dismantle(w: World, s: int, i: int) -> bool:
	if i <= 0 or i >= N or at(s, i) == 0:
		return false
	for j in children(i):
		if at(s, j) != 0:
			return false
	w.peoples[s].gold += cost(at(s, i)) * 0.5
	_clear(s, i)
	refresh(w, s)
	return true


func _put(s: int, k: int, i: int) -> void:
	kind[s * N + i] = k
	hp[s * N + i] = float(MODULES[k][5])


func _clear(s: int, i: int) -> void:
	kind[s * N + i] = 0
	hp[s * N + i] = 0.0


func refresh(w: World, s: int) -> void:
	var st := {"blocks": 0, "e_in": 0, "e_out": 0, "crew": 0, "need": 0, "count": {}}
	for i in N:
		var k := at(s, i)
		if k == 0:
			continue
		var def: Array = MODULES[k]
		st["blocks"] += 1
		st["count"][k] = int(st["count"].get(k, 0)) + 1
		var e: int = def[3]
		var c: int = def[4]
		if e > 0:
			st["e_in"] += e
		else:
			st["e_out"] -= e
		if c > 0:
			st["crew"] += c
		else:
			st["need"] -= c
	var e_ok := 1.0 if st["e_out"] == 0 else clampf(float(st["e_in"]) / st["e_out"], 0.0, 1.0)
	var c_ok := 1.0 if st["need"] == 0 else clampf(float(st["crew"]) / st["need"], 0.0, 1.0)
	var heat := int(st["e_in"])
	var cool := COOL + COOL * _n(st, 13)
	st["heat"] = heat
	st["cool"] = cool
	var h_ok := 1.0 if heat <= cool else clampf(float(cool) / heat, 0.4, 1.0)
	st["eff"] = minf(e_ok, c_ok) * h_ok
	var armed := _n(st, 7) + _n(st, 8)
	var sense := 0.35 + 0.18 * _n(st, 6) + 0.1 * _n(st, 12) + 0.04 * _n(st, 11)
	st["reaction"] = clampf(sense, 0.0, 1.0) * float(st["eff"]) if armed > 0 else 0.0
	st["spare"] = maxi(0, int(st["e_in"]) - int(st["e_out"]))
	stats[s] = st
	_summary(w.peoples[s], st)


static func _n(st: Dictionary, k: int) -> int:
	return int(st["count"].get(k, 0))


func _summary(p: People, st: Dictionary) -> void:
	if not has(p.season):
		p.orbit = {}
		return
	var eff: float = st["eff"]
	var out := {"station": mini(5, 1 + int(st["blocks"]) / 5)}
	out["lab"] = mini(5, roundi(_n(st, 5) * eff * 1.5))
	out["solar"] = mini(5, int(st["spare"]) / 3)
	out["sat"] = mini(5, roundi(_n(st, 11) * eff))
	out["shield"] = mini(2, roundi(_n(st, 8) * maxf(0.5, float(st["reaction"]))))
	out["hangar"] = mini(3, roundi(_n(st, 9) * eff * 2.0))
	out["laser"] = mini(3, _n(st, 7))
	out["dock"] = mini(1, _n(st, 10))
	for k: String in out.keys():
		if int(out[k]) <= 0:
			out.erase(k)
	p.orbit = out


func update(w: World) -> void:
	if w.day % DEBRIS_EVERY == 37:
		_debris(w)
	for s in 4:
		if has(s):
			_repair(s)
			refresh(w, s)
	if w.day % OrbitAI.EVERY == 0:
		OrbitAI.think(w, self)
	while events.size() > 16:
		events.pop_front()


func _repair(s: int) -> void:
	var eff: float = stats[s].get("eff", 0.0)
	if eff < 0.5:
		return
	for i in N:
		var k := at(s, i)
		if k > 0:
			hp[s * N + i] = minf(float(MODULES[k][5]), hp[s * N + i] + 0.4 * eff)


func attack_block(w: World, s: int, e: int, i: int) -> String:
	var why := ""
	if not has(s):
		why = "нет станции"
	elif e == s or not has(e):
		why = "там нет станции"
	elif not w.at_war(s, e):
		why = "нужна война"
	elif count(s, 7) == 0:
		why = "нужна лазерная турель"
	elif w.day < cooled[s]:
		why = "турели остывают: %d дн." % (cooled[s] - w.day)
	elif i < 0 or i >= N or at(e, i) == 0:
		why = "выберите модуль"
	return why


func attack(w: World, s: int, e: int, i: int) -> String:
	var why := attack_block(w, s, e, i)
	if why != "":
		return why
	cooled[s] = w.day + ATTACK_CD
	var power := BEAM * count(s, 7) * maxf(0.3, float(stats[s].get("eff", 0.0)))
	var stop := float(stats[e].get("reaction", 0.0)) * minf(1.0, 0.35 * count(e, 7))
	if w.rng.randf() < stop:
		events.append({"s": e, "slot": i, "day": w.day, "by": s, "miss": true})
		if e == w.player or s == w.player:
			w.log_event("Станция %s отбила лазерный удар" % World.PEOPLE_GEN[e])
		return ""
	hit(w, e, i, power, s)
	return ""


func hit(w: World, s: int, i: int, dmg: float, by: int) -> void:
	if at(s, i) == 0:
		return
	var guard := pow(0.6, mini(2, count(s, 8)))
	hp[s * N + i] -= dmg * guard
	events.append({"s": s, "slot": i, "day": w.day, "by": by})
	if hp[s * N + i] > 0.0:
		return
	var was := at(s, i)
	var lost := _tear(s, i)
	if was == CORE:
		w.announce("%s: станция разрушена" % World.PEOPLE[s])
	elif s == w.player or by == w.player:
		w.log_event("Станция %s потеряла: %s%s" % [World.PEOPLE_GEN[s], name_of(was), (" и ещё %d" % (lost - 1)) if lost > 1 else ""])
	refresh(w, s)


func _tear(s: int, i: int) -> int:
	var lost := 1
	for j in children(i):
		if at(s, j) != 0:
			lost += _tear(s, j)
	_clear(s, i)
	return lost


func strike(w: World, by: int, s: int, dmg: float) -> void:
	if not has(s):
		return
	var built: Array[int] = []
	for i in N:
		if at(s, i) != 0:
			built.append(i)
	hit(w, s, built[w.rng.randi() % built.size()], dmg, by)


func _debris(w: World) -> void:
	var s := w.rng.randi() % 4
	if not has(s):
		return
	strike(w, -1, s, 20.0)
	if s == w.player:
		w.log_event("Поток обломков задел нашу станцию")


func intercept(w: World, s: int) -> bool:
	if stats[s].is_empty():
		return false
	var react: float = stats[s].get("reaction", 0.0)
	var power := react * minf(1.0, 0.12 * count(s, 7) + 0.18 * count(s, 8))
	return power > 0.0 and w.rng.randf() < power


func to_dict() -> Dictionary:
	return {"v": 2, "kind": kind, "hp": hp, "cooled": cooled, "launch": launch}


func from_dict(d: Dictionary) -> void:
	if d.is_empty():
		return
	if int(d.get("v", 1)) < 2:
		var cores: PackedInt32Array = PackedInt32Array(d.get("cores", [-1, -1, -1, -1]))
		for s in 4:
			if s < cores.size() and cores[s] >= 0:
				_put(s, CORE, 0)
		return
	kind = PackedInt32Array(d["kind"])
	hp = PackedFloat32Array(d["hp"])
	cooled = PackedInt32Array(d.get("cooled", [0, 0, 0, 0]))
	launch = PackedInt32Array(d.get("launch", [0, 0, 0, 0]))


static func years(p: People) -> int:
	for pair: Array in WINDOWS:
		if p.techs.has(pair[0]):
			return int(pair[1])
	return SLOW_YEARS


static func wait_text(days: int) -> String:
	var y := days / Calendar.YEAR
	return "%d г." % (y + 1) if y >= 1 else "%d дн." % days
