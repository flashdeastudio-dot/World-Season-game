@tool
class_name CouncilPanel
extends Control

const CARD := 74.0

var world: World


func _init() -> void:
	custom_minimum_size = Vector2(368, 560)
	visible = false


func _draw() -> void:
	if world == null:
		return
	var font := Palette.sans_bold()
	var small := Palette.sans()
	draw_string(font, Vector2(0, 14), Lang.t("Правители"), HORIZONTAL_ALIGNMENT_LEFT, 360, 14, Palette.INK)
	var y := 22.0
	for p in world.peoples:
		var col: Color = Palette.PEOPLE[p.season]
		draw_rect(Rect2(Vector2(0, y), Vector2(size.x, CARD - 6)), Palette.PAPER_DARK)
		PortraitArt.draw(EventArt.Art.new(self, Vector2(4, y + 3), 2.3), Vector2.ZERO, p.leader, p.season, p.era)
		var trait_def: Array = Leaders.TRAITS.get(Leaders.trait_of(p), ["", 0, 0, ""])
		draw_string(font, Vector2(66, y + 16), Lang.t(Rulers.title(p)), HORIZONTAL_ALIGNMENT_LEFT, 290, 14, col)
		var status := "пал" if p.fallen else "%d лет, %s" % [Rulers.age(p), String(trait_def[0]).to_lower()]
		draw_string(small, Vector2(66, y + 32), Lang.t("%s: %s" % [World.PEOPLE[p.season], status]), HORIZONTAL_ALIGNMENT_LEFT, 290, 11, Palette.INK_SOFT)
		var bonus: Array = Rulers.EFFECT.get(Leaders.trait_of(p), ["", 0.0])
		draw_string(
			small,
			Vector2(66, y + 47),
			Lang.t("%s +%d%%" % [_kind(String(bonus[0])), roundi(float(bonus[1]) * 100.0)]),
			HORIZONTAL_ALIGNMENT_LEFT,
			290,
			11,
			Palette.GOLD
		)
		if not world.plus.session.is_empty() and not p.fallen:
			var law: String = world.plus.session["law"]
			var yes := Council.ai_vote(world, p, law, int(world.plus.session.get("target", -1)))
			if p.season == world.player:
				draw_string(small, Vector2(66, y + 61), Lang.t("Твой голос в событии"), HORIZONTAL_ALIGNMENT_LEFT, 290, 11, Palette.INK)
			else:
				draw_string(
					small,
					Vector2(66, y + 61),
					Lang.t("Скорее всего: " + ("за" if yes else "против")),
					HORIZONTAL_ALIGNMENT_LEFT,
					290,
					11,
					Palette.GOOD if yes else Palette.DANGER
				)
		y += CARD
	y += 8.0
	draw_string(font, Vector2(0, y + 12), Lang.t("Совет народов"), HORIZONTAL_ALIGNMENT_LEFT, 360, 14, Palette.INK)
	y += 22.0
	if not world.plus.session.is_empty():
		var law: String = world.plus.session["law"]
		draw_string(font, Vector2(0, y + 12), Lang.t("Голосуют: " + Council.LAWS[law][0]), HORIZONTAL_ALIGNMENT_LEFT, 360, 12, Palette.GOLD)
		var left := int(world.plus.session["day"]) + Council.VOTE_DAYS - world.day
		draw_string(
			small,
			Vector2(0, y + 28),
			Lang.t("%s. Итог через %d дн." % [Council.LAWS[law][1], maxi(0, left)]),
			HORIZONTAL_ALIGNMENT_LEFT,
			360,
			11,
			Palette.INK_SOFT
		)
		y += 40.0
	elif world.day < Council.FIRST:
		draw_string(
			small, Vector2(0, y + 12), Lang.t("Совет впервые соберётся на %d день." % Council.FIRST), HORIZONTAL_ALIGNMENT_LEFT, 360, 11, Palette.INK_SOFT
		)
		y += 22.0
	else:
		draw_string(
			small,
			Vector2(0, y + 12),
			Lang.t("Следующая сессия через %d дн." % maxi(0, world.plus.council_next - world.day)),
			HORIZONTAL_ALIGNMENT_LEFT,
			360,
			11,
			Palette.INK_SOFT
		)
		y += 22.0
	for id: String in Council.LAWS:
		if Council.has(world, id):
			draw_rect(Rect2(Vector2(0, y), Vector2(3, 30)), Palette.GOOD)
			draw_string(font, Vector2(10, y + 12), Lang.t(Council.LAWS[id][0]), HORIZONTAL_ALIGNMENT_LEFT, 250, 12, Palette.GOOD)
			draw_string(
				small,
				Vector2(10, y + 12),
				Lang.t("ещё %d дн." % (int(world.plus.laws[id]) - world.day)),
				HORIZONTAL_ALIGNMENT_RIGHT,
				size.x - 20,
				11,
				Palette.INK_SOFT
			)
			draw_string(small, Vector2(10, y + 26), Lang.t(Council.LAWS[id][1]), HORIZONTAL_ALIGNMENT_LEFT, size.x - 20, 10, Palette.INK_SOFT)
			y += 36.0


static func _kind(kind: String) -> String:
	return {"army": "армии", "gold": "казна", "science": "наука", "faith": "единство", "defense": "защита"}.get(kind, kind)
