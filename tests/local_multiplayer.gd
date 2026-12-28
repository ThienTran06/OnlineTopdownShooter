extends SceneTree
## Run as one --server and two clients. Only this fixture arranges positions and HP.
class TestSession extends "res://game/network/local_session.gd":
	var moved := false
	var saw_damage := false
	var died := false
	var respawned := false
	var carrying := false
	var seen_shot := false
	var _test_time := 0.0
	var _sent := false
	var _took := false

	func _new_round() -> void:
		super()
		game.dev_freeze_bots = true
		game.countdown = 0.8
		game.player.position = Vector2(8210, 3660)
		game.bots[0].position = Vector2(9160, 3660)

	func _read_input() -> Array:
		var flags := 0
		var direction := Vector2.ZERO
		var target := game.combat.pawns[1-seat].global_position
		if _test_time < 0.2:
			direction = Vector2.RIGHT if seat == 0 else Vector2.LEFT
		if seat == 0:
			if _test_time > 0.28 and not _sent:
				_sent = true
				flags = FIRE | TRIGGER
			if _test_time >= 1.2:
				flags = USE
				if not _took and game.player.global_position.distance_to(game.flags[1].base_point) < 150:
					_took = true
					flags |= TAKE
		return [direction, target, flags, -1, -1, Vector2i(-1,0), 0.0]

	func _physics_process(dt: float) -> void:
		super(dt)
		if game == null or game.state != DemoMatch.State.PLAYING: return
		var blue := game.combat.pawns[0]
		var red := game.combat.pawns[1]
		if server and _test_time == 0.0:
			red.health = 10.0
		_test_time += dt
		if _test_time < 1 and blue.position.x > 8230 and red.position.x < 9140: moved = true
		if server and _test_time >= 1.1 and blue.position.x < 11000 and not carrying:
			blue.position = game.flags[1].base_point
		if game.flags[1].carrier == blue:
			carrying = true
			if server: blue.position = game.capture_center(0)
		if server:
			for child in game.get_children():
				if child is Projectile: seen_shot = true
		else:
			for child in snapshot.fx.active.values():
				if is_instance_valid(child) and child is Sprite2D: seen_shot = true
		saw_damage = saw_damage or (red.health == 0 and blue.kills == 1)
		died = died or not red.alive
		respawned = respawned or (died and red.alive and red.life_serial == 2)
		if _test_time > (12.5 if server else 13.0):
			var passed := moved and saw_damage and seen_shot and respawned and carrying and game.scores[0] == 1 and game.combat.pawns.size() == 10
			print("RESULT seat=", seat, " movement=", moved, " shot=", seen_shot, " kill=", saw_damage, " respawn=", respawned, " flag=", carrying, " scores=", game.scores, " PASS=", passed)
			set_physics_process(false)
			if server:
				get_tree().create_timer(3.0).timeout.connect(func(): get_tree().quit(int(not passed)))
			else:
				get_tree().quit(int(not passed))

func _initialize() -> void:
	var session := TestSession.new()
	session.name = "LocalSession"
	root.add_child.call_deferred(session)
	create_timer(24.0).timeout.connect(func(): quit(2))
