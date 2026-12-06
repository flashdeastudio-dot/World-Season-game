@tool
class_name ArmyArt
extends RefCounted

const CELL := 10.0
const SCALE := 1.25
const MEN_PER := 15.0
const MAX_MEN := 36
const CROWD_FEW := 12
const CROWD_MANY := 30
const SUPPORT := {
	"spear": ["spear", "spear", "archer"],
	"archer": ["archer", "spear", "archer"],
	"sword": ["sword", "spear", "archer"],
	"knight": ["knight", "spear", "archer"],
	"rifle": ["rifle", "rifle", "cannon"],
	"cannon": ["cannon", "rifle", "rifle"],
	"infantry": ["infantry", "infantry", "cannon"],
	"tank": ["tank", "infantry", "infantry"],
	"mech": ["mech", "laser", "laser"],
	"laser": ["laser", "laser", "mech"],
	"drop": ["drop", "laser", "drop"],
	"hover": ["hover", "laser", "hover"],
}
const WIDE := ["knight", "cannon", "tank", "hover", "mech", "chariot"]

static var crowd := 0


static func army(l: LifeLayer, a: Army, col: Color) -> void:
	var pos := Smooth.army(a, l.step_dt)
	var c := pos * CELL
	if not l.view.has_point(c):
		return
	var dir := (Command.goal_of(a) - pos).normalized()
	var facing := 1.0 if dir.x >= 0.0 else -1.0
	if a.boat:
		NavalArt.transport(l, c, a, col, facing)
		return
	if a.swimming(l.world):
		_swimmers(l, c, a, col)
		return
	var men := clampi(roundi(a.size / MEN_PER), 3, MAX_MEN if crowd < CROWD_FEW else MAX_MEN / 2)
	var files := clampi(ceili(sqrt(men * 2.2)), 2, 12)
	var ranks := ceili(float(men) / files)
	var moving := a.frozen <= 0 and a.fight <= 0
	var march := l.time * 9.0 if moving else 0.0
	var dx := 3.4 * SCALE
	var dy := 2.4 * SCALE
	var depth := ranks * dx
	l.draw_set_transform(c + Vector2(-facing * depth * 0.4, 1.5), 0.0, Vector2(1.0, 0.35))
	l.draw_circle(Vector2.ZERO, depth * 0.6 + files * dy * 0.5, Color(0, 0, 0, 0.22))
	l.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if a.post:
		_works(l, c, depth * 0.6 + files * dy * 0.5 + 3.0, col)
	if moving:
		_dust(l, c - Vector2(facing * (depth + 3.0), 0), facing)
	var roster: Array = SUPPORT.get(a.kind, [a.kind, a.kind, a.kind])
	if l.zoom < l.unit_detail_zoom or crowd >= CROWD_MANY:
		_block(l, c, men, files, facing, col)
	else:
		for f in files:
			for r in ranks:
				var k := r * files + f
				if k >= men:
					continue
				var kind: String = a.kind if r == 0 else roster[(k + r) % roster.size()]
				var wide := 1.6 if kind in WIDE else 1.0
				var off := Vector2(-facing * r * dx * wide, (f - (files - 1) * 0.5) * dy + (dy * 0.5 if r % 2 == 1 else 0.0))
				unit(l, c + off, kind, col, march + k * 1.3, facing, dir)
	_banner(l, c + Vector2(facing * 4.0, -dy * files * 0.5), col, facing, a.vet)
	if l.zoom >= 1.1 and crowd < CROWD_MANY:
		_plaque(l, c + Vector2(-facing * depth * 0.4, files * dy * 0.5 + 5.0), a.size, col)
	if a.frozen > 0:
		l.draw_circle(c, 10.0, Color(0.72, 0.9, 1.0, 0.4))


static func _block(l: LifeLayer, c: Vector2, men: int, files: int, facing: float, col: Color) -> void:
	for k in men:
		var r := k / files
		var f := k % files
		var at := c + Vector2(-facing * r * 2.6, (f - (files - 1) * 0.5) * 2.4)
		l.draw_rect(Rect2(at - Vector2(1, 2), Vector2(2.2, 2.6)), Palette.OUTLINE)
		l.draw_rect(Rect2(at - Vector2(0.6, 1.6), Vector2(1.4, 1.4)), col)
		l.draw_rect(Rect2(at - Vector2(0.6, 2.4), Vector2(1.4, 0.8)), Palette.ART["skin"])


static func _banner(l: LifeLayer, at: Vector2, col: Color, facing: float, vet: float) -> void:
	var wave := sin(l.time * 5.0)
	l.draw_line(at + Vector2(0, 4), at + Vector2(0, -9), Palette.OUTLINE, 1.0)
	l.draw_circle(at + Vector2(0, -9.5), 0.8, Palette.GOLD)
	var tip := at + Vector2(6.0 * facing, -7.6 + wave)
	l.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -9), tip, at + Vector2(0, -5.6)]), col)
	l.draw_line(at + Vector2(0, -9), tip, col.lightened(0.35), 0.6)
	if vet >= 1.3:
		l.draw_circle(at + Vector2(2.2 * facing, -7.4), 0.9, Palette.GOLD)


static func _plaque(l: LifeLayer, at: Vector2, size: float, col: Color) -> void:
	var men := CitySiege.men(size)
	var text := "%.1fK" % (men / 1000.0) if men >= 1000 else str(men)
	var font := Palette.sans_bold()
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x + 4.0
	var r := Rect2(at - Vector2(w * 0.5, 0), Vector2(w, 8))
	l.draw_rect(r, Color(Palette.PAPER, 0.85))
	l.draw_rect(Rect2(r.position, Vector2(1.5, 8)), col)
	l.draw_string(font, r.position + Vector2(2.5, 6.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Palette.INK)


static func _dust(l: LifeLayer, at: Vector2, facing: float) -> void:
	for k in 4:
		var ph := fmod(l.time * 0.9 + k * 0.25, 1.0)
		l.draw_circle(at + Vector2(-facing * ph * 6.0, -ph * 2.0), 1.0 + ph * 2.0, Color(Palette.STORM["dust"], 0.35 * (1.0 - ph)))


static func unit(l: LifeLayer, base: Vector2, kind: String, col: Color, phase: float, facing: float, _dir: Vector2) -> void:
	var walk := sin(phase) > 0.0
	PixSprite.draw(l, base, UnitSprites.frame(kind, phase), [kind + ("b" if walk else "a"), col, facing < 0.0, 1.5 if kind == "frost_giant" else 1.0])


static func _works(l: LifeLayer, c: Vector2, r: float, col: Color) -> void:
	var bag: Color = Palette.BLAST["dust_ramp"][1]
	var dark: Color = Palette.BLAST["dust_ramp"][3]
	for k in 16:
		var ang := PI * 0.15 + k * PI * 1.7 / 15.0
		var at := (c + Vector2(cos(ang) * r, sin(ang) * r * 0.55 + 2.0)).floor()
		l.draw_rect(Rect2(at - Vector2(1.5, 1), Vector2(3, 2)), dark)
		l.draw_rect(Rect2(at - Vector2(1.5, 1), Vector2(3, 1)), bag)
		if k % 4 == 0:
			l.draw_rect(Rect2(at + Vector2(0, -4), Vector2(1, 3)), Palette.ART["wood"])
	var pole := (c + Vector2(r * 0.8, -2)).floor()
	l.draw_rect(Rect2(pole + Vector2(0, -9), Vector2(1, 9)), Palette.OUTLINE)
	l.draw_rect(Rect2(pole + Vector2(1, -9), Vector2(4, 3)), col)


static func _swimmers(l: LifeLayer, c: Vector2, a: Army, col: Color) -> void:
	var foam: Color = Palette.BRIDGE["foam"]
	var n := clampi(roundi(a.size / MEN_PER), 2, 12)
	for k in n:
		var at := (c + Vector2((k % 4) * 4.0 - 6.0, (k / 4) * 3.0 - 3.0) + Vector2(0, sin(l.time * 3.0 + k) * 0.6)).floor()
		l.draw_rect(Rect2(at + Vector2(-2, -1), Vector2(5, 3)), Palette.OUTLINE)
		l.draw_rect(Rect2(at + Vector2(-2, -1), Vector2(2, 1)), Palette.DANGER)
		l.draw_rect(Rect2(at + Vector2(1, -1), Vector2(2, 1)), Color.WHITE)
		l.draw_rect(Rect2(at + Vector2(-2, 1), Vector2(2, 1)), Color.WHITE)
		l.draw_rect(Rect2(at + Vector2(1, 1), Vector2(2, 1)), Palette.DANGER)
		l.draw_rect(Rect2(at + Vector2(0, -3), Vector2(1, 2)), Palette.ART["skin"])
		l.draw_rect(Rect2(at + Vector2(0, -3), Vector2(1, 1)), col)
		if int(l.time * 4.0 + k) % 3 == 0:
			l.draw_rect(Rect2(at + Vector2(-3, 2), Vector2(7, 1)), Color(foam, 0.6))
