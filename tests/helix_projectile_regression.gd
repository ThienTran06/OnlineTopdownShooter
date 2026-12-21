extends SceneTree

const HELIX := preload("res://game/weapons/pistols/pistol_violet_helix_t3.tres")
const VIOLET := preload("res://game/weapons/pistols/pistol_violet_t2.tres")
const PAWN := preload("res://game/player/demo_pawn.tscn")
const MAIN := preload("res://game/playtest/outpost_minimal_playtest.tscn")

var failures := 0


class ImpactTarget extends StaticBody2D:
	var damage_received := 0

	func apply_hit(amount: int) -> void:
		damage_received += amount

	func get_hit_surface() -> StringName:
		return &"flesh"


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	_check(VIOLET.projectile_texture == HELIX.projectile_texture and VIOLET.impact_frames == HELIX.impact_frames, "Both tiers use the same FX resources")

	var world := Node2D.new()
	root.add_child(world)
	var pawn := PAWN.instantiate() as DemoPawn
	world.add_child(pawn)
	pawn.spawn_at(Vector2(200, 200), HELIX, 0.0)
	pawn.aim_at(Vector2(600, 200))
	var gun := pawn.equipped_gun
	var origin := gun.muzzle.global_position
	await physics_frame
	var ammo := gun.magazine_ammo
	_check(gun.try_fire(pawn) and gun.magazine_ammo == ammo - 1, "A helix trigger consumes one round")
	if world.get_child_count() != 3:
		_check(false, "The helix trigger creates exactly two projectiles")
		quit(1)
		return
	var first := world.get_child(1) as Projectile
	var second := world.get_child(2) as Projectile
	var previous_offset := 0.0
	var changes_side := false
	for index in 8:
		await physics_frame
		var offset := first.global_position.y - origin.y
		var mirrored := second.global_position.y - origin.y
		_check(absf(offset + mirrored) < 0.01 and is_equal_approx(first.global_position.x, second.global_position.x), "Helix strands remain symmetric")
		if offset * previous_offset < 0.0:
			changes_side = true
		previous_offset = offset
	_check(changes_side, "The projectiles cross the aim axis")
	_check(first.trail.get_point_count() > 2, "The tracer follows the curved path")

	var target := ImpactTarget.new()
	var collider := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 10.0
	collider.shape = shape
	target.add_child(collider)
	target.position = origin + Vector2(HELIX.helix_wavelength / 4.0, HELIX.helix_amplitude)
	world.add_child(target)
	await physics_frame
	gun.shot_timer.stop()
	_check(gun.try_fire(pawn), "The follow-up pair fires")
	var saw_impact := false
	for index in 12:
		await physics_frame
		for child in world.get_children():
			if child is AnimatedSprite2D and child.sprite_frames == HELIX.impact_frames:
				saw_impact = true
	_check(target.damage_received == HELIX.damage, "Only the strand entering the off-axis target deals damage")
	_check(saw_impact, "The shared purple impact plays on an actor hit")

	world.queue_free()
	await physics_frame
	var demo := MAIN.instantiate() as DemoMatch
	demo.loot_mode = DemoMatch.LootMode.FIXED
	demo.countdown_seconds = 0.0
	root.add_child(demo)
	await physics_frame
	await physics_frame
	for name in ["BlueVioletPistol", "RedVioletPistol", "BlueHelixPistol", "RedHelixPistol"]:
		var marker := demo.loot.get_node(name) as ItemDropLocation
		_check(marker.current_drop != null, name + " spawns its pistol in the main demo")
		_check(demo.navigation.point_is_clear(marker.global_position), name + " is on walkable ground")
	for name in ["BlueVioletPistol", "BlueHelixPistol"]:
		var marker := demo.loot.get_node(name) as ItemDropLocation
		demo.player.global_position = marker.global_position + Vector2(0, 75)
		Input.action_press(&"interact")
		await physics_frame
		await physics_frame
		Input.action_release(&"interact")
		await physics_frame
		_check(marker.current_drop == null, name + " can be picked up using the normal controls")
	_check(demo.player.get_gun_in_slot(0).definition == HELIX, "The helix replaced the selected pistol")
	_check(demo.player.get_gun_in_slot(1).definition == VIOLET, "The tier 2 pistol occupied the empty slot")
	print("Violet pistol regression failures: %d" % failures)
	quit(0 if failures == 0 else 1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
