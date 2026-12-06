@tool
class_name MapTaps
extends Node2D

signal acted(message: String)

const CELL := 10.0
const MAX := 6
const LIFE := 10.0
const EVERY := 1.3
const RADIUS := 19.0
const ICONS := {"gold": "coin", "wood": "wood", "stone": "stone", "faith": "flame", "build": "hammer"}
const NAMES := {"gold": "золота", "wood": "дерева", "stone": "камня", "faith": "единства"}
const TITLES := {"land": "Захват земли", "city": "Новое поселение"}

var world: World
var bubbles: Array[Dictionary] = []
var pops: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var last_day := -1
var time := 0.0
var clock := 0.0
var running := 0.0
var next_at := 0.0
var target := Vector2i(-1, -1)
var kind := ""
var clicks := 0
var idle := 0.0
var warned := ""
var shown := false


func _process(delta: float) -> void:
	var host := get_parent() as PlayerControl
	if Engine.is_editor_hint() or host == null:
		return
	if host.world != world:
		world = host.world
		reset()
	if world == null:
		return
	time += delta
	idle += delta
	if kind != "" and idle > 5.0:
		_drop()
	if world.day != last_day:
		last_day = world.day
		running = 0.5
	running -= delta
	if running > 0.0:
		clock += delta
		bubbles = bubbles.filter(func(b: Dictionary) -> bool: return clock - float(b["born"]) < LIFE)
		if clock >= next_at:
			next_at = clock + EVERY * rng.randf_range(0.6, 1.4)
			spawn()
	for p in pops:
		p["t"] = float(p["t"]) + delta
	if not pops.is_empty():
		pops = pops.filter(func(p: Dictionary) -> bool: return float(p["t"]) < 1.4)
	var busy := not bubbles.is_empty() or not pops.is_empty() or kind != ""
	if busy or shown:
		shown = busy
		queue_redraw()


func reset() -> void:
	bubbles.clear()
	pops.clear()
	_drop()


func tap(at: Vector2) -> bool:
	if world == null:
		return false
	var s := _scale()
	for k in range(bubbles.size() - 1, -1, -1):
		var b := bubbles[k]
		if at.distance_to(b["pos"]) <= (RADIUS + 6.0) * s / CELL:
			bubbles.remove_at(k)
			_pick(b)
			return true
	return _claim_tap(at)


func spawn() -> void:
	var me := world.peoples[world.player]
	if bubbles.size() >= MAX or me.settlements.is_empty() or me.fallen:
		return
	var st: Settlement = me.settlements[rng.randi() % me.settlements.size()]
	var b := {"born": clock, "t0": time, "city": st.pos, "kind": Claims.KINDS[rng.randi() % Claims.KINDS.size()], "id": ""}
	if rng.randf() < 0.4:
		var adv := CityPlanner.advice(world, me, st, 1)
		if not adv.is_empty() and Buildings.block_reason(me, st, adv[0]) == "":
			b["kind"] = "build"
			b["id"] = adv[0]
	b["pos"] = Vector2(st.pos) + Vector2(0.5, -0.6) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(1.4, 2.8)
	bubbles.append(b)


func _pick(b: Dictionary) -> void:
	var me := world.peoples[world.player]
	if b["kind"] == "build":
		var name: String = Buildings.NAMES.get(b["id"], b["id"])
		if Actions.request(world, "build", [b["city"], b["id"]]):
			_pop(b["pos"], name)
			acted.emit("Построено: %s" % name)
		else:
			acted.emit("Сейчас не построить: %s" % name)
		return
	var v := Claims.reward(me, b["kind"])
	if Actions.request(world, "bubble", [b["kind"]]):
		_pop(b["pos"], "+%d %s" % [roundi(v), NAMES[b["kind"]]])
		Sfx.play(self, "coin", -8.0)
		acted.emit("")


func _claim_tap(at: Vector2) -> bool:
	var cell := Vector2i(at.floor())
	var k := Claims.kind_at(world, world.player, cell)
	if k == "":
		return false
	if k != kind or Vector2(cell).distance_to(Vector2(target)) > 1.5:
		kind = k
		target = cell
		clicks = 0
		warned = ""
	idle = 0.0
	var why := Claims.block(world.peoples[world.player], k)
	if why != "":
		if warned != why:
			warned = why
			acted.emit("Новое поселение: %s" % why)
		return true
	clicks += 1
	if clicks < int(Claims.CLICKS[k]):
		return true
	var ok := Actions.request(world, "claim" if k == "land" else "found", [cell])
	_pop(Vector2(cell) + Vector2(0.5, 0.5), ("Земля наша!" if k == "land" else "Поселение основано!") if ok else "Не вышло")
	_drop()
	acted.emit("")
	return true


func _drop() -> void:
	kind = ""
	clicks = 0
	target = Vector2i(-1, -1)
	warned = ""


func _pop(at: Vector2, text: String) -> void:
	pops.append({"pos": at, "text": text, "t": 0.0})


func _scale() -> float:
	return 1.0 / maxf(get_viewport().get_canvas_transform().get_scale().x, 0.05)


func _draw() -> void:
	if world == null:
		return
	var s := _scale()
	var font := Palette.sans_bold()
	for k in bubbles.size():
		var b := bubbles[k]
		var grow := clampf((time - float(b["t0"])) / 0.25, 0.0, 1.0)
		var fade := clampf((LIFE - (clock - float(b["born"]))) / 2.0, 0.25, 1.0)
		var c: Vector2 = b["pos"] * CELL + Vector2(0, sin(time * 3.0 + k) * 2.0 * s)
		var r := RADIUS * s * grow
		var col: Color = Palette.BUBBLE[b["kind"]]
		draw_circle(c + Vector2(0, 2.0 * s), r + 2.0 * s, Color(Palette.SHADOW, 0.4 * fade))
		draw_circle(c, r + 2.0 * s, Color(Palette.OUTLINE, fade))
		draw_circle(c, r, Color(col, fade))
		draw_arc(c, r * 0.8, PI * 1.1, PI * 1.5, 8, Color(1, 1, 1, 0.5 * fade), 2.0 * s)
		if grow >= 1.0:
			PixelIcons.draw(self, ICONS[b["kind"]], c, 2.4 * s, Color(Palette.OUTLINE, fade), Color(col.darkened(0.3), fade))
	if kind != "":
		_draw_claim(s, font)
	for p in pops:
		var t := float(p["t"])
		var at: Vector2 = p["pos"] * CELL + Vector2(0, -t * 30.0 * s)
		var a := clampf(1.4 - t, 0.0, 1.0)
		_label(font, at, p["text"], Color(Palette.INK, a), s)


func _draw_claim(s: float, font: Font) -> void:
	var c := (Vector2(target) + Vector2(0.5, 0.5)) * CELL
	var need := int(Claims.CLICKS[kind])
	var r := 22.0 * s
	var col: Color = Palette.PEOPLE[world.player]
	draw_circle(c, r, Color(Palette.PAPER, 0.55))
	draw_arc(c, r, 0.0, TAU, 40, Color(Palette.OUTLINE, 0.9), 6.0 * s, true)
	draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * clicks / need, 40, col, 4.0 * s, true)
	var line: String = TITLES[kind]
	if warned != "":
		line += ": " + warned
	elif kind == "city":
		line += " (%d золота)" % ceili(Claims.city_cost(world.peoples[world.player]))
	_label(font, c + Vector2(0, -r - 8.0 * s), "%s  %d/%d" % [line, clicks, need], Palette.INK, s)


func _label(font: Font, at: Vector2, text: String, col: Color, s: float) -> void:
	var size := 13
	var shown := Lang.t(text)
	var w := font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_set_transform(at, 0.0, Vector2(s, s))
	draw_string_outline(font, Vector2(-w / 2.0, 0), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Palette.OUTLINE)
	draw_string(font, Vector2(-w / 2.0, 0), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
