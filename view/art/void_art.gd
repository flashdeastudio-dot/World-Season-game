@tool
class_name VoidArt
extends RefCounted

const BODY := [Color("12091c"), Color("24123a"), Color("3d1d5e"), Color("6b2fa0")]
const EYE := Color("ff5ce1")
const ICE := Color(0.7, 0.9, 1.0, 0.7)


static func _px(ci: CanvasItem, at: Vector2, w: float, h: float, col: Color) -> void:
	ci.draw_rect(Rect2(at.floor(), Vector2(w, h)), col)


static func creature(ci: CanvasItem, c: Vector2, hp: float, t: float, frozen: bool) -> void:
	var r := 3.0 + clampf(hp / 25.0, 0.0, 4.0)
	for k in 10:
		var a := k * 0.63 + t * 0.7
		var d := r + 2.5 + sin(t * 2.0 + k * 1.7) * 1.5
		_px(ci, c + Vector2.from_angle(a) * d, 1, 1, Color(BODY[3], 0.45))
	for k in 6:
		var a := TAU * k / 6.0 + sin(t * 1.3 + k) * 0.35
		for s in 4:
			var bend := sin(t * 3.0 + k + s * 0.8) * s * 0.45
			var p := c + Vector2.from_angle(a + bend * 0.2) * (r - 0.5 + s * 1.3)
			_px(ci, p, 1, 1, BODY[1] if s < 3 else BODY[2])
	for y in range(-int(r), int(r) + 1):
		var wob := sin(t * 4.0 + y * 0.9) * 0.6
		var half := floorf(sqrt(maxf(0.0, r * r - y * y)) + wob)
		if half <= 0.0:
			continue
		var shade: Color = BODY[0] if y > r * 0.3 else (BODY[1] if y > -r * 0.4 else BODY[2])
		_px(ci, c + Vector2(-half, y), half * 2.0 + 1.0, 1, shade)
		_px(ci, c + Vector2(-half, y), 1, 1, BODY[2])
	var blink := fmod(t * 0.7, 3.0) < 0.15
	var eyes := 2 if hp < 60.0 else 3
	for k in eyes:
		var e := c + Vector2(-1.5 + k * (3.0 / maxf(1.0, eyes - 1)) - (0.0 if eyes == 2 else 0.0), -r * 0.35 - (1.0 if k == 1 and eyes == 3 else 0.0))
		if blink:
			_px(ci, e, 1, 1, BODY[3])
		else:
			_px(ci, e - Vector2(0.5, 0.5), 2, 2, Color(EYE, 0.35))
			_px(ci, e, 1, 1, EYE)
	var maw := 1.0 + absf(sin(t * 2.5)) * 1.5
	_px(ci, c + Vector2(-1.5, r * 0.3), 3, maw, Color("ff2a6a"))
	if frozen:
		for k in 8:
			_px(ci, c + Vector2.from_angle(k * 0.785) * (r + 1.0), 1, 1, ICE)
		_px(ci, c - Vector2(r, r * 0.2), r * 2.0, 1, ICE)
