extends SceneTree
const MAP := preload("res://game/playtest/outpost_minimal_playtest.tscn")
const Snapshot := preload("res://game/network/outpost_snapshot.gd")
const Field := preload("res://game/weapons/effects/grenade_field.gd")
const HEAL := preload("res://game/weapons/shared/heal_card_t2.tres")
const FIRE := preload("res://game/weapons/shared/explosion_card_t2.tres")
const ICE := preload("res://game/weapons/shared/ice_wall_card_t3.tres")
const VEIL := preload("res://game/weapons/shared/invisibility_card_t3.tres")
const SPEED := preload("res://game/weapons/shared/haste_card_t2.tres")
const HE := preload("res://game/weapons/shared/he_t2.tres")
const BURN := preload("res://game/weapons/shared/incendiary_t3.tres")
const COLD := preload("res://game/weapons/shared/cryo_t2.tres")
var game: DemoMatch
var pawn: DemoPawn
var foe: DemoPawn
var friend: DemoPawn
var combat: DemoCombat
var count := 0
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	count += 1
	if not ok:
		print("FAIL ", label)
		failures += 1


func cast(spell: SpellCardDefinition, aim := Vector2.ZERO) -> void:
	pawn.cards.clear()
	pawn.cards.add(spell, 1)
	pawn.equip(3)
	pawn.select_stack(0)
	pawn.tick(1.1, combat)
	pawn.attack(aim, true, false, combat)
	check(pawn._spell == spell, "started " + spell.display_name)
	pawn.tick(spell.cast_time + 0.01, combat)
	check(pawn.cards.total() == 0 and pawn._spell == null, "committed " + spell.display_name)


func run() -> void:
	game = MAP.instantiate()
	game.loot_mode = DemoMatch.LootMode.FIXED
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	game.start_round()
	pawn = game.player
	combat = game.combat
	foe = game.bots[0]
	friend = game.bots[-1]
	for item in [FIRE, HEAL, ICE, SPEED, VEIL, HE, BURN, COLD]:
		check(game.loot_table.items.count(item) == 1, "unique " + item.display_name)
		check(game.loot_table.pool(item.drop_rank, game.loot_table.category(item)).has(item), "random " + item.display_name)
		var copies := 0
		for location: ItemDropLocation in game.loot.get_children():
			if location.item_definition == item:
				copies += 1
				check(location.current_drop.definition == item and game.navigation.point_is_clear(location.global_position), "blocked " + location.name + str(location.global_position))
		check(copies == 2, "mirrored " + item.display_name)
		if item is SpellCardDefinition:
			check(item.inventory_icon.region == Rect2(40*(item.drop_rank-1),0,40,56), "rank gem")
			check(item.hint() != "", "instructions")
	var mid: Vector2 = game.arena.get_node("Objectives/BossSpawn").global_position
	pawn.position = mid + Vector2.LEFT * 1090
	foe.position = mid + Vector2(250,0)
	friend.position = mid + Vector2(-210,0)
	for unit in [pawn, foe, friend]:
		unit.base_team = -1
		unit.spawn_protection = 0.0
	await physics_frame
	pawn.health = 90
	cast(HEAL)
	check(pawn.health == 90, "healing starts after cast")
	pawn.tick(1.5, combat)
	check(is_equal_approx(pawn.health, 132.5), "half heal including fractional HP")
	pawn.tick(1.5, combat)
	check(pawn.health == 175, "85 hp")
	cast(HEAL)
	pawn.tick(3, combat)
	check(pawn.health == pawn.max_health, "cap")
	cast(FIRE, mid)
	var after_fire := foe.max_health - FIRE.damage
	check(foe.health == after_fire and friend.health == friend.max_health, "wider explosion, no friendly fire")
	cast(ICE, mid)
	await physics_frame
	var wall := get_first_node_in_group("ice_walls")
	check(wall._size == Vector2(780,144) and wall._duration == 6.0, "larger wall")
	var after_ice := after_fire - ICE.damage
	check(foe.health == after_ice and is_equal_approx(foe.frost.factor,0.75), "ice upgraded")
	var at := mid + Vector2(0,130)
	foe.position = mid + Vector2(0,-130)
	foe.frost.clear()
	await physics_frame
	for grenade in [HE, BURN, COLD]:
		combat.grenade_pulse(at, grenade, HitDamage.origin(pawn, &"grenade", true, grenade))
	check(foe.health == after_ice and foe.frost.factor == 1, "wall blocks all three")
	wall.queue_free()
	await physics_frame
	pawn.position = mid
	foe.position = mid + Vector2.RIGHT * HE.radius
	friend.position = mid + Vector2.UP * 155
	foe.health = 200
	await physics_frame
	pawn.equip(4)
	pawn.grenades.add(HE, 1)
	pawn.select_stack(0)
	pawn.attack(foe.position, true, true, combat)
	pawn.tick(3.01, combat)
	check(pawn.grenades.total()==0 and pawn.health==115 and foe.health==166 and friend.health==200,"HE centre, rim, friend, 3s fuse")
	foe.position = mid + Vector2(170,0)
	combat.throw_grenade(pawn, COLD, mid, 0, 0)
	check(foe.health==166 and foe.frost.factor==0.65 and friend.frost.factor==1 and pawn.frost.factor==1, "cryo targets only enemies")
	foe.tick(3.01, combat)
	foe.spawn_protection = 1
	combat.throw_grenade(pawn, COLD, mid, 0, 0)
	check(foe.frost.factor == 1, "cryo expires & respects spawn shield")
	foe.spawn_protection = 0
	combat.throw_grenade(pawn, BURN, mid, 0, 0)
	for node in combat.get_children():
		if node is Field and node.definition == BURN:
			node.set_physics_process(false)
			foe.position = mid + Vector2.RIGHT*450
			node._physics_process(0.55)
			check(foe.health == 154, "leaving fire avoids next pulse")
			foe.position = mid + Vector2.RIGHT*200
			node._physics_process(3.45)
			check(node.is_queued_for_deletion() and foe.health == 82 and pawn.health == 19 and friend.health == 200, "eight pulses max, no friendly fire")
	await physics_frame
	cast(SPEED)
	check(is_equal_approx(pawn.get_effective_move_speed(), pawn.move_speed * 1.2), "haste at full movement")
	pawn.carrying_own_flag = true
	check(is_equal_approx(pawn.get_effective_move_speed(), pawn.move_speed * 1.2), "strongest bonus")
	pawn.carrying_own_flag = false
	for i in 6:
		pawn.velocity = Vector2.DOWN*720
		pawn.position.y += 15
		pawn.update_visibility(pawn,combat)
	check(pawn._wind.visible and SPEED.aim_status(pawn,mid,combat)==SpellCardDefinition.Aim.ALREADY_ACTIVE, "wind + no duplicate")
	cast(VEIL)
	pawn.update_visibility(friend, combat)
	check(pawn.visual.visible and pawn.visual.modulate.a < 0.5 and combat.can_see(friend,pawn),"semi-transparent for ally")
	pawn.update_visibility(foe, combat)
	check(not pawn.visual.visible and not pawn.get_node("FootShadow").visible and not pawn._wind.visible,"hidden body, shadow & trail")
	check(not combat.can_see(foe,pawn) and not combat.can_see_boss_target(foe.position,pawn),"AI loses target")
	var snapshot := Snapshot.new()
	snapshot.setup(game)
	var silent_state := snapshot.capture()
	var silent_red := snapshot.for_team(silent_state,1)
	check(silent_red[9][0][0] != pawn.position and snapshot.for_team(silent_state,0)[9][0][0] == pawn.position, "per-team transform masked when silently cloaked")
	game.flags[1].give_to(pawn)
	pawn.update_visibility(foe, combat)
	check(pawn.is_cloak_exposed() and pawn.visual.visible and pawn.visual.modulate.a < 0.5 and combat.can_see(foe, pawn), "carrying flag reveals translucent silhouette to enemies")
	var flag_state := snapshot.capture()
	var flag_red := snapshot.for_team(flag_state,1)
	check(flag_red[9][0][0] == pawn.position and flag_red[10][1][1] == pawn.position, "flag carrier transform visible to opposing connection")
	game.flags[1].set_base()
	pawn.update_visibility(foe, combat)
	check(not pawn.visual.visible and pawn.is_stealthed(), "dropping flag re-enters full stealth while cloak remains")
	pawn.equip(0)
	pawn.aim_at(foe.position,0.05)
	var ammo := pawn.equipped_gun.magazine_ammo
	pawn.attack(foe.position,true,true,combat)
	pawn.update_visibility(foe, combat)
	check(pawn.is_cloak_exposed() and pawn.visual.visible and pawn.visual.modulate.a < 0.5 and pawn.revealed_for > 0.0 and pawn.equipped_gun.magazine_ammo == ammo-1 and pawn.cloak_left==5,"firing temporarily reveals translucent silhouette")
	var shot_state := snapshot.capture()
	var shot_red := snapshot.for_team(shot_state,1)
	check(shot_red[9][0][0] == pawn.position and shot_red[13].any(func(f): return f[1]=="bullet"),"exposed shot transform & projectile public")
	check(HitDamage.apply(pawn,HitDamage.origin(foe,&"gun"),1,mid), "not invincible")
	pawn.tick(0.5,combat)
	pawn.update_visibility(foe, combat)
	check(pawn.cloak_left>0 and pawn.is_stealthed() and not pawn.visual.visible, "returns to full stealth after firing reveal window")
	pawn.tick(4.49,combat)
	check(pawn.cloak_left>0 and pawn.haste_left==0,"independent expiration")
	pawn.tick(0.02,combat)
	pawn.update_visibility(foe,combat)
	check(pawn.visual.visible and pawn.visual.modulate.a == 1 and not pawn._wind.visible,"revealed at five seconds")
	cast(VEIL)
	cast(SPEED)
	pawn.grenades.add(COLD,2)
	pawn.equip(4)
	pawn.drop_stack(0, true, game)
	var manual := game.world_drops.get_child(-1)
	pawn.equip(0)
	for n in 2:
		pawn.pick_up(ItemDrop.spawn(game.world_drops, mid, game.respawn_guns[2]), game)
	var swapped := game.world_drops.get_child(-1) as ItemDrop
	var fixed_drop: ItemDrop = game.loot.get_child(0).current_drop
	pawn.reward_charge = 5
	game.claim_reward_for(pawn)
	var reward := game.world_drops.get_child(-1) as ItemDrop
	pawn.take_damage(HitDamage.origin(foe,&"gun"),1000,mid)
	check(not pawn.alive and pawn.cloak_left==0 and pawn.haste_left==0 and pawn.haste_bonus==0,"clear on death")
	var death := game.world_drops.get_child(-1) as ItemDrop
	check(reward.has_meta(&"streak_reward") and death.definition == COLD and swapped.gun != null, "separate drop sources")
	await create_timer(14.9).timeout
	check(is_instance_valid(manual) and is_instance_valid(swapped) and is_instance_valid(death), "player drops still present before 15 seconds")
	await create_timer(0.2).timeout
	check(not is_instance_valid(manual) and not is_instance_valid(swapped) and not is_instance_valid(death), "manual, swapped and death drops expire at 15 seconds")
	check(is_instance_valid(reward) and is_instance_valid(fixed_drop), "fixed loot and E reward unaffected")
	game.queue_free()
	await process_frame
	await process_frame
	print("Arcana ", count, " checks, failures ",failures)
	quit(int(failures>0))
