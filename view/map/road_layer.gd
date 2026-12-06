@tool
class_name RoadLayer
extends RefCounted

const CELL := 10.0
const SUB := 5

var img: Image
var tex: ImageTexture
var sig := ""
var since := 99.0


func draw(ci: CanvasItem, w: World, delta: float) -> void:
	since += delta
	if since >= 1.0:
		since = 0.0
		var now := ""
		for p in w.peoples:
			now += "%d:%d:%s;" % [p.season, mini(2, p.era / 2), str(RoadNet.edges(w, p))]
		if now != sig:
			RoadNet.budget = 400
			sig = now
			_bake(w)
	if tex != null:
		ci.draw_texture_rect(tex, Rect2(Vector2.ZERO, Vector2(World.W, World.H) * CELL), false)


func _bake(w: World) -> void:
	img = Image.create(World.W * SUB, World.H * SUB, false, Image.FORMAT_RGBA8)
	var k := SUB / CELL
	for p in w.peoples:
		var road: Color = Palette.CITY_COMMON["road"][mini(2, p.era / 2)]
		for e: Array in RoadNet.edges(w, p):
			var pts := RoadNet.route(w, e[0], e[1])
			if pts.size() < 2:
				sig = ""
			for s in range(1, pts.size()):
				var n := maxi(1, int(pts[s - 1].distance_to(pts[s]) / 2.0))
				for t in n:
					var at := pts[s - 1].lerp(pts[s], float(t) / n)
					var cell := Vector2i((at / CELL).floor())
					if w.inside(cell.x, cell.y) and w.terrain[w.idx(cell.x, cell.y)] == WorldCore.WATER:
						continue
					var q := Vector2i((at * k).floor())
					for d: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
						var x := q.x + d.x
						var y := q.y + d.y
						if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
							img.set_pixel(x, y, road if d != Vector2i(1, 1) else road.darkened(0.3))
	tex = ImageTexture.create_from_image(img)
