extends SceneTree

const GRID := 48
const OUT := "res://build/icons"
const SKY := Color("141a33")
const SKY_DOT := Color("2a3463")
const DEEP := Color("1d4f8f")
const SHALLOW := Color("3f86c9")
const SAND := Color("e8d49a")
const GRASS := Color("4f9a3a")
const FOREST := Color("2f6f2a")
const RIM := Color("ffd25e")
const INK := Color(0.06, 0.05, 0.10)


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var back := _back()
	var globe := _globe()
	var full := back.duplicate()
	full.blend_rect(globe, Rect2i(0, 0, GRID, GRID), Vector2i.ZERO)
	_save(back, 9, "background_432.png")
	_save(globe, 9, "foreground_432.png")
	_save(full, 4, "main_192.png")
	_save(full, 11, "play_store_512.png")
	_ico(full)
	quit()


func _ico(img: Image) -> void:
	var sizes := [16, 32, 48, 64, 128, 256]
	var pngs: Array[PackedByteArray] = []
	for side: int in sizes:
		var big: Image = img.duplicate()
		big.resize(side, side, Image.INTERPOLATE_NEAREST if side >= GRID else Image.INTERPOLATE_BILINEAR)
		pngs.append(big.save_png_to_buffer())
	var f := FileAccess.open(ProjectSettings.globalize_path(OUT.path_join("windows.ico")), FileAccess.WRITE)
	for v: int in [0, 1, sizes.size()]:
		f.store_16(v)
	var at := 6 + 16 * sizes.size()
	for k in sizes.size():
		var side: int = sizes[k] % 256
		for v: int in [side, side, 0, 0]:
			f.store_8(v)
		f.store_16(1)
		f.store_16(32)
		f.store_32(pngs[k].size())
		f.store_32(at)
		at += pngs[k].size()
	for png in pngs:
		f.store_buffer(png)
	f.close()
	print("ICON windows.ico")


func _save(img: Image, scale: int, name: String) -> void:
	var big := img.duplicate()
	big.resize(GRID * scale, GRID * scale, Image.INTERPOLATE_NEAREST)
	if name == "play_store_512.png":
		big.resize(512, 512, Image.INTERPOLATE_NEAREST)
	big.save_png(ProjectSettings.globalize_path(OUT.path_join(name)))
	print("ICON ", name)


func _back() -> Image:
	var img := Image.create(GRID, GRID, false, Image.FORMAT_RGBA8)
	img.fill(SKY)
	var r := RandomNumberGenerator.new()
	r.seed = 11
	for k in 26:
		img.set_pixel(r.randi_range(0, GRID - 1), r.randi_range(0, GRID - 1), SKY_DOT)
	return img


func _globe() -> Image:
	var img := Image.create(GRID, GRID, false, Image.FORMAT_RGBA8)
	var n := FastNoiseLite.new()
	n.seed = 7
	n.frequency = 0.09
	var c := Vector2(GRID, GRID) * 0.5
	var rad := 15.0
	for y in GRID:
		for x in GRID:
			var d := (Vector2(x, y) + Vector2(0.5, 0.5)).distance_to(c)
			if d > rad + 2.0:
				continue
			if d > rad + 1.0:
				img.set_pixel(x, y, INK)
				continue
			if d > rad:
				img.set_pixel(x, y, RIM)
				continue
			img.set_pixel(x, y, _ground(n.get_noise_2d(x, y), d / rad, Vector2(x, y) - c))
	return img


func _ground(h: float, edge: float, q: Vector2) -> Color:
	var col := DEEP
	if h > 0.18:
		col = FOREST if h > 0.38 else GRASS
	elif h > 0.12:
		col = SAND
	elif h > -0.05:
		col = SHALLOW
	var shade := clampf((q.x + q.y) / 30.0, -1.0, 1.0)
	col = col.darkened(maxf(0.0, shade) * 0.35 + edge * edge * 0.15)
	if shade < -0.55 and edge > 0.55 and edge < 0.8:
		col = col.lightened(0.25)
	return col
