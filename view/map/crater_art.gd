@tool
class_name CraterArt
extends RefCounted

const CELL := 10.0

static var cache := {}


static func crater(ci: CanvasItem, cr: Dictionary, w: World, t: float) -> void:
	var b: Dictionary = Palette.BLAST
	var c := Vector2(cr["p"]) * CELL
	var r := float(cr["r"]) * CELL
	var age := float(w.day - int(cr["day"]))
	var fade := roundi((0.35 + 0.65 * clampf(1.0 - age / float(Balance.CRATER_DAYS), 0.0, 1.0)) * 8.0)
	var key := "%d,%d,%s,%d,%d" % [roundi(c.x), roundi(c.y), cr["k"], roundi(r), fade]
	if not cache.has(key):
		if cache.size() > 120:
			cache.clear()
		cache[key] = _bake(cr, w, fade / 8.0)
	var baked: Array = cache[key]
	ci.draw_texture(baked[0], baked[1])
	if age < 40.0 and GfxLevel.q() > 0:
		var px := BlastPix.new(ci, int(c.x * 3.0 + c.y * 7.0), t)
		var heat := (1.0 - age / 40.0) * (0.75 + 0.25 * sin(t * 3.0))
		px.blob(c + Vector2(r * 0.1, r * 0.1), r * 0.4, heat, b["magma_ramp"])
		BlastArt.smoke(px, c, r * 0.6, fmod(t * 0.3, 1.0))


static func _bake(cr: Dictionary, w: World, alpha: float) -> Array:
	var b: Dictionary = Palette.BLAST
	var c := Vector2(cr["p"]) * CELL
	var r := float(cr["r"]) * CELL
	var half := ceili(r * 1.9) + 4
	var px := BlastPix.new(null, int(c.x * 3.0 + c.y * 7.0), 0.0)
	px.img = Image.create(half * 2, half * 2, false, Image.FORMAT_RGBA8)
	px.origin = (c - Vector2(half, half)).floor()
	px.alpha = alpha
	px.mask = func(at: Vector2) -> bool: return _land(w, at)
	var keep := BlastPix.coarse
	BlastPix.coarse = 1.0
	match String(cr["k"]):
		"nuke":
			px.puff(c, r * 1.5, b["char_ramp"], false)
			for n in 16:
				var ang := TAU * n / 16.0
				for s in 4:
					px.dot(c + Vector2.from_angle(ang) * r * (1.5 + s * 0.15), 2.0, b["char_ramp"][2 + s % 2])
			px.puff(c, r * 0.75, b["glass_ramp"], true)
		"beam":
			px.puff(c, r * 1.05, b["char_ramp"], false)
			px.puff(c, r * 0.55, b["glass_ramp"], true)
		_:
			_bowl(px, c, r)
	BlastPix.coarse = keep
	return [ImageTexture.create_from_image(px.img), px.origin]


static func _bowl(px: BlastPix, c: Vector2, r: float) -> void:
	var b: Dictionary = Palette.BLAST
	var ramp: Array = b["crater_ramp"]
	for n in 12:
		var ang := TAU * n / 12.0 + BlastPix.hash01(n, 1, px.seed_value) * 0.4
		var len := r * (1.2 + BlastPix.hash01(n, 2, px.seed_value) * 0.6)
		for s in 3:
			px.dot(c + Vector2.from_angle(ang) * (r + (len - r) * s / 2.0), 2.0 if s == 0 else 1.0, ramp[1 + s % 2])
	px.puff(c, r * 1.12, ramp, false)
	for n in 8:
		var ang := TAU * n / 8.0 + BlastPix.hash01(n, 3, px.seed_value)
		px.puff(c + Vector2.from_angle(ang) * r * 1.05, r * 0.22, ramp, false)
	px.puff(c, r * 0.85, ramp, true)
	px.puff(c + Vector2(r * 0.15, r * 0.18), r * 0.35, b["dust_ramp"].slice(1, 4), true)


static func _land(w: World, at: Vector2) -> bool:
	var cell := Vector2i((at / CELL).floor())
	return w.inside(cell.x, cell.y) and w.terrain[w.idx(cell.x, cell.y)] != World.WATER
