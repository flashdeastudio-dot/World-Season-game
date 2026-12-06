extends Node

signal changed
signal snapshot(d: Dictionary)
signal assigned(season: int)

const PORT := 7777
const BEACON := 7778
const SNAP_EVERY := 0.5
const TAG := "LETOPIS"

var role := "off"
var players := {}
var hosts := {}
var my_season := -1
var world: World
var status := ""
var beacon: PacketPeerUDP
var listener: PacketPeerUDP
var beacon_t := 0.0
var snap_t := 0.0
var started := false


func is_client() -> bool:
	return role == "client"


func is_host() -> bool:
	return role == "host"


func host(w: World) -> bool:
	stop()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(PORT, 3) != OK:
		status = "не удалось открыть порт %d" % PORT
		changed.emit()
		return false
	multiplayer.multiplayer_peer = peer
	world = w
	role = "host"
	started = false
	my_season = w.player
	players = {1: w.player}
	w.humans = [w.player]
	w.net = true
	multiplayer.peer_connected.connect(_on_join)
	multiplayer.peer_disconnected.connect(_on_leave)
	beacon = PacketPeerUDP.new()
	beacon.set_broadcast_enabled(true)
	beacon.set_dest_address("255.255.255.255", BEACON)
	Actions.relay = Callable()
	status = "лобби открыто, адрес для входа: %s" % _address()
	changed.emit()
	return true


func scan() -> void:
	if listener == null:
		listener = PacketPeerUDP.new()
		if listener.bind(BEACON) != OK:
			listener = null
			status = "поиск игр недоступен, введи адрес вручную"
			changed.emit()


func join(ip: String) -> bool:
	stop()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(ip, PORT) != OK:
		status = "не удалось подключиться к %s" % ip
		changed.emit()
		return false
	multiplayer.multiplayer_peer = peer
	if not multiplayer.server_disconnected.is_connected(_on_lost):
		multiplayer.server_disconnected.connect(_on_lost)
	role = "client"
	status = "подключение к %s..." % ip
	Actions.relay = func(name: String, args: Array) -> void: _act.rpc_id(1, name, args)
	changed.emit()
	return true


func stop() -> void:
	if multiplayer.peer_connected.is_connected(_on_join):
		multiplayer.peer_connected.disconnect(_on_join)
		multiplayer.peer_disconnected.disconnect(_on_leave)
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null
	role = "off"
	players = {}
	started = false
	Actions.relay = Callable()
	beacon = null


func _on_lost() -> void:
	status = "хост отключился, игра продолжается без сети"
	multiplayer.multiplayer_peer = null
	role = "off"
	Actions.relay = Callable()
	changed.emit()


func _exit_tree() -> void:
	stop()
	if listener != null:
		listener.close()


func _address() -> String:
	for ip: String in IP.get_local_addresses():
		if ip.begins_with("192.168.") or ip.begins_with("10.") or ip.begins_with("172."):
			return ip
	return "127.0.0.1"


func _process(delta: float) -> void:
	if listener != null:
		while listener.get_available_packet_count() > 0:
			var text := listener.get_packet().get_string_from_utf8()
			var ip := listener.get_packet_ip()
			if text.begins_with(TAG):
				hosts[ip] = {"text": text.substr(TAG.length() + 1), "seen": Time.get_ticks_msec()}
				changed.emit()
	if role != "host":
		return
	beacon_t += delta
	if beacon_t >= 1.0 and beacon != null:
		beacon_t = 0.0
		var phase := "идёт игра" if started else "лобби"
		beacon.put_packet(("%s|%s, игроков %d" % [TAG, phase, players.size()]).to_utf8_buffer())
	snap_t += delta
	if started and snap_t >= SNAP_EVERY and players.size() > 1:
		snap_t = 0.0
		send_world()


func send_world() -> void:
	SimRunner.sync()
	var raw := var_to_bytes(world.to_dict())
	_snapshot.rpc(raw.compress(FileAccess.COMPRESSION_ZSTD), raw.size())


func free_season(s: int) -> bool:
	return s >= 0 and s < 4 and not players.values().has(s) and not world.peoples[s].fallen


func _on_join(id: int) -> void:
	var season := -1
	for s: int in world.humans + [0, 1, 2, 3]:
		if free_season(s):
			season = s
			break
	if season < 0:
		multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	players[id] = season
	_assign.rpc_id(id, season)
	if started:
		if not world.humans.has(season):
			world.humans.append(season)
		world.announce("К игре присоединился игрок: %s" % World.PEOPLE[season])
		send_world()
	_share()
	changed.emit()


func pick(season: int) -> void:
	if is_host():
		_take(1, season)
	elif is_client() and not started:
		_want.rpc_id(1, season)


func _take(id: int, season: int) -> void:
	if started or not players.has(id) or int(players[id]) == season or not free_season(season):
		return
	players[id] = season
	if id == 1:
		my_season = season
		assigned.emit(season)
	else:
		_assign.rpc_id(id, season)
	_share()
	changed.emit()


func start() -> void:
	if not is_host() or started:
		return
	started = true
	world.humans.assign(players.values())
	world.player = my_season
	if world.day == 0:
		FirstCity.begin(world, world.humans)
	send_world()
	_share()
	changed.emit()


func _share() -> void:
	if is_host():
		_lobby.rpc(players, started)


@rpc("authority", "reliable")
func _lobby(list: Dictionary, on: bool) -> void:
	players = list
	started = on
	changed.emit()


@rpc("any_peer", "reliable")
func _want(season: int) -> void:
	if is_host():
		_take(multiplayer.get_remote_sender_id(), season)


func _on_leave(id: int) -> void:
	if players.has(id):
		if started:
			world.announce("Игрок %s отключился, за него играет советник" % World.PEOPLE[players[id]])
		players.erase(id)
		_share()
		changed.emit()


@rpc("authority", "reliable")
func _assign(season: int) -> void:
	my_season = season
	status = "ты играешь за: %s" % World.PEOPLE[season] if started else "ждём, пока хост начнёт игру"
	assigned.emit(season)
	changed.emit()


@rpc("authority", "reliable")
func _snapshot(data: PackedByteArray, size: int) -> void:
	var d: Variant = bytes_to_var(data.decompress(size, FileAccess.COMPRESSION_ZSTD))
	if typeof(d) == TYPE_DICTIONARY:
		snapshot.emit(d)


@rpc("any_peer", "reliable")
func _act(name: String, args: Array) -> void:
	if role != "host":
		return
	SimRunner.sync()
	var id := multiplayer.get_remote_sender_id()
	if players.has(id):
		Actions.run(world, int(players[id]), name, args)
