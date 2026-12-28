extends SceneTree
## One server and two WebSocket clients. Pass --capture=<folder> to rendered clients.
class Session extends "res://game/network/local_session.gd":
	const RIFLE := preload("res://game/weapons/rifles/rifle_t1_ice_blue.tres")
	const SMOKE := preload("res://game/weapons/shared/smoke_t1.tres")
	const BURN := preload("res://game/weapons/shared/incendiary_t3.tres")
	const ICE := preload("res://game/weapons/shared/ice_wall_card_t2.tres")
	const HEAL := preload("res://game/weapons/shared/heal_card_t2.tres")
	const BLAST := preload("res://game/weapons/shared/explosion_card_t1.tres")
	const Field := preload("res://game/weapons/effects/grenade_field.gd")
	const Mask := preload("res://game/weapons/effects/spell_mask.gd")
	const MID := Vector2(8700, 3650)
	var time := 0.0
	var start_ms := 0
	var start_frame := 0
	var sent := {}
	var observed := {"swap":false,"previous":false,"dry":false,"reload":false,"hold":false,
			"radar":false,"expiry":false,"heal":false,"ice":false,"fire":false,"blast":false}

	func _new_round() -> void:
		super()
		game.countdown = 0.75
		game.dev_freeze_bots = true

	func _edge(label: String) -> bool:
		if sent.has(label): return false
		sent[label] = true
		return true

	func _read_input() -> Array:
		var move := Vector2.ZERO
		var aim := MID + Vector2(0,-1000)
		var keys := 0
		var slot := -1
		if seat == 0:
			if time >= 0.24 and _edge("swap"):
				keys = SWAP
			elif time >= 0.48 and _edge("knife"):
				slot = 2
			elif time >= 0.7 and _edge("previous"):
				keys = PREVIOUS
			elif time >= 1.1 and time < 1.8:
				slot = 0 if _edge("rifle") else -1
				keys = FIRE | (TRIGGER if _edge("start") else 0)
			elif time >= 2.0:
				keys = FIRE | (TRIGGER if _edge("reload") else 0)
			if time >= 1.4 and time < 1.85:
				move = Vector2.DOWN
		elif time > 0.3 and _edge("heal"):
			slot = 3
			keys = TRIGGER
		return [move, aim, keys, slot, -1, Vector2i(-1,0), 0.0]

	func _physics_process(dt: float) -> void:
		super(dt)
		if game == null or game.state != DemoMatch.State.PLAYING: return
		var p := game.combat.pawns[0]
		var other := game.combat.pawns[1]
		if server and time == 0.0:
			p.position = MID + Vector2.LEFT * 620
			other.position = MID + Vector2.RIGHT * 420
			p.guns[1] = p._make_gun(RIFLE)
			p.guns[1].magazine_ammo = 1
			p.guns[1].reserve_ammo = 10
			other.health = 90
			other.cards.add(HEAL,1)
			game.combat.detonate(p.position, SMOKE, {})
			for i in range(1,4):
				game.combat.detonate(MID + Vector2(-1120, -1000 + i*500), SMOKE, {})
				game.combat.detonate(MID + Vector2(910,-1020 + i*510), BURN, HitDamage.origin(other,&"grenade",true,BURN))
			game.combat.cast_ice_wall(p,ICE,MID,1.1)
		if time == 0:
			start_ms = Time.get_ticks_msec()
			start_frame = Engine.get_frames_drawn()
		time += dt
		if server and time > 1.7 and _edge("burst"):
			game.combat.cast_explosion(p,BLAST,MID+Vector2(0,-420))
		if p.equipped_slot == 1 and p.guns[0] and p.guns[0].definition == RIFLE:
			if time < 0.58: observed.swap = true
			if time > 0.65: observed.previous = true
		if p.equipped_slot == 0 and p.equipped_gun and p.equipped_gun.definition == RIFLE:
			if time > 1.45 and time < 1.78 and p.equipped_gun.magazine_ammo==0 and not p.equipped_gun.is_reloading():
				observed.dry = true
			if p.equipped_gun.is_reloading(): observed.reload = true
			if time > 4 and p.equipped_gun.magazine_ammo == 10 and p.shot_serial == 1: observed.hold = true
		if p.radar_point.is_finite() and p.radar_point.distance_to(p.position)>170: observed.radar = true
		if time > 4.5 and observed.radar and not p.radar_point.is_finite(): observed.expiry = true
		if other.health > 90 and other.health < 175 and other.heal_left > 0 and other.buff_order.size() == 1: observed.heal = true
		if not get_tree().get_nodes_in_group("ice_walls").is_empty(): observed.ice = true
		for n in game.get_children() + game.combat.get_children():
			if n is Field and n.flames.size() > 0: observed.fire = true
			if n is Mask: observed.blast = true
		if time > 1.85 and not server and DisplayServer.get_name() != "headless" and _edge("picture"):
			for arg in OS.get_cmdline_user_args():
				if arg.begins_with("--capture="):
					get_viewport().get_texture().get_image().save_png(arg.trim_prefix("--capture=").path_join("client%d.png"%seat))
		if time > (5.2 if server else 5.45):
			set_physics_process(false)
			var rendered := Engine.get_frames_drawn() - start_frame
			if rendered > 0:
				var frame_ms := float(Time.get_ticks_msec()-start_ms)/rendered
				print("Client ", seat, " mean ms ", frame_ms, " FPS ", 1000.0/frame_ms)
			var success := not observed.values().has(false)
			print("COMBAT ", seat, " ", observed, " PASS=",success)
			if server:
				get_tree().create_timer(2.5).timeout.connect(func(): get_tree().quit(int(not success)))
			else:
				get_tree().quit(int(not success))

func _initialize() -> void:
	var session := Session.new()
	session.name = "LocalSession"
	root.add_child.call_deferred(session)
	create_timer(24.0).timeout.connect(func(): quit(2))
