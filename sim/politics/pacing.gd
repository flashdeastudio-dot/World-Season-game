@tool
class_name Pacing
extends RefCounted

const FIRST := 3000
const EVERY := 300
const LEAD := 1.6
const CRISES := {
	"revolt": "Окраины %s устали от далёкой столицы: город уходит к соседям.",
	"plague": "Мор в больших городах %s: теснота обернулась бедой.",
	"treasury": "Казна %s опустела: чиновники разворовали золото.",
	"schism": "Раскол в общине %s: довольство падает.",
}
const REVIVAL := "Отставший %s собрался с силами: ремесленники и учёные трудятся вдвое."


static func update(w: World) -> void:
	if w.day < FIRST or w.day % EVERY != 0:
		return
	var alive: Array[People] = []
	for p in w.peoples:
		if not p.fallen and not p.settlements.is_empty():
			alive.append(p)
	if alive.size() < 2:
		return
	alive.sort_custom(func(a: People, b: People) -> bool: return score(a) > score(b))
	var top := alive[0]
	var rest := 0.0
	for k in range(1, alive.size()):
		rest += score(alive[k])
	rest /= float(alive.size() - 1)
	if score(top) > rest * LEAD and (w.day / EVERY) % 2 == 0:
		_crisis(w, top, alive[alive.size() - 1])
	_revive(w, alive[alive.size() - 1], top)


static func score(p: People) -> float:
	return p.total_pop() * (1.0 + 0.15 * p.era) + p.settlements.size() * 40.0


static func _crisis(w: World, p: People, weakest: People) -> void:
	var ids := CRISES.keys()
	var id: String = ids[(w.day / EVERY + p.season) % ids.size()]
	match id:
		"revolt":
			var far := _farthest(p)
			if far >= 0 and p.settlements.size() > 3 and weakest != p:
				w.transfer_settlement(p, far, weakest)
		"plague":
			for st in p.settlements:
				if People.level(st.pop) >= 3:
					st.pop = st.pop * 0.85
		"treasury":
			p.gold *= 0.75
		"schism":
			p.grief = maxf(p.grief, 18.0)
	w.announce(CRISES[id] % World.PEOPLE_GEN[p.season])
	Annals.add(w, "crisis", p.season, CRISES[id] % World.PEOPLE_GEN[p.season])
	w.count_stat("crisis")


static func _revive(w: World, p: People, top: People) -> void:
	if p == top or score(p) > score(top) * 0.5:
		return
	p.gold += 200.0 * (p.era + 1)
	p.progress += 150.0 * (p.era + 1)
	p.blessing = maxf(p.blessing, 12.0)
	if p.season == w.player:
		w.announce(REVIVAL % World.PEOPLE[p.season])
	w.count_stat("revival")


static func _farthest(p: People) -> int:
	var k := p.capital_index()
	if k < 0:
		return -1
	var cap := Vector2(p.settlements[k].pos)
	var best := -1
	var best_d := 0.0
	for i in p.settlements.size():
		var d := Vector2(p.settlements[i].pos).distance_to(cap)
		if d > best_d:
			best_d = d
			best = i
	return best
