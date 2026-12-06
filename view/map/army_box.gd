class_name ArmyBox
extends Node2D

const CELL := 10.0
const MIN_DRAG := 6.0

var on := false
var armed := false
var start := Vector2.ZERO
var stop := Vector2.ZERO
var screen_start := Vector2.ZERO


func _owner() -> PlayerControl:
	return get_parent() as PlayerControl


func _wanted() -> bool:
	return armed or Input.is_key_pressed(KEY_SHIFT)


func arm() -> void:
	armed = true
	_owner().acted.emit("Проведи пальцем рамку вокруг армий")


func _unhandled_input(event: InputEvent) -> void:
	var pc := _owner()
	if pc == null or pc.world == null or pc.mode != "people":
		return
	var mb := event as InputEventMouseButton
	var touch := event as InputEventScreenTouch
	var drag := event as InputEventScreenDrag
	var mm := event as InputEventMouseMotion
	if (mb != null and mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and _wanted()) or (touch != null and touch.index == 0 and touch.pressed and armed):
		on = true
		screen_start = event.position
		start = _world(event.position)
		stop = start
		_eat()
		return
	if not on:
		if (touch != null or drag != null) and Input.is_key_pressed(KEY_SHIFT):
			_eat()
		return
	if mm != null or (drag != null and drag.index == 0):
		stop = _world(event.position)
		queue_redraw()
		_eat()
		return
	if (mb != null and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed) or (touch != null and touch.index == 0 and not touch.pressed):
		on = false
		armed = false
		queue_redraw()
		_eat()
		if event.position.distance_to(screen_start) < MIN_DRAG:
			var own := Command.army_at(pc.world, start / CELL)
			if own != null:
				pc.toggle(own)
			return
		var n := pc.pick_rect(Rect2(start / CELL, Vector2.ZERO).expand(stop / CELL))
		pc.acted.emit("В отряде армий: %d" % n if n > 0 else "В рамке нет наших армий")
		return
	if touch != null or drag != null:
		_eat()


func _eat() -> void:
	get_viewport().set_input_as_handled()


func _world(screen: Vector2) -> Vector2:
	return get_canvas_transform().affine_inverse() * screen


func _draw() -> void:
	if not on:
		return
	var r := Rect2(start, Vector2.ZERO).expand(stop)
	draw_rect(r, Color(Palette.GOLD, 0.12))
	draw_rect(r, Palette.GOLD, false, 1.5)
