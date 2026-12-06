@tool
class_name SeasonTurn
extends RefCounted

const STEPS := 30

static var turn := PackedFloat32Array()
static var order := PackedInt32Array()
static var tex: ImageTexture
static var old_part := -1
static var new_part := -1
static var fade := 1.0


static func build() -> void:
	if turn.size() == WorldCore.N:
		return
	var noise := FastNoiseLite.new()
	noise.seed = 77
	noise.frequency = 0.045
	turn.resize(WorldCore.N)
	var img := Image.create(WorldCore.W, WorldCore.H, false, Image.FORMAT_RF)
	var pairs: Array[Vector2] = []
	for i in WorldCore.N:
		var x := i % WorldCore.W
		var y := i / WorldCore.W
		var h := float(People.cell_hash(Vector2i(x, y)) % 1000) / 1000.0
		var v := clampf((noise.get_noise_2d(x, y) * 0.5 + 0.5) * 0.85 + h * 0.15, 0.0, 0.999)
		v = clampf((v - 0.2) / 0.6, 0.0, 0.999)
		turn[i] = v
		img.set_pixel(x, y, Color(v, 0, 0))
		pairs.append(Vector2(v, i))
	pairs.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	order.resize(WorldCore.N)
	for k in WorldCore.N:
		order[k] = int(pairs[k].y)
	tex = ImageTexture.create_from_image(img)


static func start(from: int, to: int) -> void:
	build()
	old_part = from
	new_part = to
	fade = 0.0 if from >= 0 and from != to else 1.0


static func settle(p: int) -> void:
	old_part = p
	new_part = p
	fade = 1.0


static func part_at(i: int) -> int:
	if fade >= 1.0 or turn.size() != WorldCore.N or turn[i] < fade:
		return new_part
	return old_part
