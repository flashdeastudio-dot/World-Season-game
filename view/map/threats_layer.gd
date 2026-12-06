@tool
class_name ThreatsLayer
extends Node2D

const CELL := 10.0

var world: World
var time := 0.0
var since := 0.0
var step_dt := 0.0


func _process(delta: float) -> void:
	time += 0.0 if Global.paused else delta
	since += delta
	if since >= 1.0 / 60.0:
		step_dt = since
		since = 0.0
		queue_redraw()


func _draw() -> void:
	if world == null:
		return
	var t := world.threats
	for c in t.camps:
		_camp(Vector2(c["pos"]) * CELL + Vector2(CELL, CELL) * 0.5, float(c["hp"]) / float(c["max"]))
	for g in t.giants:
		_giant(Smooth.pos(g, step_dt) * CELL, float(g["hp"]) / float(g["max"]), Vector2(g["target"]) * CELL)
	for r in t.raiders:
		_raider(Smooth.pos(r, step_dt) * CELL)


func _px(at: Vector2, r: Rect2, col: Color) -> void:
	draw_rect(Rect2((at + r.position).floor(), r.size), col)


func _bar(at: Vector2, frac: float, col: Color) -> void:
	_px(at, Rect2(-8, 0, 16, 2), Color(0, 0, 0, 0.6))
	_px(at, Rect2(-8, 0, 16.0 * clampf(frac, 0.0, 1.0), 2), col)


func _giant(at: Vector2, hp: float, goal: Vector2) -> void:
	var look := 1.0 if goal.x >= at.x else -1.0
	var a := EventArt.Art.new(self, at.floor(), 1.0)
	GiantArt.golem(a, Vector2.ZERO, 1.0, time * 0.9 + at.x * 0.01, look, 0.7 + 0.3 * sin(time * 2.0))
	if int(time * 3.0) % 2 == 0:
		_px(at, Rect2(-14 * look, -2, 3, 2), Palette.ROCK[1])
	_bar(at + Vector2(0, -34), hp, Palette.DANGER)


func _raider(at: Vector2) -> void:
	var hover := sin(time * 5.0 + at.x) * 1.5
	_px(at, Rect2(-4, -4 + hover, 8, 3), Palette.SPACE["steel"][1])
	_px(at, Rect2(-2, -7 + hover, 4, 3), Palette.GOOD)
	_px(at, Rect2(-5, -2 + hover, 1, 1), Palette.GOOD)
	_px(at, Rect2(4, -2 + hover, 1, 1), Palette.GOOD)
	if int(time * 8.0) % 2 == 0:
		_px(at, Rect2(-1, 0 + hover, 2, 2), Color(Palette.GOOD, 0.5))


func _camp(at: Vector2, hp: float) -> void:
	var glow := 0.5 + 0.5 * sin(time * 2.0)
	draw_circle(at, 16.0, Color(Palette.GOOD, 0.08 + 0.05 * glow))
	_px(at, Rect2(-12, -2, 24, 4), Palette.SPACE["steel"][0])
	for k in 3:
		var x := -10.0 + k * 8.0
		_px(at, Rect2(x, -8 - k % 2 * 3, 6, 6 + k % 2 * 3), Palette.SPACE["steel"][1])
		_px(at, Rect2(x + 2, -6 - k % 2 * 3, 2, 2), Color(Palette.GOOD, 0.6 + 0.4 * glow))
	_px(at, Rect2(-1, -26, 2, 18), Palette.SPACE["steel"][2])
	_px(at, Rect2(-3, -28, 6, 3), Palette.GOOD)
	var beam := Color(Palette.GOOD, 0.25 * glow)
	draw_rect(Rect2(at + Vector2(-2, -90), Vector2(4, 62)), beam)
	_bar(at + Vector2(0, -32), hp, Palette.GOOD)
