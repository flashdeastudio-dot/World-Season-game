@tool
class_name ArmyPanel
extends Control

signal focus(cell: Vector2)
signal acted

const ROW := 38.0
const TOP := 64.0

var world: World
var control: PlayerControl


func _init() -> void:
	custom_minimum_size = Vector2(368, 300)
	visible = false


func refresh() -> void:
	if world != null:
		var n := world.peoples[world.player].armies.size()
		custom_minimum_size.y = TOP + maxi(1, n) * ROW + 8.0


func _gui_input(event: InputEvent) -> void:
	var at := UiKit.press_point(event)
	if at.x < 0.0:
		return
	accept_event()
	var me := world.peoples[world.player]
	if at.y < TOP and at.y > 30:
		if at.x < size.x * 0.5:
			_attack_all(me)
		else:
			for a in me.armies:
				Command.order(world, a, a.pos)
		acted.emit()
		queue_redraw()
		return
	var k := int((at.y - TOP) / ROW)
	if k >= 0 and k < me.armies.size():
		control.set_mode("people")
		control.select_army(me.armies[k])
		focus.emit(me.armies[k].pos)
		queue_redraw()


func _attack_all(me: People) -> void:
	for a in me.armies:
		var target: Variant = world.nearest_enemy_settlement(me.season, a.pos, 200.0)
		if target != null:
			Command.order(world, a, Vector2(target) + Vector2(0.5, 0.5))


func _draw() -> void:
	if world == null:
		return
	var me := world.peoples[world.player]
	var line := "Армий %d, жалованье %d золота в день" % [me.armies.size(), roundi(Economy.upkeep(me))]
	draw_string(Palette.sans_bold(), Vector2(12, 22), Lang.t(line), HORIZONTAL_ALIGNMENT_LEFT, size.x - 20, 13, Palette.INK)
	_button(Rect2(Vector2(10, 32), Vector2(size.x * 0.5 - 14, 26)), "Все в атаку", Palette.DANGER)
	_button(Rect2(Vector2(size.x * 0.5 + 4, 32), Vector2(size.x * 0.5 - 14, 26)), "Все стоять", Palette.INK_SOFT)
	var y := TOP
	for a in me.armies:
		if y > size.y - ROW + 4.0:
			draw_string(
				Palette.sans(),
				Vector2(12, y + 16),
				Lang.t("и ещё %d" % (me.armies.size() - int((y - TOP) / ROW))),
				HORIZONTAL_ALIGNMENT_LEFT,
				200,
				12,
				Palette.INK_SOFT
			)
			break
		var sel: bool = control != null and control.sel_army == a
		var r := Rect2(Vector2(8, y), Vector2(size.x - 16, ROW - 4))
		draw_rect(r, Palette.PANEL_EDGE if sel else Palette.PAPER_DARK)
		var kind: String = a.kind
		draw_string(Palette.sans_bold(), r.position + Vector2(8, 15), Lang.t(Balance.UNIT_NAMES[kind]), HORIZONTAL_ALIGNMENT_LEFT, 140, 13, Palette.INK)
		draw_string(
			Palette.sans_bold(), r.position + Vector2(0, 15), Lang.t("%d" % CitySiege.men(a.size)), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 8, 13, Palette.GOLD
		)
		var status := "стоит"
		var col := Palette.INK_SOFT
		if a.fight > 0:
			status = "в бою"
			col = Palette.DANGER
		elif a.target != Command.NO_TARGET:
			status = "атакует"
			col = Palette.DANGER
		elif Vector2(a.pos).distance_to(Command.goal_of(a)) > 0.5:
			status = "на марше"
			col = Palette.GOOD
		if not a.ctrl:
			status += ", советник"
		draw_string(Palette.sans(), r.position + Vector2(8, 30), Lang.t(status), HORIZONTAL_ALIGNMENT_LEFT, 200, 11, col)
		y += ROW


func _button(r: Rect2, text: String, col: Color) -> void:
	draw_rect(r, Palette.PAPER_DARK)
	draw_rect(r, col, false, 1.5)
	draw_string(Palette.sans_bold(), r.position + Vector2(0, 17), Lang.t(text), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 12, Palette.INK)
