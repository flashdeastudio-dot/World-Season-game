class_name FirstCityMark
extends Node2D

const CELL := 10.0

var m: Node
var time := 0.0


func _init(main: Node) -> void:
	m = main
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	time += delta
	var w: World = m.world
	visible = w != null and FirstCity.needs(w, w.player) and m.hud.level == "earth"
	if visible:
		queue_redraw()


func _draw() -> void:
	var w: World = m.world
	var bad := Color(Palette.DANGER, 0.2)
	for p in w.peoples:
		for st in p.settlements:
			var at := (Vector2(st.pos) + Vector2(0.5, 0.5)) * CELL
			draw_circle(at, FirstCity.GAP * CELL, bad, true, -1.0, false)
			draw_arc(at, FirstCity.GAP * CELL, 0.0, TAU, 48, Color(Palette.DANGER, 0.6), 2.0)
	draw_circle((Vector2(w.void_spread.core) + Vector2(0.5, 0.5)) * CELL, FirstCity.HEART * CELL, Color(0.6, 0.3, 1.0, 0.14), true, -1.0, false)
	var cell := Vector2i((m.control.cursor / CELL).floor())
	var ok := FirstCity.block(w, cell) == ""
	var col: Color = Palette.GOOD if ok else Palette.DANGER
	var c := (Vector2(cell) + Vector2(0.5, 0.5)) * CELL
	var pulse := 1.0 + 0.12 * sin(time * 5.0)
	draw_arc(c, Borders.START_RADIUS * CELL * pulse, 0.0, TAU, 48, Color(col, 0.8), 2.0)
	draw_rect(Rect2(Vector2(cell) * CELL, Vector2(CELL, CELL)), Color(col, 0.5))
	if ok:
		draw_arc(c, 6.0 * CELL, 0.0, TAU, 48, Color(col, 0.35), 1.0)
