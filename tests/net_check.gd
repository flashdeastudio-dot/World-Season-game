extends Node

var w: World
var t := 0.0
var sent := false
var got := false


func _ready() -> void:
	w = World.new()
	w.player = World.WINTER
	w.generate(4242)
	if OS.get_cmdline_user_args().has("host"):
		Net.host(w)
	else:
		Net.snapshot.connect(
			func(d: Dictionary) -> void:
				w.from_dict(d)
				got = true
		)
		Net.join("127.0.0.1")


func _process(delta: float) -> void:
	t += delta
	if Net.is_host():
		Net.world.tick()
		var s := -1
		for id: int in Net.players:
			if id != 1:
				s = Net.players[id]
		if s >= 0 and Net.world.peoples[s].research == "writing":
			print("NET_HOST_OK season=", s)
			get_tree().quit()
	elif got and not sent and Net.my_season >= 0:
		sent = true
		w.player = Net.my_season
		Actions.request(w, "research", ["writing"])
		print("NET_CLIENT_OK season=", Net.my_season, " day=", w.day)
	if t > 25.0:
		print("NET_TIMEOUT ", Net.role)
		get_tree().quit()
