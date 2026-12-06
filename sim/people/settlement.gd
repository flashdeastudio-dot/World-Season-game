@tool
class_name Settlement
extends RefCounted

var pos := Vector2i.ZERO
var pop := 0.0
var cd := 0
var b := {}
var dmg := 0.0
var focus := ""
var mood := ""
var mood_until := 0
var lp := NAN
var bm := NAN
var hb: Array = []
var qs := 1.0
var top := -1


static func make(at: Vector2i, people: float, cooldown: int) -> Settlement:
	var st := Settlement.new()
	st.pos = at
	st.pop = people
	st.cd = cooldown
	return st


static func from_dict(d: Dictionary) -> Settlement:
	var st := Settlement.new()
	st.pos = d["pos"]
	st.pop = float(d["pop"])
	st.cd = int(d.get("cd", 0))
	st.b = d.get("b", {})
	st.dmg = float(d.get("dmg", 0.0))
	st.focus = String(d.get("focus", ""))
	st.mood = String(d.get("mood", ""))
	st.mood_until = int(d.get("mood_until", 0))
	st.lp = float(d.get("lp", NAN))
	st.bm = float(d.get("bm", NAN))
	st.hb = d.get("hb", [])
	st.qs = float(d.get("qs", 1.0))
	st.top = int(d.get("top", -1))
	return st


func to_dict() -> Dictionary:
	var d := {"pos": pos, "pop": pop, "cd": cd, "b": b}
	if dmg != 0.0:
		d["dmg"] = dmg
	if focus != "":
		d["focus"] = focus
	if mood != "":
		d["mood"] = mood
	if mood_until != 0:
		d["mood_until"] = mood_until
	if not is_nan(lp):
		d["lp"] = lp
	if not is_nan(bm):
		d["bm"] = bm
	if not hb.is_empty():
		d["hb"] = hb
	if qs != 1.0:
		d["qs"] = qs
	if top >= 0:
		d["top"] = top
	return d


func shown() -> int:
	return maxi(People.level(pop), top)


func copy() -> Settlement:
	var st := Settlement.from_dict(to_dict().duplicate(true))
	return st
