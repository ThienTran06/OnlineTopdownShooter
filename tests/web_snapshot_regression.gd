extends SceneTree
## --headless --fixed-fps 60 --script res://tests/web_snapshot_regression.gd
## Append -- --soak for a ten-minute simulation with rematches.
const World := preload("res://game/playtest/outpost_minimal_playtest.tscn")
const Snapshot := preload("res://game/network/outpost_snapshot.gd")
const Field := preload("res://game/weapons/effects/grenade_field.gd")
var failures := 0
var replica_view := SubViewport.new()


func _initialize() -> void:
	_run.call_deferred()


func check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		push_error(label)
	else:
		print("PASS ", label)


func _world(replica: bool) -> DemoMatch:
	var world := World.instantiate() as DemoMatch
	world.replica = replica
	world.get_node("HUD").process_mode = Node.PROCESS_MODE_DISABLED
	world.get_node("HUD").hide()
	(replica_view if replica else root).add_child(world)
	world.set_physics_process(not replica)
	return world


func _run() -> void:
	replica_view.world_2d = World2D.new()
	replica_view.size = Vector2i(1280, 720)
	root.add_child(replica_view)
	var game := _world(false)
	var client := _world(true)
	await physics_frame
	await physics_frame
	game.start_round()
	var source := Snapshot.new()
	var mirror := Snapshot.new()
	source.setup(game)
	mirror.setup(client)
	var field := Field.new()
	field.definition = preload("res://game/weapons/shared/incendiary_t3.tres")
	field.flames = PackedVector2Array([Vector2(5,10)])
	game.combat.add_child(field)
	field.set_physics_process(false)
	var packet := source.packet_for(source.capture(), 0, false)
	check(packet[11] != null and packet[9][0][15] != null, "first packet contains complete state")
	mirror.apply(packet)
	var state := source.capture()
	var slim := source.packet_for(state, 0, false)
	check(slim[11] == null and slim[9][0][15] == null, "unchanged loot and gear skipped")
	check(state[11] != null and state[9][0][15] != null, "shared capture never mutated")
	check(var_to_bytes(slim).size() < var_to_bytes(state).size(), "smaller payload")
	mirror.apply(slim)
	check(mirror.drops.size() == state[11].size() and client.player.guns[0] != null, "replica retains gear and loot")
	game.player.cloak_left = 2
	var other := source.packet_for(source.capture(), 1, false)
	check(other[11] != null and other[9][0][0] != game.player.global_position, "independent seat and cloak masking")
	game.player.cloak_left = 0
	source.reset_peer(0)
	check(source.packet_for(state, 0, false)[11] != null, "new connection starts fresh")
	check(source.packet_for(state, 0, true)[9][0][15] != null, "full keyframe")
	var shared := source.packets_for_room(state, false)
	check(is_same(shared[0], shared[1]) and shared[1][11] != null, "public keyframe is shared")
	source.reset_peer(1)
	shared = source.packets_for_room(state, false)
	check(shared[1][11] != null and shared[1][9][0][15] != null, "repair after one skipped team")
	shared = source.packets_for_room(state, false)
	check(shared[0][11] == null and shared[1][11] == null, "common delta after repair")
	game.player.cloak_left = 2
	var masked := source.packets_for_room(source.capture(),false)
	check(not is_same(masked[0],masked[1]) and masked[0][9][0][0] == game.player.global_position and masked[1][9][0][0] != game.player.global_position, "cloak isolates packets")
	game.player.cloak_left = 0
	check(source.packets_for_room(state,false)[0][11] != null, "uncloak restores common keyframe")
	field.flames.append(Vector2(2,4))
	game.player.equip(2)
	var drop := ItemDrop.spawn(game.world_drops, Vector2(8040,3610), game.respawn_guns[0])
	mirror.apply(source.packet_for(source.capture(), 0, false))
	check(mirror.drops.has(drop.get_instance_id()) and client.player.equipped_slot == 2, "new loot and selection delivered")
	check(mirror.fx.active[field.get_instance_id()].flames == field.flames, "changed flames delivered")
	var foreign := ItemDrop.spawn(client.world_drops, game.player.global_position, game.respawn_guns[0])
	check(game.nearby_drop(game.player, true) != foreign and game.closest_gun_drop(game.player) != foreign, "a foreign replica is never a pickup target")
	foreign.queue_free()
	mirror.drops[drop.get_instance_id()].free()
	mirror.apply(source.packet_for(source.capture(), 0, true))
	check(is_instance_valid(mirror.drops[drop.get_instance_id()]), "keyframe repairs missing replica")
	drop.queue_free()
	field.queue_free()
	mirror.apply(source.packet_for(source.capture(), 0, false))
	check(mirror.drops.size() == state[11].size(), "loot removal delivered")
	game.queue_free()
	client.queue_free()
	await physics_frame
	await physics_frame
	if "--soak" in OS.get_cmdline_user_args():
		await _soak()
	print("Snapshot failures ", failures)
	replica_view.queue_free()
	quit(int(failures != 0))


func _soak() -> void:
	var ticks := 0
	var rounds := 0
	var frames := 0
	var full := 0
	var sent := 0
	var spawned := 0
	var captures := PackedInt64Array()
	var filters := PackedInt64Array()
	var applies := PackedInt64Array()
	var process_times := PackedFloat64Array()
	seed(157)
	while ticks < 36000:
		var game := _world(false)
		var client := _world(true)
		var source := Snapshot.new()
		var mirror := Snapshot.new()
		source.setup(game)
		mirror.setup(client)
		await physics_frame
		await physics_frame
		game.start_round()
		rounds += 1
		while ticks < 36000 and game.state == DemoMatch.State.PLAYING:
			await physics_frame
			ticks += 1
			process_times.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000)
			if ticks % 2 != 0:
				continue
			var start := Time.get_ticks_usec()
			var state := source.capture()
			var sliced := Time.get_ticks_usec()
			var packet := source.packet_for(state, 0, frames % 30 == 0)
			var received := Time.get_ticks_usec()
			mirror.apply(packet)
			applies.append(Time.get_ticks_usec() - received)
			captures.append(sliced - start)
			filters.append(received - sliced)
			full += var_to_bytes(state).size()
			sent += var_to_bytes(packet).size()
			frames += 1
			if ticks % 3600 == 0:
				print("seconds=", ticks / 60, " nodes=", get_node_count(), " memory=", OS.get_static_memory_usage(), " orphans=", Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		spawned += game.player.deaths
		game.queue_free()
		client.queue_free()
		await physics_frame
		await physics_frame
		print("cleanup round ", rounds, " nodes=", get_node_count(), " memory=", OS.get_static_memory_usage())
	process_times.sort()
	print("physics monitor ms p95=", process_times[int(ticks*0.95)], " rounds=", rounds, " local deaths=", spawned)
	for samples: PackedInt64Array in [captures, filters, applies]:
		samples.sort()
		print("microseconds p50=", samples[frames/2], " p95=", samples[int(frames*.95)], " p99=", samples[int(frames*.99)])
	print("frames=", frames, " full bytes=", full, " encoded bytes=", sent)
