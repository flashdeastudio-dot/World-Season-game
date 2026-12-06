@tool
class_name GoalsPanel
extends Control

const ROW := 46.0

var world: World


func _init() -> void:
	custom_minimum_size = Vector2(368, 420)
	visible = false


func _draw() -> void:
	if world == null:
		return
	var me := world.peoples[world.player]
	var font := Palette.sans_bold()
	draw_string(
		font, Vector2(0, 14), Lang.t("Эпоха %s" % People.ERA_GEN[clampi(me.era, 0, 9)]), HORIZONTAL_ALIGNMENT_LEFT, 360, 14, Palette.ERA[clampi(me.era, 0, 9)]
	)
	draw_string(
		Palette.sans(),
		Vector2(0, 30),
		Lang.t("Награда за цель: %d золота и слава" % roundi(Goals.reward(me.era))),
		HORIZONTAL_ALIGNMENT_LEFT,
		360,
		11,
		Palette.INK_SOFT
	)
	var y := 40.0
	for g: Array in Goals.current(world):
		var done := Goals.done(world, g[0])
		var frac := clampf(Goals.value(world, me, g[2]) / float(g[3]), 0.0, 1.0)
		var col := Palette.GOOD if done else Palette.GOLD
		draw_rect(Rect2(Vector2(0, y), Vector2(size.x, ROW - 6)), Palette.PAPER_DARK)
		draw_rect(Rect2(Vector2(0, y), Vector2(3, ROW - 6)), col)
		draw_string(font, Vector2(10, y + 16), Lang.t(g[1]), HORIZONTAL_ALIGNMENT_LEFT, 260, 13, Palette.GOOD if done else Palette.INK)
		var tail := "готово" if done else "%d / %d" % [roundi(Goals.value(world, me, g[2])), int(g[3])]
		draw_string(font, Vector2(10, y + 16), Lang.t(tail), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 20, 12, col)
		HudWidgets.bar(self, Rect2(Vector2(10, y + 26), Vector2(size.x - 20, 4)), 1.0 if done else frac, col)
		y += ROW
	y += 6.0
	draw_string(font, Vector2(0, y + 12), Lang.t("Выполнено целей за игру: %d" % world.plus.goals.size()), HORIZONTAL_ALIGNMENT_LEFT, 360, 12, Palette.INK)
	var sc := Scenarios.of(world)
	y += 28.0
	draw_string(font, Vector2(0, y), Lang.t("Сценарий: %s" % Scenarios.LIST.get(sc, Scenarios.LIST[""])[0]), HORIZONTAL_ALIGNMENT_LEFT, 360, 13, Palette.GOLD)
	draw_multiline_string(
		Palette.sans(), Vector2(0, y + 16), Lang.t(Scenarios.LIST.get(sc, Scenarios.LIST[""])[1]), HORIZONTAL_ALIGNMENT_LEFT, 360, 11, 3, Palette.INK_SOFT
	)
	if world.options.has("daily"):
		y += 52.0
		draw_string(font, Vector2(0, y), Lang.t("Испытание дня: очки %d" % Scenarios.score(world)), HORIZONTAL_ALIGNMENT_LEFT, 360, 13, Palette.GOOD)
		var best := int(Global.legacy.get("daily", {}).get(str(world.options["daily"]), 0))
		draw_string(Palette.sans(), Vector2(0, y + 16), Lang.t("Лучший результат сегодня: %d" % best), HORIZONTAL_ALIGNMENT_LEFT, 360, 11, Palette.INK_SOFT)
