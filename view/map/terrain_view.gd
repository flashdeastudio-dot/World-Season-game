@tool
class_name TerrainView
extends Node2D

const BAKE_SCALE := 2
const FADE := 6.0

@export_range(0.05, 2.0, 0.05) var bake_every := 0.3

var bake_vp: SubViewport
var bake_rect: ColorRect
var display: ColorRect
var bake_mat: ShaderMaterial
var display_mat: ShaderMaterial
var since_bake := 0.0
var bake_pending := true
var old_vp: SubViewport
var old_rect: ColorRect
var fade := 1.0
var part_now := -1
var step_time := 0.0


func setup(map_size: Vector2, noise_a: Texture2D, noise_b: Texture2D, noise_c: Texture2D) -> void:
	bake_vp = SubViewport.new()
	bake_vp.size = Vector2i(map_size) * BAKE_SCALE
	bake_vp.disable_3d = true
	bake_vp.transparent_bg = true
	bake_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(bake_vp)
	bake_rect = ColorRect.new()
	bake_rect.size = map_size * BAKE_SCALE
	bake_mat = ShaderMaterial.new()
	bake_mat.shader = preload("res://view/map/terrain.gdshader")
	bake_mat.set_shader_parameter("noise_a", noise_a)
	bake_mat.set_shader_parameter("noise_b", noise_b)
	bake_mat.set_shader_parameter("noise_c", noise_c)
	for s in 4:
		bake_mat.set_shader_parameter("people_%d" % s, Palette.PEOPLE[s])
	bake_rect.material = bake_mat
	bake_vp.add_child(bake_rect)

	display = ColorRect.new()
	display.size = map_size
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	display_mat = ShaderMaterial.new()
	display_mat.shader = preload("res://view/map/terrain_display.gdshader")
	display_mat.set_shader_parameter("baked", bake_vp.get_texture())
	display.material = display_mat
	add_child(display)


func set_data(tex: Texture2D) -> void:
	bake_mat.set_shader_parameter("data", tex)
	display_mat.set_shader_parameter("data", tex)
	request_bake()


func set_body(kind: String) -> void:
	var code: int = ["earth", "orbit", "moon", "mars"].find(kind)
	part_now = -1
	fade = 1.0
	SeasonTurn.settle(-1)
	display_mat.set_shader_parameter("fade", 1.0)
	bake_mat.set_shader_parameter("body", maxi(0, code))
	display_mat.set_shader_parameter("body", maxi(0, code))
	request_bake()


func set_part(p: int) -> void:
	SeasonTurn.start(part_now, p)
	display_mat.set_shader_parameter("turn", SeasonTurn.tex)
	if part_now >= 0 and p != part_now and display != null:
		_hold_old()
	part_now = p
	bake_mat.set_shader_parameter("part", p)
	display_mat.set_shader_parameter("part", p)
	request_bake()


func set_borders(on: bool) -> void:
	bake_mat.set_shader_parameter("borders", on)
	request_bake()


func _hold_old() -> void:
	if old_vp == null:
		old_vp = SubViewport.new()
		old_vp.size = bake_vp.size
		old_vp.disable_3d = true
		old_vp.transparent_bg = true
		add_child(old_vp)
		old_rect = ColorRect.new()
		old_rect.size = bake_rect.size
		old_vp.add_child(old_rect)
		display_mat.set_shader_parameter("baked_old", old_vp.get_texture())
	old_rect.material = bake_mat.duplicate()
	old_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	fade = 0.0
	display_mat.set_shader_parameter("fade", 0.0)


func request_bake() -> void:
	bake_pending = true


func _process(delta: float) -> void:
	since_bake += delta
	if fade < 1.0:
		step_time += delta
		if step_time >= FADE / SeasonTurn.STEPS:
			step_time = 0.0
			fade = minf(1.0, fade + 1.0 / SeasonTurn.STEPS)
			SeasonTurn.fade = fade
			display_mat.set_shader_parameter("fade", fade)
	if bake_pending and since_bake >= bake_every:
		bake_pending = false
		since_bake = 0.0
		bake_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
