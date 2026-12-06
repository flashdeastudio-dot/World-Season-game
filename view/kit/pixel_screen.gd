@tool
class_name PixelScreen
extends RefCounted


static func make(owner: Control, low: Vector2i, scene: Node) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = low
	vp.disable_3d = true
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	owner.add_child(vp)
	vp.add_child(scene)
	var screen := TextureRect.new()
	screen.texture = vp.get_texture()
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen.stretch_mode = TextureRect.STRETCH_SCALE
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	owner.add_child(screen)
	owner.visibility_changed.connect(func() -> void: vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if owner.visible else SubViewport.UPDATE_DISABLED)
	return vp


static func side_list(owner: PanelContainer, accent: Color, width: float) -> VBoxContainer:
	owner.add_theme_stylebox_override("panel", UiKit.PaperBox.new(10.0, accent))
	owner.position = Vector2(1004, 70)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(width + 12, 356)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	owner.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 5)
	scroll.add_child(list)
	return list
