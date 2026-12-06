class_name ScarMap
extends RefCounted

const CELL := 10.0
const SUB := 5
const KEEP := 700
const FADE_DAYS := 150.0
const REPAINT := 2.0
const KINDS := {
	"chunk": [Color("3b2a1e"), 1, 0.9],
	"scorch": [Color("1d1714"), 3, 0.75],
	"trample": [Color("5a4632"), 4, 0.45],
	"ash": [Color("2b2723"), 2, 0.7],
}

static var stamps: Array[Array] = []
static var img: Image
static var tex: ImageTexture
static var dirty := false
static var since := 99.0
static var last_day := -1
static var owner_id := 0


static func reset(w: World) -> void:
	if w == null or w.get_instance_id() == owner_id:
		return
	owner_id = w.get_instance_id()
	stamps.clear()
	dirty = true


static func stamp(w: World, at_cell: Vector2, kind: String, seed_v: int) -> void:
	if w == null:
		return
	reset(w)
	if not w.inside(int(at_cell.x), int(at_cell.y)) or w.terrain[w.idx(int(at_cell.x), int(at_cell.y))] == World.WATER:
		return
	stamps.append([at_cell, kind, w.day, seed_v])
	if stamps.size() > KEEP:
		stamps.pop_front()
	dirty = true


static func draw(ci: CanvasItem, w: World, delta: float) -> void:
	reset(w)
	since += delta
	if since >= REPAINT and (dirty or w.day != last_day):
		since = 0.0
		_repaint(w)
	if tex != null and not stamps.is_empty():
		ci.draw_texture_rect(tex, Rect2(Vector2.ZERO, Vector2(World.W, World.H) * CELL), false)


static func _repaint(w: World) -> void:
	dirty = false
	last_day = w.day
	if img == null:
		img = Image.create(World.W * SUB, World.H * SUB, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var kept: Array[Array] = []
	for s: Array in stamps:
		var age := (w.day - int(s[2])) / FADE_DAYS
		if age >= 1.0:
			continue
		kept.append(s)
		_paint(s, 1.0 - age)
	stamps = kept
	if tex == null:
		tex = ImageTexture.create_from_image(img)
	else:
		tex.update(img)


static func _paint(s: Array, life: float) -> void:
	var at: Vector2 = s[0]
	var def: Array = KINDS.get(s[1], KINDS["chunk"])
	var col: Color = def[0]
	var r: int = def[1]
	var alpha: float = float(def[2]) * life
	var cx := int(at.x * SUB)
	var cy := int(at.y * SUB)
	var seed_v: int = s[3]
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dy * dy > r * r:
				continue
			var x := cx + dx
			var y := cy + dy
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			if r > 1 and BlastPix.hash01(x, y, seed_v) < 0.35 + 0.3 * float(dx * dx + dy * dy) / float(r * r):
				continue
			var under := img.get_pixel(x, y)
			img.set_pixel(x, y, Color(col, maxf(under.a, alpha)))
