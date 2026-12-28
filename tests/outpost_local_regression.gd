extends SceneTree

var failed := false

func _initialize() -> void:
	call_deferred("test")

func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)
	else:
		print("PASS ", message)

func test() -> void:
	var game := preload("res://game/playtest/outpost_minimal_playtest.tscn").instantiate() as DemoMatch
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	game.start_round()
	var pawn := game.player
	check(game.combat.pawns.size() == 10 and game.bots.all(func(b): return b.move_speed == pawn.move_speed), "5v5, same base speed")
	for team in 2:
		var start := game.capture_center(team)
		var end := game.flags[team].base_point
		check(game.navigation.can_travel(start,end) and game.combat.wall_hit(start, end).is_empty(), "walk and shoot through gate %d" % team)
	for y in [480, 2160, 5180, 6900]:
		check(game.navigation.can_travel(Vector2(7400,y), Vector2(10000,y)), "both banks at y=%d" % y)
	pawn.global_position = Vector2(8685, 2100)
	await physics_frame
	await physics_frame
	check(pawn.is_in_shallow_water() and pawn.get_effective_move_speed() < pawn.move_speed, "shallow water, ripples and speed")
	pawn.global_position = Vector2(7400, 2100)
	await physics_frame
	await physics_frame
	check(not pawn.is_in_shallow_water(), "water cleared on exit")
	for unit in [pawn, game.bots[0]]:
		unit.equip(1)
		var front := unit.visual.get_node("FrontHand") as Sprite2D
		check(unit.body.texture == unit.poses.empty.body and front.texture == unit.poses.empty.front_hand and front.position.is_zero_approx(), "resting arms aligned to torso")
		check(unit.body.texture != unit.poses.gun_poses[0].body and unit.body.texture.get_size() == Vector2(64,64), "dedicated rest frame and original pivot")
		unit.equip(0)
		var hold: HoldPose = unit.poses.for_gun(unit.equipped_gun.definition.gun_type)
		check(unit.body.texture == hold.body and front.texture == hold.front_hand, "gun pose restored")
	var markers := game.get_node("RandomLoot")
	for folder in markers.get_children():
		print(folder.name, " ", folder.get_child_count())
	game.queue_free()
	await process_frame
	quit(int(failed))
