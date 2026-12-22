extends SceneTree

const CHARGED := preload("res://game/weapons/pistols/pistol_violet_charge_t4.tres")
const VIOLET := preload("res://game/weapons/pistols/pistol_violet_t2.tres")
const PAWN := preload("res://game/player/demo_pawn.tscn")
const MAIN := preload("res://game/playtest/outpost_minimal_playtest.tscn")
const AIM := Vector2(3000, 300)

var failures := 0
var shots: Array[Projectile] = []
var launched_orb: ChargeOrb


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	_check(CHARGED.tier == 4 and CHARGED.drop_rank == 4, "The pistol is Tier and Drop Rank 4")
	_check(CHARGED.projectile_texture == VIOLET.projectile_texture and CHARGED.impact_frames == VIOLET.impact_frames, "Purple shards reuse the family's art")
	_check(CHARGED.charge_shot.orb_frames.get_frame_count(&"swirl") == 6, "The orb has six animation frames")
	await _hit_enemy()
	await _hit_wall()
	await _expire_in_flight()
	await _pick_up()
	print("Charge orb regression failures: %d" % failures)
	quit(0 if failures == 0 else 1)


func _hit_enemy() -> void:
	var world := _new_world()
	var shooter := _pawn(world, Vector2(200, 300), 0)
	var ally := _pawn(world, Vector2(430, 300), 0)
	var enemy := _pawn(world, Vector2(710, 300), 1)
	var gun := shooter.equipped_gun
	var starting_ammo := gun.magazine_ammo
	await physics_frame
	shooter.attack(AIM, true, true, null)
	_check(gun.is_charging() and not gun.is_charge_ready(), "Press starts the small charge preview")
	_check(launched_orb == null and shots.is_empty() and gun.magazine_ammo == starting_ammo, "Charging cannot launch a shot or spend ammo")
	var sparks := gun.muzzle.find_child("ChargeSparks", true, false)
	_check((sparks != null) == (CHARGED.charge_shot.spark_count > 0), "Charging uses the configured pixel sparks")
	var charge_frames := _ticks(CHARGED.charge_shot.charge_duration)
	await _frames(floori(charge_frames * 0.25))
	shooter.attack(AIM, false, false, null)
	_check(not gun.is_charging() and launched_orb == null and gun.magazine_ammo == starting_ammo, "Early release cancels the preview for free")
	shooter.attack(AIM, true, true, null)
	shooter.equip(1)
	_check(not gun.is_charging(), "Changing slots cancels the charge")
	shooter.equip(0)
	shooter.attack(AIM, true, true, null)
	var early := floori(charge_frames * 0.8)
	await _frames(early)
	_check(not gun.is_charge_ready(), "The preview stays small before the configured duration")
	await _frames(charge_frames - early + 5)
	_check(gun.is_charge_ready() and launched_orb == null and shots.is_empty(), "A full charge can be held without firing")
	_check(gun.muzzle.find_child("ChargeSparks", true, false) == null, "Intake sparks stop when the orb is fully charged")
	shooter.attack(AIM, false, false, null)
	_check(gun.magazine_ammo == starting_ammo - 1 and is_instance_valid(launched_orb), "A full release launches one orb and uses one round")
	await _wait_for_burst()
	_check(ally.health == ally.max_health, "The orb passes its teammate harmlessly")
	_check(enemy.health == enemy.max_health - CHARGED.charge_shot.orb_hit_damage, "An enemy takes the direct orb hit")
	_check_angles()
	for shot in shots:
		_check(is_instance_valid(shot) and shot._origin.is_equal_approx(enemy.global_position), "Each shard starts at the directly hit pawn's center")
	await _frames(60)
	_check(enemy.health == enemy.max_health - CHARGED.charge_shot.orb_hit_damage, "The target takes no follow-up damage from any shard")
	world.queue_free()
	await physics_frame


func _hit_wall() -> void:
	var world := _new_world()
	var shooter := _pawn(world, Vector2(200, 300), 0)
	var wall := StaticBody2D.new()
	wall.position = Vector2(525, 300)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(6, 220)
	var collider := CollisionShape2D.new()
	collider.shape = shape
	wall.add_child(collider)
	world.add_child(wall)
	await physics_frame
	await _charge_and_release(shooter)
	await _wait_for_burst()
	_check_angles()
	for shot in shots:
		if is_instance_valid(shot):
			_check(shot._origin.x < wall.position.x, "A thin wall stops the charge and keeps the burst on the near side")
	world.queue_free()
	await physics_frame


func _expire_in_flight() -> void:
	var world := _new_world()
	var shooter := _pawn(world, Vector2(200, 300), 0)
	await physics_frame
	await _charge_and_release(shooter)
	var origin := launched_orb.global_position if is_instance_valid(launched_orb) else Vector2.ZERO
	var trail := launched_orb.get_node_or_null("Trail") as Line2D if is_instance_valid(launched_orb) else null
	var trail_enabled := CHARGED.trail_enabled and CHARGED.trail_length > 0.0
	_check((trail != null) == trail_enabled, "The orb uses the gun's trail toggle")
	if trail != null:
		_check(is_equal_approx(trail.width, CHARGED.trail_width), "The orb trail uses the gun's trail width")
	await _frames(floori(_ticks(CHARGED.charge_shot.orb_lifetime) * 0.8))
	_check(shots.is_empty(), "The orb does not burst before its configured flight time")
	if is_instance_valid(trail) and is_instance_valid(launched_orb):
		var tail := trail.get_point_position(0)
		var head := trail.get_point_position(1)
		_check(head.is_equal_approx(launched_orb.global_position), "The trail follows the flying orb")
		var expected_length := minf(origin.distance_to(head), CHARGED.trail_length)
		_check(is_equal_approx(tail.distance_to(head), expected_length), "The orb trail is limited to the configured length")
	await _wait_for_burst()
	_check_angles()
	var flight_distance := CHARGED.charge_shot.orb_speed * CHARGED.charge_shot.orb_lifetime
	for shot in shots:
		_check(is_instance_valid(shot) and absf(shot._origin.distance_to(origin) - flight_distance) < 1.0, "The timeout produces the burst after the full flight distance")
	if trail_enabled and CHARGED.trail_linger_duration > 0.0:
		_check(is_instance_valid(trail) and trail.get_parent() == world, "The trail remains briefly after the orb bursts")
		await _frames(_ticks(CHARGED.trail_linger_duration) + 5)
		_check(not is_instance_valid(trail), "The trail is removed after its configured linger")
	world.queue_free()
	await physics_frame


func _pick_up() -> void:
	var demo := MAIN.instantiate() as DemoMatch
	demo.loot_mode = DemoMatch.LootMode.FIXED
	demo.countdown_seconds = 0.0
	root.add_child(demo)
	await _frames(2)
	for name in ["BlueChargePistol", "RedChargePistol"]:
		var marker := demo.loot.get_node(name) as ItemDropLocation
		_check(marker.current_drop != null and marker.item_definition == CHARGED and demo.navigation.point_is_clear(marker.global_position), name + " is accessible in the normal demo")
	var blue := demo.loot.get_node("BlueChargePistol") as ItemDropLocation
	demo.player.global_position = blue.global_position + Vector2(0, 70)
	Input.action_press(&"interact")
	await _frames(2)
	Input.action_release(&"interact")
	var gun := demo.player.get_gun_in_slot(1)
	_check(blue.current_drop == null and gun != null and gun.definition == CHARGED, "F picks up the new pistol in the regular inventory")


func _new_world() -> Node2D:
	shots.clear()
	launched_orb = null
	var world := Node2D.new()
	world.child_entered_tree.connect(_record_shot)
	root.add_child(world)
	return world


func _pawn(world: Node2D, point: Vector2, team: int) -> DemoPawn:
	var pawn := PAWN.instantiate() as DemoPawn
	pawn.team_id = team
	pawn.scale = Vector2(4, 4)
	world.add_child(pawn)
	pawn.spawn_at(point, CHARGED, 0.0)
	pawn.aim_at(AIM)
	return pawn


func _record_shot(node: Node) -> void:
	if node is Projectile:
		shots.append(node)
	elif node is ChargeOrb:
		launched_orb = node


func _charge_and_release(shooter: DemoPawn) -> void:
	shooter.attack(AIM, true, true, null)
	await _frames(_ticks(CHARGED.charge_shot.charge_duration) + 5)
	shooter.attack(AIM, false, false, null)


func _wait_for_burst() -> void:
	for frame in _ticks(CHARGED.charge_shot.orb_lifetime + 0.5):
		if not shots.is_empty():
			return
		await physics_frame


func _check_angles() -> void:
	var count := CHARGED.charge_shot.shard_count
	_check(shots.size() == count, "The orb bursts only once with the configured shard count")
	if shots.size() == count:
		for index in range(1, count):
			var previous := shots[index - 1]
			var current := shots[index]
			if is_instance_valid(previous) and is_instance_valid(current):
				_check(is_equal_approx(previous._direction.angle_to(current._direction), TAU / count), "Shard angles are evenly spaced")


func _ticks(seconds: float) -> int:
	return ceili(seconds * Engine.physics_ticks_per_second)


func _frames(count: int) -> void:
	for frame in count:
		await physics_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
