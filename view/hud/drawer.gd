@tool
class_name Drawer
extends Control

signal tab_changed(tab: String)

const WIDE := 400.0
const TABS := {
	"army": ["army", "Армии", "A"],
	"diplomacy": ["handshake", "Дипломатия", "D"],
	"rivalry": ["laurel", "Соперники", "C"],
	"council": ["council", "Совет", "N"],
	"goals": ["goal", "Цели эпохи", "G"],
	"victory": ["trophy", "Пути к победе", "V"],
	"chronicle": ["chart", "Летопись", "L"],
	"annals": ["scroll", "Книга", "B"],
	"saga": ["book", "Сага", "S"],
}
const GROUPS := {
	"army": ["army", "Армии", "Армии: где войска и что они делают (A)", ["army"]],
	"world": ["handshake", "Соседи", "Соседи: дипломатия, соперники и совет народов (D)", ["diplomacy", "rivalry", "council"]],
	"goals": ["goal", "Цели", "Цели эпохи и пути к победе (G)", ["goals", "victory"]],
	"story": ["book", "История", "Летопись, книга и сага народа (L)", ["chronicle", "annals", "saga"]],
}

var world: World
var tab := ""
var pages := {}
var buttons := {}
var last := {}
var scroll: ScrollContainer
var title: Label


static func group_of(id: String) -> String:
	for g: String in GROUPS:
		if id in GROUPS[g][3]:
			return g
	return ""


func _init() -> void:
	position = Vector2(124, 56)
	size = Vector2(WIDE, 540)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	var head := HBoxContainer.new()
	head.position = Vector2(10, 10)
	head.add_theme_constant_override("separation", 6)
	add_child(head)
	for id: String in TABS:
		var def: Array = TABS[id]
		var b := HudWidgets.NavButton.new(def[0], def[1], "%s (%s)" % [def[1], def[2]], 0.0, 32.0)
		b.pressed.connect(func() -> void: toggle(id))
		head.add_child(b)
		buttons[id] = b
	var close := UiKit.IconButton.new("minus", "Скрыть панель (Esc)", 32.0)
	close.pressed.connect(func() -> void: toggle(tab))
	head.add_child(close)
	title = UiKit.label("", 17, Palette.INK, true, WIDE - 24)
	title.position = Vector2(12, 52)
	add_child(title)
	scroll = ScrollContainer.new()
	scroll.position = Vector2(8, 82)
	scroll.size = Vector2(WIDE - 16, size.y - 90)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var box := VBoxContainer.new()
	scroll.add_child(box)


func add_page(id: String, page: Control) -> void:
	pages[id] = page
	page.visible = false
	scroll.get_child(0).add_child(page)


func open_group(g: String) -> void:
	if visible and group_of(tab) == g:
		toggle(tab)
		return
	var list: Array = GROUPS[g][3]
	var pick: String = last.get(g, list[0])
	if world != null and not Tutorial.unlocked(world, pick):
		pick = list[0]
	toggle(pick)


func toggle(id: String) -> void:
	var show := id != "" and not (visible and tab == id)
	tab = id if show else ""
	visible = show
	var g := group_of(id)
	if show:
		last[g] = id
	for k: String in pages:
		pages[k].visible = show and k == id
		buttons[k].set_lit(show and k == id)
		buttons[k].visible = show and group_of(k) == g and (world == null or Tutorial.unlocked(world, k))
	if show:
		title.text = TABS[id][1]
		scroll.scroll_vertical = 0
		refresh(true)
	tab_changed.emit(tab)


func refresh(force: bool) -> void:
	if not visible or not pages.has(tab):
		return
	var page: Control = pages[tab]
	page.set("world", world)
	if force and "signature" in page:
		page.set("signature", "")
	if page.has_method("refresh"):
		page.call("refresh")
	page.queue_redraw()


func _draw() -> void:
	HudWidgets.panel(self, Rect2(Vector2.ZERO, size), Palette.GOLD)
	draw_line(Vector2(10, 78), Vector2(size.x - 10, 78), Palette.RULE, 1.0)
