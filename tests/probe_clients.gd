extends SceneTree
## One Godot process, one real SceneMultiplayer/WebSocket per client. Local tests only.
class Client extends "res://game/network/local_session.gd":
	var number: int
	var started := false
	var complete := false
	func _probe_frame(state: Array, serial: int) -> void:
		if not started and state[0] == DemoMatch.State.PLAYING:
			started = true
			print("ACTIVE ",number)
		if not complete and state[0] == DemoMatch.State.RESULTS:
			complete = true
			print("ENDED ",number)
		super._probe_frame(state,serial)

func _initialize() -> void:
	start.call_deferred()

func start() -> void:
	var url := OS.get_environment("PROBE_BASE")
	if not url.begins_with("ws://127.0.0.1:"):
		quit(1)
		return
	var tickets := OS.get_environment("PROBE_SEATS").split(",",false)
	for i in tickets.size():
		var branch := Node.new()
		branch.name = "Seat%d" % i
		root.add_child(branch)
		set_multiplayer(SceneMultiplayer.new(),branch.get_path())
		OS.set_environment("OUTPOST_TICKET",tickets[i])
		OS.set_environment("OUTPOST_ENDPOINT",url+"/arena/"+tickets[i])
		var session := Client.new()
		session.name = "LocalSession"
		session.number = i
		branch.add_child(session)
