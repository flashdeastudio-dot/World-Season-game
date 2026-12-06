@tool
class_name Powers
extends RefCounted

const LIST := {
	"bless": ["Воодушевление", 30.0, 6.0, "жители +12%, земля стихии крепнет"],
	"spring": ["Живой источник", 45.0, 5.0, "земля вокруг становится твоей, пустота отступает"],
	"quake": ["Землетрясение", 70.0, 5.0, "чужие города -25%, стены рушатся, армии -20%"],
	"plague": ["Мор", 90.0, 6.0, "чужие города -30%, соседи злятся"],
	"meteor": ["Метеорит", 140.0, 4.0, "удар с неба: всё в круге -40%, Сердцу урон 600"],
}


static func cost(p: People, id: String) -> float:
	return float(LIST[id][1]) * (0.8 if p.season == World.SPRING and id == "bless" else 1.0)


static func radius(id: String) -> float:
	return float(LIST[id][2])


static func block_reason(p: People, id: String) -> String:
	if p.settlements.is_empty():
		return "нет народа"
	if p.faith < cost(p, id):
		return "единство %d из %d" % [floori(p.faith), roundi(cost(p, id))]
	return ""


static func cast(w: World, p: People, id: String, at: Vector2) -> bool:
	if block_reason(p, id) != "" or w.result != "":
		return false
	p.faith -= cost(p, id)
	var r := radius(id)
	match id:
		"bless":
			_bless(w, p, at, r)
		"spring":
			_spring(w, p, at, r)
		"quake":
			_strike(w, p, at, r, 0.25)
			for e in w.armies_near(at, r):
				if e["people"] != p:
					e["army"]["size"] = float(e["army"]["size"]) * 0.8
			w.fx_add("boom", at, 18, p.season, r)
		"plague":
			_strike(w, p, at, r, 0.3)
			w.fx_add("wave", at, 24, World.VOID, r)
		"meteor":
			_strike(w, p, at, r, 0.4)
			for e in w.armies_near(at, r):
				e["army"]["size"] = float(e["army"]["size"]) * 0.6
			w.void_spread.kill_near(w, at, r)
			if Space.core_pos(w).distance_to(at) <= r + 3.0:
				w.void_spread.damage_core(w, 600.0)
			w.fx_add("impact", at, 30, p.season, r)
			Blast.strike(w, "impact", at, r)
			var hit := Vector2i(at.floor())
			if w.inside(hit.x, hit.y) and w.terrain[w.idx(hit.x, hit.y)] == World.WATER:
				Disasters.sea_wave(w, at, 1.2)
	if id in ["quake", "meteor"]:
		w.threats.hit_near(w, at, r, 400.0 if id == "quake" else 1200.0, p.season)
	Moods.on_power(w, p, id, at, r)
	w.requests.on_ability(w, p.season, at)
	w.count_stat("power_" + id)
	if p.season == w.player:
		w.log_event("Сила стихии: %s" % LIST[id][0])
	return true


static func _bless(w: World, p: People, at: Vector2, r: float) -> void:
	for e in w.settlements_near(at, r):
		if e["people"] == p:
			e["st"]["pop"] = minf(p.pop_cap(), float(e["st"]["pop"]) * 1.12)
	for i in w.cells_in(at, r):
		if w.season[i] == p.season:
			w.set_strength(i, minf(1.0, w.strength[i] + 0.3))
	w.fx_add("wave", at, 20, p.season, r)


static func _spring(w: World, p: People, at: Vector2, r: float) -> void:
	for i in w.cells_in(at, r):
		if w.terrain[i] != World.WATER:
			w.set_season(i, p.season, 0.7)
	w.void_spread.kill_near(w, at, r)
	w.fx_add("wave", at, 20, p.season, r)


static func _strike(w: World, p: People, at: Vector2, r: float, hit: float) -> void:
	for e in w.settlements_near(at, r):
		var victim: People = e["people"]
		if victim == p and hit < 0.4:
			continue
		var st: Settlement = e["st"]
		var cut := Buildings.damage(w, st, hit)
		st.pop = maxf(1.0, st.pop * (1.0 - hit * cut))
		if Buildings.level_of(st, "walls") > 0 and hit < 0.3:
			st.b["walls"] = Buildings.level_of(st, "walls") - 1
		victim.grief = maxf(victim.grief, 8.0)
		if victim != p:
			var k := w.pair(p.season, victim.season)
			w.tension[k] = clampf(w.tension[k] + 0.25, 0.0, 2.0)


static func ai(w: World, p: People) -> void:
	if (w.day + p.season * 11) % 25 != 0:
		return
	if p.faith >= cost(p, "meteor") and w.void_spread.core_hp > 0.0 and w.share(World.VOID) > 0.22:
		cast(w, p, "meteor", Space.core_pos(w))
		return
	if p.faith >= cost(p, "quake") and w.wars_of(p.season) > 0:
		var k := p.capital_index()
		var target: Variant = w.nearest_enemy_settlement(p.season, Vector2(p.settlements[k].pos), 60.0) if k >= 0 else null
		if target != null:
			cast(w, p, "quake", Vector2(target) + Vector2(0.5, 0.5))
			return
	if p.faith >= cost(p, "bless") * 2.0:
		var k2 := p.capital_index()
		if k2 >= 0:
			cast(w, p, "bless", Vector2(p.settlements[k2].pos) + Vector2(0.5, 0.5))
