class_name DemoCombat
extends Node2D

var pawns: Array[DemoPawn]
var boss: CharacterBody2D
var smokes: Array[SmokeCloud] = []
var _wall_ray := PhysicsRayQueryParameters2D.new()


func damage_targets() -> Array[PhysicsBody2D]:
	var targets: Array[PhysicsBody2D] = []
	targets.append_array(pawns)
	if is_instance_valid(boss) and not boss.is_queued_for_deletion():
		targets.append(boss)
	for child in get_children():
		if child is PlaytestDummy:
			targets.append(child)
	return targets


# Large targets can be hit at the rim even when their centre is out of reach.
func _extra_radius(target: PhysicsBody2D) -> float:
	if target != boss and not target is PlaytestDummy:
		return 0.0
	var collider: CollisionShape2D = target.get_node("Collider")
	return (collider.shape as CircleShape2D).radius * collider.global_scale.x


func wall_hit(from: Vector2, to: Vector2, mask := 1) -> Dictionary:
	if from.is_equal_approx(to):
		return {}
	_wall_ray.from = from
	_wall_ray.to = to
	_wall_ray.collision_mask = mask
	_wall_ray.hit_from_inside = true
	return get_world_2d().direct_space_state.intersect_ray(_wall_ray)


func can_see_boss_target(origin: Vector2, pawn: DemoPawn) -> bool:
	return not pawn.is_stealthed() and wall_hit(origin, pawn.global_position).is_empty() and pawn_visible(origin, pawn)


func can_see(viewer: DemoPawn, target: DemoPawn) -> bool:
	if not target.alive or (viewer.team_id != target.team_id and target.is_stealthed()):
		return false
	if not wall_hit(viewer.global_position, target.global_position).is_empty():
		return false
	return pawn_visible(viewer.global_position, target)


func exposure(target: DemoPawn) -> float:
	if smokes.is_empty():
		return 1.0
	var center := target.global_position
	var radius := (target.get_node("Collider").shape as CircleShape2D).radius * target.global_scale.x
	var partial: Array[SmokeCloud] = []
	for cloud in smokes:
		var distance := center.distance_to(cloud.global_position)
		if distance + radius <= cloud.current_radius():
			return 0.0
		if distance < cloud.current_radius() + radius:
			partial.append(cloud)
	if partial.is_empty():
		return 1.0
	# Opposite pairs sample equal areas. Overlapping puffs count once.
	var exposed := 32
	for i in 16:
		var offset := Vector2.from_angle(i * 2.39996) * radius * sqrt((i + 0.5) / 16.0)
		for sign_value: float in [-1.0, 1.0]:
			for cloud in partial:
				if cloud.contains(center + offset * sign_value):
					exposed -= 1
					break
	return exposed / 32.0


func pawn_visible(_from: Vector2, target: DemoPawn) -> bool:
	return exposure(target) >= 0.5


func smoke_depth(point: Vector2) -> float:
	var depth := 0.0
	for cloud in smokes:
		var distance := cloud.global_position.distance_to(point)
		depth = maxf(depth, smoothstep(0.0, 40.0, cloud.current_radius() - distance))
	return depth


func in_smoke(point: Vector2) -> bool:
	for cloud in smokes:
		if cloud.contains(point):
			return true
	return false


func throw_grenade(pawn: DemoPawn, definition: GrenadeDefinition, aim: Vector2, power := 1.0, remaining := -1.0) -> void:
	var kind := &"frag" if definition.kind == GrenadeDefinition.Kind.FRAG else &"grenade"
	var attack := HitDamage.origin(pawn, kind, true, definition)
	if remaining == 0.0:
		detonate(pawn.global_position, definition, attack)
		return
	var grenade := ThrownGrenade.new()
	grenade.definition = definition
	grenade.combat = self
	grenade.attack = attack
	grenade.position = to_local(pawn.global_position)
	var direction := pawn.global_position.direction_to(aim)
	if direction.is_zero_approx():
		direction = pawn.visual.global_transform.y.normalized()
	grenade.launch(direction, power, remaining if remaining > 0.0 else definition.fuse, pawn.global_position.distance_to(aim))
	add_child(grenade)
	OutpostAudio.play_grenade_throw(self, pawn.global_position)


func detonate(point: Vector2, definition: GrenadeDefinition, attack: Dictionary) -> void:
	OutpostAudio.play_grenade_detonate(self, point, definition.kind)
	if definition.kind in [GrenadeDefinition.Kind.HIGH_EXPLOSIVE, GrenadeDefinition.Kind.INCENDIARY, GrenadeDefinition.Kind.CRYO]:
		var field := preload("res://game/weapons/effects/grenade_field.gd").new()
		field.position = to_local(point)
		field.definition = definition
		field.attack = attack
		add_child(field)
		grenade_pulse(point, definition, attack)
		return
	if definition.kind == GrenadeDefinition.Kind.SMOKE:
		var cloud := SmokeCloud.new()
		cloud.position = to_local(point)
		cloud.definition = definition
		add_child(cloud)
		smokes.append(cloud)
		cloud.tree_exiting.connect(smokes.erase.bind(cloud))
		return
	var flash := preload("res://game/weapons/effects/frag_flash.gd").new()
	flash.position = to_local(point)
	flash.scale = Vector2.ONE * definition.burst_scale
	add_child(flash)
	var target_hits := {}
	for index in definition.shard_count:
		var shard := FragShard.new()
		shard.setup(Vector2.from_angle(TAU * index / definition.shard_count), definition, attack, target_hits)
		shard.position = to_local(point)
		add_child(shard)


## Recheck cover and targets for every fire pulse, including actors that just entered.
func grenade_pulse(point: Vector2, definition: GrenadeDefinition, attack: Dictionary) -> void:
	for target in damage_targets():
		if target is DemoPawn and not target.alive:
			continue
		var offset := target.global_position - point
		var distance := maxf(0, offset.length() - _extra_radius(target))
		if distance > definition.radius or not wall_hit(point, target.global_position).is_empty():
			continue
		if definition.kind == GrenadeDefinition.Kind.CRYO:
			if target is DemoPawn:
				if target.team_id == attack.team or target.spawn_protection > 0 or target.dev_invincible:
					continue
			elif target != boss:
				continue
			target.frost.apply(definition.slow_fraction, definition.duration)
			continue
		var amount := float(definition.area_damage)
		if definition.kind == GrenadeDefinition.Kind.HIGH_EXPLOSIVE:
			amount *= lerpf(1.0, definition.edge_damage_ratio, distance / definition.radius)
		if HitDamage.apply(target, attack, amount, point, offset) and target is DemoPawn and target.alive:
			if definition.kind == GrenadeDefinition.Kind.INCENDIARY:
				target.burn_left = definition.tick_seconds


const SpellArea := preload("res://game/weapons/effects/spell_area.gd")


func spell_parts(spell: SpellCardDefinition, point: Vector2, angle := 0.0) -> Array:
	return SpellArea.pieces(self, spell, point, angle)


func show_blast(point: Vector2, spell: SpellCardDefinition, lifetime: float, warning := false, angle := 0.0) -> DemoBlast:
	var burst := DemoBlast.new()
	burst.position = to_local(point)
	burst.extents = spell.half_extents()
	burst.rectangular = spell.is_rectangle()
	burst.ice = spell.effect == SpellCardDefinition.Effect.ICE_WALL
	burst.lifespan = lifetime
	burst.warning = warning
	burst.rotation = angle
	burst.parts = spell_parts(spell, point, angle)
	add_child(burst)
	return burst


func ice_plan(spell: SpellCardDefinition, point: Vector2, angle := 0.0) -> Dictionary:
	return preload("res://game/weapons/effects/ice_placement.gd").plan(self, spell, point, angle)


func cast_ice_wall(pawn: DemoPawn, spell: SpellCardDefinition, point: Vector2, angle := 0.0) -> bool:
	# Actors can enter the warning area during the cast. Revalidate before spending a card.
	var plan := ice_plan(spell, point, angle)
	if plan.is_empty():
		return false
	var attack := HitDamage.origin(pawn, &"spell", false, spell)
	for move in plan.moves:
		var actor: CharacterBody2D = move.body
		var start := actor.global_position
		var direction := start.direction_to(move.destination)
		# Move the collider at once. The sprite catches up during the formation animation.
		actor.global_position = move.destination
		var art: Node2D = actor.get_node("Visual" if actor is DemoPawn else "Rig")
		var offset := actor.to_local(start)
		art.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_property(
				art, "position", Vector2.ZERO, 0.13).from(offset)
		if HitDamage.apply(actor, attack, spell.damage, start, direction) and actor.health > 0.0:
			actor.frost.apply(spell.slow_fraction, spell.slow_seconds)
	for target in damage_targets():
		if target is PlaytestDummy and SpellArea.touches(plan.parts, (target.global_position - point).rotated(-angle), _extra_radius(target)):
			HitDamage.apply(target, attack, spell.damage, point)
	var wall := preload("res://game/weapons/effects/ice_wall.gd").new()
	wall.position = to_local(point)
	wall.rotation = angle
	wall.setup(spell, plan.parts)
	add_child(wall)
	return true


func cast_explosion(pawn: DemoPawn, definition: SpellCardDefinition, point: Vector2) -> bool:
	var parts := spell_parts(definition, point)
	if parts.is_empty():
		return false
	var damage := HitDamage.origin(pawn, &"spell", false, definition)
	for target in damage_targets():
		var margin := _extra_radius(target)
		if target is DemoPawn:
			var collider: CollisionShape2D = target.get_node("Collider")
			margin = (collider.shape as CircleShape2D).radius * collider.global_scale.x
		if SpellArea.touches(parts, target.global_position - point, margin):
			HitDamage.apply(target, damage, definition.damage, point, point.direction_to(target.global_position))
	if definition.effect_frames == null:
		show_blast(point, definition, 0.24)
		return true
	var mask := preload("res://game/weapons/effects/spell_mask.gd").new()
	mask.parts = parts
	mask.position = to_local(point)
	mask.z_index = 8
	add_child(mask)
	var art := AnimatedSprite2D.new()
	art.sprite_frames = definition.effect_frames
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.scale = Vector2.ONE * definition.effect_scale
	mask.add_child(art)
	art.animation_finished.connect(mask.queue_free)
	art.play(&"explode", definition.effect_fps / definition.effect_frames.get_animation_speed(&"explode"))
	return true


func stab(pawn: DemoPawn, definition: MeleeDefinition, direction: Vector2) -> bool:
	var landed := false
	var damage := HitDamage.origin(pawn, &"melee", false, definition)
	for target in damage_targets():
		var offset := target.global_position - pawn.global_position
		var along := offset.dot(direction)
		var outside_reach := maxf(0.0, along - definition.reach)
		var outside_width := maxf(0.0, absf(offset.cross(direction)) - definition.width * 0.5)
		var radius := _extra_radius(target)
		if along > 0.0 and Vector2(outside_reach, outside_width).length_squared() <= radius * radius:
			if wall_hit(pawn.global_position, target.global_position).is_empty():
				if HitDamage.apply(target, damage, definition.damage, target.global_position, direction):
					landed = true
	return landed
