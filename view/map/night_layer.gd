class_name NightLayer
extends Node2D

const CELL := 10.0

var world: World
var time := 60.0
var dark := 0.0
var since := 0.0
var omen := 0.0
var force := -1.0
var lights := CityLights.new()


func _ready() -> void:
	add_child(lights)


func _process(delta: float) -> void:
	time += delta
	since += delta
	var target := 0.0
	if force >= 0.0:
		target = force
	elif world != null and GfxLevel.value("daynight"):
		target = DayNight.darkness(world.day)
	lights.world = world
	lights.power = clampf(dark / DayNight.DEEP, 0.0, 1.0)
	var kind := Omens.active(world) if world != null else ""
	var goal := Omens.strength(world) if kind != "" else 0.0
	omen = move_toward(omen, goal, delta * 0.5)
	if kind == "eclipse":
		target = maxf(target, omen * 0.6)
	if absf(target - dark) > 0.002 or since > (0.05 if omen > 0.0 else 0.5):
		dark = target if force >= 0.0 else move_toward(dark, target, maxf(delta * 0.3, 0.003))
		since = 0.0
		queue_redraw()


func _draw() -> void:
	if world == null:
		return
	var view := (get_canvas_transform().affine_inverse() * get_viewport_rect()).grow(20.0)
	if omen > 0.0:
		_omen(view, Omens.active(world))
	if dark <= 0.0:
		return
	draw_rect(view, Color(0.03, 0.04, 0.16, dark))


func _omen(view: Rect2, kind: String) -> void:
	var step := view.size.x / 80.0
	match kind:
		"aurora":
			for k in 3:
				for i in 80:
					var x := view.position.x + i * step
					var y := view.position.y + view.size.y * (0.08 + k * 0.06) + sin(i * 0.15 + time * (0.6 + k * 0.2) + k) * view.size.y * 0.04
					var c := Color(0.4, 1.0, 0.6).lerp(Color(0.75, 0.45, 1.0), (sin(i * 0.05 + time * 0.3 + k) + 1.0) * 0.5)
					draw_rect(Rect2(x, y, step + 0.5, view.size.y * 0.12), Color(c, 0.08 * omen))
		"starfall":
			for k in 10:
				var ph := fmod(time * (0.35 + (k % 4) * 0.1) + k * 0.29, 1.0)
				var start := view.position + Vector2(view.size.x * fmod(k * 0.37 + 0.2, 1.0), view.size.y * 0.1 * (k % 3))
				var head := start + Vector2(-view.size.x * 0.25, view.size.y * 0.35) * ph
				var tail := head + Vector2(view.size.x * 0.04, -view.size.y * 0.055)
				draw_line(head, tail, Color(1.0, 0.95, 0.8, omen * (1.0 - ph)), maxf(1.0, view.size.x / 400.0))
		"eclipse":
			var c := view.position + Vector2(view.size.x * 0.85, view.size.y * 0.14)
			var r := view.size.y * 0.05
			draw_circle(c, r * 1.5, Color(1.0, 1.0, 0.9, 0.25 * omen))
			draw_circle(c, r * 1.1, Color(1.0, 1.0, 0.95, 0.8 * omen))
			draw_circle(c, r, Color(0.02, 0.02, 0.05, omen))
