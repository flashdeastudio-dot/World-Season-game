@tool
class_name SmogView
extends RefCounted

const CELL := 10.0
const SUB := 5
const STEP := 32
const HAZE := 0.35

var img: Image
var tex: ImageTexture
var seen := PackedByteArray()
var since := 0.0


func ground(ci: CanvasItem, w: World, delta: float) -> void:
	if w.plus.smog.size() != World.N or w.plus.soil.size() != World.N:
		return
	since += delta
	if img == null:
		img = Image.create(World.W * SUB, World.H * SUB, false, Image.FORMAT_RGBA8)
		seen.resize(World.N)
		seen.fill(255)
		since = 99.0
	if since >= 1.0:
		since = 0.0
		var changed := false
		for i in World.N:
			var key := (w.plus.smog[i] / STEP) * 8 + w.plus.soil[i] / STEP
			if key != seen[i]:
				seen[i] = key
				_paint(w, i)
				changed = true
		if changed or tex == null:
			tex = ImageTexture.create_from_image(img)
	if tex != null:
		ci.draw_texture_rect(tex, Rect2(Vector2.ZERO, Vector2(World.W, World.H) * CELL), false)


func _paint(w: World, i: int) -> void:
	var x0 := (i % World.W) * SUB
	var y0 := (i / World.W) * SUB
	var land := w.terrain[i] == World.LAND
	var smog := w.plus.smog[i] / 255.0
	var spent := w.plus.soil[i] / 255.0
	var b: Dictionary = Palette.SMOG
	for y in SUB:
		for x in SUB:
			var col := Color(0, 0, 0, 0)
			var hh := BlastPix.hash01(x0 + x, y0 + y, 41)
			if land and spent > 0.3:
				col = Color(b["dry"], clampf((spent - 0.3) * 1.2, 0.0, 0.55))
				if (x + y * 2 + int(hh * 3.0)) % 5 == 0 and spent > 0.5:
					col = Color(b["crack"], 0.6)
			if land and smog > 0.25 and hh < smog * 0.9:
				col = Color(b["stain"], clampf(smog * 0.8, 0.0, 0.7))
				if smog > 0.6 and hh < 0.18:
					col = Color(b["oil"], 0.85)
				elif hh > smog * 0.75:
					col = Color(b["dead"], 0.8)
			elif not land and smog > 0.35 and hh < smog * 0.5:
				col = Color(b["slick"], 0.45)
			img.set_pixel(x0 + x, y0 + y, col)


static func haze(ci: CanvasItem, w: World, view: Rect2, t: float) -> void:
	if w.plus.smog.size() != World.N or GfxLevel.q() == 0:
		return
	for p in w.peoples:
		for st in p.settlements:
			var s := Pollute.smog_at(w, st.pos)
			if s < HAZE:
				continue
			var c := (Vector2(st.pos) + Vector2(0.5, 0.5)) * CELL
			if not view.grow(80.0).has_point(c):
				continue
			var wind := w.weather.wind()
			for k in 2:
				var drift := fmod(t * 6.0 + k * 20.0, 60.0)
				var at := c + Vector2(k * 9.0 - 9.0, -14.0 - k * 4.0) + wind * drift
				CloudSky.morph(
					ci, [at, 0.45 + s * 0.4, People.cell_hash(st.pos) + k, true, Palette.SMOG["haze"]], view, t, (s - HAZE) * 0.4 * (1.0 - drift / 60.0)
				)
