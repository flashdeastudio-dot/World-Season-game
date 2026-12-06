@tool
class_name Rulers
extends RefCounted

const YEAR := Calendar.YEAR
const OLD := 56
const EFFECT := {"warlike": ["army", 0.1], "merchant": ["gold", 0.1], "sage": ["science", 0.1], "pious": ["faith", 0.15], "cautious": ["defense", 0.1]}
const ROMAN := ["", " II", " III", " IV", " V", " VI", " VII", " VIII", " IX", " X"]


static func init(w: World) -> void:
	for p in w.peoples:
		p.leader["age"] = w.rng.randi_range(24, 40)
		p.leader["since"] = 0
		p.leader["face"] = w.rng.randi()
		p.leader["num"] = 0


static func title(p: People) -> String:
	var num := clampi(int(p.leader.get("num", 0)), 0, ROMAN.size() - 1)
	return "%s%s" % [p.leader.get("name", "?"), ROMAN[num]]


static func age(p: People) -> int:
	return int(p.leader.get("age", 30))


static func mult(p: People, kind: String) -> float:
	var e: Array = EFFECT.get(Leaders.trait_of(p), ["", 0.0])
	return 1.0 + (float(e[1]) if e[0] == kind else 0.0)


static func update(w: World) -> void:
	if w.day % YEAR != 7:
		return
	for p in w.peoples:
		if p.fallen or p.settlements.is_empty():
			continue
		p.leader["age"] = age(p) + 1
		if age(p) >= OLD and w.rng.randf() < (age(p) - OLD + 1) * 0.05:
			_succession(w, p)


static func _succession(w: World, p: People) -> void:
	var old := title(p)
	var died := age(p)
	var names: Array = Leaders.NAMES[p.season]
	var name: String = names[w.rng.randi() % names.size()]
	var used := 0
	for e in w.plus.annals:
		if e["k"] == "ruler" and int(e["s"]) == p.season and String(e.get("id", "")) == name:
			used += 1
	var keys := Leaders.TRAITS.keys()
	p.leader = {
		"name": name,
		"trait": keys[w.rng.randi() % keys.size()],
		"age": w.rng.randi_range(19, 36),
		"since": w.day,
		"face": w.rng.randi(),
		"num": used + (1 if name == String(old.split(" ")[0]) else 0)
	}
	var crisis := w.rng.randf() < 0.3
	if crisis:
		p.grief = maxf(p.grief, 22.0)
		for st in p.settlements:
			Moods.set_mood(w, p.season, st, "mourn")
	var text := "%s умер в %d лет. Новый правитель %s: %s." % [old, died, World.PEOPLE_GEN[p.season], title(p)]
	if crisis:
		text += " Знать спорит о троне, народ в смятении."
	Annals.add(w, "ruler", p.season, text, name)
	if p.season == w.player:
		w.announce(text)
		w.cue("horn")
	else:
		w.log_event(text)
