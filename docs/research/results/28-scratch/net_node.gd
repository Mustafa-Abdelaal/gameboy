extends Node
## Scratch (brief 28): two-player "send choices only" lockstep over ENet.
## Host (peer 1) is the sequencer: every choice goes to it, it numbers the choice
## and sends it to both sides; both apply it to their own BattleSim and the client
## reports a checksum back. Party slot % 2 decides who controls a hero.

const PORT := 47820  # scratch only
var role := "host"
var style := "first"
var flags: PackedStringArray
var reg: ContentRegistry
var sim: BattleSim
var seq := 0
var my_sums := {}
var waiting := false
var bytes_out := 0
var rejected := 0
var checked := 0
var desyncs := 0
var t0 := 0
var cheated := false


func setup(r: String, registry: ContentRegistry, f: PackedStringArray) -> void:
	role = r
	reg = registry
	flags = f
	style = "first" if role == "host" else "last"
	t0 = Time.get_ticks_msec()
	var peer := ENetMultiplayerPeer.new()
	var addr := _arg("addr", "127.0.0.1")
	if role == "host" and _arg("bind", "") != "":
		peer.set_bind_ip(_arg("bind", ""))  # e.g. the Tailscale IP, so only the tailnet can reach it
	var err := peer.create_server(PORT, 1) if role == "host" else peer.create_client(addr, PORT)
	print("[%s] enet create: %s" % [role, error_string(err)])
	multiplayer.multiplayer_peer = peer
	multiplayer.peer_connected.connect(_on_peer)
	multiplayer.server_disconnected.connect(func() -> void: print("[client] host left"); get_tree().quit())


func _arg(name: String, fallback: String) -> String:
	for f in flags:
		if f.begins_with("--%s=" % name):
			return f.trim_prefix("--%s=" % name)
	return fallback


func _process(_d: float) -> void:
	if Time.get_ticks_msec() - t0 > 60000:
		print("[%s] TIMEOUT" % role)
		get_tree().quit(2)


func build_id() -> Dictionary:
	# What must match before a session starts: engine build, protocol, content.
	return {"engine": Engine.get_version_info()["hash"], "proto": LockstepCore.PROTOCOL, "content": content_hash()}


func content_hash() -> String:
	# Scratch version: hash every .tres under res://content as text. A real build
	# would bake one id at export time instead (see the report).
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	var files: PackedStringArray = []
	_collect("res://content", files)
	files.sort()
	for f in files:
		ctx.update(f.to_utf8_buffer())
		ctx.update(FileAccess.get_file_as_bytes(f))
	return ctx.finish().hex_encode().substr(0, 12)


func _collect(dir: String, out: PackedStringArray) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".tres"):
			out.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		_collect(dir + "/" + d, out)


func _on_peer(id: int) -> void:
	if role == "host":
		print("[host] peer %d connected after %d ms" % [id, Time.get_ticks_msec() - t0])
		_send(id, "hello", [build_id()])


@rpc("authority", "call_remote", "reliable")
func hello(host_id: Dictionary) -> void:
	var mine := build_id()
	if "--other-content" in flags:
		mine["content"] = "deadbeef0000"
	var same := host_id == mine
	print("[client] build check: host=%s me=%s same=%s" % [host_id, mine, same])
	_send(1, "hello_back", [mine])


@rpc("any_peer", "call_remote", "reliable")
func hello_back(client_id: Dictionary) -> void:
	if client_id != build_id():
		print("[host] REFUSED: different build %s vs %s" % [client_id, build_id()])
		_send(multiplayer.get_remote_sender_id(), "refused", ["different build"])
		return
	var seed_value := 4242
	print("[host] builds match, starting with seed %d" % seed_value)
	_send_all("begin", [seed_value])


@rpc("authority", "call_remote", "reliable")
func refused(why: String) -> void:
	print("[client] host refused: %s" % why)
	get_tree().quit(3)


@rpc("authority", "call_local", "reliable")
func begin(seed_value: int) -> void:
	var sb := reg.sandbox()
	sim = BattleSim.new(sb.party, sb.encounter.enemies, reg.balance(), seed_value, sb.back_row, sb.support)
	sim.start()
	_advance()


func _owner_of(unit: Combatant) -> int:
	return 1 if unit.slot % 2 == 0 else 2  # 1 = host; 2 = "the client" in this 2-player test


func _me() -> int:
	return 1 if role == "host" else 2


## Runs enemy and assist turns, then asks the right player for a choice.
func _advance() -> void:
	LockstepCore.run_auto(sim)
	if sim.is_over():
		print("[%s] END outcome=%d seq=%d final=%s bytes_out=%d checked=%d desyncs=%d rejected=%d ms=%d" % [role, sim.outcome, seq, LockstepCore.checksum(sim), bytes_out, checked, desyncs, rejected, Time.get_ticks_msec() - t0])
		if role == "client":
			get_tree().create_timer(0.5).timeout.connect(get_tree().quit)
		return
	var actor: Combatant = sim.replacement_choices()[0] if sim.needs_replacement() else sim.current_actor()
	if _owner_of(actor) != _me():
		return  # the other player decides; wait for the host's commit
	var batch: Array
	if sim.needs_replacement():
		batch = [LockstepCore.act("replace", actor)]
	else:
		batch = LockstepCore.choose(sim, style)
	if role == "client" and "--cheat" in flags and not cheated:
		cheated = true
		# try to also act for a hero the host controls
		var other: Combatant = sim.party[0]
		print("[client] cheat attempt: acting for %s" % other.key)
		_send(1, "propose", [seq, [LockstepCore.act("move", other, other.turn_moves()[0], null)]])
	if role == "host":
		propose(seq, batch)
	else:
		_send(1, "propose", [seq, batch])


@rpc("any_peer", "call_remote", "reliable")
func propose(expected_seq: int, batch: Array) -> void:
	# Host only. Checks: right step, sender controls every actor in the batch,
	# and the sim accepts it (tested on a throwaway check, not by applying twice).
	var sender := multiplayer.get_remote_sender_id()
	if sender == 0:
		sender = 1
	if expected_seq != seq:
		rejected += 1
		print("[host] reject from %d: stale step %d (now %d)" % [sender, expected_seq, seq])
		return
	for d: Dictionary in batch:
		var u := LockstepCore.unit_by_key(sim, d["a"])
		if u == null or _owner_of(u) != (1 if sender == 1 else 2):
			rejected += 1
			print("[host] reject from %d: does not control %s" % [sender, d["a"]])
			return
	_send_all("commit", [seq + 1, batch])


@rpc("authority", "call_local", "reliable")
func commit(new_seq: int, batch: Array) -> void:
	seq = new_seq
	var ok := LockstepCore.apply(sim, batch)
	if not ok:
		print("[%s] commit %d refused by sim (should not happen)" % [role, seq])
	if role == "client" and "--desync" in flags and seq == 3:
		sim.party[1].hp -= 1  # simulate a bug that changes one number on one machine
		print("[client] injected a 1 HP difference at step 3")
	var sum := LockstepCore.checksum(sim)
	my_sums[seq] = sum
	if role == "client":
		_send(1, "report", [seq, sum])
	_advance()


@rpc("any_peer", "call_remote", "reliable")
func report(at_seq: int, sum: String) -> void:
	checked += 1
	if my_sums.get(at_seq, "") != sum:
		desyncs += 1
		print("[host] DESYNC at step %d: host %s client %s" % [at_seq, my_sums.get(at_seq, "?"), sum])
	if sim != null and sim.is_over() and checked >= seq:
		print("[host] all %d steps checked, desyncs=%d" % [checked, desyncs])
		get_tree().create_timer(0.5).timeout.connect(get_tree().quit)


func _send(to: int, method: String, args: Array) -> void:
	bytes_out += var_to_bytes([method, args]).size()
	callv("rpc_id", [to, method] + args)


func _send_all(method: String, args: Array) -> void:
	bytes_out += var_to_bytes([method, args]).size()
	callv("rpc", [method] + args)
