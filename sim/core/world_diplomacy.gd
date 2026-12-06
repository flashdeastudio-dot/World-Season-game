@tool
class_name WorldDiplomacy
extends WorldCore

var opinion := PackedFloat32Array()
var grudge := PackedFloat32Array()
var pact := PackedByteArray()
var pact_until := PackedInt32Array()
var offers: Array[Dictionary] = []
var next_offer := 200


func pair(a: int, b: int) -> int:
	return mini(a, b) * 4 + maxi(a, b)


func at_war(a: int, b: int) -> bool:
	return a != b and war[pair(a, b)] == 1


func wars_of(a: int) -> int:
	var n := 0
	for b in 4:
		if at_war(a, b):
			n += 1
	return n


func set_war(a: int, b: int, on: bool) -> void:
	var k := pair(a, b)
	war[k] = 1 if on else 0
	tension[k] = 0.0
	war_since[k] = day
	if on and (a == player or b == player):
		cue("horn")
	if on:
		Annals.add(self, "war", a, "%s и %s начали войну." % [PEOPLE[a], PEOPLE[b]], str(b))
	if on and (a == player or b == player) and not scenes_seen.has("war"):
		scenes_seen["war"] = true
		scene("war")


func ally(a: int, b: int, days: int) -> void:
	set_war(a, b, false)
	ally_until[pair(a, b)] = day + days


func declare_war(a: int, b: int) -> void:
	var k := pair(a, b)
	if pact.size() == 16 and pact[k] != Diplomacy.NONE:
		pact[k] = Diplomacy.NONE
		Relations.everyone(self, a, -Balance.BETRAYAL, "нарушил договор")
		announce("%s нарушил договор! Все народы это запомнят." % PEOPLE[a])
	Realm.hurt(self, b, a, 20.0, "")
	Relations.on_war(self as World, a, b)
	set_war(a, b, true)


func _update_relations() -> void:
	for a in 4:
		for b in range(a + 1, 4):
			var k := pair(a, b)
			if truce:
				if war[k] == 1:
					set_war(a, b, false)
				continue
			var pa := peoples[a]
			var pb := peoples[b]
			if pa.settlements.is_empty() or pb.settlements.is_empty():
				if war[k] == 1:
					set_war(a, b, false)
				continue
			if war[k] == 0:
				var contacts := mini(_contacts(pa, pb), 6)
				var envy := Deposits.envy(pa, pb) + Deposits.envy(pb, pa)
				var bias := Diplomacy.ai_war_bias(self, a, b) if pact.size() == 16 else 1.0
				tension[k] = maxf(0.0, tension[k] + (contacts * Balance.TENSION_PER_CONTACT + envy) * bias - Balance.TENSION_DECAY)
				var first := a if Relations.ai_war(self as World, a, b) else (b if Relations.ai_war(self as World, b, a) else -1)
				if first >= 0:
					var second := b if first == a else a
					declare_war(first, second)
					announce("%s объявил войну %s!" % [PEOPLE[first], PEOPLE_DAT[second]])
			else:
				var long_war := day - war_since[k] > Balance.WAR_MAX_DAYS
				var weary := (pa.happiness < 30.0 and pb.happiness < 30.0) or pa.weary > 70.0 or pb.weary > 70.0
				if (long_war or weary) and day - war_since[k] >= WarWeary.MIN_WAR:
					set_war(a, b, false)
					ally_until[k] = day + WarWeary.PEACE_LOCK
					Relations.note(self, a, b, 10.0, "заключили мир")
					Relations.note(self, b, a, 10.0, "заключили мир")
					announce("%s и %s заключили мир." % [PEOPLE[a], PEOPLE[b]])


func _contacts(pa: People, pb: People) -> int:
	var n := 0
	for sa in pa.settlements:
		var a_pos: Vector2i = sa.pos
		for sb in pb.settlements:
			var b_pos: Vector2i = sb.pos
			if absi(a_pos.x - b_pos.x) + absi(a_pos.y - b_pos.y) < 22:
				n += 1
	return n


func _update_truce() -> void:
	var v := share(VOID)
	if not truce and v > Balance.TRUCE_ON:
		truce = true
		for a in 4:
			for b in range(a + 1, 4):
				war[pair(a, b)] = 0
		announce("Безвременье слишком сильно, и все народы заключили перемирие!")
	elif truce and v < Balance.TRUCE_OFF:
		truce = false
		announce("Безвременье отступило. Перемирие окончено.")


func resolve_battle(att: People, army: Army) -> bool:
	var target: Vector2i = army.target
	var defender := owner_of(target)
	if defender == null or defender == att or not at_war(att.season, defender.season):
		return false
	var size: float = army.size
	for k in defender.settlements.size():
		var st: Settlement = defender.settlements[k]
		var pos: Vector2i = st.pos
		if pos != target:
			continue
		var ci := idx(target.x, target.y)
		var stats: Array = Balance.UNIT_STATS[army.kind]
		var atk := size * (1.5 if season[ci] == att.season else 1.0) * float(stats[1]) * army.vet * Deposits.army_mult(att)
		atk *= TechTree.bonus(att, "army") * March.landing_mult(self, army) * Strategy.siege(att)
		var pop: float = st.pop
		var lv := People.level(pop)
		var walls := (
			(0.12 * lv + 0.1 * defender.era + Balance.WALLS_DEF * Buildings.level_of(st, "walls") + 0.15 * Buildings.level_of(st, "dronehub"))
			* (1.0 - float(stats[2]))
		)
		var def := pop * (1.5 if season[ci] == defender.season else 1.0) * (1.0 + walls)
		def *= Relief.defense_bonus(self, target, army.pos) * Wonders.mult(defender, "defense") * Rulers.mult(defender, "defense")
		def *= TechTree.bonus(defender, "defense") * Seasons.mult(defender, "defense") * Strategy.forts(defender)
		var guards := CitySiege.garrison(defender, st)
		def += CitySiege.guard(defender, st, guards)
		var hit := Vector2(target) + Vector2(0.5, 0.5)
		if atk > def:
			fx_add("boom", hit, 10, att.season, 2.0)
			if rng.randf() < 0.3:
				Fires.ignite(self, target, 0.6)
		elif CitySiege.can_siege(att, army):
			fx_add("shell", hit, 10, att.season, 1.0)
		else:
			fx_add("shot", army.pos, 6, att.season, 0.0, hit)
		fx_add("clash", Vector2(target) + Vector2(0.5, 1.2), 20, att.season, 1.0, Vector2(defender.season, 0))
		if atk > def:
			CitySiege.won(guards)
			WarWeary.on_capture(self, att, defender)
			var kept: Dictionary = st.b.duplicate()
			for unique: String in ["silo", "spaceport", "shield"]:
				kept.erase(unique)
			if kept.has("walls"):
				kept["walls"] = maxi(0, int(kept["walls"]) - 1)
			Buildings.damage(self, st, 0.2)
			kept["dmg"] = st.dmg
			remove_settlement(defender, k)
			add_settlement(att, target, maxf(10.0, (atk - def) * 0.5))
			att.settlements[-1].b = kept
			defender.grief = 12.0
			log_event("%s захватил поселение %s" % [PEOPLE[att.season], PEOPLE_GEN[defender.season]])
			add_glory(att.season, Balance.GLORY_CAPTURE)
			if defender.settlements.is_empty() and defender.armies.is_empty() and defender.season != player:
				defender.fallen = true
				scene("fall")
				Annals.add(self, "fall", defender.season, "%s пал под натиском %s." % [PEOPLE[defender.season], PEOPLE_GEN[att.season]])
				announce("%s пал. Его больше нет в этом мире." % PEOPLE[defender.season])
		else:
			st.pop = maxf(1.0, pop - atk * 0.5)
			log_event("%s отбил атаку %s" % [PEOPLE[defender.season], PEOPLE_GEN[att.season]])
			return CitySiege.lost(self, att, army, st, guards, atk / maxf(1.0, def))
		return false
	return false


func nearest_enemy_settlement(my_season: int, from: Vector2, max_dist: float) -> Variant:
	var best: Variant = null
	var best_d := max_dist
	for p in peoples:
		if not at_war(my_season, p.season):
			continue
		for st in p.settlements:
			var pos: Vector2i = st.pos
			var d := Vector2(pos).distance_to(from)
			if d < best_d:
				best_d = d
				best = pos
	return best
