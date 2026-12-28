extends SceneTree
## Run once with -- --server and twice without, all with the same --port=... .
class ArcanaSession extends "res://game/network/local_session.gd":
	const VEIL := preload("res://game/weapons/shared/invisibility_card_t3.tres")
	const SPEED := preload("res://game/weapons/shared/haste_card_t2.tres")
	const HE := preload("res://game/weapons/shared/he_t2.tres")
	const BURN := preload("res://game/weapons/shared/incendiary_t3.tres")
	const COLD := preload("res://game/weapons/shared/cryo_t2.tres")
	const Field := preload("res://game/weapons/effects/grenade_field.gd")
	var time := 0.0
	var sent := {}
	var expected := {"cloak":false, "wind":false, "fire":false, "round":false, "cryo":false, "he":false, "visible":false}

	func _new_round() -> void:
		super()
		game.countdown = 0.5
		game.dev_freeze_bots = true
		game.player.position = Vector2(8090, 3650)
		game.bots[0].position = Vector2(9270, 3650)
		game.player.cards.add(VEIL, 1)
		game.player.cards.add(SPEED, 1)

	func _read_input() -> Array:
		var slot := -1
		var keys := 0
		var move := Vector2.ZERO
		var aim := game.player.position + Vector2.RIGHT * 1500
		if seat == 0:
			if time > 0.15 and not sent.has("cloak"):
				slot = 3
				keys = TRIGGER
				sent.cloak = true
			elif time > 1.25 and not sent.has("speed"):
				keys = TRIGGER
				sent.speed = true
			elif time > 1.75 and not sent.has("round"):
				slot = 0
				keys = TRIGGER | FIRE
				sent.round = true
			if time > 2.2 and time < 2.8:
				move = Vector2.DOWN
		return [move, aim, keys, slot, -1, Vector2i(-1,0), 0.0]

	func _physics_process(dt: float) -> void:
		super(dt)
		if game == null or game.state != DemoMatch.State.PLAYING: return
		time += dt
		var p := game.combat.pawns[0]
		if server:
			if time > 1.8 and not sent.has("fields"):
				sent.fields = true
				for item in [HE, BURN, COLD]:
					game.combat.detonate(Vector2(8870,3650), item, HitDamage.origin(p, &"grenade", true, item))
		# The dedicated server simulates buffs but skips DemoPawn.update_visibility().
		if server:
			if p.is_stealthed() and p.global_position.x > 0:
				expected.cloak = true
				if p.haste_left > 0.0 and is_equal_approx(p.haste_bonus, SPEED.speed_bonus):
					expected.wind = true
			elif time > 5.7 and expected.cloak and p.cloak_left <= 0.0 and p.global_position.x > 0:
				expected.visible = true
		elif p.cloak_left > 0.0:
			if seat == 1 and p.is_stealthed():
				expected.cloak = not p.visual.visible and p.global_position.x < 0
			elif seat == 0:
				expected.cloak = p.visual.visible and p.visual.modulate.a < 0.5 and p.global_position.x > 0
			if p.is_stealthed() and p.haste_left > 0.0 and (p._wind.visible if seat == 0 else not p._wind.visible):
				expected.wind = true
		elif time > 5.7 and p.visual.visible and p.global_position.x > 0 and p.visual.modulate.a == 1:
			expected.visible = true
		for node in game.get_children() + game.combat.get_children():
			if node is Field:
				if node.definition == HE: expected.he = true
				if node.definition == BURN: expected.fire = true
				if node.definition == COLD: expected.cryo = true
			if p.cloak_left > 0 and (node is Projectile or (node is Sprite2D and node.texture == game.respawn_guns[0].projectile_texture)):
				expected.round = true
		if time > (6.0 if server else 6.3):
			set_physics_process(false)
			var failed := expected.values().has(false)
			print("ARCANA ",seat," ",expected," PASS=",not failed)
			if server:
				get_tree().create_timer(2.0).timeout.connect(func(): get_tree().quit(int(failed)))
			else:
				get_tree().quit(int(failed))


func _initialize() -> void:
	var session := ArcanaSession.new()
	session.name = "LocalSession"
	root.add_child.call_deferred(session)
	create_timer(23.0).timeout.connect(func(): quit(2))
