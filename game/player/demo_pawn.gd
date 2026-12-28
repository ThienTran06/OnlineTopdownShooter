class_name DemoPawn
extends PlayerPawn

signal inventory_changed

@export var gun_scene: PackedScene
const DEFAULT_POSES := [
	preload("res://game/player/poses/hero.tres"),
	preload("res://game/player/poses/terrorist.tres"),
]

@export_enum("Blue", "Red") var team_id := 0
@export var max_health := 200.0

var dev_invincible := false
var health := 0.0
var frost := preload("res://game/weapons/effects/frost_slow.gd").new()
var alive := false
var spawn_protection := 0.0
var respawn_remaining := 0.0
var flag_cooldown := 0.0
var carrying_own_flag := false
var carrying_flag := false
var base_team := -1
var kills := 0
var deaths := 0
var captures := 0
var life_serial := 0
var server_only := false
var callsign := ""
var kill_streak := 0
var reward_charge := 0
var revealed_for := 0.0
var cloak_left := 0.0
var _cloak_reveal_timer := 0.0
var _network_cloak_exposed := false
var haste_left := 0.0
var haste_bonus := 0.0
var heal_serial := 0
var heal_left := 0.0
var heal_amount := 0
var burn_left := 0.0
var hit_flash := 0.0
var buff_order := PackedInt32Array()
var buff_lengths := Vector3(3, 5, 5)
var _wind := preload("res://game/weapons/effects/tailwind.gd").new()
var primed: GrenadeDefinition
var prime_time := 0.0
var _prime_index := -1
const REST_HAND := Vector2(-7, 9)
var previous_slot := -1
var radar_point := Vector2.INF
var blind_point := Vector2.INF
var view_aspect := 16.0 / 9.0
var view_smoke := 0.0
var view_rect := Rect2()
var shot_serial := 0
var shot_origin := Vector2.ZERO
var shot_time := -INF
var shot_gun: Gun
var guns: Array[Gun] = [null, null]
var melee: MeleeDefinition
var cards := ConsumableBox.new(5)
var grenades := ConsumableBox.new(4)

var _melee_cooldown := 0.0
var _grenade_cooldown := 0.0
var _spell_cooldown := 0.0
var _stab_delay := -1.0
var _stab_direction: Vector2
var _spell_delay := -1.0
var _spell: SpellCardDefinition
var _spell_target: Vector2
var ice_angle := 0.0
var _cast_angle := 0.0
var _telegraph: DemoBlast

@onready var held_item: Sprite2D = $Visual/Hand/Item
@onready var floating_weapon := $Visual/FloatingWeapon
var _strike_time := -1.0
var _strike_hit := false
var _bob_time := 0.0
var _shot_remaining := 0.0
var _shot_scale := 1.0
var _step_distance := 0.0
var _terrain_ready := false
var _bridge_rects: Array[Rect2] = []
var _boss_rects: Array[Rect2] = []


func _ready() -> void:
	if poses == null:
		poses = DEFAULT_POSES[team_id]
	equipped_slot = 0
	set_physics_process(false)
	add_to_group(&"demo_pawns")
	add_child(_wind)
	_refresh_equipment()



func note_fire(origin: Vector2) -> void:
	shot_time = get_parent().combat_time if get_parent() is DemoMatch else 0.0
	shot_origin = origin
	shot_gun = equipped_gun
	shot_serial += 1
	var reveal_duration := 0.35
	if is_instance_valid(equipped_gun) and equipped_gun.definition != null:
		reveal_duration = maxf(equipped_gun.definition.shot_interval + 0.15, 0.35)
	expose_cloak(reveal_duration)
	reveal_use()
	var game := get_parent() as DemoMatch
	if game != null:
		var inside := game.combat.in_smoke(global_position)
		radar_point = origin if inside and not is_stealthed() else Vector2.INF
		blind_point = origin if is_stealthed() or game.combat.exposure(self) < 0.5 else Vector2.INF


func on_round_fired(definition: GunDefinition, origin := Vector2.INF) -> void:
	note_fire(equipped_gun.muzzle.global_position if not origin.is_finite() else origin)
	if not definition.automatic:
		_shot_remaining = definition.after_shot_seconds
		_shot_scale = definition.after_shot_speed_scale


func action_speed_scale() -> float:
	var factor := super.action_speed_scale()
	if _shot_remaining > 0.0:
		factor = minf(factor, _shot_scale)
	if primed != null:
		factor = minf(factor, primed.prime_speed_scale)
	if _spell != null:
		factor = minf(factor, _spell.cast_speed_scale)
	return factor


func get_team_id() -> int:
	return team_id


func get_gun_in_slot(slot: int) -> Gun:
	if slot >= 0 and slot < guns.size():
		return guns[slot]
	return null


func swap_guns() -> void:
	var first := guns[0]
	guns[0] = guns[1]
	guns[1] = first
	if equipped_slot in [0, 1]:
		equipped_slot = 1 - equipped_slot
	if previous_slot in [0, 1]:
		previous_slot = 1 - previous_slot
	inventory_changed.emit()
	equipped_gun_changed.emit(equipped_gun)
	OutpostAudio.play_weapon_switch(self, equipped_slot)


func equip_previous() -> void:
	if previous_slot >= 0:
		equip(previous_slot)


func equip(slot: int) -> void:
	if slot == equipped_slot or slot < 0 or slot > 4:
		return
	if is_instance_valid(equipped_gun):
		equipped_gun.holster()
	cancel_cast()
	cancel_throw()
	_stab_delay = -1.0
	_strike_time = -1.0
	$Visual/Hand.position = Vector2.ZERO
	previous_slot = equipped_slot
	equipped_slot = slot
	_refresh_equipment()
	OutpostAudio.play_weapon_switch(self, slot)


func walk_speed() -> float:
	var slow := 0.85 if base_team >= 0 and base_team != team_id and spawn_protection <= 0.0 else 1.0
	slow = minf(slow, frost.factor)
	return get_effective_move_speed() * slow


func move_and_aim(direction: Vector2, aim: Vector2, delta: float) -> void:
	var previous := global_position
	var speed := walk_speed()
	velocity = direction.limit_length() * speed
	move_and_slide()
	# Replicas derive their own footsteps, ripples, wind and tint from the snapshot.
	if server_only:
		if _strike_time < 0.0: aim_at(aim, delta)
		return
	var moved := global_position.distance_to(previous)
	if not is_stealthed():
		_update_water_ripples(delta, moved)
	if alive and moved > 0.1 and (not is_stealthed() or OutpostAudio.is_local_actor(self)):
		_step_distance += moved
		if _step_distance >= 225.0:
			_step_distance = fmod(_step_distance, 225.0)
			OutpostAudio.play_footstep(self, _detect_surface())
	if _strike_time < 0.0:
		aim_at(aim, delta)


func _detect_surface() -> StringName:
	if not _water_zones.is_empty():
		return &"water"
	if not _terrain_ready:
		var match_node := get_parent()
		if match_node != null and match_node.get("arena") != null:
			var visuals = match_node.arena.get_node_or_null("MinimalVisuals")
			if visuals != null:
				if visuals.has_method(&"bridge_decks"):
					_bridge_rects = visuals.bridge_decks()
				if visuals.has_method(&"boss_footprint"):
					_boss_rects = visuals.boss_footprint()
		_terrain_ready = true
	if base_team >= 0:
		return &"concrete"
	for r: Rect2 in _bridge_rects:
		if r.has_point(global_position):
			return &"concrete"
	for r: Rect2 in _boss_rects:
		if r.has_point(global_position):
			return &"sand"
	return &"grass"


func get_effective_move_speed() -> float:
	var boost := maxf(haste_bonus, 0.15 if carrying_own_flag else 0.0)
	return super.get_effective_move_speed() * (1.0 + boost)


func is_cloak_exposed() -> bool:
	if cloak_left <= 0.0:
		return false
	if _network_cloak_exposed or carrying_flag or _cloak_reveal_timer > 0.0:
		return true
	if primed != null or _strike_time >= 0.0 or _stab_delay >= 0.0:
		return true
	if _spell != null and _spell.effect != SpellCardDefinition.Effect.INVISIBILITY:
		return true
	if is_instance_valid(equipped_gun) and equipped_gun.is_active_firing():
		return true
	return false


func is_stealthed() -> bool:
	return cloak_left > 0.0 and not is_cloak_exposed()


func expose_cloak(duration := 0.35) -> void:
	if cloak_left > 0.0:
		_cloak_reveal_timer = maxf(_cloak_reveal_timer, duration)


func update_visibility(viewer: DemoPawn, _combat: DemoCombat) -> void:
	if server_only: return
	var hidden := is_stealthed() and team_id != viewer.team_id
	visual.visible = alive and not hidden
	var tint := Color(0.77, 0.78, 1, 0.38) if cloak_left > 0.0 else Color.WHITE
	$FootShadow.visible = visual.visible and cloak_left <= 0.0
	if hit_flash > 0.0:
		tint *= Color.WHITE.lerp(Color(2.8, 0.18, 0.13), minf(1.0, hit_flash / 0.1))
	if tint != visual.modulate:
		visual.modulate = tint
	_wind.sample(global_position, haste_left > 0.0 and visual.visible, tint.a,
			frost.factor < 1.0 and visual.visible, burn_left > 0.0 and visual.visible)


func _push_buff(index: int, duration: float) -> void:
	var pos := buff_order.find(index)
	if pos >= 0:
		buff_order.remove_at(pos)
	buff_order.insert(0, index)
	buff_lengths[index] = duration


func _tick_buffs(delta: float) -> void:
	hit_flash = maxf(0, hit_flash - delta)
	burn_left = maxf(0, burn_left - delta)
	if heal_left > 0.0 and alive:
		var elapsed := minf(heal_left, delta)
		health = minf(max_health, health + elapsed * heal_amount / buff_lengths.x)
		heal_left -= elapsed
		if health >= max_health or heal_left < 0.000001:
			heal_left = 0.0
			health = snappedf(health, 0.000001)
	if buff_order.is_empty():
		return
	var times := Vector3(heal_left, cloak_left, haste_left)
	for i in range(buff_order.size() - 1, -1, -1):
		if times[buff_order[i]] <= 0.0:
			buff_order.remove_at(i)


func _clear_buffs() -> void:
	buff_order.clear()
	heal_left = 0
	burn_left = 0
	hit_flash = 0
	blind_point = Vector2.INF
	radar_point = Vector2.INF
	view_smoke = 0.0
	cloak_left = 0.0
	_cloak_reveal_timer = 0.0
	_network_cloak_exposed = false
	haste_left = 0.0
	haste_bonus = 0.0
	visual.modulate = Color.WHITE
	_wind.sample(global_position, false, 1.0)


func reveal_use() -> void:
	revealed_for = 0.0 if is_stealthed() else 3.0


func tick(delta: float, combat: DemoCombat) -> void:
	frost.tick(delta)
	cloak_left = maxf(0.0, cloak_left - delta)
	_cloak_reveal_timer = 0.0 if cloak_left <= 0.0 else maxf(0.0, _cloak_reveal_timer - delta)
	haste_left = maxf(0.0, haste_left - delta)
	_tick_buffs(delta)
	if haste_left <= 0.0:
		haste_bonus = 0.0
	_shot_remaining = maxf(0.0, _shot_remaining - delta)
	_bob_time += delta
	revealed_for = maxf(0.0, revealed_for - delta)
	if revealed_for <= 0.0:
		radar_point = Vector2.INF
	if blind_point.is_finite() and not is_stealthed() and combat.exposure(self) >= 0.5:
		blind_point = Vector2.INF
	if primed != null:
		prime_time += delta
		_pose_throw()
		if prime_time + 0.000001 >= primed.fuse:
			_finish_throw(global_position, combat, true)
			if not alive:
				return
	flag_cooldown = maxf(0.0, flag_cooldown - delta)
	spawn_protection = maxf(0.0, spawn_protection - delta)
	_melee_cooldown = maxf(0.0, _melee_cooldown - delta)
	_grenade_cooldown = maxf(0.0, _grenade_cooldown - delta)
	_spell_cooldown = maxf(0.0, _spell_cooldown - delta)
	if _stab_delay >= 0.0:
		_stab_delay -= delta
		if _stab_delay <= 0.0:
			_stab_delay = -1.0
			_strike_hit = combat.stab(self, melee, _stab_direction)
			if _strike_hit:
				OutpostAudio.play_world(self, global_position, &"melee_knife_hit", 0.05)
	if floating_weapon.visible:
		if _strike_time >= 0.0:
			_strike_time += delta
			if _strike_time >= melee.hit_time + 0.15:
				_strike_time = -1.0
		floating_weapon.sample_attack(maxf(0.0, _strike_time), _strike_hit, _bob_time)
	if _spell_delay >= 0.0:
		_spell_delay -= delta
		if _spell_delay <= 0.0:
			match _spell.effect:
				SpellCardDefinition.Effect.SELF_HEAL:
					if _spell.aim_status(self, global_position, combat) != SpellCardDefinition.Aim.READY:
						cancel_cast()
						return
					heal_left = _spell.healing_seconds
					heal_amount = _spell.healing
					_push_buff(0, heal_left)
					heal_serial += 1
					add_child(preload("res://game/weapons/effects/heal_rays.gd").new())
					OutpostAudio.play_spell_cast(self, global_position, _spell.effect, _spell.rarity_stars)
				SpellCardDefinition.Effect.INVISIBILITY:
					cloak_left = _spell.buff_seconds
					_cloak_reveal_timer = 0.0
					_push_buff(1, cloak_left)
					radar_point = Vector2.INF
					OutpostAudio.play_spell_cast(self, global_position, _spell.effect, _spell.rarity_stars)
				SpellCardDefinition.Effect.HASTE:
					haste_left = _spell.buff_seconds
					_push_buff(2, haste_left)
					haste_bonus = _spell.speed_bonus
					OutpostAudio.play_spell_cast(self, global_position, _spell.effect, _spell.rarity_stars)
				SpellCardDefinition.Effect.ICE_WALL:
					if not combat.cast_ice_wall(self, _spell, _spell_target, _cast_angle):
						cancel_cast()
						return
				SpellCardDefinition.Effect.EXPLOSION:
					if not combat.cast_explosion(self, _spell, _spell_target):
						cancel_cast()
						return
					OutpostAudio.play_spell_cast(self, _spell_target, _spell.effect, _spell.rarity_stars)
			if _spell.effect != SpellCardDefinition.Effect.INVISIBILITY:
				expose_cloak(0.35)
			reveal_use()
			_spell_cooldown = _spell.cooldown
			cards.remove(cards.selected, 1)
			cancel_cast()
			_refresh_equipment()


func attack(aim: Vector2, pressed: bool, held: bool, combat: DemoCombat) -> void:
	if not alive or not _controls_enabled:
		return
	if is_instance_valid(equipped_gun):
		equipped_gun.handle_trigger(self, pressed, held, _end_protection)
		return
	if equipped_slot == 4:
		if pressed and primed == null and _grenade_cooldown <= 0.0 and not _fire_blocked_until_release:
			primed = grenades.selected_item() as GrenadeDefinition
			if primed != null:
				OutpostAudio.play_grenade_pin(self)
			_prime_index = grenades.selected
			prime_time = 0.0
		if primed != null and not held:
			_finish_throw(aim, combat, false)
		return
	if not pressed:
		return
	match equipped_slot:
		2:
			if melee != null and _melee_cooldown <= 0.0:
				_end_protection()
				expose_cloak(0.35)
				reveal_use()
				_melee_cooldown = melee.cooldown
				_stab_delay = melee.hit_time
				_stab_direction = visual.global_transform.y.normalized()
				_strike_time = 0.0
				_strike_hit = false
				OutpostAudio.play_world(self, global_position, &"melee_knife_swing", 0.06)
		3:
			_begin_cast(aim, combat)

func throw_progress() -> float:
	return clampf(prime_time / primed.full_power_time, 0.0, 1.0) if primed else 0.0


func _pose_throw() -> void:
	var t := ease(throw_progress(), 0.72)
	held_item.position = REST_HAND + Vector2(-5.0, 4.0 - primed.pullback) * t
	held_item.rotation = -0.65 * t


func cancel_throw() -> void:
	if primed == null:
		return
	primed = null
	_prime_index = -1
	prime_time = 0.0
	held_item.position = REST_HAND
	held_item.rotation = 0.0
	_fire_blocked_until_release = true


func _finish_throw(aim: Vector2, combat: DemoCombat, in_hand: bool) -> void:
	var definition := primed
	if definition == null or grenades.selected != _prime_index or grenades.selected_item() != definition:
		cancel_throw()
		return
	var power := throw_progress()
	var remaining := maxf(0.0, definition.fuse - prime_time)
	# Consume first so a lethal in-hand burst cannot drop this same grenade.
	grenades.remove(_prime_index, 1)
	cancel_throw()
	_fire_blocked_until_release = in_hand
	_end_protection()
	expose_cloak(0.35)
	reveal_use()
	_grenade_cooldown = 0.45
	_refresh_equipment()
	combat.throw_grenade(self, definition, aim, power, remaining)


func rotate_ice(steps: int) -> bool:
	if not alive or not _controls_enabled or equipped_slot != 3 or _spell != null:
		return false
	var card := cards.selected_item() as SpellCardDefinition
	if card == null or card.effect != SpellCardDefinition.Effect.ICE_WALL:
		return false
	ice_angle = fposmod(ice_angle + deg_to_rad(steps * card.rotation_step_degrees), PI)
	if is_equal_approx(ice_angle, PI):
		ice_angle = 0.0
	return true


func _begin_cast(aim: Vector2, combat: DemoCombat) -> void:
	if _spell_delay >= 0.0 or _spell_cooldown > 0.0:
		return
	var spell := cards.selected_item() as SpellCardDefinition
	if spell == null or spell.aim_status(self, aim, combat) != SpellCardDefinition.Aim.READY:
		return
	_end_protection()
	_spell_target = aim
	_cast_angle = ice_angle if spell.effect == SpellCardDefinition.Effect.ICE_WALL else 0.0
	_spell = spell
	_spell_delay = spell.cast_time
	if not spell.targets_self():
		_telegraph = combat.show_blast(aim, spell, spell.cast_time, true, _cast_angle)


func cancel_cast() -> void:
	_spell_delay = -1.0
	_spell = null
	if is_instance_valid(_telegraph):
		_telegraph.queue_free()
	_telegraph = null


func set_controls_enabled(enabled: bool) -> void:
	super.set_controls_enabled(enabled)
	if not enabled:
		cancel_cast()
		cancel_throw()


func take_damage(attack_data: Dictionary, amount: float, _where: Vector2) -> bool:
	if not alive or spawn_protection > 0.0 or (OS.is_debug_build() and dev_invincible):
		return false
	var is_self: bool = attack_data["source"] == get_instance_id()
	if attack_data["team"] == team_id and (not is_self or not attack_data["allow_self"]):
		return false
	var before := health
	health = maxf(0.0, health - amount * (0.8 if base_team == team_id else 1.0))
	var item = attack_data.get("item")
	if before > health:
		hit_flash = 0.14
		if item is GunDefinition or item is MeleeDefinition:
			var game := get_parent() as DemoMatch
			if game != null:
				var spray := BloodOoze.new()
				spray.victim = self
				game.add_child(spray)
				spray.trigger(global_position, attack_data.get("incoming", Vector2.ZERO),
						BloodOoze.quantity(before - health, game.blood_limits))
	if health <= 0.0:
		alive = false
		get_parent().on_pawn_killed(self, attack_data["source"], attack_data)
	return true


func spawn_at(point: Vector2, starting_gun: GunDefinition, protection: float) -> void:
	_clear_buffs()
	carrying_flag = false
	carrying_own_flag = false
	life_serial += 1
	previous_slot = -1
	shot_time = -INF
	shot_gun = null
	reward_charge = 0
	kill_streak = 0
	_shot_remaining = 0.0
	revealed_for = 0.0
	_fire_blocked_until_release = false
	$Visual/Hand.position = Vector2.ZERO
	global_position = point
	velocity = Vector2.ZERO
	health = max_health
	frost.clear()
	alive = true
	flag_cooldown = 0.0
	respawn_remaining = 0.0
	_melee_cooldown = 0.0
	_grenade_cooldown = 0.0
	_spell_cooldown = 0.0
	_water_zones.clear()
	spawn_protection = protection
	collision_layer = 2
	body.modulate = Color.WHITE
	visual.show()
	$FootShadow.show()
	guns[0] = _make_gun(starting_gun)
	equipped_slot = 0
	_refresh_equipment()


func release_loadout(world: Node2D) -> void:
	_clear_buffs()
	cancel_throw()
	cancel_cast()
	if is_instance_valid(equipped_gun):
		equipped_gun.holster()
	_stab_delay = -1.0
	_strike_time = -1.0
	collision_layer = 0
	visual.hide()
	$FootShadow.hide()
	for index in guns.size():
		if is_instance_valid(guns[index]):
			_drop(world, guns[index].definition, 1, guns[index])
			guns[index] = null
	if melee != null:
		_drop(world, melee)
		melee = null
	for box: ConsumableBox in [cards, grenades]:
		for index in box.slots.size():
			var item := box.item_at(index)
			for count in box.count_at(index):
				_drop(world, item)
		box.clear()
	_refresh_equipment()


func drop_stack(index: int, one: bool, world: Node2D) -> void:
	var box := equipped_box()
	if box == null or box.item_at(index) == null:
		return
	cancel_cast()
	cancel_throw()
	var item := box.item_at(index)
	var count := box.remove(index, 1 if one else box.count_at(index))
	_drop(world, item, count)
	_refresh_equipment()


func equipped_box() -> ConsumableBox:
	match equipped_slot:
		3: return cards
		4: return grenades
		_: return null


## A second press cycles distinct item types. Internal equip() calls (bots, Q,
## inventory replication) must remain idempotent.
func handle_equipment_input(slot: int, reload_pressed: bool) -> void:
	if slot in [5,6]:
		var item := active_item() as SpellCardDefinition
		if item != null and item.effect == SpellCardDefinition.Effect.ICE_WALL:
			return
		var items := [get_gun_in_slot(0),get_gun_in_slot(1),melee,cards.selected_item(),grenades.selected_item()]
		if items.count(null) >= 4:
			return
		for step in range(1,5):
			var next := posmod(equipped_slot + (step if slot == 6 else -step), 5)
			if items[next] != null:
				equip(next)
				return
		return
	if slot >= 0 and slot != equipped_slot:
		equip(slot)
		return
	if not reload_pressed and slot < 0:
		return
	var box := equipped_box()
	if box == null:
		if reload_pressed and is_instance_valid(equipped_gun):
			equipped_gun.start_reload()
		return
	var current := box.selected_item()
	for step in range(1, box.slots.size()):
		var index := posmod(box.selected + step, box.slots.size())
		var item := box.item_at(index)
		if item != null and item != current:
			select_stack(index)
			_fire_blocked_until_release = true
			OutpostAudio.play_weapon_switch(self, equipped_slot)
			return


func select_stack(index: int) -> void:
	var box := equipped_box()
	if box != null and box.item_at(index) != null:
		cancel_cast()
		cancel_throw()
		box.selected = index
		_refresh_equipment()


func can_take(item: ItemDefinition) -> bool:
	return pickup_slot(item) >= 0


## Empty gun slots take priority. A full gun loadout requires selecting its replacement slot.
func pickup_slot(item: ItemDefinition) -> int:
	if item is GunDefinition:
		for slot in guns.size():
			if get_gun_in_slot(slot) == null:
				return slot
		return equipped_slot if equipped_slot < GUN_SLOT_COUNT else -1
	if item is MeleeDefinition:
		return 2
	if item is SpellCardDefinition and cards.can_add(item):
		return 3
	if item is GrenadeDefinition and grenades.can_add(item):
		return 4
	return -1


func pick_up(drop: ItemDrop, world: Node2D) -> void:
	if not alive or not is_instance_valid(drop) or drop.is_queued_for_deletion():
		return
	var item := drop.definition
	var slot := pickup_slot(item)
	if slot < 0 or drop.quantity <= 0:
		return
	if item is GunDefinition:
		var previous := get_gun_in_slot(slot)
		var gun := drop.gun
		if gun == null:
			gun = _make_gun(item)
			var location := drop.get_parent() as ItemDropLocation
			if location != null and not location.show_impact:
				gun.impact_scene = null
				gun.flesh_impact_scene = null
		else:
			drop.gun = null
			gun.reparent(gun_slots, false)
		if previous != null:
			_drop(world, previous.definition, 1, previous)
		guns[slot] = gun
		drop.consume(1)
	elif item is MeleeDefinition:
		_stab_delay = -1.0
		_strike_time = -1.0
		$Visual/Hand.position = Vector2.ZERO
		if melee != null:
			_drop(world, melee)
		melee = item
		drop.consume(1)
	else:
		var box := cards if item is SpellCardDefinition else grenades
		drop.consume(box.add(item, drop.quantity))
	_refresh_equipment()
	OutpostAudio.play_pickup(self, item)


func active_item() -> ItemDefinition:
	if equipped_gun != null:
		return equipped_gun.definition
	if equipped_slot == 2:
		return melee
	var box := equipped_box()
	return box.selected_item() if box != null else null


func _make_gun(definition: GunDefinition) -> Gun:
	var gun := gun_scene.instantiate() as Gun
	gun.definition = definition
	gun.hide()
	gun_slots.add_child(gun)
	return gun


func _drop(world: Node2D, item: ItemDefinition, count := 1, gun: Gun = null) -> void:
	world.place_player_drop(global_position, item, count, gun)


func _end_protection() -> void:
	spawn_protection = 0.0


func _refresh_equipment() -> void:
	equipped_gun = get_gun_in_slot(equipped_slot)
	var pose: HoldPose = poses.empty
	if equipped_gun != null:
		pose = poses.for_gun(equipped_gun.definition.gun_type)
		equipped_gun.set_grip(pose.grip)
		equipped_gun.show()

	apply_hold_pose(pose)
	held_item.texture = null
	held_item.rotation = 0.0
	held_item.self_modulate = Color.WHITE
	held_item.position = REST_HAND
	floating_weapon.visible = equipped_slot == 2 and melee != null
	if floating_weapon.visible:
		floating_weapon.texture = melee.held_texture
		floating_weapon.sprite_scale = melee.held_scale
		floating_weapon.tip_distance = melee.reach / visual.global_scale.x
		floating_weapon.contact = melee.hit_time
		floating_weapon.hit_stop = melee.hit_stop
		floating_weapon.trail_life = melee.trail_life
		floating_weapon.sample_attack(maxf(_strike_time, 0.0), _strike_hit, _bob_time)
	elif equipped_slot == 3:
		var card := cards.selected_item() as SpellCardDefinition
		if card != null and card.inventory_icon != null:
			held_item.position = pose.grip + Vector2(-1.5, 3.5)
			held_item.texture = card.inventory_icon
			held_item.scale = Vector2.ONE * (8.0 / card.inventory_icon.get_height())
			held_item.rotation = 0.27
	elif equipped_slot == 4:
		var grenade := grenades.selected_item() as GrenadeDefinition
		if grenade != null:
			held_item.texture = grenade.held_texture
			held_item.scale = Vector2.ONE * grenade.held_scale
			held_item.self_modulate = grenade.art_tint
			if primed != null:
				_pose_throw()
	equipped_gun_changed.emit(equipped_gun)
	inventory_changed.emit()
