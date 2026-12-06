@tool
class_name PlanetArt
extends RefCounted

const LOOKS := {
	"ocean": [Color("1d4f8f"), Color("2f6fb8"), Color("4f9a5a"), Color("7fbf6a"), Color("8fd0ff")],
	"garden": [Color("2f7fbf"), Color("3f8f4a"), Color("5fbf5a"), Color("9fd86a"), Color("bfeaff")],
	"desert": [Color("9a5a2a"), Color("c8843a"), Color("e0a860"), Color("f0d090"), Color("ffe0b0")],
	"ice": [Color("7f9fbf"), Color("a8c8e8"), Color("d0e8ff"), Color("ffffff"), Color("dff4ff")],
	"gas": [Color("8a4a2a"), Color("c87a4a"), Color("e8b07a"), Color("f8e0b0"), Color("ffd8a0")],
	"toxic": [Color("4a5a1a"), Color("7a8a2a"), Color("a8b83a"), Color("d8e070"), Color("e8f0a0")],
	"rocky": [Color("4a4040"), Color("6a5a52"), Color("8a7a6a"), Color("a89888"), Color("c8c0b0")],
}
const CLOUDY := ["ocean", "garden", "toxic"]

static var _noise: FastNoiseLite
static var _cloud: FastNoiseLite
static var _spheres := {}


static func _setup() -> void:
	if _noise != null:
		return
	_noise = FastNoiseLite.new()
	_noise.seed = 5
	_noise.frequency = 1.6
	_noise.fractal_octaves = 3
	_cloud = FastNoiseLite.new()
	_cloud.seed = 9
	_cloud.frequency = 2.4


static func _sphere(size: int) -> Array:
	if _spheres.has(size):
		return _spheres[size]
	var r := size * 0.5
	var at := PackedVector2Array()
	var normals := PackedVector3Array()
	for y in size:
		for x in size:
			var dx := (x + 0.5 - r) / r
			var dy := (y + 0.5 - r) / r
			var d2 := dx * dx + dy * dy
			if d2 <= 1.0:
				at.append(Vector2(x, y))
				normals.append(Vector3(dx, dy, sqrt(1.0 - d2)))
	_spheres[size] = [at, normals]
	return _spheres[size]


static func render(img: Image, kind: String, seed: int, rot: float, light: Vector2, colony: Color) -> void:
	_setup()
	var size := img.get_width()
	var cols: Array = LOOKS.get(kind, LOOKS["rocky"])
	var sun := Vector3(light.x, light.y, 0.55).normalized()
	var cs := cos(rot)
	var sn := sin(rot)
	img.fill(Color(0, 0, 0, 0))
	var sphere := _sphere(size)
	var at: PackedVector2Array = sphere[0]
	var normals: PackedVector3Array = sphere[1]
	for i in at.size():
		var x := int(at[i].x)
		var y := int(at[i].y)
		var nv := normals[i]
		var d2 := 1.0 - nv.z * nv.z
		var px := nv.x * cs + nv.z * sn
		var pz := -nv.x * sn + nv.z * cs
		var c := _surface(kind, cols, px, nv.y, pz, seed, rot)
		var lit := nv.dot(sun)
		if lit < 0.0:
			c = c.darkened(0.55 + 0.3 * clampf(-lit * 3.0, 0.0, 1.0))
			if colony.a > 0.0 and kind != "gas" and (x * 7 + y * 13 + seed) % 11 == 0 and _noise.get_noise_3d(px * 3.0, nv.y * 3.0, pz * 3.0) > 0.0:
				c = Palette.CITY_COMMON["lit"]
		elif lit < 0.18 and EventArt.dith(x, y) > lit / 0.18:
			c = c.darkened(0.35)
		else:
			c = c.lightened(clampf((lit - 0.7) * 0.5, 0.0, 0.25))
		if d2 > 0.8 and kind != "rocky":
			c = c.lerp(cols[4], (d2 - 0.8) * 2.0 * clampf(lit + 0.3, 0.0, 1.0))
		img.set_pixel(x, y, c)


static func _surface(kind: String, cols: Array, px: float, py: float, pz: float, seed: int, rot: float) -> Color:
	var n := _noise.get_noise_3d(px + seed * 3.1, py, pz)
	var c: Color
	match kind:
		"gas":
			var band := sin(py * 9.0 + n * 2.2) * 0.5 + 0.5
			c = cols[clampi(int(band * 4.0), 0, 3)]
			var storm := Vector2(px - 0.3, (py - 0.25) * 1.8).length()
			if storm < 0.18 and pz > 0.0:
				c = Palette.DANGER.darkened(0.2)
		"ocean", "garden":
			var land := 0.05 if kind == "ocean" else -0.15
			c = cols[0] if n < land - 0.15 else (cols[1] if n < land else (cols[2] if n < land + 0.2 else cols[3]))
			if absf(py) > 0.82:
				c = Color.WHITE
		"ice":
			c = cols[clampi(int((n * 0.5 + 0.5) * 4.0), 0, 3)]
			if absf(n) < 0.03:
				c = cols[0]
		"rocky":
			c = cols[clampi(int((n * 0.5 + 0.5) * 4.0), 0, 3)]
			if n > 0.35:
				c = cols[0]
		_:
			c = cols[clampi(int((n * 0.5 + 0.5) * 4.5), 0, 3)]
	if CLOUDY.has(kind):
		var ca := cos(rot * 0.4)
		var sa := sin(rot * 0.4)
		var cl := _cloud.get_noise_3d(px * ca - pz * sa + seed, py * 1.6, px * sa + pz * ca)
		if cl > 0.25:
			c = c.lerp(Color.WHITE if kind != "toxic" else cols[4], 0.75)
	return c


static func star(img: Image, base: Color, t: float) -> void:
	_setup()
	var size := img.get_width()
	img.fill(Color(0, 0, 0, 0))
	var sphere := _sphere(size)
	var at: PackedVector2Array = sphere[0]
	var normals: PackedVector3Array = sphere[1]
	for i in at.size():
		var nv := normals[i]
		var d2 := 1.0 - nv.z * nv.z
		var n := _noise.get_noise_3d(nv.x * 1.5 + t * 0.15, nv.y * 1.5, nv.z * 1.5 - t * 0.1)
		var c := base.lightened(0.25 + n * 0.3)
		if n < -0.25:
			c = base.darkened(0.25)
		c = c.lerp(base.darkened(0.2), d2 * 0.6)
		if d2 < 0.12:
			c = c.lightened(0.3)
		img.set_pixel(int(at[i].x), int(at[i].y), c)
