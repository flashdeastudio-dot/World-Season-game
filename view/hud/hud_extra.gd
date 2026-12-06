class_name HudExtra
extends RefCounted

var book: AnnalsBook
var goals: GoalsPanel
var council: CouncilPanel
var annals: AnnalsPanel
var alerts: Alerts
var daily_at := 0.0


static func build(h: Hud) -> HudExtra:
	var x := HudExtra.new()
	x.goals = GoalsPanel.new()
	x.council = CouncilPanel.new()
	x.annals = AnnalsPanel.new()
	h.drawer.add_page("goals", x.goals)
	h.drawer.add_page("council", x.council)
	h.drawer.add_page("annals", x.annals)
	x.alerts = Alerts.new()
	h.root_ui.add_child(x.alerts)
	h.earth_only.append(x.alerts)
	x.alerts.jump.connect(func(cell: Vector2) -> void: h.focus.emit(cell))
	x.book = AnnalsBook.new()
	h.root_ui.add_child(x.book)
	x.annals.open_book.connect(func() -> void: x.toggle_book(h))
	return x


func toggle_book(h: Hud) -> void:
	if book.visible:
		book.close()
	elif h.world != null:
		book.open(h.world)


func refresh(h: Hud) -> void:
	alerts.world = h.world
	alerts.visible = not h.drawer.visible and Levels.on_map(h.level) and not h.ui_hidden
	if h.world == null or not h.world.options.has("daily"):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - daily_at < 5.0:
		return
	daily_at = now
	var key := str(h.world.options["daily"])
	var best: Dictionary = Global.legacy.get("daily", {})
	var score := Scenarios.score(h.world)
	if score > int(best.get(key, 0)):
		best[key] = score
		Global.legacy["daily"] = best
		Global.save_settings()
