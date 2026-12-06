@tool
class_name Economy
extends RefCounted


static func upkeep(p: People, w: WorldCore = null) -> float:
	var soldiers := 0.0
	for a in p.armies:
		soldiers += a.size
	var levels := 0
	for st in p.settlements:
		for id: String in st.b:
			levels += int(st.b[id])
	return (
		soldiers * ArmyCost.upkeep(p) * (1.3 if w != null and Council.has(w, "arms_limit") else 1.0)
		+ Space.modules(p) * Balance.MODULE_UPKEEP
		+ Fleet.ships(p) * Balance.SHIP_UPKEEP
		+ levels * Balance.BUILDING_UPKEEP
	)


static func collect(w: World, p: People, income: float) -> void:
	var cost := upkeep(p, w)
	p.earned += income
	p.gold += income - cost
	if p.gold < 0.0:
		p.gold = 0.0
		for a in p.armies:
			a.size = a.size * 0.98
		if p.season == w.player and w.day % 30 == 0:
			w.log_event("Казна пуста: армии разбегаются без жалованья")
	var temples := Buildings.total(p, "temple")
	var gain := (
		Balance.FAITH_RATE * (p.happiness / 100.0) * (1.0 + 0.15 * temples) * TechTree.bonus(p, "faith") * CityFocus.mult(p, "faith") * Rulers.mult(p, "faith")
	)
	p.faith = minf(Balance.FAITH_CAP, p.faith + gain)
	p.faith_total += gain


static func grant_block(p: People) -> String:
	return "казна пуста" if p.gold < 200.0 else ""


static func grant(w: World, p: People) -> float:
	if grant_block(p) != "":
		return 0.0
	var spend := p.gold * Balance.GRANT_SHARE
	p.gold -= spend
	var points := spend * Balance.GRANT_RATE
	p.progress += points
	if p.season == w.player:
		w.log_event("Гранты учёным: %d золота дали %d очков науки" % [roundi(spend), roundi(points)])
	return points


static func festival_cost(p: People) -> float:
	var cost := Balance.FESTIVAL_COST + p.total_pop() * 0.01
	return cost * (0.6 if p.season == World.SUMMER else 1.0)


static func festival_block(p: People) -> String:
	if p.blessing >= Balance.FESTIVAL_BLESS * 0.8:
		return "праздник ещё идёт"
	if p.gold < festival_cost(p):
		return "казна %d" % roundi(festival_cost(p))
	return ""


static func festival(w: World, p: People) -> bool:
	if festival_block(p) != "":
		return false
	p.gold -= festival_cost(p)
	p.blessing = maxf(p.blessing, Balance.FESTIVAL_BLESS)
	Moods.everywhere(w, p, "feast")
	if p.season == w.player:
		w.log_event("Праздник стихии: народ ликует")
	return true


static func ai(w: World, p: People) -> void:
	if (w.day + p.season * 3) % 20 != 0:
		return
	if p.gold > 4000.0:
		grant(w, p)
	elif p.happiness < Balance.HAPPY_UNREST + 8.0:
		festival(w, p)
