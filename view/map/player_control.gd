@tool
class_name PlayerControl
extends Node2D

signal changed
signal acted(message: String)

const CELL := 10.0

var world: World
var taps: MapTaps
var mode := "people"
var sel_city: Settlement = null
var sel_army: Army = null
var squad: Array[Army] = []
var box: ArmyBox
var aim := ""
var cursor := Vector2()
var time := 0.0
var drawn_day := -1
var drawn_cursor := Vector2()


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	taps = MapTaps.new()
	add_child(taps)
	taps.acted.connect(acted.emit)
	changed.connect(queue_redraw)
	box = ArmyBox.new()
	add_child(box)


func set_mode(m: String) -> void:
	mode = m
	aim = ""
	changed.emit()


func clear() -> void:
	sel_city = null
	sel_army = null
	squad.clear()
	aim = ""
	changed.emit()


func validate() -> void:
	if world == null:
		return
	var me := world.peoples[world.player]
	var before := squad.size()
	var kept: Array[Army] = []
	for a in squad:
		if me.armies.has(a):
			kept.append(a)
	squad = kept
	if sel_army != null and not me.armies.has(sel_army):
		sel_army = squad[0] if not squad.is_empty() else null
		changed.emit()
	elif squad.size() != before:
		changed.emit()
	if sel_city != null and not me.settlements.has(sel_city):
		sel_city = null
		changed.emit()


func start_aim(kind: String) -> void:
	aim = kind
	changed.emit()


func tap(at: Vector2) -> void:
	var me := world.peoples[world.player]
	if FirstCity.needs(world, world.player):
		var why := FirstCity.block(world, Vector2i(at.floor()))
		if why == "" and Actions.request(world, "first_city", [Vector2i(at.floor())]):
			why = "Первый город основан!" if not FirstCity.waiting(world) else "Город основан. Ждём, пока другие игроки выберут место"
		acted.emit(why)
		changed.emit()
		return
	if aim != "":
		var ok := false
		var kind := aim
		var msg := ""
		if aim.begins_with("land:") or aim.begins_with("gun:"):
			msg = _space_aim(at)
			ok = msg == "Пуск!"
		elif aim == "ability":
			ok = Actions.request(world, "ability", [at])
		elif aim.begins_with("power:"):
			ok = Actions.request(world, "power", [aim.substr(6), at])
		elif aim == "nuke":
			ok = Actions.request(world, "nuke", [at])
		else:
			ok = Actions.request(world, "fire", [aim, at])
		aim = ""
		changed.emit()
		if msg == "":
			msg = ("" if kind == "ability" else "Пуск!") if ok else ("Слишком далеко от своих земель или сила не готова" if kind == "ability" else "")
		acted.emit(msg)
		return
	if taps != null and sel_army == null and taps.tap(at):
		return
	if sel_army != null:
		_order(me, at)
		return
	var city := Command.city_at(world, at)
	if city != null:
		select_city(city)
		return
	var army := Command.army_at(world, at)
	if army != null:
		select_army(army)
		return
	clear()


func _order(me: People, at: Vector2) -> void:
	var own := Command.army_at(world, at)
	if own != null and Input.is_key_pressed(KEY_SHIFT):
		toggle(own)
	elif own != null and own != sel_army and not squad.has(own):
		select_army(own)
	elif squad.size() > 1:
		var cell := Vector2i(at.floor())
		var why := CitySiege.attack_block(squad) if world.owner_of(cell) not in [null, me] else ""
		if why == "" and CitySiege.doom(world, me, squad, cell, 0.5):
			why = CitySiege.doom_text(world, me, squad, cell)
		if why != "":
			acted.emit(why)
			return
		Actions.request(world, "squad", [Squad.ids_of(me, squad), at])
		acted.emit("Отряд из %d армий: %s" % [squad.size(), "в бой" if squad[0].target != Command.NO_TARGET else "марш"])
	else:
		acted.emit(Command.order(world, sel_army, at))
		Actions.relay_only(world, "army", [me.armies.find(sel_army), at])
	changed.emit()


func _space_aim(at: Vector2) -> String:
	var root := Bodies.root(world)
	var bits := aim.split(":")
	if bits[0] == "land":
		var why := Bodies.launch_block(root, world.player, bits[1])
		if why != "":
			return why
		Actions.request(world, "launch", [bits[1], Vector2i(at.floor())])
		return "Пуск!"
	var why2 := Bodies.gun_block(root, world.player, bits[1], world.body)
	if why2 != "":
		return why2
	Actions.request(world, "gun", [bits[1], world.body, at])
	return "Пуск!"


func select_army(a: Army) -> void:
	sel_army = a
	squad.clear()
	if a != null:
		squad.append(a)
	sel_city = null
	changed.emit()


func toggle(a: Army) -> void:
	if squad.has(a) and squad.size() > 1:
		squad.erase(a)
	elif not squad.has(a):
		squad.append(a)
	sel_army = squad[0] if not squad.is_empty() else a
	sel_city = null
	changed.emit()


func pick(list: Array[Army]) -> void:
	if list.is_empty():
		return
	squad = list
	sel_army = list[0]
	sel_city = null
	changed.emit()


func pick_rect(r: Rect2) -> int:
	var found: Array[Army] = []
	for a in world.peoples[world.player].armies:
		if r.has_point(a.pos):
			found.append(a)
	pick(found)
	return found.size()


func pick_near(reach: float) -> void:
	if sel_army == null:
		return
	var found: Array[Army] = [sel_army]
	for a in world.peoples[world.player].armies:
		if a != sel_army and a.pos.distance_to(sel_army.pos) <= reach:
			found.append(a)
	pick(found)


func pick_all() -> void:
	var found: Array[Army] = []
	found.assign(world.peoples[world.player].armies)
	pick(found)


func squad_order(cmd: String) -> void:
	var me := world.peoples[world.player]
	var ok := Actions.request(world, "squad_cmd", [Squad.ids_of(me, squad), cmd])
	validate()
	if cmd in ["merge", "split"]:
		pick_near(0.0 if cmd == "merge" else 1.5)
	acted.emit(("Армии " + Squad.NAMES[cmd]) if ok else "Не вышло")
	changed.emit()


func select_city(st: Settlement) -> void:
	sel_city = st
	sel_army = null
	changed.emit()


func cycle(kind: String) -> Vector2:
	var me := world.peoples[world.player]
	var list: Array = me.armies if kind == "army" else me.settlements
	if list.is_empty():
		return Vector2(-1, -1)
	var cur: Object = sel_army if kind == "army" else sel_city
	var k := (list.find(cur) + 1) % list.size()
	if kind == "army":
		select_army(list[k])
		return (list[k] as Army).pos
	select_city(list[k])
	return Vector2((list[k] as Settlement).pos) + Vector2(0.5, 0.5)


func _process(delta: float) -> void:
	time += delta
	validate()
	if world == null:
		return
	var live := sel_city != null or not squad.is_empty() or not world.requests.active.is_empty()
	var aiming := aim != "" and cursor != drawn_cursor
	if live or aiming or world.day != drawn_day:
		drawn_day = world.day
		drawn_cursor = cursor
		queue_redraw()


func _draw() -> void:
	if world == null:
		return
	_draw_request()
	var me := world.peoples[world.player]
	for a in me.armies:
		var p: Vector2 = a.pos
		draw_arc(p * CELL, 9.0, 0.0, TAU, 20, Color(Palette.PEOPLE[me.season], 0.5), 1.5, true)
	if sel_city != null:
		var c := (Vector2(sel_city["pos"]) + Vector2(0.5, 0.5)) * CELL
		_ring(c, 26.0, Palette.GOLD)
	for a in squad:
		var ap: Vector2 = a.pos
		_ring(ap * CELL, 14.0 if a == sel_army else 11.0, Palette.GOLD if a == sel_army else Color(1, 1, 1, 0.8))
		var goal := Command.goal_of(a)
		var col := Palette.DANGER if a.target != Command.NO_TARGET else Palette.GOOD
		_dashed(ap * CELL, goal * CELL, col)
		_arrow(ap * CELL, goal * CELL, col)
		draw_string(Palette.sans_bold(), ap * CELL + Vector2(-20, -17), "%d" % CitySiege.men(a.size), HORIZONTAL_ALIGNMENT_CENTER, 40, 9, Palette.GOLD)
	if aim != "":
		var mouse := cursor
		var r := Balance.NUKE_RADIUS if aim == "nuke" else (2.5 if aim == "laser" else 4.5)
		var col := Palette.DANGER
		if aim.begins_with("power:"):
			r = Powers.radius(aim.substr(6))
		elif aim == "ability":
			r = Balance.ABILITY_RADIUS
			col = Palette.PEOPLE[world.player] if Borders.reach(world, world.player, mouse / CELL, Balance.ABILITY_REACH) else Palette.INK_SOFT
		draw_arc(mouse, r * CELL, 0.0, TAU, 48, col, 2.0, true)
		draw_line(mouse - Vector2(r * CELL + 6, 0), mouse + Vector2(r * CELL + 6, 0), Palette.DANGER, 1.0)
		draw_line(mouse - Vector2(0, r * CELL + 6), mouse + Vector2(0, r * CELL + 6), Palette.DANGER, 1.0)


func _draw_request() -> void:
	var req := world.requests.active
	if req.is_empty():
		return
	var c := (Vector2(req["pos"]) + Vector2(0.5, 0.5)) * CELL
	var pulse := 1.0 + 0.15 * sin(time * 4.0)
	draw_arc(c, 30.0 * pulse, 0.0, TAU, 40, Color(Palette.GOLD, 0.85), 2.5, true)
	draw_arc(c, 30.0 * pulse, -PI / 2.0, -PI / 2.0 + TAU * world.requests.progress(), 40, Palette.GOOD, 4.0, true)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-5, -44), c + Vector2(5, -44), c + Vector2(0, -36)]), Palette.GOLD)


func _ring(c: Vector2, r: float, col: Color) -> void:
	var k := 1.0 + 0.08 * sin(time * 5.0)
	draw_arc(c, r * k, 0.0, TAU, 40, Color(col, 0.95), 2.0, true)
	for t in 4:
		var a := TAU * t / 4.0 + time
		draw_line(c + Vector2.from_angle(a) * (r * k + 2.0), c + Vector2.from_angle(a) * (r * k + 7.0), col, 2.0)


func _arrow(a: Vector2, b: Vector2, col: Color) -> void:
	if a.distance_to(b) < 6.0:
		return
	var d := (b - a).normalized()
	var s := Vector2(-d.y, d.x)
	draw_colored_polygon(PackedVector2Array([b, b - d * 7.0 + s * 4.0, b - d * 7.0 - s * 4.0]), col)
	draw_arc(b, 5.0 + sin(time * 6.0), 0.0, TAU, 16, col, 1.5, true)


func _dashed(a: Vector2, b: Vector2, col: Color) -> void:
	var length := a.distance_to(b)
	if length < 1.0:
		return
	var dir := (b - a) / length
	var t := fmod(time * 20.0, 12.0)
	while t < length:
		draw_line(a + dir * t, a + dir * minf(t + 6.0, length), col, 2.0)
		t += 12.0
