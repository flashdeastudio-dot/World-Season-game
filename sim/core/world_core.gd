@tool
class_name WorldCore
extends RefCounted

const W := 176
const H := 100
const N := W * H

const SPRING := 0
const SUMMER := 1
const AUTUMN := 2
const WINTER := 3
const VOID := 4
const NONE := 5

const LAND := 0
const WATER := 1
const MOUNTAIN := 2

const NAMES := ["Лес", "Пламя", "Ветер", "Лёд", "Безвременье"]
const PEOPLE := ["Народ Леса", "Народ Пламени", "Народ Ветра", "Народ Льда"]
const PEOPLE_GEN := ["Народа Леса", "Народа Пламени", "Народа Ветра", "Народа Льда"]
const PEOPLE_DAT := ["Народу Леса", "Народу Пламени", "Народу Ветра", "Народу Льда"]

const ABILITIES := ["Рост", "Зной", "Буря", "Стужа"]
const ABILITY_HINTS := [
	"Своя земля в полную силу, народ +40% жителей и +15 довольства. Уничтожает порождения пустоты.",
	"Чужие поселения теряют треть жителей, чужая земля слабеет. Сжигает порождения пустоты.",
	"Чужие армии теряют половину, Безвременье рассеивается, Сердцу пустоты −40.",
	"Река и земля вокруг замерзают, чужие армии и порождения застывают.",
]

var season := PackedByteArray()
var biome := PackedByteArray()
var strength := PackedFloat32Array()
var terrain := PackedByteArray()
var settle_grid := PackedInt32Array()
var counts := PackedInt32Array()
var dirty := PackedByteArray()
var dirty_list := PackedInt32Array()

var peoples: Array[People] = []
var cooldowns := PackedInt32Array([0, 0, 0, 0])
var void_spread := VoidSpread.new()
var world_events := WorldEvents.new()
var weather := Weather.new()

var war := PackedByteArray()
var tension := PackedFloat32Array()
var war_since := PackedInt32Array()
var ally_until := PackedInt32Array()

var player := WINTER
var day := 0
var truce := false
var result := ""
var victory := false
var eclipse_until := 0
var seals: Array[Dictionary] = []
var recent_abilities: Array[Dictionary] = []
var fx: Array[Dictionary] = []
var fx_seq := 0
var events: Array[String] = []
var banner := ""
var banner_ttl := 0
var rng := RandomNumberGenerator.new()
var height := PackedFloat32Array()
var missiles: Array[Dictionary] = []
var fallout: Array[Dictionary] = []
var advisor := true
var winter_until := 0
var caravans: Array[Dictionary] = []
var fires: Array[Dictionary] = []
var climate := 0.0
var climate_mark := 0
var memory := PackedFloat32Array()
var options := {}
var replay: Array[PackedByteArray] = []
var heart_broken := 0
var stats := {}
var deposits: Array[Dictionary] = []
var auto_choices := false
var auto_research := false
var victories := {}
var faith_days := 0
var notice := {}
var glory := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var fights: Array[Dictionary] = []
var cues: Array[Dictionary] = []
var cue_seq := 0
var scenes: Array[String] = []
var humans: Array = []
var scenes_seen := {}
var omen := {}
var plus := WorldPlus.new()
var omen_next := Omens.FIRST_DAY
var net := false
var land_cells := 1
var _discs := {}


func idx(x: int, y: int) -> int:
	return y * W + x


func inside(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < W and y < H


func share(s: int) -> float:
	return float(counts[s]) / float(N)


func land_share(s: int) -> float:
	return float(counts[s]) / float(land_cells)


func year() -> int:
	return Calendar.year(day)


func day_of_year() -> int:
	return Calendar.day_of_year(day)


func mark(i: int) -> void:
	if dirty[i] == 0:
		dirty[i] = 1
		dirty_list.append(i)


func take_dirty() -> PackedInt32Array:
	var out := dirty_list
	dirty_list = PackedInt32Array()
	for i in out:
		dirty[i] = 0
	return out


func set_season(i: int, s: int, st: float) -> void:
	if season[i] != s:
		counts[season[i]] -= 1
		counts[s] += 1
		season[i] = s
	strength[i] = st
	mark(i)


func set_strength(i: int, st: float) -> void:
	if absf(strength[i] - st) > 0.0001:
		strength[i] = st
		mark(i)


func add_settlement(p: People, cell: Vector2i, pop: float) -> void:
	p.settlements.append(Settlement.make(cell, pop, rng.randi_range(0, Balance.PLANE_COOLDOWN)))
	settle_grid[idx(cell.x, cell.y)] = p.season


func remove_settlement(p: People, k: int) -> void:
	var pos: Vector2i = p.settlements[k].pos
	settle_grid[idx(pos.x, pos.y)] = -1
	p.settlements.remove_at(k)


func transfer_settlement(from: People, k: int, to: People) -> void:
	Realm.hurt(self, from.season, to.season, 15.0, "взял наш город")
	var st: Settlement = from.settlements[k]
	var pos: Vector2i = st.pos
	var pop: float = st.pop
	var kept: Dictionary = st.b
	remove_settlement(from, k)
	add_settlement(to, pos, pop)
	to.settlements[-1].b = kept


func _rebuild_caches() -> void:
	counts = PackedInt32Array([0, 0, 0, 0, 0, 0])
	land_cells = 1
	settle_grid = PackedInt32Array()
	settle_grid.resize(N)
	settle_grid.fill(-1)
	dirty = PackedByteArray()
	dirty.resize(N)
	dirty_list = PackedInt32Array()
	for i in N:
		counts[season[i]] += 1
		if terrain[i] != WATER:
			land_cells += 1
		mark(i)
	for p in peoples:
		for st in p.settlements:
			var pos: Vector2i = st.pos
			settle_grid[idx(pos.x, pos.y)] = p.season


func cells_in(c: Vector2, r: float) -> PackedInt32Array:
	var cx := c.x - 0.5
	var cy := c.y - 0.5
	if cx == floorf(cx) and cy == floorf(cy):
		return _disc_cells(int(cx), int(cy), r)
	var out := PackedInt32Array()
	for y in range(maxi(0, int(c.y - r)), mini(H, int(c.y + r) + 1)):
		for x in range(maxi(0, int(c.x - r)), mini(W, int(c.x + r) + 1)):
			if Vector2(x + 0.5, y + 0.5).distance_to(c) <= r:
				out.append(y * W + x)
	return out


func _disc_cells(cx: int, cy: int, r: float) -> PackedInt32Array:
	if not _discs.has(r):
		var offs := PackedInt32Array()
		var n := ceili(r) + 1
		for dy in range(-n, n + 1):
			for dx in range(-n, n + 1):
				if Vector2(dx + 0.5, dy + 0.5).distance_to(Vector2(0.5, 0.5)) <= r:
					offs.append(dx)
					offs.append(dy)
		_discs[r] = offs
	var d: PackedInt32Array = _discs[r]
	var out := PackedInt32Array()
	for k in range(0, d.size(), 2):
		var x := cx + d[k]
		var y := cy + d[k + 1]
		if x >= 0 and y >= 0 and x < W and y < H:
			out.append(y * W + x)
	return out


func settlements_near(c: Vector2, r: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p in peoples:
		for st in p.settlements:
			var pos: Vector2i = st.pos
			if (Vector2(pos) + Vector2(0.5, 0.5)).distance_to(c) <= r:
				out.append({"people": p, "st": st})
	return out


func armies_near(c: Vector2, r: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p in peoples:
		for a in p.armies:
			var pos: Vector2 = a.pos
			if pos.distance_to(c) <= r:
				out.append({"people": p, "army": a})
	return out


func has_settlement_near(cell: Vector2i, r: int) -> bool:
	for y in range(maxi(0, cell.y - r), mini(H, cell.y + r + 1)):
		for x in range(maxi(0, cell.x - r), mini(W, cell.x + r + 1)):
			if settle_grid[y * W + x] != -1:
				return true
	return false


func can_settle(cell: Vector2i) -> bool:
	if not inside(cell.x, cell.y):
		return false
	var i := idx(cell.x, cell.y)
	if terrain[i] != LAND or season[i] == VOID:
		return false
	return not has_settlement_near(cell, Balance.CITY_GAP) and not Blast.scarred(self, cell)


func owner_of(cell: Vector2i) -> People:
	if not inside(cell.x, cell.y):
		return null
	var s := settle_grid[idx(cell.x, cell.y)]
	if s == -1:
		return null
	return peoples[s]


func settlement_at(cell: Vector2i) -> Settlement:
	var p := owner_of(cell)
	if p == null:
		return null
	for st in p.settlements:
		var pos: Vector2i = st.pos
		if pos == cell:
			return st
	return null


func nearest_settlement(from: Vector2, max_dist: float) -> Variant:
	var best: Variant = null
	var best_d := max_dist
	for p in peoples:
		for st in p.settlements:
			var pos: Vector2i = st.pos
			var d := Vector2(pos).distance_to(from)
			if d < best_d:
				best_d = d
				best = pos
	return best


func find_nearby(center: Vector2i, r: int, want_season: int, exclude: bool) -> Variant:
	var best: Variant = null
	var best_d := 1e9
	for y in range(maxi(0, center.y - r), mini(H, center.y + r + 1)):
		for x in range(maxi(0, center.x - r), mini(W, center.x + r + 1)):
			var s := season[y * W + x]
			var ok := (s != want_season) if exclude else (s == want_season)
			if not ok:
				continue
			var d := Vector2(x, y).distance_squared_to(Vector2(center))
			if d < best_d:
				best_d = d
				best = Vector2(x + 0.5, y + 0.5)
	return best


func fx_add(kind: String, pos: Vector2, ttl: int, s: int, radius: float = 0.0, pos2: Vector2 = Vector2.ZERO) -> void:
	if fx.size() > 120 or kind in Balance.FX_MERGE and _fx_merge(kind, pos, s):
		return
	fx_seq += 1
	fx.append({"id": fx_seq, "kind": kind, "pos": pos, "pos2": pos2, "radius": radius, "season": s, "ttl": ttl, "max": ttl})


func _fx_merge(kind: String, pos: Vector2, s: int) -> bool:
	for k in range(fx.size() - 1, maxi(-1, fx.size() - 40), -1):
		var f: Dictionary = fx[k]
		if f["kind"] != kind or int(f["season"]) != s or int(f["ttl"]) * 2 < int(f["max"]):
			continue
		var a: Vector2 = f["pos"]
		var b: Vector2 = f["pos2"] if f.get("strip", false) else a
		if minf(pos.distance_to(a), pos.distance_to(b)) > Balance.FX_JOIN:
			continue
		if pos.distance_to(a) > b.distance_to(a) and pos.distance_to(a) <= Balance.FX_STRIP:
			f["pos2"] = pos
			f["strip"] = true
		f["ttl"] = f["max"]
		return true
	return false


func _update_fx() -> void:
	for k in range(fx.size() - 1, -1, -1):
		var ttl: int = fx[k]["ttl"]
		if ttl <= 1:
			fx.remove_at(k)
		else:
			fx[k]["ttl"] = ttl - 1


func log_event(text: String) -> void:
	var line := "Год %d: %s" % [year(), text]
	events.push_front(line)
	if events.size() > 7:
		events.resize(7)


func announce(text: String) -> void:
	log_event(text)
	banner = text
	banner_ttl = 16


func is_human(s: int) -> bool:
	return s == player or humans.has(s)


func scene(id: String) -> void:
	scenes.append(id)
	if scenes.size() > 4:
		scenes.pop_front()


func cue(sound: String) -> void:
	cue_seq += 1
	cues.append({"id": cue_seq, "sound": sound})
	if cues.size() > 16:
		cues.pop_front()


func add_glory(s: int, v: float) -> void:
	if s >= 0 and s < 4:
		glory[s] += v


func count_stat(key: String, amount: int = 1) -> void:
	stats[key] = int(stats.get(key, 0)) + amount
