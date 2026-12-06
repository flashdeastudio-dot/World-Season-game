@tool
class_name ArmyCost
extends RefCounted

const RAISE := 1.2
const POP_STEP := 1500.0
const ERA_STEP := 0.15
const UPKEEP_BOOST := 1.5


static func scale(p: People) -> float:
	var pop := 0.0
	for st in p.settlements:
		pop += st.pop
	return 1.0 + pop / POP_STEP + ERA_STEP * p.era


static func raise(p: People, size: float) -> float:
	return size * RAISE * scale(p)


static func upkeep(p: People) -> float:
	return Balance.ARMY_UPKEEP * UPKEEP_BOOST * scale(p)


static func pay(p: People, size: float) -> bool:
	var cost := raise(p, size)
	if p.gold < cost:
		return false
	p.gold -= cost
	return true
