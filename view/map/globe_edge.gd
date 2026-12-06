class_name GlobeEdge
extends ColorRect

var m: Node


func _init(main: Node) -> void:
	m = main
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://view/map/globe_edge.gdshader")
	material = mat
	visible = false


func _process(_delta: float) -> void:
	var on: bool = m.hud.level in ["earth", "mars"] and not m.hud.title.visible
	var z: float = m.cam.z()
	var lo: float = m.cam.zoom_min
	var k := clampf((lo * 1.3 - z) / (lo * 0.3), 0.0, 1.0) * 0.45 + clampf(LevelFly.stretch, 0.0, 1.0) * 0.55
	visible = on and k > 0.01
	if visible:
		(material as ShaderMaterial).set_shader_parameter("k", k)
		(material as ShaderMaterial).set_shader_parameter("size", size)
		(material as ShaderMaterial).set_shader_parameter("air", Vector3(0.95, 0.55, 0.32) if m.hud.level == "mars" else Vector3(0.45, 0.72, 1.0))
