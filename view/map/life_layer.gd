@tool
class_name LifeLayer
extends Node2D

const CELL := 10.0
const TOWN := 1.4
const CITIZEN_SCALE := 1.35

const CLASSES := [
	["hunter", "farmer", "shaman"],
	["farmer", "guard", "priest", "merchant"],
	["worker", "farmer", "merchant", "guard"],
	["worker", "scientist", "pilot", "guard"],
	["scientist", "engineer", "guard", "robot"],
]
const UNIQUE_LOOK := {"druid": "spear", "leaf_archer": "archer", "chariot": "knight", "frost_giant": "sword"}
const SKIN := [Color("e8c39e"), Color("c99a6e"), Color("8d5a3b"), Color("f1d4b8")]

@export_range(1.0, 4.0, 0.1) var people_zoom := 1.7
@export_range(1.0, 4.0, 0.1) var caravan_zoom := 1.3
@export_range(1.0, 4.0, 0.1) var unit_detail_zoom := 1.4
@export_range(10.0, 60.0, 1.0) var redraw_fps := 60.0

var world: World
var time := 0.0
var view := Rect2()
var zoom := 1.0
var since := 0.0
var step_dt := 0.0
var spots := {}


func _process(delta: float) -> void:
	time += 0.0 if Global.paused else delta
	since += delta
	if since >= 1.0 / redraw_fps:
		step_dt = since
		since = 0.0
		queue_redraw()


func _draw() -> void:
	if world == null:
		return
	var inv := get_canvas_transform().affine_inverse()
	view = (inv * get_viewport_rect()).grow(30.0)
	zoom = get_canvas_transform().get_scale().x * CameraRig.pixel
	_draw_craters()
	_draw_seals()
	if world.body == "earth":
		_draw_core()
	NavalArt.bridges(self)
	NavalArt.piers(self)
	for p in world.peoples:
		_draw_town_life(p)
	_draw_caravans()
	LifeWork.fires(self)
	for p in world.peoples:
		LifeWork.medics(self, p)
		for st in p.settlements:
			if _seen((Vector2(st.pos) + Vector2(0.5, 0.5)) * CELL):
				LifeWork.lumber(self, p, st, spots)
	var crowd := 0
	for p in world.peoples:
		for a in p.armies:
			crowd += int(view.has_point(a.pos * CELL))
	ArmyArt.crowd = crowd
	for p in world.peoples:
		_draw_armies(p)
	for cr in world.void_spread.creatures:
		_draw_creature(cr)
	for p in world.peoples:
		_draw_planes(p)
		_draw_ships(p)


func _draw_caravans() -> void:
	for c in world.caravans:
		var a := (Vector2(c["a"]) + Vector2(0.5, 0.5)) * CELL
		var b := (Vector2(c["b"]) + Vector2(0.5, 0.5)) * CELL
		var t := float(c["t"])
		var pts := RoadNet.route(world, c["a"], c["b"])
		if pts.size() < 2:
			continue
		var at: Vector2 = RoadNet.at(pts, t)[0]
		if not _seen(at):
			continue
		var col: Color = Palette.PEOPLE[int(c["o"])]
		var dir := signf(b.x - a.x) if b.x != a.x else 1.0
		_caravan(at, Vector2(dir, 0), world.peoples[int(c["o"])].era, col)
		if int(c.get("p", -1)) >= 0:
			draw_rect(Rect2((at + Vector2(-2, -9)).floor(), Vector2(3, 2)), Palette.GOLD)


func _seen(px: Vector2) -> bool:
	return view.has_point(px)


func _draw_town_life(p: People) -> void:
	var col: Color = Palette.PEOPLE[p.season]
	var wind := world.weather.wind()
	var n := p.settlements.size()
	for k in n:
		var st: Settlement = p.settlements[k]
		var pos: Vector2i = st.pos
		var c := (Vector2(pos) + Vector2(0.5, 0.5)) * CELL
		if not _seen(c):
			continue
		var pop: float = st.pop
		var lv := st.shown()
		var spread := (3.0 + lv * 2.4) * TOWN
		var h := People.cell_hash(pos)
		if p.era >= 2 and p.era <= 3 and lv >= 2:
			var chim := c + Vector2(spread * 0.45, -spread * 0.75)
			for sm in 4:
				var ph := fmod(time * 0.35 + sm * 0.25 + (h % 97) * 0.01, 1.0)
				var sp := chim + Vector2(0, -ph * 12.0) + wind * ph * 22.0
				var puff := floorf(2.0 + ph * 3.0)
				draw_rect(Rect2(sp.floor() - Vector2(puff, puff) * 0.5, Vector2(puff, puff)), Color(0.42, 0.42, 0.44, 0.45 * (1.0 - ph)))
		if p.happiness < Balance.HAPPY_UNREST:
			var fc := c + Vector2(-spread * 0.4, -spread * 0.6)
			var fl := 1.1 + sin(time * 9.0 + h) * 0.4
			draw_rect(Rect2(fc.floor() - Vector2(1, 2), Vector2(3, 3)), Color(1.0, 0.3, 0.1, 0.8))
			draw_rect(Rect2(fc.floor() - Vector2(0, 1 + roundf(fl - 1.0)), Vector2(1, 2)), Color(1.0, 0.8, 0.25, 0.95))
		if p.era >= 4 and lv >= 2:
			var blink := 0.5 + 0.5 * sin(time * 4.0 + h)
			draw_rect(Rect2((c + Vector2(0, -16.5 * TOWN)).floor(), Vector2(1, 1)), Color(1.0, 0.25, 0.25, blink))
		LifeMood.draw(self, p, st, c, spread)


func _citizen(base: Vector2, cls: String, col: Color, phase: float, skin: Color, facing: float) -> void:
	draw_set_transform(base, 0.0, Vector2.ONE * CITIZEN_SCALE)
	var at := Vector2.ZERO
	var step := sin(phase) * 0.7
	var body := Color("7a5c3a")
	match cls:
		"hunter":
			body = Color("6b4a2a")
		"shaman":
			body = col.darkened(0.2)
		"guard":
			body = col.darkened(0.1)
		"priest":
			body = Color("f3eee2")
		"merchant":
			body = Color("3f7a4a")
		"worker":
			body = Color("35558a")
		"scientist":
			body = Color("f5f5f5")
		"pilot":
			body = Color("6b7340")
		"engineer":
			body = Color("e07a2a")
		"robot":
			body = Color("9aa3ad")
	draw_line(at + Vector2(-0.4, -1.2), at + Vector2(-0.6 + step, 0.0), Palette.OUTLINE, 0.6)
	draw_line(at + Vector2(0.4, -1.2), at + Vector2(0.6 - step, 0.0), Palette.OUTLINE, 0.6)
	if cls == "priest" or cls == "shaman":
		draw_colored_polygon(PackedVector2Array([at + Vector2(-1.1, -0.4), at + Vector2(1.1, -0.4), at + Vector2(0.6, -3.2), at + Vector2(-0.6, -3.2)]), body)
	else:
		draw_rect(Rect2(at + Vector2(-0.8, -3.2), Vector2(1.6, 2.1)), body)
	var head := at + Vector2(0, -3.9)
	draw_circle(head, 0.75, Color("b7c0c9") if cls == "robot" else skin)
	var hand := at + Vector2(0.9 * facing, -2.2)
	match cls:
		"farmer":
			draw_line(hand, hand + Vector2(0.4 * facing, -2.2), Color("8a6a3a"), 0.35)
			draw_line(hand + Vector2(0.4 * facing, -2.2), hand + Vector2(1.2 * facing, -2.0), Color("9aa0a6"), 0.4)
		"hunter":
			draw_arc(hand, 1.3, -PI / 2, PI / 2, 6, Color("5b3a1a"), 0.35)
		"guard":
			draw_line(hand + Vector2(0, 1.0), hand + Vector2(0, -2.8), Color("c8c2b4"), 0.35)
		"priest":
			draw_circle(head + Vector2(0, -0.9), 0.35, Color("e9c45a"))
		"merchant":
			draw_circle(hand + Vector2(0, 0.6), 0.6, Color("b98a4a"))
		"worker":
			draw_colored_polygon(PackedVector2Array([head + Vector2(-0.9, -0.1), head + Vector2(0.9, -0.1), head + Vector2(0, -1.0)]), Color("f1c232"))
		"scientist":
			draw_rect(Rect2(hand + Vector2(-0.3, -0.2), Vector2(0.8, 1.0)), Color("6fa8dc"))
		"pilot":
			draw_rect(Rect2(head + Vector2(-0.8, -0.9), Vector2(1.6, 0.5)), Color("4b5229"))
		"engineer":
			draw_line(hand, hand + Vector2(0.9 * facing, -0.9), Color("9aa0a6"), 0.45)
		"robot":
			draw_line(head, head + Vector2(0, -1.4), Color("cfd6dd"), 0.25)
			draw_circle(head + Vector2(0, -1.5), 0.25, Color("ff5c5c"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _caravan(at: Vector2, dir: Vector2, era: int, col: Color) -> void:
	var kind := UnitSprites.car(era)
	draw_rect(Rect2((at + Vector2(-5, 0)).floor(), Vector2(10, 1)), Color(0, 0, 0, 0.25))
	PixSprite.draw(self, at, UnitSprites.CARS[kind], [kind, col, dir.x < 0.0])


func _draw_armies(p: People) -> void:
	var col: Color = Palette.PEOPLE[p.season]
	for a in p.armies:
		ArmyArt.army(self, a, col)


func _draw_planes(p: People) -> void:
	var col: Color = Palette.PEOPLE[p.season]
	for pl in p.planes:
		var pos := Smooth.pos(pl, step_dt)
		var dest: Vector2 = pl["dest"]
		var c := pos * CELL
		if not _seen(c):
			continue
		var dir := (dest - pos).normalized()
		if dir == Vector2.ZERO:
			dir = Vector2.RIGHT
		AirArt.plane(self, c, dir, [AirArt.model(p.era), col, time + float(p.season)])


func _draw_ships(p: People) -> void:
	var col: Color = Palette.PEOPLE[p.season]
	for sh in p.ships:
		var pos: Vector2 = sh["pos"]
		var c := pos * CELL
		for t in 6:
			var ph := float(t) / 6.0
			var puff := floorf(3.0 + ph * 4.0)
			draw_rect(
				Rect2((c + Vector2(sin(time * 3.0 + t) * 1.5, 8.0 + ph * 30.0)).floor() - Vector2(puff, puff) * 0.5, Vector2(puff, puff)),
				Color(0.9, 0.9, 0.9, 0.35 * (1.0 - ph))
			)
		draw_rect(Rect2(c + Vector2(-1.5, -4), Vector2(3, 8)), Color("f2f2f2"))
		draw_colored_polygon(PackedVector2Array([c + Vector2(-1.5, -4), c + Vector2(1.5, -4), c + Vector2(0, -7.5)]), col)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-1.5, 3), c + Vector2(-3.2, 5), c + Vector2(-1.5, 1)]), col)
		draw_colored_polygon(PackedVector2Array([c + Vector2(1.5, 3), c + Vector2(3.2, 5), c + Vector2(1.5, 1)]), col)
		var fl := 4.0 + sin(time * 30.0) * 1.5
		draw_colored_polygon(PackedVector2Array([c + Vector2(-1.5, 4), c + Vector2(1.5, 4), c + Vector2(0, 4 + fl)]), Color(1.0, 0.65, 0.15))


func _draw_creature(cr: Dictionary) -> void:
	var pos := Smooth.pos(cr, step_dt)
	var c := (pos * CELL).floor()
	if not _seen(c):
		return
	VoidArt.creature(self, c, float(cr["hp"]), time + pos.x, int(cr["frozen"]) > 0)


func _draw_core() -> void:
	var vs := world.void_spread
	var c := (Vector2(vs.core) + Vector2(0.5, 0.5)) * CELL
	FxExtra.core(self, c, vs, time)


func _draw_seals() -> void:
	for sl in world.seals:
		var sp: Vector2 = sl["pos"]
		var sr: float = sl["radius"]
		var a: int = sl["a"]
		var b: int = sl["b"]
		var ttl: int = sl["ttl"]
		var fade := clampf(ttl / 40.0, 0.0, 1.0)
		var c := sp * CELL
		var r := sr * CELL
		var ca: Color = Palette.PEOPLE[a]
		var cb: Color = Palette.PEOPLE[b]
		draw_circle(c, r, Color(ca, 0.08 * fade))
		draw_arc(c, r, 0.0, TAU, 64, Color(ca, 0.8 * fade), 2.5, true)
		draw_arc(c, r - 5.0, 0.0, TAU, 64, Color(cb, 0.6 * fade), 1.5, true)
		for t in 8:
			var ang := TAU * t / 8.0 + time * 0.4
			var rp := c + Vector2.from_angle(ang) * (r - 2.5)
			draw_set_transform(rp, ang, Vector2.ONE)
			draw_rect(Rect2(Vector2(-2.5, -2.5), Vector2(5, 5)), Color(cb if t % 2 == 0 else ca, fade))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_craters() -> void:
	for cr in world.plus.craters:
		if view.grow(float(cr["r"]) * CELL * 1.6).has_point(Vector2(cr["p"]) * CELL):
			CraterArt.crater(self, cr, world, time)
