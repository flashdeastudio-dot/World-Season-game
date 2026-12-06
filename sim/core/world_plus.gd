@tool
class_name WorldPlus
extends RefCounted

var sea := Sea.new()
var annals: Array[Dictionary] = []
var goals := {}
var laws := {}
var session := {}
var council_next := Council.FIRST
var embargo := -1
var race_done := false
var goods: Array = []
var piers: Array[Dictionary] = []
var bridges := {}
var craters: Array[Dictionary] = []
var smog := PackedByteArray()
var soil := PackedByteArray()
var station := OrbitStation.new()
var relays := [false, false, false, false]


func update(w: World) -> void:
	sea.update(w)
	station.update(w)
	Naval.update(w)
	Merge.update(w)
	Blast.update(w)
	Pollute.update(w)
	Council.update(w)
	Goals.update(w)
	Rulers.update(w)
	Scenarios.update(w)
	CityFocus.update(w)
	Goods.update(w)
	Pacing.update(w)


func to_dict() -> Dictionary:
	return {
		"sea": sea.to_dict(),
		"annals": annals,
		"goals": goals,
		"laws": laws,
		"session": session,
		"council_next": council_next,
		"embargo": embargo,
		"race_done": race_done,
		"goods": goods,
		"piers": piers,
		"bridges": bridges,
		"craters": craters,
		"smog": smog,
		"soil": soil,
		"station": station.to_dict(),
		"relays": relays,
	}


func from_dict(d: Dictionary) -> void:
	relays = Array(d.get("relays", [false, false, false, false]))
	station = OrbitStation.new()
	station.from_dict(d.get("station", {}))
	sea = Sea.new()
	sea.from_dict(d.get("sea", {}))
	annals.assign(d.get("annals", []))
	goals = d.get("goals", {})
	laws = d.get("laws", {})
	session = d.get("session", {})
	council_next = int(d.get("council_next", Council.FIRST))
	embargo = int(d.get("embargo", -1))
	race_done = bool(d.get("race_done", false))
	goods.assign(d.get("goods", []))
	piers.assign(d.get("piers", []))
	craters.assign(d.get("craters", []))
	smog = PackedByteArray(d.get("smog", PackedByteArray()))
	soil = PackedByteArray(d.get("soil", PackedByteArray()))
	bridges = {}
	var raw: Dictionary = d.get("bridges", {})
	for k: Variant in raw:
		bridges[int(k)] = int(raw[k])
