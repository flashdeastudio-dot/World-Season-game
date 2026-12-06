class_name Colorblind
extends CanvasLayer

const MODES := ["Обычное зрение", "Протанопия", "Дейтеранопия", "Тританопия"]

var rect: ColorRect
var mat: ShaderMaterial


func _init() -> void:
	layer = 120
	add_to_group("colorblind")
	rect = ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat = ShaderMaterial.new()
	mat.shader = preload("res://view/kit/colorblind.gdshader")
	rect.material = mat
	add_child(rect)
	apply()


func apply() -> void:
	var mode := int(GfxLevel.value("colorblind"))
	rect.visible = mode > 0
	mat.set_shader_parameter("mode", mode)
