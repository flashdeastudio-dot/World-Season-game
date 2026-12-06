extends Node


func _ready() -> void:
	var out := OS.get_cmdline_user_args()[0]
	for kind: String in Realm.MAPS:
		var w := World.new()
		w.options = {"map": kind}
		w.generate(4242)
		var img := Image.create(WorldCore.W, WorldCore.H, false, Image.FORMAT_RGB8)
		var land := 0
		for i in WorldCore.N:
			var t := w.terrain[i]
			var col := Color("1d4f8f") if t == WorldCore.WATER else (Color("8a8a8a") if t == WorldCore.MOUNTAIN else Color("4f9a3a"))
			if w.season[i] == WorldCore.VOID:
				col = Color("5a2a8a")
			if w.season[i] < 4:
				col = col.lerp(Palette.PEOPLE[w.season[i]], 0.5)
			land += int(t != WorldCore.WATER)
			img.set_pixel(i % WorldCore.W, i / WorldCore.W, col)
		img.resize(WorldCore.W * 3, WorldCore.H * 3, Image.INTERPOLATE_NEAREST)
		img.save_png(out.path_join("map_%s.png" % kind))
		print("MAP ", kind, " land ", land * 100 / WorldCore.N, "%")
	get_tree().quit()
