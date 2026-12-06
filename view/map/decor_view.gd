@tool
class_name DecorView
extends Node2D

const CELL := 10
const PIX := 2.0
const KEYS := [
	"spring",
	"spring_b",
	"summer",
	"autumn",
	"autumn_b",
	"pine",
	"dead",
	"crystal",
	"m4",
	"m5",
	"m6",
	"m4s",
	"m5s",
	"m6s",
	"stump",
	"quarry",
	"stump_b",
	"burnt",
	"grass",
	"grass_w",
	"sapling",
	"sapling_w",
	"bare",
	"pine_g",
	"palm",
	"jungle",
	"cactus",
	"dune",
	"acacia",
	"shrub",
	"shrub_w",
	"reeds",
	"ice",
	"steppe",
	"rock_d"
]
const LOW := [27, 29, 30, 31, 32, 33, 34]
const DENSITY := [0, 0, 10, 55, 50, 12, 6, 14, 9, 14, 62, 30, 10, 0, 0, 0]
const SEASON_TREES := [[1, 0, 0], [0], [3, 3, 3, 4], [22]]
const FLORA := {
	Biomes.TAIGA: [[23], [5]],
	Biomes.TUNDRA: [[29], [30]],
	Biomes.GLACIER: [[32], [32]],
	Biomes.STEPPE: [[33], [19]],
	Biomes.DESERT: [[26, 27, 34], [26, 27, 34]],
	Biomes.SAVANNA: [[28, 33, 33], [28, 33, 33]],
	Biomes.JUNGLE: [[24, 25, 25], [24, 25, 25]],
	Biomes.SWAMP: [[0, 31, 31, 31], [22, 31, 31, 31]],
	Biomes.WASTE: [[6], [6]],
}
const ORIGIN := Vector2(14, 18)
const ROWS_PER_FRAME := 10

@export_range(0.2, 10.0, 0.1) var bake_every := 2.0

var world: World
var vp: SubViewport
var painter: Node2D
var sprite: Sprite2D
var pending := true
var since := 99.0
var kinds := PackedInt32Array()
var textures: Array[Texture2D] = []
var settled := -1
var part := 0
var part_row := -1
var turned := 0
var canvas: Image


func setup(map_size: Vector2) -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(map_size)
	vp.disable_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	painter = Node2D.new()
	painter.draw.connect(_paint)
	vp.add_child(painter)
	sprite = Sprite2D.new()
	sprite.centered = false
	sprite.texture = vp.get_texture()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)


func request() -> void:
	pending = true


func set_part(p: int) -> void:
	part = p
	turned = 0


func reset(p: int) -> void:
	part = p
	part_row = -1
	turned = World.N
	if world != null and kinds.size() == World.N:
		for i in World.N:
			kinds[i] = _kind(i % World.W, i / World.W)
	since = 99.0
	request()


func _process(delta: float) -> void:
	since += delta
	_turn()
	if part_row >= 0 and world != null and kinds.size() == World.N:
		for y in range(part_row, mini(World.H, part_row + ROWS_PER_FRAME)):
			for x in World.W:
				kinds[y * World.W + x] = _kind(x, y)
		part_row += ROWS_PER_FRAME
		if part_row >= World.H:
			part_row = -1
			request()
	if pending and since >= bake_every and world != null:
		pending = false
		since = 0.0
		painter.queue_redraw()
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func _turn() -> void:
	if world == null or kinds.size() != World.N or SeasonTurn.order.size() != World.N or turned >= World.N:
		return
	var limit := SeasonTurn.fade
	var moved := false
	while turned < World.N and (limit >= 1.0 or SeasonTurn.turn[SeasonTurn.order[turned]] < limit):
		var i := SeasonTurn.order[turned]
		kinds[i] = _kind(i % World.W, i / World.W)
		turned += 1
		moved = true
	if moved:
		pending = true
		since = bake_every


func refresh_cells(cells: PackedInt32Array) -> void:
	if world == null:
		return
	var total := 0
	for p in world.peoples:
		total += p.settlements.size()
	if kinds.size() != World.N:
		settled = total
		kinds.resize(World.N)
		for i in World.N:
			kinds[i] = _kind(i % World.W, i / World.W)
	else:
		for i in cells:
			kinds[i] = _kind(i % World.W, i / World.W)
		if total != settled:
			settled = total
			part_row = 0
	request()


func _paint() -> void:
	if world == null or kinds.size() != World.N:
		return
	if textures.is_empty():
		for key: String in KEYS:
			textures.append(_make_sprite(key))
	for i in World.N:
		var k := kinds[i]
		if k < 0:
			continue
		var x := i % World.W
		var y := i / World.W
		if k == 15:
			DecorCut.pit(self, x, y)
			continue
		var h := People.cell_hash(Vector2i(x, y))
		var base := Vector2(x * CELL + 3 + h % 4, y * CELL + 4 + (h >> 3) % 4)
		if (k >= 8 and k < 22) or LOW.has(k):
			base.y += 6
		painter.draw_texture(textures[k], base - ORIGIN)


func _kind(x: int, y: int) -> int:
	var i := y * World.W + x
	var h := People.cell_hash(Vector2i(x, y))
	var ter := world.terrain[i]
	var s := world.season[i]
	var b := Biomes.of(world, i)
	var p := SeasonTurn.part_at(i) if SeasonTurn.new_part >= 0 else part
	var snowy := (p == Calendar.WINTER and not Biomes.hot(b)) or b == Biomes.GLACIER
	if world.cut.size() == World.N and world.cut[i] != 0:
		return _cut_kind(world.cut[i], h, snowy)
	if ter == World.MOUNTAIN:
		return 8 + h % 3 + (3 if snowy or Biomes.cold(b) or world.height[i] > 0.82 else 0) if (x + y * 3) % 3 == 0 else -1
	if ter != World.LAND or world.settle_grid[i] != -1 or _near_city(x, y):
		return -1
	if s == World.VOID:
		return 6 if h % 100 < 14 else (7 if h % 100 < 19 else -1)
	var dense: bool = h % 100 < DENSITY[b] or (b == Biomes.DESERT and h % 100 < 30 and Biomes.oasis(world, i))
	return _flora(b, (h >> 5) % 12, snowy, i, p) if dense else -1


func _flora(b: int, h2: int, snowy: bool, i: int, p: int) -> int:
	if b == Biomes.DESERT and Biomes.oasis(world, i):
		return 24
	var opts: Array = SEASON_TREES[p] if b == Biomes.FOREST or b == Biomes.PLAINS else FLORA.get(b, [[-1], [-1]])[1 if snowy else 0]
	return opts[h2 % opts.size()]


func _cut_kind(stage: int, h: int, winter: bool) -> int:
	match stage:
		Timber.QUARRY:
			return 15
		Fires.BURNT:
			return 17
		Timber.GRASS:
			return 19 if winter else 18
		Timber.SAPLING:
			return 21 if winter else 20
	return 16 if h % 3 == 0 else 14


func _make_sprite(key: String) -> Texture2D:
	canvas = Image.create(28, 26, false, Image.FORMAT_RGBA8)
	var o := ORIGIN
	match key:
		"spring", "spring_b":
			_round_tree(o, Palette.TREE["spring"], key == "spring_b")
		"summer":
			_round_tree(o, Palette.TREE["summer"], false)
		"autumn", "autumn_b":
			_round_tree(o, Palette.TREE["autumn"], key == "autumn_b")
		"pine":
			_pine(o)
		"dead":
			_dead_tree(o)
		"crystal":
			_crystal(o)
		"stump", "stump_b", "burnt":
			DecorCut.stump(self, o, key)
		"quarry":
			pass
		"grass", "grass_w":
			DecorCut.grass(self, o, key == "grass_w")
		"sapling", "sapling_w":
			DecorCut.sapling(self, o, key == "sapling_w")
		_:
			if not DecorFlora.draw(self, o, key):
				_mountain(o + Vector2(0, 0), int(key.substr(1, 1)), key.ends_with("s"))
	return ImageTexture.create_from_image(canvas)


func _near_city(x: int, y: int) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var nx := x + dx
			var ny := y + dy
			if nx >= 0 and ny >= 0 and nx < World.W and ny < World.H and world.settle_grid[ny * World.W + nx] != -1:
				return true
	return false


func _px(p: Vector2, r: Rect2, col: Color) -> void:
	var rect := Rect2i(int(floorf(p.x + r.position.x * PIX)), int(floorf(p.y + r.position.y * PIX)), int(r.size.x * PIX), int(r.size.y * PIX))
	canvas.fill_rect(rect.intersection(Rect2i(Vector2i.ZERO, canvas.get_size())), col)


func _round_tree(p: Vector2, pal: Array, blossom: bool) -> void:
	var dark: Color = pal[0]
	var mid: Color = pal[1]
	var light: Color = pal[2] if blossom else pal[1].lightened(0.25)
	_px(p, Rect2(-0.5, 1, 1, 3), Color("4a3322"))
	_px(p, Rect2(-2.5, -2, 5, 3), mid)
	_px(p, Rect2(-1.5, -3, 3, 1), mid)
	_px(p, Rect2(-2.5, 0, 5, 1), dark)
	_px(p, Rect2(-1.5, -3, 2, 1), light)
	_px(p, Rect2(-2.5, -2, 1, 1), light)
	if blossom:
		_px(p, Rect2(0.5, -1, 1, 1), pal[3])
		_px(p, Rect2(-1.5, 0, 1, 1), pal[3])


func _pine(p: Vector2) -> void:
	var pal: Array = Palette.TREE["winter"]
	_px(p, Rect2(-0.5, 2, 1, 2), Color("3b2a20"))
	_px(p, Rect2(-3.5, 1, 7, 1), pal[0])
	_px(p, Rect2(-2.5, -1, 5, 2), pal[1])
	_px(p, Rect2(-1.5, -3, 3, 2), pal[0])
	_px(p, Rect2(-0.5, -4, 1, 1), pal[2])
	_px(p, Rect2(-2.5, -1, 2, 1), pal[2])
	_px(p, Rect2(-3.5, 1, 2, 1), pal[3])
	_px(p, Rect2(-1.5, -3, 1, 1), pal[2])


func _mountain(p: Vector2, h: int, snow: bool) -> void:
	for r in h:
		_px(p, Rect2(-r - 0.5, -h + r, r + 1, 1), Palette.ROCK[2 if r < h - 1 else 1])
		_px(p, Rect2(0.5, -h + r, r, 1), Palette.ROCK[0])
	if snow:
		_px(p, Rect2(-1.5, -h + 1, 3, 1), Palette.ROCK[3])
		_px(p, Rect2(-0.5, -h, 1, 1), Palette.ROCK[3])
		_px(p, Rect2(-2.5, -h + 2, 2, 1), Palette.ROCK[3])


func _dead_tree(p: Vector2) -> void:
	var pal: Array = Palette.TREE["void"]
	_px(p, Rect2(-0.5, -3, 1, 6), pal[0])
	_px(p, Rect2(-2.5, -2, 2, 1), pal[0])
	_px(p, Rect2(0.5, -1, 2, 1), pal[0])
	_px(p, Rect2(-2.5, -3, 1, 1), pal[1])


func _crystal(p: Vector2) -> void:
	var pal: Array = Palette.TREE["void"]
	_px(p, Rect2(-0.5, -3, 1, 5), pal[2])
	_px(p, Rect2(-1.5, -1, 3, 2), pal[1])
	_px(p, Rect2(-0.5, -2, 1, 1), Color(1, 1, 1, 0.8))
