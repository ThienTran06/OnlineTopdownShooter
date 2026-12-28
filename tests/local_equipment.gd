extends SceneTree
## Two real WS clients interact with deterministic drops, spells and the same boss.
class GearSession extends "res://game/network/local_session.gd":
	const ICE := preload("res://game/weapons/shared/ice_wall_card_t2.tres")
	const SMOKE := preload("res://game/weapons/shared/smoke_t1.tres")
	const BEAM := preload("res://game/weapons/pistols/pistol_cyan_beam_t3.tres")
	const KNIFE := preload("res://game/weapons/shared/knife_t1.tres")
	const FRAG := preload("res://game/weapons/shared/frag_t1.tres")
	var time := 0.0
	var expected := {"drop":false, "knife":false, "cast":false, "ice":false, "grenade":false, "cloud":false, "beam":false, "frag":false, "boss":false}
	var sent := {}

	func _new_round() -> void:
		super()
		game.dev_freeze_bots = true
		game.countdown = 1.0
		game.player.position = Vector2(8060,3660)
		game.bots[0].position = Vector2(9310,3660)
		for def in [KNIFE, ICE, SMOKE, BEAM]:
			ItemDrop.spawn(game.world_drops,game.player.position,def)
		ItemDrop.spawn(game.world_drops,game.bots[0].position,FRAG)

	func _read_input() -> Array:
		var step := -1
		var equip := -1
		var keys := 0
		var aim := game.player.global_position + Vector2.DOWN * 430
		if time < 1.3:
			step = int(time / 0.25)
			if step < 4:
				keys = TAKE
		elif time < 1.9:
			step = 10
			equip = 2
			keys = TRIGGER
		elif time < 2.75:
			step = 11
			equip = 3
			keys = TRIGGER
		elif time < 3.72:
			step = 12
			equip = 4
			keys = TRIGGER | FIRE
			aim = game.player.global_position + Vector2.UP * 620
		elif time > 4.2 and time < 7.4:
			step = 13
			equip = 1
			keys = TRIGGER | FIRE
		if sent.has(step):
			keys &= FIRE
			equip = -1
		sent[step] = true
		return [Vector2.ZERO, aim, keys, equip, -1, Vector2i(-1,0), PI/4]

	func _physics_process(dt: float) -> void:
		super(dt)
		if game == null or game.state != DemoMatch.State.PLAYING: return
		time += dt
		if server and time > 8 and not is_instance_valid(game.boss): game._spawn_boss()
		var p := game.combat.pawns[0]
		if p.guns[1] and p.guns[1].definition == BEAM: expected.drop = true
		if p._strike_time >= 0: expected.knife = true
		if p._spell != null: expected.cast = true
		if game.combat.smokes.size() > 0: expected.cloud = true
		if is_instance_valid(game.boss): expected.boss = true
		for node in game.get_children() + game.combat.get_children():
			if node.is_in_group("ice_walls"): expected.ice = true
			if node is FragShard: expected.frag = true
			if node is ThrownGrenade or (node is Sprite2D and node.texture == SMOKE.thrown_texture): expected.grenade = true
			if node is SustainedBeam and node.is_firing: expected.beam = true
		if is_instance_valid(p.equipped_gun) and is_instance_valid(p.equipped_gun._sustained_beam) and p.equipped_gun._sustained_beam.is_firing:
			expected.beam = true
		if time >= (8.8 if server else 9.4):
			set_physics_process(false)
			var failed := expected.values().has(false)
			print("EQUIPMENT ",seat," ",expected," PASS=",not failed)
			if server:
				get_tree().create_timer(3.0).timeout.connect(func(): get_tree().quit(int(failed)))
			else:
				get_tree().quit(int(failed))

func _initialize() -> void:
	var session := GearSession.new()
	session.name = "LocalSession"
	root.add_child.call_deferred(session)
	create_timer(28.0).timeout.connect(func(): quit(2))
