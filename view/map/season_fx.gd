class_name SeasonFx
extends Node2D

const CELL := 10.0
const CAP := 140
const NEAR := 1.4
const LEAVES := [Color("d9822b"), Color("c4412a"), Color("e3b23c"), Color("9a5a2a")]
const PETALS := [Color("f4c2d7"), Color("ffffff"), Color("f7e1ea")]
const RULES := [
	[[[Biomes.PLAINS, Biomes.FOREST, Biomes.JUNGLE], "petal"], [[Biomes.STEPPE, Biomes.SAVANNA], "pollen"]],
	[[[Biomes.DESERT, Biomes.SAVANNA], "heat"], [[Biomes.SWAMP, Biomes.JUNGLE], "firefly"]],
	[[[Biomes.FOREST, Biomes.TAIGA, Biomes.PLAINS, Biomes.SWAMP], "leaf"]],
	[],
]

var world: World
var parts: Array[Dictionary] = []
var time := 0.0
var spawn := 0.0
var since := 0.0


func _process(delta: float) -> void:
	time += 0.0 if Global.paused else delta
	if world == null:
		return
	var zoom := get_canvas_transform().get_scale().x * CameraRig.pixel
	var view := get_canvas_transform().affine_inverse() * get_viewport_rect()
	if zoom >= NEAR:
		spawn += delta * 60.0
		while spawn >= 1.0 and parts.size() < CAP:
			spawn -= 1.0
			_spawn(view)
	spawn = minf(spawn, 4.0)
	for k in range(parts.size() - 1, -1, -1):
		var p := parts[k]
		var life: float = float(p["life"]) - delta
		if life <= 0.0 or (zoom < NEAR and life > 0.4):
			parts.remove_at(k)
			continue
		p["life"] = life
		var sway := sin(time * float(p["f"]) + float(p["seed"])) * float(p["sway"])
		p["pos"] = Vector2(p["pos"]) + (Vector2(p["vel"]) + Vector2(sway, 0.0)) * delta
	since += delta
	if since > 1.0 / 60.0:
		since = 0.0
		queue_redraw()


func _spawn(view: Rect2) -> void:
	var at := view.position + Vector2(randf() * view.size.x, randf() * view.size.y)
	var c := Vector2i((at / CELL).floor())
	if not world.inside(c.x, c.y):
		return
	var i := world.idx(c.x, c.y)
	if world.terrain[i] == WorldCore.WATER:
		return
	var b := Biomes.of(world, i)
	var kind := _kind(b, SeasonTurn.part_at(i) if SeasonTurn.new_part >= 0 else Calendar.part(world.day))
	if kind == "":
		return
	var p := {"pos": at, "seed": randf() * 10.0, "f": 2.0, "sway": 6.0, "life": randf_range(2.0, 4.0), "kind": kind}
	match kind:
		"leaf":
			p["vel"] = Vector2(randf_range(-4, 4), randf_range(8, 14))
			p["col"] = LEAVES[randi() % LEAVES.size()]
		"petal":
			p["vel"] = Vector2(randf_range(4, 10), randf_range(4, 8))
			p["col"] = PETALS[randi() % PETALS.size()]
		"snow":
			p["vel"] = Vector2(randf_range(-2, 2), randf_range(6, 11))
			p["col"] = Color(1, 1, 1, 0.9)
			p["sway"] = 3.0
		"pollen":
			p["vel"] = Vector2(randf_range(3, 7), randf_range(-2, 2))
			p["col"] = Color("f2e27a")
		"heat":
			p["vel"] = Vector2(0, randf_range(-6, -3))
			p["col"] = Color(1.0, 0.95, 0.8, 0.35)
			p["sway"] = 2.0
			p["f"] = 6.0
		"firefly":
			p["vel"] = Vector2(randf_range(-3, 3), randf_range(-3, 3))
			p["col"] = Color("d8ff7a")
			p["f"] = 1.2
		"dust":
			p["vel"] = Vector2(randf_range(10, 18), randf_range(-1, 2))
			p["col"] = Color("d98a52")
			p["life"] = randf_range(3.0, 6.0)
	parts.append(p)


func _kind(b: int, part: int) -> String:
	if world.body == "mars":
		return "dust" if b == Biomes.DUST and randf() < 0.6 else ""
	var out := ""
	if world.body == "earth":
		for rule: Array in RULES[part]:
			if b in rule[0] and (rule[1] != "firefly" or DayNight.night(world.day)):
				out = rule[1]
				break
		if out == "" and part == Calendar.WINTER and not Biomes.hot(b):
			out = "snow"
	return out


func _draw() -> void:
	var px := 1.0 / maxf(0.2, get_canvas_transform().get_scale().x * CameraRig.pixel)
	for p in parts:
		var at: Vector2 = p["pos"]
		var col: Color = p["col"]
		var fade := clampf(float(p["life"]) * 1.5, 0.0, 1.0)
		match String(p["kind"]):
			"leaf":
				var flip := sin(time * 4.0 + float(p["seed"]))
				draw_rect(Rect2(at, Vector2(3.0 * absf(flip) + 1.0, 2.0) * px), Color(col, fade))
			"firefly":
				var glow := 0.5 + 0.5 * sin(time * 5.0 + float(p["seed"]) * 3.0)
				draw_rect(Rect2(at, Vector2(2.0, 2.0) * px), Color(col, fade * glow))
				draw_rect(Rect2(at - Vector2(1, 1) * px, Vector2(4.0, 4.0) * px), Color(col, fade * glow * 0.25))
			"heat":
				draw_rect(Rect2(at, Vector2(1.0, 4.0) * px), Color(col, col.a * fade))
			_:
				draw_rect(Rect2(at, Vector2(2.0, 2.0) * px), Color(col, col.a * fade))
