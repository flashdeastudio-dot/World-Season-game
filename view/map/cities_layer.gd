@tool
class_name CitiesLayer
extends Node2D

const CELL := 10.0
const ART_SCALE := 0.8
const BUILDS_PER_FRAME := 2

@export_range(0.02, 1.0, 0.01) var redraw_every := 0.12

var name_zoom := 1.0
var plain := false
var world: World
var dirty := true
var since := 0.0
var last_view := Rect2()
var cache := {}
var emblems := {}
var smog := SmogView.new()
var roads := RoadLayer.new()
var last_tick := 0
var time := 0.0
var animated := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func mark_dirty() -> void:
	dirty = true


func _process(delta: float) -> void:
	since += delta
	time += delta
	var view := _view_rect()
	if not view.is_equal_approx(last_view):
		last_view = view
		dirty = true
	if (dirty or _burning()) and since >= redraw_every:
		dirty = false
		since = 0.0
		queue_redraw()


func _burning() -> bool:
	return animated or ScarMap.dirty


func _view_rect() -> Rect2:
	var inv := get_canvas_transform().affine_inverse()
	return (inv * get_viewport_rect()).grow(80.0)


static func rnd(state: int) -> int:
	return (state * 1103515245 + 12345) & 0x7fffffff


func _draw() -> void:
	if world == null:
		return
	var view := _view_rect()
	name_zoom = get_canvas_transform().get_scale().x * CameraRig.pixel
	var now := Time.get_ticks_msec()
	smog.ground(self, world, (now - last_tick) / 1000.0)
	ScarMap.draw(self, world, (now - last_tick) / 1000.0)
	roads.draw(self, world, (now - last_tick) / 1000.0)
	last_tick = now
	RoadNet.budget = 8
	var budget := BUILDS_PER_FRAME
	var alive := {}
	animated = false
	for p in world.peoples:
		var cap := p.capital_index()
		for k in p.settlements.size():
			var st: Settlement = p.settlements[k]
			var pos: Vector2i = st.pos
			alive[pos] = true
			var c := (Vector2(pos) + Vector2(0.5, 0.5)) * CELL
			if not view.has_point(c):
				continue
			var sig := CityArt.signature(p, st, k == cap, world)
			var entry: Dictionary = cache.get(pos, {})
			if entry.get("sig", "") != sig and (budget > 0 or entry.is_empty()):
				budget -= 1
				entry = {"sig": sig, "tex": ImageTexture.create_from_image(CityArt.render(p, st, k == cap, world))}
				cache[pos] = entry
			if not entry.is_empty():
				_city(entry["tex"], c, st, p)
	for pos: Vector2i in cache.keys():
		if not alive.has(pos):
			cache.erase(pos)
	for d in [] if plain else world.deposits:
		var at := (Vector2(d["pos"]) + Vector2(0.5, 0.5)) * CELL
		if view.has_point(at):
			CityExtra.deposit(self, at, d["kind"], Deposits.owner_of(world, d))


func _name(at: Vector2, st: Settlement, p: People) -> void:
	var text := CityNames.of(st, p.season).to_upper()
	var s := get_canvas_transform().get_scale().x
	var tex := CityLabel.texture(text, Palette.PEOPLE[p.season].lightened(0.45), CityFocus.of(st))
	var w := PixelFont.width(text, 1)
	var px := Vector2((at * s).round()) - Vector2(floorf(w * 0.5) + CityLabel.LEFT, 1)
	draw_texture_rect(tex, Rect2(px / s, Vector2(tex.get_size()) / s), false)


func _city(tex: Texture2D, c: Vector2, st: Settlement, p: People) -> void:
	var sz := Vector2(tex.get_size()) * ART_SCALE
	var origin := c - Vector2(sz.x * 0.5, sz.y * 0.56)
	draw_texture_rect(tex, Rect2(origin, sz), false)
	if name_zoom >= 1.5 and not plain:
		_name(c + Vector2(0, sz.y * 0.47), st, p)
	var dome := sz * Vector2(0.55, 0.5)
	if st.dmg > 0.15 or Buildings.level_of(st, "qshield") > 0 or Buildings.level_of(st, "shield") > 0 or world.body != "earth":
		animated = true
	if world.body != "earth":
		var glass := Color(0.75, 0.9, 1.0) if world.body != "orbit" else Color(0.6, 0.8, 1.0)
		ShieldArt.dome(self, c + Vector2(0, dome.y * 0.25), dome * 1.1, [glass, time, 1.0, People.cell_hash(st.pos)])
	if Buildings.level_of(st, "qshield") > 0:
		ShieldArt.dome(self, c + Vector2(0, dome.y * 0.25), dome, [Palette.SPACE["crystal"], time, st.qs, People.cell_hash(st.pos)])
	elif Buildings.level_of(st, "shield") > 0:
		ShieldArt.dome(self, c + Vector2(0, dome.y * 0.25), dome, [Palette.SPACE["lab"], time, 1.0, People.cell_hash(st.pos)])
	var dmg := st.dmg
	if dmg > 0.15:
		for k in roundi(dmg * 6.0):
			var h := rnd(People.cell_hash(st.pos) + k * 31)
			var at := c + Vector2((h % 100) / 100.0 - 0.5, ((h >> 8) % 100) / 100.0 - 0.6) * sz * 0.7
			var flick := 0.6 + 0.4 * sin(time * 9.0 + k)
			draw_rect(Rect2(at.floor(), Vector2(1.6, 1.6)), Color(Palette.CITY_COMMON["ember"], flick))
			draw_rect(Rect2((at + Vector2(0, -3.0 - fmod(time * 3.0 + k, 4.0))).floor(), Vector2(2, 2)), Color(Palette.CITY_COMMON["smoke"], 0.5))
	if plain:
		return
	var pos: Vector2i = st.pos
	var capital := p.capital_index() >= 0 and p.settlements[p.capital_index()] == st
	var mark := p.season * 2 + int(capital)
	if not emblems.has(pos) or emblems[pos][0] != mark:
		emblems[pos] = [mark, ImageTexture.create_from_image(EmblemArt.make(p.season, People.cell_hash(pos), capital))]
	var flag: ImageTexture = emblems[pos][1]
	var fa := origin + Vector2(0, -6)
	var size := Vector2(EmblemArt.W, EmblemArt.H) * 0.7
	var mid := fa.x + floorf(size.x * 0.5)
	draw_rect(Rect2(Vector2(mid - 0.5, fa.y - 2), Vector2(1.5, size.y + 8)), Palette.ART["bark"])
	draw_rect(Rect2(Vector2(mid - 0.5, fa.y - 2), Vector2(0.6, size.y + 8)), Palette.ART["wood_light"])
	draw_rect(Rect2(Vector2(mid - 1.5, fa.y - 3.5), Vector2(3, 2)), Palette.GOLD if capital else Palette.SPACE["steel"][2])
	draw_rect(Rect2(Vector2(mid - 2, fa.y + size.y + 5), Vector2(4.5, 1.5)), Palette.CITY_COMMON["stone"])
	draw_texture_rect(flag, Rect2(fa + Vector2(1, 1.5), size), false, Color(0, 0, 0, 0.3))
	draw_texture_rect(flag, Rect2(fa, size), false)
	if capital:
		var cr := Vector2(mid - 4.0, fa.y - 6.0)
		draw_rect(Rect2(cr + Vector2(-0.5, 1.5), Vector2(9, 3)), Palette.OUTLINE)
		draw_rect(Rect2(cr + Vector2(0, 2), Vector2(8, 2)), Palette.GOLD)
		for k in 3:
			draw_rect(Rect2(cr + Vector2(k * 3.5, 0), Vector2(1, 2)), Palette.GOLD)
		draw_rect(Rect2(cr + Vector2(3.5, 2.5), Vector2(1, 1)), Palette.DANGER)
