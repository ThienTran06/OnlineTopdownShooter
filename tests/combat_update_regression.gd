extends SceneTree

const MAIN := preload("res://game/playtest/outpost_minimal_playtest.tscn")
const AUTO := preload("res://game/weapons/rifles/rifle_t1_ice_blue.tres")
const SMOKE := preload("res://game/weapons/shared/smoke_t1.tres")
const ICE := preload("res://game/weapons/shared/ice_wall_card_t2.tres")
const BLAST := preload("res://game/weapons/shared/explosion_card_t1.tres")
const HEAL := preload("res://game/weapons/shared/heal_card_t1.tres")
const BOOST := preload("res://game/weapons/shared/heal_card_t2.tres")
const KNIFE := preload("res://game/weapons/shared/knife_t1.tres")
const Area := preload("res://game/weapons/effects/spell_area.gd")
const MID := Vector2(8700, 3650)

var game: DemoMatch
var player: DemoPawn
var foe: DemoPawn
var combat: DemoCombat
var checks := 0
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", label)


func run() -> void:
	game = MAIN.instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	game.start_round()
	combat = game.combat
	player = game.player
	foe = game.bots[0]
	for unit in combat.pawns:
		unit.base_team = -1
		if unit not in [player,foe]:
			unit.alive = false
	player.position = MID
	foe.position = MID + Vector2.RIGHT * 700
	await physics_frame
	test_trigger()
	player.equip(2)
	var overlay := game.get_node("HUD")
	for key in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_LEFT]:
		var click := InputEventMouseButton.new()
		click.pressed = true
		click.button_index = key
		overlay._input(click)
	check(overlay._notices.size() == 3 and not game.wheel_open, "independent empty slot messages")
	await process_frame
	await process_frame
	check(overlay._notices[0].position.y < overlay._notices[1].position.y, "empty notices stack")
	test_throw()
	test_heal()
	test_camera()
	test_ai()
	test_blood()
	await test_area()
	await test_gorilla()
	game.queue_free()
	await process_frame
	await process_frame
	print("Combat update ", checks, " checks, failures ", failures)
	quit(failures)


func test_trigger() -> void:
	var primary := player.equipped_gun
	var rifle := player._make_gun(AUTO)
	player.guns[1] = rifle
	player.equip(1)
	var before := rifle.magazine_ammo
	player.attack(MID, false, true, combat)
	check(rifle.magazine_ammo == before, "held does not migrate")
	rifle.magazine_ammo = 1
	rifle.reserve_ammo = 20
	player.attack(MID, true, true, combat)
	player.attack(MID, false, true, combat)
	check(rifle.magazine_ammo == 0 and not rifle.is_reloading(), "holding dry stops")
	player.attack(MID, true, true, combat)
	check(rifle.is_reloading(), "fresh edge reloads")
	player.swap_guns()
	check(rifle == player.equipped_gun and rifle.is_reloading() and player.equipped_slot == 0, "T retains instance")
	rifle.reload_timer.stop()
	rifle.shot_timer.stop()
	rifle._finish_reload()
	player.attack(MID, false, true, combat)
	check(rifle.magazine_ammo == 20 and player.shot_serial == 1, "must click again")
	rifle.reserve_ammo = 10
	rifle.start_reload()
	player.attack(MID, true, true, combat)
	check(not rifle.is_reloading() and rifle.magazine_ammo == 19, "interrupt magazine with ammo")
	player.equip(2)
	player.swap_guns()
	player.equip_previous()
	check(player.equipped_gun == rifle and player.get_gun_in_slot(0) == primary, "Q follows T")
	rifle.magazine_ammo = 0
	rifle.reserve_ammo = 0
	player.attack(MID,true,true,combat)
	check(not rifle.is_reloading(), "no reserve")
	player.equip(0)
	primary.definition = AUTO
	rifle.magazine_ammo = 11
	primary.magazine_ammo = 7
	player.swap_guns()
	check(player.equipped_gun == primary and primary.magazine_ammo == 7 and player.guns[0].magazine_ammo == 11, "duplicate items")


func test_throw() -> void:
	var kinds := 0
	for item in game.loot_table.items:
		if not item is GrenadeDefinition:
			continue
		kinds += 1
		check(item.fuse == 3.0, item.display_name + " fuse")
		for distance: float in [0, 40, 430, 4000]:
			var grenade := ThrownGrenade.new()
			grenade.definition = item
			grenade.position = MID
			grenade.combat = combat
			grenade.launch(Vector2.RIGHT, 1 if distance < 1000 else 0, 3, distance)
			combat.add_child(grenade)
			grenade.set_physics_process(false)
			for frame in 135:
				grenade._physics_process(1.0/60)
			var travel := grenade.position.distance_to(MID)
			check(absf(travel-distance) < 2 if distance < 1000 else travel < item.throw_range * 0.5, item.display_name + " throw " + str(travel))
			grenade.queue_free()
	check(kinds == 5, "all grenade types")


func test_heal() -> void:
	player.equip(3)
	player.health = 40
	player.cards.add(HEAL,2)
	player.attack(MID,true,false,combat)
	player.tick(HEAL.cast_time,combat)
	player.equip(1)
	player.tick(1.5,combat)
	check(is_equal_approx(player.health,65) and HEAL.aim_status(player,MID,combat) == SpellCardDefinition.Aim.ALREADY_ACTIVE, "persists after equip, no refresh")
	player.cards.add(BOOST,1)
	player.equip(3)
	player.select_stack(1)
	player.attack(MID,true,false,combat)
	player.tick(BOOST.cast_time,combat)
	check(player.heal_amount == 85 and player.heal_left == 3 and player.buff_order.size() == 1, "upgrade replaces")
	player._clear_buffs()
	player.tick(2.0,combat)
	check(player.health < 70 and player.buff_order.is_empty(), "no stale healing")


func test_camera() -> void:
	var camera := player.get_node("PreviewCamera")
	player.view_aspect = 1.0
	foe.view_aspect = 16.0/9
	foe.position = MID + Vector2.DOWN * 1100
	player.view_rect = camera.simulated_view(player,0,1)
	foe.view_rect = camera.simulated_view(foe,1,1)
	check(player.view_rect.has_point(foe.position) and not DemoBot.mutual_view(player,foe), "one-way zoom blocks")
	foe.view_rect = camera.simulated_view(foe,0,1)
	check(DemoBot.mutual_view(player,foe), "mutual after zoom out")
	foe.position = Vector2(80,80)
	foe.view_rect = camera.simulated_view(foe,0,1)
	check(foe.view_rect.position == Vector2(camera.limit_left,camera.limit_top), "map edge")
	foe.position = MID + Vector2.RIGHT*700
	foe.view_rect = camera.simulated_view(foe,0,1)
	combat.detonate(MID,SMOKE,{})
	var cloud: SmokeCloud = combat.smokes.back()
	cloud.age = 1
	var brain := DemoBot.new()
	player.update_visibility(foe,combat)
	check(player.visual.visible and combat.exposure(player) == 0, "smoke covers, no actor mask")
	check(brain._acquire(game,foe,0.2,1) == null, "silent smoke")
	player.note_fire(MID)
	player.position += Vector2.UP*90
	check(brain._acquire(game,foe,0.2,1) == player and brain._last_noise == MID and player.radar_point == MID, "stationary last shot")
	player.note_fire(player.position)
	brain._acquire(game,foe,0.05,1)
	check(brain._last_noise == MID and player.radar_point == player.position, "delayed update, radar immediate")
	brain._acquire(game,foe,0.6,1)
	check(brain._last_noise == player.position, "retarget per volley")
	player.tick(3.1,combat)
	check(not player.radar_point.is_finite() and player.blind_point.is_finite(), "independent AI and radar TTL")
	player.cloak_left = 5
	player.note_fire(MID)
	check(player.is_cloak_exposed() and player.revealed_for > 0 and player.radar_point == MID and player.blind_point == MID, "cloak shot exposes inside smoke while preserving smoke radar/blind")
	cloud.age = SMOKE.duration
	player.tick(5,combat)
	check(not player.blind_point.is_finite(), "clear suppression")
	cloud.queue_free()
	player.position = MID


func test_ai() -> void:
	foe.equipped_gun.definition = AUTO
	foe.equipped_gun.magazine_ammo = 24
	for level in [2,1,0]:
		game.bot_difficulty = level
		var shots := 0
		var hits := 0
		var moving := 0
		for trial in 10:
			seed(900 + trial)
			var brain := DemoBot.new()
			var ready := 0.0
			for step in 300:
				var t := step / 30.0
				player.position = MID + Vector2.DOWN * sin(t * 1.7) * 96
				player.velocity = Vector2.DOWN * cos(t * 1.7) * 163.2
				brain.update(1.0/30,game,foe,player)
				if brain.fire and t >= ready:
					shots += 1
					ready = t + AUTO.shot_interval
					var future := MID + Vector2.DOWN * sin((t+700/AUTO.projectile_speed)*1.7) * 96
					var radius := (player.get_node("Collider").shape as CircleShape2D).radius * player.global_scale.x
					if future.distance_to(brain.aim) <= radius:
						hits += 1
					if brain.direction.length() > 0.1:
						moving += 1
		print("level ",level," shots ",shots," projected hits ",hits," moving shots ",moving, " base speed ",foe.move_speed)
		check(shots > 0 and hits > 0,"bot combat")
		var boundary := DemoBot.new()
		player.view_rect = Rect2()
		boundary.update(1.0,game,foe,player)
		check(not boundary.fire, "bot cannot shoot beyond viewport")
		player.view_rect = Rect2(MID-Vector2(2200,1100), Vector2(4400,2200))
	player.position = MID
	player.velocity = Vector2.ZERO


func test_blood() -> void:
	var bounds := game.blood_limits
	print("Damage range ", bounds)
	check(BloodOoze.quantity(bounds.x,bounds)==3 and BloodOoze.quantity(bounds.y,bounds)==15,"damage endpoints")
	player.health = 200
	player.spawn_protection = 1.0
	var attack := HitDamage.origin(foe,&"melee",false,KNIFE)
	check(not HitDamage.apply(player,attack,30,MID), "protection")
	player.spawn_protection = 0
	HitDamage.apply(player,attack,30,MID,Vector2.LEFT)
	var count := 0
	for child in game.get_children():
		if child is BloodOoze:
			count += 1
			check(child.ends.size() == BloodOoze.quantity(30,bounds) and child.direction == Vector2.LEFT, "blood scales")
	check(count == 1,"one spray")


func test_area() -> void:
	var wall := StaticBody2D.new()
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(74,500)
	collider.shape = shape
	wall.add_child(collider)
	game.add_child(wall)
	wall.position = MID
	player.position = MID + Vector2.LEFT * 500
	foe.position = MID + Vector2.RIGHT * 105
	var second := game.bots[1]
	second.alive = true
	second.team_id = foe.team_id
	second.health = 200
	second.position = MID + Vector2.LEFT * 105
	await physics_frame
	var before := foe.health
	check(combat.cast_explosion(player,BLAST,MID), "cast centered on wall")
	check(foe.health == before - BLAST.damage and second.health == 200 - BLAST.damage, "one hit per side")
	var parts := combat.spell_parts(ICE,MID,0.35)
	check(parts.size() >= 2 and not Area.touches(parts,Vector2.ZERO,0.1), "rotated wall clipped")
	check(combat.cast_ice_wall(player, ICE, MID, 0.35), "split ice")
	await physics_frame
	var ice := get_first_node_in_group("ice_walls")
	check(ice != null and ice.get_shape_owners().size() == parts.size(), "solid parts")
	if ice:
		check(not ice.overlaps_circle(MID,1) and ice.overlaps_circle(MID+Vector2.RIGHT.rotated(0.35)*150,1), "ice edges")


func test_gorilla() -> void:
	for actor in combat.pawns:
		actor.alive = actor == player
	for wall in get_nodes_in_group("ice_walls"):
		wall.queue_free()
	await physics_frame
	game._spawn_boss()
	const Gorilla := preload("res://game/boss/gorilla.gd")
	var unit := game.boss as Gorilla
	if not is_instance_valid(unit):
		check(false, "boss spawn")
		return
	unit.set_physics_process(false)
	unit.global_position = MID - Vector2(450,400)
	unit.home = unit.global_position
	player.position = unit.home + Vector2(0,650)
	player.cloak_left = 3
	player.spawn_protection = 0
	check(unit._choose_target() == null, "cannot see silent cloak")
	player.note_fire(player.position)
	unit._physics_process(0.1)
	check(unit.target == player and not unit.suppressing, "boss sees cloaked shooter while exposed")
	player.tick(0.5, combat)
	unit._physics_process(0.1)
	check(unit._choose_target() == null, "boss loses cloaked target after reveal expires")
	# Verify boss blind-fire suppression using a smoke cloud.
	combat.detonate(player.position, SMOKE, {})
	var smoke: SmokeCloud = combat.smokes.back()
	smoke.age = 1.0
	player.cloak_left = 0.0
	player.note_fire(player.position)
	unit._think_in = 0.0
	unit._physics_process(0.1)
	var point := unit._aim_point()
	player.position.x += 160
	unit._physics_process(0.2)
	check(unit.suppressing and unit._aim_point() == point, "boss hears shot in smoke, ignores silent step")
	player.note_fire(player.position)
	unit._physics_process(0.6)
	check(unit._aim_point() != point, "boss volley updates")
	unit.global_position += Vector2.UP * (unit.leash+1)
	unit._physics_process(0.05)
	check(unit.target == null and not unit.suppressing, "no suppression while resetting")
	smoke.queue_free()
