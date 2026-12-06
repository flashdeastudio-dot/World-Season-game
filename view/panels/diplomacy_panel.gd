@tool
class_name DiplomacyPanel
extends VBoxContainer

signal acted(message: String)

const WIDE := 368.0
const SHORT := {"peace": "Мир", "war": "Война", "alliance": "Союз", "trade": "Торг", "gift": "Дар", "tribute": "Дань"}

var world: World
var signature := ""


func _init() -> void:
	visible = false
	custom_minimum_size = Vector2(WIDE, 0)
	add_theme_constant_override("separation", 8)


func refresh() -> void:
	if world == null or not visible:
		return
	var sig := str(roundi(world.peoples[world.player].gold / 50.0))
	for s in 4:
		if s != world.player:
			sig += (
				"|%d|%d|%d"
				% [roundi(Diplomacy.opinion(world, s, world.player) / 5.0), Diplomacy.pact_of(world, s, world.player), int(world.at_war(s, world.player))]
			)
	if sig == signature:
		return
	signature = sig
	for c in get_children():
		remove_child(c)
		c.queue_free()
	add_child(UiKit.label("Ты: %s. Наведи на кнопку, чтобы узнать условия." % Leaders.title(world.peoples[world.player]), 12, Palette.INK_SOFT, false, WIDE))
	for s in 4:
		if s != world.player:
			add_child(_row(s))


func _row(s: int) -> Control:
	var p := world.peoples[s]
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	var info := Control.new()
	info.custom_minimum_size = Vector2(WIDE, 46)
	info.draw.connect(func() -> void: _draw_info(info, s))
	vb.add_child(info)
	if p.fallen or p.settlements.is_empty():
		return vb
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 3)
	vb.add_child(hb)
	for kind: String in Diplomacy.ACTIONS:
		var reason := DiplomacyActions.block(world, s, kind)
		var accent := Palette.DANGER if kind in ["war", "tribute"] else Palette.GOLD
		var b := MiniButton.new(SHORT.get(kind, DiplomacyActions.LABELS[kind]), reason == "", accent)
		b.tooltip_text = DiplomacyActions.LABELS[kind] + (": " + reason if reason != "" else "")
		b.pressed.connect(
			func() -> void:
				signature = ""
				acted.emit(Actions.diplo(world, s, kind))
				refresh()
		)
		hb.add_child(b)
	var spies := HBoxContainer.new()
	spies.add_theme_constant_override("separation", 3)
	vb.add_child(spies)
	for op: String in Realm.SPY:
		var why := Realm.spy_block(world, world.peoples[world.player], s, op)
		var sb := MiniButton.new({"steal": "Чертежи", "sabotage": "Диверсия", "unrest": "Смута"}[op], why == "", Palette.FAITH)
		sb.tooltip_text = "Шпионы: %s, %d золота. %s%s" % [Realm.SPY[op][0], roundi(Realm.SPY[op][1]), Realm.SPY[op][2], (". " + why) if why != "" else ""]
		sb.pressed.connect(
			func() -> void:
				signature = ""
				Actions.request(world, "spy", [s, op])
				refresh()
		)
		spies.add_child(sb)
	return vb


func _draw_info(ci: Control, s: int) -> void:
	var p := world.peoples[s]
	ci.draw_rect(Rect2(Vector2.ZERO, ci.size), Palette.PAPER_DARK)
	ci.draw_rect(Rect2(Vector2.ZERO, Vector2(3, ci.size.y)), Palette.PEOPLE[s])
	UiKit.glyph(ci, s, Vector2(18, 16), 9, Palette.PEOPLE[s])
	var known := Contact.met(world, s, world.player)
	ci.draw_string(
		Palette.sans_bold(),
		Vector2(32, 18),
		Lang.t(World.PEOPLE[s] if known else "Неизвестный народ"),
		HORIZONTAL_ALIGNMENT_LEFT,
		170,
		13,
		Palette.INK_SEASON[s]
	)
	if not known:
		ci.draw_string(
			Palette.sans(), Vector2(32, 34), Lang.t("о нём ничего не известно, пока не встретимся"), HORIZONTAL_ALIGNMENT_LEFT, 400, 11, Palette.INK_SOFT
		)
		return
	var pact: String = ["мир", "торговля", "союз"][Diplomacy.pact_of(world, s, world.player)]
	var status: String = "пал" if p.fallen else ("война" if world.at_war(s, world.player) else pact)
	var scol := Palette.DANGER if status == "война" else (Palette.GOOD if status in ["союз", "торговля"] else Palette.INK_SOFT)
	ci.draw_string(Palette.sans_bold(), Vector2(0, 18), Lang.t(status), HORIZONTAL_ALIGNMENT_RIGHT, ci.size.x - 8, 12, scol)
	var ratio := Diplomacy.strength(p) / maxf(1.0, Diplomacy.strength(world.peoples[world.player]))
	var who := "%s, сила %d%%" % [Leaders.title(p), roundi(ratio * 100.0)] if not p.leader.is_empty() else ""
	ci.draw_string(Palette.sans(), Vector2(32, 34), Lang.t(who), HORIZONTAL_ALIGNMENT_LEFT, 200, 11, Palette.INK_SOFT)
	var op := Diplomacy.opinion(world, s, world.player)
	var bar := Rect2(Vector2(240, 28), Vector2(ci.size.x - 250, 6))
	ci.draw_rect(bar, Color(0, 0, 0, 0.45))
	var mid := bar.position.x + bar.size.x * 0.5
	var w := bar.size.x * 0.5 * clampf(absf(op) / 100.0, 0.0, 1.0)
	ci.draw_rect(Rect2(Vector2(mid if op >= 0.0 else mid - w, bar.position.y), Vector2(w, bar.size.y)), Palette.GOOD if op >= 0.0 else Palette.DANGER)
	ci.draw_line(Vector2(mid, bar.position.y - 2), Vector2(mid, bar.end.y + 2), Palette.INK_SOFT, 1.0)
	var grudge := world.memory[s * 4 + world.player] if world.memory.size() == 16 else 0.0
	var mood := _mood(op) + (", помнит обиды" if grudge > 8.0 else "")
	ci.draw_string(
		Palette.sans(),
		Vector2(240, 44),
		Lang.t("%+d, %s" % [roundi(op), mood]),
		HORIZONTAL_ALIGNMENT_LEFT,
		bar.size.x,
		10,
		Palette.DANGER if grudge > 8.0 else Palette.INK_SOFT
	)


func _mood(op: float) -> String:
	if op >= 50.0:
		return "дружба"
	if op >= 15.0:
		return "доверие"
	if op > -15.0:
		return "осторожность"
	if op > -50.0:
		return "неприязнь"
	return "ненависть"


class MiniButton:
	extends BaseButton
	var text := ""
	var col := Palette.INK

	func _init(t: String, enabled: bool, accent: Color) -> void:
		text = t
		col = accent
		disabled = not enabled
		custom_minimum_size = Vector2(58, 26)
		UiKit.hoverable(self)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Palette.PANEL_EDGE if is_hovered() and not disabled else Palette.PAPER)
		draw_rect(r, Color(col, 0.9 if not disabled else 0.25), false, 1.0)
		draw_string(Palette.sans_bold(), Vector2(0, 17), Lang.t(text), HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Palette.INK if not disabled else Palette.RULE)
