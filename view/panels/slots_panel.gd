class_name SlotsPanel
extends CenterContainer

var list: VBoxContainer
var heading: Label


func _init() -> void:
	var vb := UiKit.modal(self, 460.0, "")
	heading = UiKit.label("", 22, Palette.INK, true, 460.0)
	vb.add_child(heading)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	vb.add_child(list)
	var back := HudOverlay.TextButton.new("Назад", false)
	back.custom_minimum_size = Vector2(460, 36)
	back.pressed.connect(func() -> void: visible = false)
	vb.add_child(back)


func open(saving: bool) -> void:
	heading.text = "Сохранить в слот" if saving else "Загрузить игру"
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	var slots: Array = [0, 1, 2, 3]
	if not saving:
		slots.append(Global.AUTO)
		slots.append(Global.AUTO_OLD)
	for k: int in slots:
		var name := (
			"Основной слот" if k == 0 else ("Автосохранение" if k == Global.AUTO else ("Прошлое автосохранение" if k == Global.AUTO_OLD else "Слот %d" % k))
		)
		var b := HudOverlay.TextButton.new("%s: %s" % [name, Global.slot_note(k)], k == Global.slot)
		b.custom_minimum_size = Vector2(460, 40)
		b.disabled = not saving and not Global.has_save(k)
		b.pressed.connect(_pick.bind(k, saving))
		list.add_child(b)
	visible = true


func _pick(k: int, saving: bool) -> void:
	Global.slot = k
	visible = false
	if saving:
		Signals.save_requested.emit()
	else:
		Signals.load_requested.emit()
