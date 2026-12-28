extends SceneTree
## Optional rendered comparison. Same camera and 10 pawns in both samples.
const MAIN := preload("res://game/playtest/outpost_minimal_playtest.tscn")
const RIFLE := preload("res://game/weapons/rifles/rifle_t1_ice_blue.tres")
const SMOKE := preload("res://game/weapons/shared/smoke_t1.tres")
const FIRE := preload("res://game/weapons/shared/incendiary_t3.tres")
const ICE := preload("res://game/weapons/shared/ice_wall_card_t2.tres")
const MID := Vector2(8700,3650)
var game: DemoMatch


func _initialize() -> void:
	run.call_deferred()


func measure(stress: bool) -> void:
	var start := Time.get_ticks_usec()
	var frames := 0
	var next := 0
	while Time.get_ticks_usec() - start < 2500000:
		if stress and Time.get_ticks_usec() >= next:
			for p in game.combat.pawns:
				p.equipped_gun.magazine_ammo = 20
				p.attack(p.global_position + (p.position-MID), true, true, game.combat)
			next = Time.get_ticks_usec() + 95000
		await process_frame
		frames += 1
	var ms := float(Time.get_ticks_usec()-start) / (1000 * frames)
	print("PROFILE stress=",stress," ",frames," frames, mean ms ",ms," FPS ",1000.0/ms)


func run() -> void:
	if DisplayServer.get_name() == "headless":
		print("Requires a graphical renderer.")
		quit(2)
		return
	game = MAIN.instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	game.start_round()
	for i in game.combat.pawns.size():
		var p := game.combat.pawns[i]
		var dir := Vector2.from_angle(i * TAU / 10)
		p.position = MID + dir*480
		p.equipped_gun.definition = RIFLE
		p.aim_at(p.position + dir * 1000)
		p.spawn_protection = 5
	await create_timer(0.6).timeout
	await measure(false)
	for i in [-1,1]:
		game.combat.detonate(MID + Vector2(-850, i*470),SMOKE,{})
		game.combat.detonate(MID + Vector2(1000, i*420),FIRE,HitDamage.origin(game.player, &"grenade",true,FIRE))
		game.combat.cast_ice_wall(game.player,ICE,MID + Vector2(0,i*270),0.15)
	await create_timer(0.42).timeout
	await measure(true)
	game.queue_free()
	await process_frame
	await process_frame
	quit()
