extends Node

var main: Node
var frame := 0
var last := 0
var sums := {"far": 0.0, "near": 0.0}
var counts := {"far": 0, "near": 0}
var worst := {"far": 0.0, "near": 0.0}


func _ready() -> void:
	Engine.set_meta("bench", 777)
	Engine.set_meta("bench_days", 1500)
	main = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)


func _process(_delta: float) -> void:
	frame += 1
	var now := Time.get_ticks_usec()
	var spent := (now - last) / 1000.0
	last = now
	if frame == 5:
		var off := OS.get_cmdline_user_args()
		if not off.has("still"):
			main._on_speed(4.0)
		for name: String in off:
			if name == "still":
				continue
			var node: Node = main.get(name)
			node.process_mode = Node.PROCESS_MODE_DISABLED
			node.visible = false
	if frame == 250:
		main._focus_capital()
	var phase := "far" if frame > 30 and frame < 250 else ("near" if frame > 280 and frame < 500 else "")
	if phase != "":
		sums[phase] += spent
		counts[phase] += 1
		worst[phase] = maxf(worst[phase], spent)
	if frame >= 500:
		for k: String in sums:
			print("FRAME %s avg=%.2f ms worst=%.2f ms" % [k, sums[k] / maxi(1, counts[k]), worst[k]])
		get_tree().quit()
