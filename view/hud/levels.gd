@tool
class_name Levels
extends RefCounted

const LEVELS := ["earth", "orbit", "moon", "mars", "solar", "galaxy"]
const MAP := ["earth", "moon", "mars"]
const NAMES := {"earth": "Земля", "orbit": "орбита", "moon": "Луна", "mars": "Марс", "solar": "Солнечная система", "galaxy": "галактика"}

static var shown: World
static var orbit_view: OrbitView


static func orbit(h: Hud, on: bool) -> void:
	h.galaxy.visible = false
	if on and orbit_view == null:
		orbit_view = OrbitView.new(h, (h.get_parent().get("terrain_view") as TerrainView).bake_vp.get_texture())
		h.add_child(orbit_view)
		h.move_child(orbit_view, h.galaxy.get_index() + 1)
		h.fly.parts.append(orbit_view.grid)
		h.fly.looks.append(orbit_view)
	if orbit_view != null and is_instance_valid(orbit_view):
		orbit_view.visible = on
		if on:
			orbit_view.open(h.world)


static func on_map(l: String) -> bool:
	return l in MAP


static func step(dir: int, h: Hud) -> void:
	var k := LEVELS.find(h.level) + dir
	if k < 0 or k >= LEVELS.size():
		return
	var next: String = LEVELS[k]
	if h.world != null and not Tutorial.unlocked(h.world, next):
		h.say("Дальше пока не улететь: %s откроется позже" % NAMES[next])
		return
	go(next, h)


static func go(l: String, h: Hud) -> void:
	if l == h.level or h.fly.busy():
		return
	if h.world != null and not Tutorial.unlocked(h.world, l):
		h.set_level(l)
		return
	var dir := 1 if LEVELS.find(l) > LEVELS.find(h.level) else -1
	h.fly.play(dir, _arrive.bind(l, h), h.level, l)


static func aim(kind: String, h: Hud) -> void:
	h.set_level("earth")
	if h.control.mode != "people":
		h.toggle_mode()
	h.control.start_aim(kind)


static func _arrive(l: String, h: Hud) -> void:
	h.set_level(l)
	if on_map(l):
		h.landed.emit()
