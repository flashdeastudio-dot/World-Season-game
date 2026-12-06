@tool
class_name Timber
extends RefCounted

const STUMP := 1
const QUARRY := 2
const GRASS := 4
const SAPLING := 5
const STONE_IDS := ["walls", "temple", "university", "silo", "spaceport", "qshield", "shield", "aa"]


static func forest(w: World, i: int) -> bool:
	if w.terrain[i] != World.LAND or w.season[i] == World.VOID or w.cut[i] != 0 or w.settle_grid[i] != -1:
		return false
	return Biomes.wooded(w, i)


static func cap(p: People) -> float:
	return Balance.STOCK_BASE + Balance.STOCK_PER_CITY * p.settlements.size()


static func harvest(w: World, p: People) -> void:
	if (w.day + p.season * 5) % 10 != 0:
		return
	var limit := cap(p)
	for st in p.settlements:
		var lv := People.level(st.pop)
		var c := Vector2(st.pos) + Vector2(0.5, 0.5)
		var cuts := 1 + lv / 2
		var quarries := 0
		var grow := -1
		var fresh := -1
		for i in w.cells_in(c, 2.5 + lv * 0.8):
			if cuts > 0 and p.wood < limit and forest(w, i):
				w.cut[i] = STUMP
				w.cut_list.append(i)
				w.mark(i)
				p.wood += Balance.WOOD_PER_CUT
				cuts -= 1
			elif w.terrain[i] == World.MOUNTAIN:
				if w.cut[i] == QUARRY:
					quarries += 1
				elif w.cut[i] == 0 and grow < 0 and pit_next(w, i):
					grow = i
				elif w.cut[i] == 0 and fresh < 0:
					fresh = i
		var dig := grow if grow >= 0 else (fresh if quarries == 0 else -1)
		if lv >= 1 and dig >= 0 and quarries < Balance.QUARRY_BASE + lv / 2:
			w.cut[dig] = QUARRY
			w.mark(dig)
			quarries += 1
		p.wood = minf(limit, p.wood + Balance.WOOD_TRICKLE * (1 + lv))
		p.stone = minf(limit, p.stone + Balance.STONE_PER_QUARRY * quarries + Balance.STONE_TRICKLE)


static func pit_next(w: World, i: int) -> bool:
	for j in MapGen.around(i):
		if w.cut[j] == QUARRY:
			return true
	return false


static func regrow(w: World) -> void:
	if w.day % 10 != 0 or w.cut_list.is_empty():
		return
	for t in maxi(6, w.cut_list.size() / 8):
		if w.cut_list.is_empty():
			return
		var k := w.rng.randi() % w.cut_list.size()
		var i := w.cut_list[k]
		var stage := w.cut[i]
		var next := 0
		if stage == STUMP or stage == Fires.BURNT:
			next = GRASS
		elif w.has_settlement_near(Vector2i(i % World.W, i / World.W), 3):
			continue
		elif stage == GRASS:
			next = SAPLING
		w.cut[i] = next
		w.mark(i)
		if next == 0:
			w.cut_list.remove_at(k)


static func wood_cost(st: Settlement, id: String) -> float:
	return roundf(Buildings.cost(st, id) * Balance.WOOD_SHARE)


static func stone_cost(st: Settlement, id: String) -> float:
	return roundf(Buildings.cost(st, id) * (Balance.STONE_SHARE * 2.0 if id in STONE_IDS else Balance.STONE_SHARE * 0.5))


static func block(p: People, st: Settlement, id: String) -> String:
	if p.wood < wood_cost(st, id):
		return "дерево %d" % roundi(wood_cost(st, id))
	if p.stone < stone_cost(st, id):
		return "камень %d" % roundi(stone_cost(st, id))
	return ""


static func pay(p: People, st: Settlement, id: String) -> void:
	p.wood -= wood_cost(st, id)
	p.stone -= stone_cost(st, id)


static func grow_need(p: People, inc: float) -> float:
	var need := maxf(0.0, inc) * Balance.WOOD_PER_POP
	if p.wood >= need:
		p.wood -= need
		return inc
	return inc * Balance.NO_WOOD_GROWTH
