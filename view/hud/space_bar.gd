class_name SpaceBar
extends RefCounted


static func general(cp: CommandPanel) -> Array:
	var w := cp.world
	if w == null or w.body == "earth":
		return []
	var root := Bodies.root(w)
	var why := Bodies.launch_block(root, w.player, w.body)
	var cost := Bodies.cost(w.body, "earth", root.peoples[w.player])
	var days: int = Bodies.TRAVEL["earth"][w.body]
	var note := "%d золота, %d дн." % [roundi(cost), days] if why == "" else why
	var kind := w.body
	var out: Array = [["Высадка", note, why == "", Palette.GOLD, func() -> void: cp.control.start_aim("land:" + kind), "orbit"]]
	if kind == "moon" and not root.plus.relays[w.player]:
		var rw := Bodies.launch_block(root, w.player, "relay")
		var rn := "%d золота, %d дн." % [roundi(Bodies.cost("relay", "earth", root.peoples[w.player])), Bodies.TRAVEL["earth"]["relay"]] if rw == "" else rw
		out.push_front(["Станция у Луны", rn, rw == "", Palette.GOLD, func() -> void: Actions.request(w, "launch", ["relay", Vector2i.ZERO]), "orbit"])
	var flying := 0
	for f in root.flights:
		if int(f["s"]) == w.player:
			flying += 1
	if flying > 0:
		out.append(["В полёте", "%d" % flying, false, Palette.INK_SOFT, func() -> void: pass, "hourglass"])
	return out


static func city(cp: CommandPanel, st: Settlement) -> Array:
	var w := cp.world
	if w == null or w.body == "earth":
		return []
	var root := Bodies.root(w)
	var out: Array = []
	for gun: String in Bodies.GUNS:
		if Buildings.level_of(st, gun) <= 0:
			continue
		for to: String in Bodies.GUNS[gun][2]:
			var why := Bodies.gun_block(root, w.player, gun, to)
			var days: int = Bodies.TRAVEL[w.body][to]
			var note := "удар через %d дн." % days if why == "" else why
			var aim := "gun:%s:%s" % [gun, to]
			var target: String = to
			out.append(["Залп: " + String(Bodies.TITLES[to]), note, why == "", Palette.DANGER, func() -> void: _aim(cp, aim, target), "nuke"])
	return out


static func _aim(cp: CommandPanel, aim: String, to: String) -> void:
	var hud := cp.get_tree().get_first_node_in_group("hud") as Hud
	cp.control.start_aim(aim)
	if hud != null:
		Levels.go(to, hud)
