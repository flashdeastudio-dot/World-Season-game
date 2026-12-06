extends Node


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var worlds := int(args[0]) if args.size() > 0 else 6
	var days := int(args[1]) if args.size() > 1 else 3000
	var total_us := 0
	for n in worlds:
		var w := World.new()
		w.player = n % 4
		w.auto_research = true
		w.auto_choices = true
		w.generate(1000 + n * 7919)
		var line := ""
		for t in days:
			var t0 := Time.get_ticks_usec()
			w.tick()
			if w.day % 8 == 0:
				for s in 4:
					SeasonAI.think(w, s)
			total_us += Time.get_ticks_usec() - t0
			if w.day % 1000 == 0:
				line += (
					" | d%d void=%d%% hp=%d/%d cyc=%d g=%d"
					% [
						w.day,
						roundi(w.share(World.VOID) * 100.0),
						roundi(w.void_spread.core_hp),
						roundi(w.void_spread.max_hp),
						w.void_spread.cycle,
						w.threats.giants.size()
					]
				)
		var eras := []
		var space := []
		var gold := []
		var builds := 0
		var armies := 0
		for p in w.peoples:
			eras.append(p.era)
			space.append("%d/%d/f%d/s%d" % [p.orbit.size(), p.moon.size(), p.future_level, Fleet.ships(p)])
			gold.append(roundi(p.gold))
			armies += p.armies.size()
			for st in p.settlements:
				for id: String in st.b:
					builds += int(st.b[id])
		var pacts := 0
		var wars := 0
		for k in 16:
			pacts += int(w.pact[k] != 0)
			wars += int(w.war[k] == 1)
		var fallen := 0
		var lands := []
		for p in w.peoples:
			fallen += int(p.fallen)
			lands.append("%d%%/%dc" % [roundi(w.land_share(p.season) * 100.0), p.settlements.size()])
		print(
			(
				"world=%d land=%s eras=%s gold=%s builds=%d armies=%d pacts=%d wars=%d fallen=%d wins=%s space=%s stats=%s%s"
				% [n, lands, eras, gold, builds, armies, pacts, wars, fallen, w.victories.keys(), space, w.stats, line]
			)
		)
	print("BALANCE ms_per_tick=%.3f" % (total_us / 1000.0 / (worlds * days)))
	get_tree().quit(0)
