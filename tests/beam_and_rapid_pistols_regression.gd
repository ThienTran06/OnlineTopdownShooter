extends SceneTree

const BEAM := preload("res://game/weapons/pistols/pistol_amber_beam_t3.tres")
const RAPID := preload("res://game/weapons/pistols/pistol_rapid_t2.tres")
const STANDARD := preload("res://game/weapons/pistols/pistol_standard.tres")
const PAWN := preload("res://game/player/demo_pawn.tscn")
const MAIN := preload("res://game/playtest/outpost_minimal_playtest.tscn")
const AIM := Vector2(3000, 300)

var failures := 0


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	_check(BEAM.tier == 3 and BEAM.drop_rank == 3 and not BEAM.automatic, "The beam pistol is semiautomatic Tier 3")
	_check(RAPID.tier == 2 and RAPID.drop_rank == 2 and RAPID.automatic, "The rapid pistol is automatic Tier 2")
	_check(RAPID.projectile_texture != STANDARD.projectile_texture and RAPID.impact_frames != STANDARD.impact_frames, "The rapid pistol has its own bullet and impact assets")
	_check(RAPID.impact_frames.get_frame_count(&"impact") == 4 and not RAPID.impact_frames.get_animation_loop(&"impact"), "The rapid pistol has a four-frame contact effect")
	await _test_beam_hit()
	await _test_beam_wall()
	await _test_beam_range()
	await _test_rapid()
	await _test_drops()
	print("Beam and rapid pistol regression failures: %d" % failures)
	quit(0 if failures == 0 else 1)


func _test_beam_hit() -> void:
	var world := _world()
	var shooter := _pawn(world, Vector2(200, 300), BEAM, 0)
	var enemy := _pawn(world, Vector2(530, 300), STANDARD, 1)
	var rear := _pawn(world, Vector2(715, 300), STANDARD, 1)
	await physics_frame
	var gun := shooter.equipped_gun
	var muzzle := gun.muzzle.global_position
	var ammo := gun.magazine_ammo
	shooter.attack(AIM, true, false, null)
	var flash := _flash_in(world)
	_check(enemy.health == enemy.max_health - BEAM.damage and rear.health == rear.max_health, "Beam damages the first enemy immediately and stops")
	_check(gun.magazine_ammo == ammo - 1, "One beam consumes one round")
	_check(world.find_children("*", "Projectile", true, false).is_empty(), "The beam spawns no flying projectile")
	_check(flash != null and flash.global_position.is_equal_approx(muzzle), "The beam begins at the muzzle")
	if flash != null:
		_check(flash.endpoint.x < enemy.global_position.x, "The end of the beam is on the enemy collider")
		_check(_impact_at(world, flash.endpoint), "Enemy impact starts at the endpoint in the same frame")
	world.queue_free()
	await physics_frame


func _test_beam_wall() -> void:
	var world := _world()
	var shooter := _pawn(world, Vector2(200, 300), BEAM, 0)
	var enemy := _pawn(world, Vector2(700, 300), STANDARD, 1)
	var wall := StaticBody2D.new()
	wall.position = Vector2(485, 300)
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(12, 200)
	collider.shape = shape
	wall.add_child(collider)
	world.add_child(wall)
	await physics_frame
	shooter.attack(AIM, true, false, null)
	var flash := _flash_in(world)
	_check(flash != null and absf(flash.endpoint.x - 479.0) < 0.1, "The wall clips the beam to its near face")
	if flash != null:
		_check(_impact_at(world, flash.endpoint), "Wall impact starts at the point of contact")
	_check(enemy.health == enemy.max_health, "The enemy behind the wall takes no damage")
	world.queue_free()
	await physics_frame


func _test_beam_range() -> void:
	var world := _world()
	var shooter := _pawn(world, Vector2(200, 300), BEAM, 0)
	await physics_frame
	shooter.attack(AIM, true, false, null)
	var flash := _flash_in(world)
	_check(flash != null and is_equal_approx(flash.global_position.distance_to(flash.endpoint), BEAM.projectile_range), "A beam in open space reaches its configured full range")
	_check(world.find_children("*", "AnimatedSprite2D", true, false).is_empty(), "A beam makes no impact in empty space")
	world.queue_free()
	await physics_frame


func _test_rapid() -> void:
	var world := _world()
	var shooter := _pawn(world, Vector2(200, 300), RAPID, 0)
	var target := _pawn(world, Vector2(650, 300), STANDARD, 1)
	await physics_frame
	var gun := shooter.equipped_gun
	var start_ammo := gun.magazine_ammo
	shooter.attack(AIM, true, true, null)
	var shot := world.get_child(-1) as Projectile if world.get_child_count() > 2 else null
	_check(shot != null and shot.texture == RAPID.projectile_texture, "The actual flying shot uses the new rapid-pistol sprite")
	var saw_impact := false
	var shot_frames := ceili(RAPID.shot_interval * Engine.physics_ticks_per_second)
	for frame in maxi(22, shot_frames * 3 + 6):
		await physics_frame
		shooter.attack(AIM, false, true, null)
		for child in world.get_children():
			if child is AnimatedSprite2D and child.sprite_frames == RAPID.impact_frames:
				saw_impact = true
	_check(saw_impact and target.health < target.max_health, "A rapid-pistol hit plays the new impact animation")
	var ammo_after_hold := gun.magazine_ammo
	_check(start_ammo - ammo_after_hold >= 3, "Holding the trigger repeats fire at the gun's configured interval")
	for frame in shot_frames + 6:
		await physics_frame
		shooter.attack(AIM, false, false, null)
	_check(gun.magazine_ammo == ammo_after_hold, "Releasing the trigger stops automatic fire")
	world.queue_free()
	await physics_frame


func _test_drops() -> void:
	var demo := MAIN.instantiate() as DemoMatch
	demo.loot_mode = DemoMatch.LootMode.FIXED
	demo.countdown_seconds = 0.0
	root.add_child(demo)
	await physics_frame
	await physics_frame
	var drops := {
		"BlueAmberBeamPistol": BEAM, "RedAmberBeamPistol": BEAM,
		"BlueRapidPistol": RAPID, "RedRapidPistol": RAPID,
	}
	for name: String in drops:
		var marker := demo.loot.get_node(name) as ItemDropLocation
		_check(marker.current_drop != null and marker.item_definition == drops[name], name + " spawns the correct pistol")
		_check(demo.navigation.point_is_clear(marker.global_position), name + " is on walkable ground")
	for name in ["BlueRapidPistol", "BlueAmberBeamPistol"]:
		var marker := demo.loot.get_node(name) as ItemDropLocation
		demo.player.global_position = marker.global_position + Vector2(0, 64)
		Input.action_press(&"interact")
		await physics_frame
		await physics_frame
		Input.action_release(&"interact")
		await physics_frame
		_check(marker.current_drop == null, name + " is reachable with the normal pickup control")


func _world() -> Node2D:
	var world := Node2D.new()
	root.add_child(world)
	return world


func _pawn(world: Node2D, point: Vector2, definition: GunDefinition, team: int) -> DemoPawn:
	var pawn := PAWN.instantiate() as DemoPawn
	pawn.team_id = team
	pawn.scale = Vector2(4, 4)
	world.add_child(pawn)
	pawn.spawn_at(point, definition, 0.0)
	pawn.aim_at(AIM)
	return pawn


func _flash_in(world: Node2D) -> BeamFlash:
	for child in world.get_children():
		if child is BeamFlash:
			return child
	return null


func _impact_at(world: Node2D, position: Vector2) -> bool:
	for child in world.get_children():
		if child is AnimatedSprite2D and child.sprite_frames == BEAM.impact_frames:
			return child.global_position.is_equal_approx(position)
	return false


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
