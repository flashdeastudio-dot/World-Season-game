@tool
class_name Army
extends RefCounted

const NO_LANDING := -99

var pos := Vector2.ZERO
var target := Vector2i(-1, -1)
var size := 0.0
var wait := 0
var frozen := 0
var kind := "spear"
var vet := 1.0
var dest := Vector2(NAN, NAN)
var ctrl := false
var full := NAN
var boat := false
var ship := ""
var via: Array[int] = []
var via_for := Vector2(NAN, NAN)
var landed := NO_LANDING
var fight := 0
var heal := false
var since := -1
var vis := Vector2(NAN, NAN)
var foe := Vector2(NAN, NAN)
var post := false
var shore := Vector2(NAN, NAN)
var retry := 0
var hold := false


static func make(at: Vector2, goal: Vector2i, men: float, unit: String, veteran: float) -> Army:
	var a := Army.new()
	a.pos = at
	a.target = goal
	a.size = men
	a.kind = unit
	a.vet = veteran
	return a


static func from_dict(d: Dictionary) -> Army:
	var a := Army.new()
	a.pos = d["pos"]
	a.target = d.get("target", Vector2i(-1, -1))
	a.size = float(d["size"])
	a.wait = int(d.get("wait", 0))
	a.frozen = int(d.get("frozen", 0))
	a.kind = String(d.get("kind", "spear"))
	a.vet = float(d.get("vet", 1.0))
	a.dest = d.get("dest", Vector2(NAN, NAN))
	a.ctrl = bool(d.get("ctrl", false))
	a.full = float(d.get("full", NAN))
	a.boat = bool(d.get("boat", false))
	a.ship = String(d.get("ship", ""))
	a.via.assign(d.get("via", []))
	a.via_for = d.get("via_for", Vector2(NAN, NAN))
	a.landed = int(d.get("landed", NO_LANDING))
	a.fight = int(d.get("fight", 0))
	a.heal = bool(d.get("heal", false))
	a.since = int(d.get("since", -1))
	a.foe = d.get("foe", Vector2(NAN, NAN))
	a.post = bool(d.get("post", false))
	a.shore = d.get("shore", Vector2(NAN, NAN))
	a.retry = int(d.get("retry", 0))
	a.hold = bool(d.get("hold", false))
	return a


func to_dict() -> Dictionary:
	var d := {"pos": pos, "target": target, "size": size, "wait": wait, "frozen": frozen, "kind": kind, "vet": vet}
	if has_dest():
		d["dest"] = dest
	if ctrl:
		d["ctrl"] = true
	if not is_nan(full):
		d["full"] = full
	if boat:
		d["boat"] = true
	if ship != "":
		d["ship"] = ship
	if not via.is_empty():
		d["via"] = via.duplicate()
	if not is_nan(via_for.x):
		d["via_for"] = via_for
	if landed != NO_LANDING:
		d["landed"] = landed
	if fight != 0:
		d["fight"] = fight
	if heal:
		d["heal"] = true
	if since >= 0:
		d["since"] = since
	if not is_nan(foe.x):
		d["foe"] = foe
	if post:
		d["post"] = true
	if not is_nan(shore.x):
		d["shore"] = shore
	if retry > 0:
		d["retry"] = retry
	if hold:
		d["hold"] = true
	return d


func has_dest() -> bool:
	return not is_nan(dest.x)


func goal() -> Vector2:
	return dest if has_dest() else pos


func full_size() -> float:
	return size if is_nan(full) else full


func swimming(w: World) -> bool:
	var c := Vector2i(pos.floor())
	return not boat and kind != "hover" and w.inside(c.x, c.y) and not Naval.walkable(w, w.idx(c.x, c.y))
