extends SceneTree

const BURST := preload("res://game/weapons/pistols/pistol_violet_burst_t3.tres")
const VIOLET := preload("res://game/weapons/pistols/pistol_violet_t2.tres")
const PAWN := preload("res://game/player/demo_pawn.tscn")
const MAIN := preload("res://game/playtest/outpost_minimal_playtest.tscn")

var failures := 0


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	_check(BURST.projectile_texture == VIOLET.projectile_texture and BURST.impact_frames == VIOLET.impact_frames, "Burst pistol shares the violet FX")
	var world := Node2D.new()
	root.add_child(world)
	var pawn := PAWN.instantiate() as DemoPawn
	world.add_child(pawn)
	pawn.spawn_at(Vector2(512, 512), BURST, 0.0)
	pawn.aim_at(Vector2(1024, 512))
	var gun := pawn.equipped_gun
	var starting_ammo := gun.magazine_ammo
	await physics_frame

	pawn.attack(Vector2(1024, 512), true, false, null)
	_check(world.get_child_count() == 2 and gun.magazine_ammo == starting_ammo - 1, "A click spawns only the first round immediately")
	_check(is_equal_approx(gun.shot_timer.wait_time, BURST.burst_spacing), "The first round starts the burst spacing")
	_check(not gun.try_fire(pawn), "Another click during the burst is ignored")
	gun.start_reload()
	_check(not gun.is_reloading(), "Reload waits for the active burst to finish")
	await _frames(15)
	_check(world.get_child_count() == 4 and gun.magazine_ammo == starting_ammo - 3, "Three separate rounds fire and use three bullets")
	_check(is_equal_approx(gun.shot_timer.wait_time, BURST.shot_interval), "The normal interval starts after the final round")
	_check(not gun.try_fire(pawn), "The normal interval blocks another burst")
	for frame in 32:
		await physics_frame
		pawn.attack(Vector2(1024, 512), false, true, null)
	_check(gun.magazine_ammo == starting_ammo - 3, "Holding the trigger does not repeat a semiautomatic burst")
	_check(gun.shot_timer.is_stopped(), "The next click is available when the interval ends")

	gun.magazine_ammo = 2
	_check(gun.try_fire(pawn), "A burst can start with fewer than three bullets")
	await _frames(13)
	_check(gun.magazine_ammo == 0 and is_equal_approx(gun.shot_timer.wait_time, BURST.shot_interval), "A partial burst finishes when the magazine runs out")
	gun.shot_timer.stop()
	gun.magazine_ammo = 3
	_check(gun.try_fire(pawn), "A fresh burst starts")
	pawn.equip(1)
	pawn.equip(0)
	await _frames(15)
	_check(gun.magazine_ammo == 2, "Switching guns cancels pending rounds without using their ammunition")

	world.queue_free()
	await physics_frame
	var match_state := MAIN.instantiate() as DemoMatch
	match_state.loot_mode = DemoMatch.LootMode.FIXED
	match_state.countdown_seconds = 0.0
	root.add_child(match_state)
	await _frames(2)
	for marker_name in ["BlueBurstPistol", "RedBurstPistol"]:
		var marker := match_state.loot.get_node(marker_name) as ItemDropLocation
		_check(marker.current_drop != null and marker.item_definition == BURST, marker_name + " spawns the burst pistol")
		_check(match_state.navigation.point_is_clear(marker.global_position), marker_name + " is on walkable ground")

	var blue := match_state.loot.get_node("BlueBurstPistol") as ItemDropLocation
	match_state.player.global_position = blue.global_position + Vector2(0, 74)
	Input.action_press(&"interact")
	await _frames(2)
	Input.action_release(&"interact")
	_check(blue.current_drop == null and match_state.player.get_gun_in_slot(1) != null, "F picks up the burst pistol in the main demo")
	print("Burst pistol regression failures: %d" % failures)
	quit(0 if failures == 0 else 1)


func _frames(count: int) -> void:
	for frame in count:
		await physics_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
