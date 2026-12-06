class_name Lang
extends Node

const LOWER := "абвгдеёжзийклмнопрстуфхцчшщъыьэюя"
const LATIN := [
	"a",
	"b",
	"v",
	"g",
	"d",
	"e",
	"yo",
	"zh",
	"z",
	"i",
	"y",
	"k",
	"l",
	"m",
	"n",
	"o",
	"p",
	"r",
	"s",
	"t",
	"u",
	"f",
	"kh",
	"ts",
	"ch",
	"sh",
	"shch",
	"",
	"y",
	"",
	"e",
	"yu",
	"ya"
]

static var table := {}
static var patterns: Array = []
static var cache := {}
static var upper := {}

var was := ""


static func on() -> bool:
	return String(GfxLevel.value("lang")) == "en"


static func load_table() -> void:
	if not table.is_empty():
		return
	var dir := DirAccess.open("res://lang")
	if dir == null:
		return
	for name in dir.get_files():
		if name.begins_with("en") and name.ends_with(".txt"):
			_read("res://lang/" + name)
	patterns.sort_custom(func(a: Array, b: Array) -> bool: return int(a[2]) > int(b[2]))


static func _read(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return
	var fmt := RegEx.new()
	fmt.compile("%[-+0-9.]*[sdf]")
	while not f.eof_reached():
		var line := f.get_line()
		var cut := line.find(" => ")
		if cut <= 0:
			continue
		var ru := line.substr(0, cut)
		var en := line.substr(cut + 4)
		if not ru.contains("%"):
			table[ru] = en
			continue
		var body := ru.replace("%%", "\u0001")
		for ch in ["\\", ".", "(", ")", "+", "?", "*", "[", "]", "^", "$", "|", "{", "}"]:
			body = body.replace(ch, "\\" + ch)
		body = body.replace("%\\+d", "([-+]?\\d+)").replace("%d", "(-?\\d+)").replace("%s", "(.+?)")
		body = fmt.sub(body.replace("%\\.", "%."), "(-?[\\d.]+)", true)
		body = body.replace("\u0001", "%")
		var rx := RegEx.new()
		if rx.compile("^" + body + "$") == OK:
			patterns.append([rx, en, fmt.sub(ru, "", true).length()])


static func t(text: String) -> String:
	if Phone.on and text != "":
		text = Phone.keyless(text)
	if text == "" or not on():
		return text
	load_table()
	if cache.has(text):
		return cache[text]
	var out := _find(text)
	if cache.size() > 6000:
		cache.clear()
	cache[text] = out
	return out


static func _find(text: String) -> String:
	if table.has(text):
		return table[text]
	if text == text.to_upper() and t_upper(text) != text:
		return t_upper(text)
	for p: Array in patterns:
		var m: RegExMatch = (p[0] as RegEx).search(text)
		if m == null:
			continue
		var out: String = p[1]
		for k in range(1, m.get_group_count() + 1):
			out = out.replace("{%d}" % k, t(m.get_string(k)))
		return out
	return translit(text) if not text.contains(" ") else text


static func translit(text: String) -> String:
	var out := ""
	for ch in text:
		var low := ch.to_lower()
		var k := LOWER.find(low)
		if k < 0:
			out += ch
			continue
		var lat: String = LATIN[k]
		out += lat.capitalize() if ch != low and lat != "" else lat
	return out


static func t_upper(text: String) -> String:
	if not on():
		return text
	load_table()
	if upper.is_empty():
		for ru: String in table:
			upper[ru.to_upper()] = String(table[ru]).to_upper()
	if upper.has(text):
		return upper[text]
	return translit(text).to_upper() if not text.contains(" ") else text


static func apply() -> void:
	LangSource.install()
	cache.clear()
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		tree.root.propagate_notification(Node.NOTIFICATION_TRANSLATION_CHANGED)
		_redraw(tree.root)


func _ready() -> void:
	LangSource.install()
	was = _state()
	apply()


func _exit_tree() -> void:
	LangSource.remove()


static func _state() -> String:
	return "%s %s" % [on(), Phone.on]


func _process(_delta: float) -> void:
	var now := _state()
	if now != was:
		was = now
		apply()


static func _redraw(n: Node) -> void:
	if n is CanvasItem:
		(n as CanvasItem).queue_redraw()
	for c in n.get_children():
		_redraw(c)
