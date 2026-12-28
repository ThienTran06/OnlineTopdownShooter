extends SceneTree
## Verification suite for Concept C palette, symmetrical boss sandbags, empty gun despawn,
## respawn gun progression, stealth exposure rules, audio tweaks, and customizable crosshair.

const MAIN := preload("res://game/playtest/outpost_minimal_playtest.tscn")
const VEIL := preload("res://game/weapons/shared/invisibility_card_t3.tres")
const HEAL := preload("res://game/weapons/shared/heal_card_t1.tres")
const FRAG := preload("res://game/weapons/shared/frag_t1.tres")
const KNIFE := preload("res://game/weapons/shared/knife_t1.tres")
const RIFLE := preload("res://game/weapons/rifles/rifle_t1_navy_copper.tres")
const Keys := preload("res://game/ui/bindings.gd")

var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", label)
	else:
		print("PASS ", label)


func _run() -> void:
	var cfg_backup := ""
	var had_cfg := FileAccess.file_exists(Keys.FILE)
	if had_cfg:
		cfg_backup = FileAccess.get_file_as_string(Keys.FILE)

	var game := MAIN.instantiate() as DemoMatch
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	game.start_round()
	await physics_frame

	_test_concept_c_and_sandbags(game)
	_test_empty_gun_despawn(game)
	_test_respawn_progression(game)
	_test_stealth_exposure(game)
	_test_crosshair_preferences(game)

	game.queue_free()
	await process_frame
	await process_frame

	# Restore user's real config file if one existed before test.
	if had_cfg:
		var f := FileAccess.open(Keys.FILE, FileAccess.WRITE)
		if f != null:
			f.store_string(cfg_backup)
			f.close()
	elif FileAccess.file_exists(Keys.FILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Keys.FILE))

	print("Updates batch: ", checks, " checks, failures ", failures)
	quit(int(failures > 0))


func _test_concept_c_and_sandbags(game: DemoMatch) -> void:
	var vis := game.arena.get_node("MinimalVisuals") as OutpostMinimalVisuals
	check(vis.boss_step_color == Color("#4a535e"), "Concept C step color")
	check(vis.boss_sand_color == Color("#3b434d"), "Concept C sand color")
	check(vis.boss_core_color == Color("#313842"), "Concept C core color")
	check(vis.boss_sigil_color == Color("#f2c44d"), "Concept C gold sigil color")
	check(vis.boss_outline_color == Color("#141920"), "Concept C outline color")

	var center: Vector2 = game.arena.get_node("Objectives/BossSpawn").position
	var names := ["Body13", "Body16", "Body23", "Body15"]
	var dists := PackedFloat32Array()
	var shapes := []
	for n in names:
		var body := game.arena.get_node("CoverCrates/" + n) as StaticBody2D
		dists.append(body.position.distance_to(center))
		check(body.scale.is_equal_approx(Vector2.ONE), n + " uniform body scale 1")
		var spr := body.get_node("Sprite2D") as Sprite2D
		check(spr.position.is_zero_approx() and spr.scale.is_equal_approx(Vector2(2.8, 2.8)), n + " centered uniform sprite")
		var c1 := body.get_node("CollisionShape2D") as CollisionShape2D
		var c2 := body.get_node("CollisionShape2D2") as CollisionShape2D
		shapes.append([c1.shape.size, c2.shape.size, c1.position, c2.position])
	for i in range(1, dists.size()):
		check(is_equal_approx(dists[i], dists[0]), "sandbag equidistant %d" % i)
		check(shapes[i] == shapes[0], "sandbag identical collider %d" % i)


func _live_drop_count(parent: Node) -> int:
	var n := 0
	for child in parent.get_children():
		if not child.is_queued_for_deletion():
			n += 1
	return n


func _test_empty_gun_despawn(game: DemoMatch) -> void:
	var pawn := game.player
	var start_drops := _live_drop_count(game.world_drops)

	# Fill slot 1 so pickup replaces equipped slot 0 instead of filling slot 1.
	pawn.guns[1] = pawn._make_gun(RIFLE)
	pawn._refresh_equipment()

	# Swap with 0 mag + 0 reserve: gun should disappear.
	var empty_gun := pawn.get_gun_in_slot(0)
	empty_gun.magazine_ammo = 0
	empty_gun.reserve_ammo = 0
	pawn.equip(0)
	pawn.pick_up(ItemDrop.spawn(game.world_drops, pawn.global_position, RIFLE), game)
	check(_live_drop_count(game.world_drops) == start_drops, "empty gun does not spawn drop on swap")
	check(empty_gun.is_queued_for_deletion(), "empty swapped gun queued for deletion")

	# Swap with 1 reserve bullet: should still drop.
	var partial_gun := pawn.get_gun_in_slot(0)
	partial_gun.magazine_ammo = 0
	partial_gun.reserve_ammo = 1
	pawn.pick_up(ItemDrop.spawn(game.world_drops, pawn.global_position, RIFLE), game)
	check(_live_drop_count(game.world_drops) == start_drops + 1, "gun with 1 reserve still drops on swap")
	var kept_drop := game.world_drops.get_child(-1) as ItemDrop
	kept_drop.queue_free()

	# Death drop with 0/0 gun vs 1/0 gun.
	var death_drops_before := _live_drop_count(game.world_drops)
	var g0 := pawn.get_gun_in_slot(0)
	g0.magazine_ammo = 0
	g0.reserve_ammo = 0
	var g1 := pawn.get_gun_in_slot(1)
	g1.magazine_ammo = 1
	g1.reserve_ammo = 0
	pawn.melee = null
	pawn.cards.clear()
	pawn.grenades.clear()
	pawn.release_loadout(game)
	check(g0.is_queued_for_deletion() and not g1.is_queued_for_deletion(), "death frees empty gun and keeps loaded gun")
	check(_live_drop_count(game.world_drops) == death_drops_before + 1, "death spawns only the non-empty gun")
	game.world_drops.get_child(-1).queue_free()
	game._spawn(pawn, 0.0)


func _test_respawn_progression(game: DemoMatch) -> void:
	game.phases = PackedInt32Array([0, 0])
	var expected := [
		[0.0, "pistol_standard"],
		[119.0, "pistol_standard"],
		[120.0, "pistol_rapid_t2"],
		[239.0, "pistol_rapid_t2"],
		[240.0, "rifle_t1_navy_copper"],
		[359.0, "rifle_t1_navy_copper"],
		[360.0, "rifle_t1_ice_blue"],
		[479.0, "rifle_t1_ice_blue"],
		[480.0, "rifle_t2_ak_47"],
		[599.0, "rifle_t2_ak_47"],
	]
	for entry in expected:
		game.time_left = game.match_seconds - float(entry[0])
		game._spawn(game.player, 0.0)
		var base := game.player.get_gun_in_slot(0).definition.resource_path.get_file().get_basename()
		check(base == entry[1], "time %.0fs starter is %s (got %s)" % [entry[0], entry[1], base])
		check(game.phases[0] == 0, "Option A: time milestone does not mutate side loot phase at %.0fs" % entry[0])

	# Flag loss jumps ahead to tier 2 at t=60s; crossing t=120s and t=240s stays tier 2.
	game.phases[0] = 2
	for t in [60.0, 120.0, 240.0]:
		game.time_left = game.match_seconds - t
		check(game.respawn_gun_tier(0) == 2, "flag-loss tier 2 preserved at %.0fs" % t)
	# Crossing t=360s advances to tier 3 without lowering or changing phases[0].
	game.time_left = game.match_seconds - 360.0
	check(game.respawn_gun_tier(0) == 3 and game.phases[0] == 2, "time advances beyond flag-loss tier cleanly")
	game.phases = PackedInt32Array([0, 0])
	game.time_left = game.match_seconds


func _test_stealth_exposure(game: DemoMatch) -> void:
	var pawn := game.player
	var foe := game.bots[0]
	game._spawn(pawn, 0.0)
	pawn.global_position = game.arena.get_node("Objectives/BossSpawn").global_position
	foe.global_position = pawn.global_position + Vector2(200, 0)
	pawn.melee = KNIFE
	pawn.cards.clear()
	pawn.cards.add(VEIL, 1)
	pawn.cards.add(HEAL, 1)
	pawn.grenades.clear()
	pawn.grenades.add(FRAG, 2)

	# Casting INVISIBILITY must NOT expose the caster when cast completes.
	pawn.equip(3)
	pawn.select_stack(0)
	pawn.attack(pawn.global_position, true, false, game.combat)
	pawn.tick(VEIL.cast_time + 0.05, game.combat)
	check(pawn.is_stealthed() and not pawn.is_cloak_exposed(), "casting invisibility stays fully stealthed")

	# Casting another spell (HEAL) exposes during cast and briefly after completion.
	pawn.health = 100.0
	pawn._spell_cooldown = 0.0
	pawn.attack(pawn.global_position, true, false, game.combat)
	pawn.update_visibility(foe, game.combat)
	check(pawn.is_cloak_exposed() and pawn.visual.visible and pawn.visual.modulate.a < 0.5, "casting heal exposes during windup")
	pawn.tick(HEAL.cast_time + 0.05, game.combat)
	check(pawn.is_cloak_exposed(), "casting heal stays exposed briefly after cast")
	pawn.tick(0.5, game.combat)
	check(pawn.is_stealthed(), "re-stealths after spell cast")

	# Melee swing exposes while swinging and re-stealths afterwards.
	pawn.equip(2)
	pawn.attack(foe.global_position, true, false, game.combat)
	check(pawn.is_cloak_exposed(), "melee swing exposes cloak")
	pawn.tick(0.5, game.combat)
	check(pawn.is_stealthed(), "re-stealths after melee swing")

	# Grenade prime exposes while holding; re-stealths after throw cooldown.
	pawn.equip(4)
	pawn.attack(foe.global_position, true, true, game.combat)
	check(pawn.is_cloak_exposed(), "priming grenade exposes cloak")
	pawn.attack(foe.global_position, false, false, game.combat)
	check(pawn.is_cloak_exposed(), "throwing grenade exposes briefly")
	pawn.tick(0.5, game.combat)
	check(pawn.is_stealthed(), "re-stealths after grenade throw")

	# Carrying own flag also exposes for the whole duration.
	game.flags[0].give_to(pawn)
	pawn.update_visibility(foe, game.combat)
	check(pawn.is_cloak_exposed() and pawn.visual.visible and pawn.visual.modulate.a < 0.5, "carrying own flag exposes cloak")
	game.flags[0].set_base()
	check(pawn.is_stealthed(), "returning own flag re-stealths cloak")


func _test_crosshair_preferences(game: DemoMatch) -> void:
	var layer := game.get_node("HUD")
	var prefs = layer.preferences
	var ch: Crosshair = layer.crosshair
	check(prefs.tabs.size() == 6 and prefs.tabs[5].text == "Tâm ngắm", "crosshair tab appended at index 5")
	prefs._select(5)
	check(is_instance_valid(prefs.crosshair_preview), "live crosshair preview created")
	var saved_style: int = prefs.applied.crosshair.style
	prefs.draft.crosshair.style = 3
	prefs.draft.crosshair.color = "#ff5a5f"
	prefs.draft.crosshair.scale = 1.5
	prefs.draft.crosshair.thickness = 3.0
	prefs.draft.crosshair.outline = false
	prefs.draft.crosshair.dynamic = false
	prefs._preview(prefs.draft)
	check(ch.style == 3 and ch.color_hex == "#ff5a5f" and is_equal_approx(ch.scale_factor, 1.5) and is_equal_approx(ch.thickness, 3.0) and not ch.outline and not ch.dynamic_spread, "live preview applies crosshair config")
	prefs.cancel()
	check(ch.style == saved_style, "cancel reverts crosshair preview")

	# Test commit + ConfigFile persistence round-trip.
	prefs.draft.crosshair.style = 2
	prefs.draft.crosshair.color = "#ffd84d"
	prefs.commit()
	var cfg := ConfigFile.new()
	check(cfg.load(Keys.FILE) == OK and int(cfg.get_value("crosshair", "style", -1)) == 2 and str(cfg.get_value("crosshair", "color", "")) == "#ffd84d", "crosshair persisted to ConfigFile")
	prefs._restore()
	check(prefs.draft.crosshair.style == 0 and prefs.draft.crosshair.color == "#54dcff", "restore resets crosshair defaults")
