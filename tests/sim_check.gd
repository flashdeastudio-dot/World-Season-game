extends Node

const SEEDS := [12345, 777, 4242]
const DAYS := 2400


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var trace := int(args[args.find("trace") + 1]) if args.has("trace") else 0
	var dump_day := int(args[args.find("dump") + 1]) if args.has("dump") else -1
	var failures := 0
	for seed_value in SEEDS:
		var w := World.new()
		w.player = World.WINTER
		w.auto_research = true
		w.auto_choices = true
		w.generate(seed_value)
		for t in DAYS:
			w.tick()
			if w.day % 8 == 0:
				for s in 4:
					SeasonAI.think(w, s)
			if trace > 0 and seed_value == SEEDS[0] and w.day % trace == 0:
				print("trace day=%d %s" % [w.day, Canon.hash_of(w.to_dict())])
			if dump_day == w.day and seed_value == SEEDS[0]:
				FileAccess.open("user://sim_dump.json", FileAccess.WRITE).store_string(JSON.stringify(Canon.of(w.to_dict()), " "))
		var before := var_to_bytes(w.to_dict())
		var copy := World.new()
		copy.from_dict(bytes_to_var(before))
		var after := var_to_bytes(copy.to_dict())
		if before != after:
			failures += 1
			print("SAVE_ROUNDTRIP_MISMATCH seed=%d" % seed_value)
		print("seed=%d day=%d result=%s hash=%s" % [seed_value, w.day, w.result.length(), Canon.hash_of(w.to_dict())])
	print("SIM_CHECK %s" % ("FAIL" if failures > 0 else "OK"))
	get_tree().quit(1 if failures > 0 else 0)
