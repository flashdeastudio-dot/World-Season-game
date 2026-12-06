class_name HeroesLayer
extends Node2D

const CELL := 10.0

var world: World
var time := 0.0
var since := 0.0


func _process(delta: float) -> void:
	time += 0.0 if Global.paused else delta
	since += delta
	if since >= 0.08:
		since = 0.0
		queue_redraw()


func _draw() -> void:
	if world == null:
		return
	var view := (get_canvas_transform().affine_inverse() * get_viewport_rect()).grow(20.0)
	var zoom := get_canvas_transform().get_scale().x * CameraRig.pixel
	for p in world.peoples:
		if p.fallen:
			continue
		var col: Color = Palette.PEOPLE[p.season]
		if int(p.buffs.get("general", 0)) > 0 and not p.armies.is_empty():
			var best: Army = p.armies[0]
			for a in p.armies:
				if a.size > best.size:
					best = a
			var at := Vector2(best.pos) * CELL + Vector2(0, -14)
			if view.has_point(at):
				_general(at, col)
		if zoom >= 1.3 and not p.greats.is_empty():
			var k := p.capital_index()
			if k >= 0:
				var at := (Vector2(p.settlements[k].pos) + Vector2(0.5, 0.5)) * CELL + Vector2(9, -6)
				if view.has_point(at):
					_great(at, col)


func _general(at: Vector2, col: Color) -> void:
	var bob := roundf(sin(time * 8.0))
	var p := at.floor() + Vector2(0, bob)
	draw_circle(p + Vector2(0, -2), 7.0, Color(1.0, 0.85, 0.4, 0.18 + 0.06 * sin(time * 4.0)))
	draw_rect(Rect2(p + Vector2(-4, 0), Vector2(8, 3)), Color("7a4a2a"))
	draw_rect(Rect2(p + Vector2(3, -2), Vector2(2, 3)), Color("7a4a2a"))
	draw_rect(Rect2(p + Vector2(-3, 3), Vector2(1, 2)), Color("4a2a1a"))
	draw_rect(Rect2(p + Vector2(2, 3), Vector2(1, 2)), Color("4a2a1a"))
	draw_rect(Rect2(p + Vector2(-1, -4), Vector2(3, 4)), col.darkened(0.2))
	draw_rect(Rect2(p + Vector2(-1, -6), Vector2(3, 2)), Palette.ART["skin"])
	draw_rect(Rect2(p + Vector2(-1, -7), Vector2(3, 1)), Palette.GOLD)
	draw_rect(Rect2(p + Vector2(-3, -12), Vector2(1, 10)), Palette.ART["bark"])
	for k in 5:
		draw_rect(Rect2(p + Vector2(-2 + k, -12 + roundf(sin(time * 6.0 + k))), Vector2(1, 4)), col)


func _great(at: Vector2, col: Color) -> void:
	var p := at.floor()
	draw_circle(p + Vector2(0, -3), 5.0 + sin(time * 3.0), Color(1.0, 0.95, 0.6, 0.22))
	draw_rect(Rect2(p + Vector2(-1, -4), Vector2(3, 4)), col.lightened(0.2))
	draw_rect(Rect2(p + Vector2(-1, -6), Vector2(3, 2)), Palette.ART["skin"])
	var star := p + Vector2(0, -10 - absf(sin(time * 2.0)) * 2.0)
	draw_rect(Rect2(star + Vector2(-1, 0), Vector2(3, 1)), Palette.GOLD)
	draw_rect(Rect2(star + Vector2(0, -1), Vector2(1, 3)), Palette.GOLD)
