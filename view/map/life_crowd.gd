@tool
class_name LifeCrowd
extends RefCounted


static func _man(ci: CanvasItem, at: Vector2, a: Array) -> void:
	var body: Color = a[0]
	var bob: float = a[1]
	var arm: int = a[2]
	var p := at.floor() + Vector2(0, -roundf(bob))
	ci.draw_rect(Rect2(p + Vector2(-1, -4), Vector2(3, 5)), Palette.OUTLINE)
	ci.draw_rect(Rect2(p + Vector2(-1, -3), Vector2(2, 3)), body)
	ci.draw_rect(Rect2(p + Vector2(-1, -5), Vector2(2, 2)), LifeWork.SKIN)
	ci.draw_rect(Rect2(p + Vector2(-1, -5), Vector2(2, 1)), body.darkened(0.45))
	ci.draw_rect(Rect2(p + Vector2(-1, 0), Vector2(1, 1)), Palette.OUTLINE)
	ci.draw_rect(Rect2(p + Vector2(1, 0), Vector2(1, 1)), Palette.OUTLINE)
	if arm != 0:
		ci.draw_rect(Rect2(p + Vector2(arm, -6), Vector2(1, 3)), LifeWork.SKIN)


static func protest(ci: CanvasItem, c: Vector2, col: Color, t: float) -> void:
	var sign: Color = Palette.INK
	for k in 9:
		var row := k / 3
		var at := c + Vector2((k % 3) * 4.0 - 4.0 + row * 1.5, 2.0 + row * 3.0)
		var shout := int(t * 3.0 + k) % 4 == 0
		_man(ci, at, [col.darkened(0.25), 1.0 if shout else 0.0, 1 if shout else 0])
		if k % 3 == 1:
			var top := (at + Vector2(0, -11 - (1.0 if shout else 0.0))).floor()
			ci.draw_rect(Rect2(top + Vector2(0, 3), Vector2(1, 4)), Palette.ART["wood"])
			ci.draw_rect(Rect2(top - Vector2(2, 0), Vector2(5, 3)), Palette.OUTLINE)
			ci.draw_rect(Rect2(top - Vector2(1, -1), Vector2(3, 1)), sign)
			ci.draw_rect(Rect2(top + Vector2(-1, 0), Vector2(1, 1)), Palette.DANGER)
	ci.draw_rect(Rect2((c + Vector2(-10, -4)).floor(), Vector2(3, 4)), Palette.SPACE["steel"][1])
	ci.draw_rect(Rect2((c + Vector2(-10, -5)).floor(), Vector2(3, 1)), Palette.SPACE["steel"][2])


static func riot(ci: CanvasItem, c: Vector2, col: Color, t: float) -> void:
	var b: Dictionary = Palette.BLAST
	for k in 4:
		var ph := fmod(t * 0.4 + k * 0.25, 1.0)
		var at := c + Vector2(6.0 + sin(k * 2.0) * 2.0, -4.0 - ph * 14.0)
		ci.draw_rect(Rect2(at.floor() - Vector2(1, 1) * (1.0 + ph * 2.0), Vector2(2, 2) * (1.0 + ph * 2.0)), Color(b["smoke"], 0.6 * (1.0 - ph)))
	ci.draw_rect(Rect2((c + Vector2(5, -3)).floor(), Vector2(3, 3)), b["fire"] if int(t * 8.0) % 2 == 0 else b["flame"])
	for k in 10:
		var surge := sin(t * 2.0 + k * 0.7) * 1.5
		var at := c + Vector2((k % 5) * 3.5 - 9.0 + surge, 3.0 + (k / 5) * 3.0)
		_man(ci, at, [col.darkened(0.4), absf(sin(t * 9.0 + k)) * 1.2, 1])
		var hand := (at + Vector2(1, -9)).floor()
		if k % 3 == 0:
			ci.draw_rect(Rect2(hand, Vector2(1, 3)), Palette.ART["wood"])
			ci.draw_rect(Rect2(hand + Vector2(-1, -2), Vector2(3, 2)), b["flame"] if int(t * 10.0 + k) % 2 == 0 else b["fire"])
		elif k % 3 == 1:
			ci.draw_rect(Rect2(hand + Vector2(0, -2), Vector2(1, 5)), Palette.ART["wood"])
			ci.draw_rect(Rect2(hand + Vector2(-1, -3), Vector2(1, 2)), Palette.SPACE["steel"][2])
			ci.draw_rect(Rect2(hand + Vector2(1, -3), Vector2(1, 2)), Palette.SPACE["steel"][2])


static func fear(ci: CanvasItem, c: Vector2, spread: float, t: float) -> void:
	for k in 7:
		var ang := k * 0.9 + 0.3
		var run := fmod(t * 0.5 + k * 0.17, 1.0)
		var at := c + Vector2(cos(ang), sin(ang) * 0.6) * spread * (0.2 + run * 0.9)
		_man(ci, at, [Palette.INK_SOFT, absf(sin(t * 16.0 + k)) * 1.5, -1 if k % 2 == 0 else 1])
		if int(t * 4.0 + k) % 3 == 0:
			ci.draw_rect(Rect2((at + Vector2(0, -11)).floor(), Vector2(1, 2)), Palette.DANGER)
			ci.draw_rect(Rect2((at + Vector2(0, -8)).floor(), Vector2(1, 1)), Palette.DANGER)
	for k in 5:
		var at := c + Vector2(sin(k * 2.1) * spread * 0.5, cos(k * 1.7) * spread * 0.3 - 3.0)
		ci.draw_rect(Rect2(at.floor(), Vector2(2, 2)), Color("3a2a1a"))


static func attack(ci: CanvasItem, c: Vector2, col: Color, spread: float, t: float) -> void:
	for k in 6:
		var ang := k * 1.05
		var run := fmod(t * 0.7 + k * 0.2, 1.0)
		var at := c + Vector2(cos(ang), sin(ang) * 0.6) * spread * (1.0 - run * 0.8)
		_man(ci, at, [Palette.INK_SOFT.darkened(0.2), absf(sin(t * 15.0 + k)) * 1.3, 0])
	for k in 5:
		var ang := PI * 0.75 + k * 0.35
		var at := c + Vector2(cos(ang), sin(ang) * 0.6) * spread * 0.95
		_man(ci, at, [col.darkened(0.15), 0.0, 1])
		var tip := (at + Vector2(1, -12)).floor()
		ci.draw_rect(Rect2(tip, Vector2(1, 7)), Palette.ART["wood"])
		ci.draw_rect(Rect2(tip + Vector2(0, -2), Vector2(1, 2)), Palette.SPACE["steel"][3])
	var bell := (c + Vector2(spread * 0.3, -spread * 0.8)).floor()
	ci.draw_rect(Rect2(bell, Vector2(1, 6)), Palette.ART["wood"])
	ci.draw_rect(Rect2(bell + Vector2(-2 + sin(t * 10.0), 1), Vector2(4, 3)), Palette.GOLD)
	if int(t * 6.0) % 2 == 0:
		ci.draw_rect(Rect2(bell + Vector2(-4, 0), Vector2(1, 1)), Palette.DANGER)
		ci.draw_rect(Rect2(bell + Vector2(4, 0), Vector2(1, 1)), Palette.DANGER)
