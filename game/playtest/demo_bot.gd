class_name DemoBot
extends RefCounted

var direction := Vector2.ZERO
var aim := Vector2.ZERO
var interact := false
var fire := false
var reload := false
var target_drop: ItemDrop
var _route := PackedVector2Array()
var _destination := Vector2.INF
var _life_serial := -1
var _reaction := 0.0
var _progress_point := Vector2.INF
var _check_in := 0.0
var _escape := Vector2.ZERO
var _escape_time := 0.0
var _strafe := Vector2.ZERO
var _strafe_time := 0.0
var _cover := Vector2.INF
var _pause := 0.0
var _burst := 0.0
var _scan_in := 0.0
var _use_in := 0.0
var _throw_aim := Vector2.ZERO
var _release_after := 0.0
const SKILLS := [0.5, 0.7, 1.0]
const REACTION := [0.48, 0.33, 0.22]
const AIM_ERROR := [86.0, 65.0, 0.0]
const DODGE := [0.65, 0.77, 1.0]
var _focus: DemoPawn
var _suppress := false
var _aim_in := 0.0
var _error := 0.0
var _last_noise := Vector2.INF
var _item_target: DemoPawn
var has_shot := false


# Use stable team order, so two bots never swap sides simply by crossing paths.
# Recompute only when the carrier moves a useful distance or the patrol changes leg.
var _support_goal := Vector2.INF
var _support_anchor := Vector2.INF
var _support_role := -1
var _support_leg := 0
var _patrol_in := 0.0

func _support(game: DemoMatch, pawn: DemoPawn, carrier: DemoPawn, delta: float) -> Vector2:
	var role := 0
	for i in game.combat.pawns.size():
		var ally := game.combat.pawns[i]
		if ally == pawn:
			break
		if ally.team_id != pawn.team_id or not ally.alive or ally.carrying_flag or game.human_slots.has(i):
			continue
		if is_instance_valid(game.boss) and game.hunters.has(ally):
			continue
		role += 1
	var home := game.flags[pawn.team_id].base_point
	var attack := home.direction_to(game.flags[1-pawn.team_id].base_point)
	var side := attack.orthogonal() * (1.0 if role%2 == 0 else -1.0)
	var anchor := carrier.global_position if role < 2 else home
	_patrol_in -= delta
	var reached := pawn.global_position.distance_squared_to(_support_goal) < 95.0*95.0
	if _support_role == role and anchor.distance_squared_to(_support_anchor) < 165.0*165.0 and not (reached and _patrol_in <= 0):
		return _support_goal
	if reached:
		_support_leg = 1-_support_leg
	_support_role = role
	_support_anchor = anchor
	_patrol_in = 1.35 + 0.2*role
	# Escort either shoulder, leaving space ahead of the carrier. Two guards patrol
	# different lanes in front of our base, away from the flag and the turn-in path.
	var offset := side * (360.0 + 150.0*_support_leg) + attack * (175.0 - 320.0*_support_leg)
	if role >= 2:
		offset = side * (650.0 + 490.0*_support_leg) + attack * (490.0 + 560.0*_support_leg)
	_support_goal = game.navigation.open_post(anchor,offset)
	return _support_goal


func _space_allies(game: DemoMatch, pawn: DemoPawn) -> void:
	var push := Vector2.ZERO
	for ally in game.combat.pawns:
		if ally == pawn or not ally.alive or ally.team_id != pawn.team_id:
			continue
		var gap := pawn.global_position-ally.global_position
		var radius := 215.0 if ally.carrying_flag else 158.0
		if gap.length_squared() >= radius*radius:
			continue
		if gap.is_zero_approx():
			gap = Vector2.from_angle(game.combat.pawns.find(pawn)*2.4)
		push += gap.normalized() * (1.0-gap.length()/radius)
	if push.is_zero_approx():
		return
	var steer := (direction + push.limit_length()*1.7).limit_length()
	if game.navigation.can_travel(pawn.global_position,pawn.global_position+steer*80.0):
		direction = steer


func valid_attack(game: DemoMatch, pawn: DemoPawn) -> bool:
	if not has_shot or not pawn.alive:
		return false
	var point: Vector2
	if is_instance_valid(_focus):
		if not _focus.alive or not mutual_view(pawn, _focus):
			return false
		if _suppress:
			if not _focus.blind_point.is_finite():
				return false
			point = _last_noise
		else:
			if _focus.is_stealthed() or not game.combat.pawn_visible(pawn.global_position, _focus):
				return false
			point = _focus.global_position
	elif is_instance_valid(game.boss) and game.hunters.has(pawn):
		point = game.boss.global_position
	else:
		return false
	if not pawn.view_rect.has_point(point) or not game.combat.wall_hit(pawn.global_position, point).is_empty():
		return false
	if pawn.equipped_gun != null:
		var definition := pawn.equipped_gun.definition
		var orb := definition.charge_shot
		var reach := definition.projectile_range if orb == null else orb.orb_speed * orb.orb_lifetime
		return pawn.global_position.distance_to(point) <= reach
	return true


static func mutual_view(a: DemoPawn, b: DemoPawn) -> bool:
	return a.view_rect.has_point(b.global_position) and b.view_rect.has_point(a.global_position)


func _acquire(game: DemoMatch, pawn: DemoPawn, delta: float, level: int) -> DemoPawn:
	var chosen: DemoPawn
	var best := INF
	var indirect := false
	for other in game.combat.pawns:
		if pawn.team_id == other.team_id or not other.alive or not mutual_view(pawn, other):
			continue
		var hidden := other.is_stealthed() or not game.combat.pawn_visible(pawn.global_position, other)
		var observed := other.blind_point if hidden else other.global_position
		if not observed.is_finite() or not pawn.view_rect.has_point(observed):
			continue
		var d := pawn.global_position.distance_to(observed)
		var priority := d + (10000.0 if hidden else 0.0)
		if d >= 1900.0 or priority >= best or not game.combat.wall_hit(pawn.global_position, observed).is_empty():
			continue
		best = priority
		chosen = other
		indirect = hidden
	if chosen != _focus or indirect != _suppress:
		_reaction = 0.0
		_aim_in = 0.0
		_strafe_time = 0
	_focus = chosen
	_suppress = indirect
	if chosen == null:
		return null
	_reaction += delta
	_aim_in -= delta
	if _aim_in <= 0.0:
		_last_noise = chosen.blind_point
		var margin: float = AIM_ERROR[level] + (85.0 if indirect else 0.0)
		_error = randf_range(-margin, margin) if margin > 0.0 else 0.0
		_aim_in = randf_range(0.4, 0.6)
	return chosen


func update(delta: float, game: DemoMatch, pawn: DemoPawn, _player: DemoPawn) -> void:
	var point := pawn.global_position
	var level := game.difficulty_for(pawn)
	var skill: float = SKILLS[level]
	has_shot = false
	if _life_serial != pawn.life_serial:
		_focus = null
		_suppress = false
		_item_target = null
		_strafe_time = 0.0
		_life_serial = pawn.life_serial
		_support_role = -1
		_destination = Vector2.INF
		_progress_point = Vector2.INF
		_route.clear()
		_burst = randf_range(1.0, 2.4)
		_check_in = randf_range(0.35, 0.7)
		_escape_time = 0
		_pause = 0
		_reaction = 0
		target_drop = null
	direction = Vector2.ZERO
	interact = false
	fire = false
	reload = false
	_pause -= delta
	_scan_in -= delta
	_use_in -= delta
	_strafe_time -= delta
	_escape_time -= delta
	var occupied := pawn.primed != null or pawn._spell != null or pawn._strike_time >= 0
	if not occupied:
		_choose_gun(pawn)
	var gun := pawn.equipped_gun
	var empty := gun == null or gun.magazine_ammo + gun.reserve_ammo == 0
	var enemy := _acquire(game, pawn, delta, level)
	var distance := INF
	if pawn.primed != null and (_item_target != enemy or enemy == null or _suppress or not pawn.view_rect.has_point(_throw_aim) or not game.combat.wall_hit(point, _throw_aim).is_empty()):
		pawn.cancel_throw()
		occupied = false
	var carried := game.carried_flag(pawn)
	var own := game.flags[pawn.team_id]
	var opposing := game.flags[1 - pawn.team_id]
	var goal := opposing.global_position
	var hunting := false
	var supporting := false
	if carried == opposing:
		goal = game.capture_center(pawn.team_id)
		interact = game.inside_capture(pawn)
	elif carried == own:
		goal = own.base_point
	elif own.state == DemoFlag.State.DROPPED:
		goal = own.global_position
		interact = game.can_reach(pawn, goal, game.FLAG_REACH)
	elif own.carrier != null and own.carrier.team_id != pawn.team_id:
		goal = own.global_position
	elif is_instance_valid(game.boss) and game.hunters.has(pawn):
		goal = game.boss.global_position
		hunting = true
	elif opposing.carrier != null and opposing.carrier.team_id == pawn.team_id:
		goal = _support(game,pawn,opposing.carrier,delta)
		supporting = true
	elif opposing.carrier == null:
		interact = game.can_reach(pawn, goal, game.FLAG_REACH)
	else:
		# An opponent is returning their own flag. Intercept the return.
		goal = opposing.carrier.global_position

	if not supporting:
		_support_role = -1
		_support_goal = Vector2.INF
	if carried != null or occupied or interact or (supporting and not empty) or (enemy != null and not empty) or (own.carrier != null and not empty):
		target_drop = null
	else:
		if _scan_in <= 0.0:
			target_drop = game.closest_gun_drop(pawn) if empty else _scavenge(game, pawn)
			_scan_in = randf_range(0.35, 0.65)
		if is_instance_valid(target_drop) and not target_drop.is_queued_for_deletion():
			goal = target_drop.global_position
			interact = game.can_reach(pawn, goal, ItemDrop.PICKUP_DISTANCE)
			if interact:
				_scan_in = 1.6
	aim = goal
	var threatened := enemy != null
	if threatened:
		aim = _last_noise if _suppress else enemy.global_position
		distance = point.distance_to(aim)
	elif hunting and pawn.view_rect.has_point(goal) and point.distance_to(goal) < 1450 and game.combat.wall_hit(point, goal).is_empty() and not game.combat.in_smoke(goal):
		threatened = true
		distance = point.distance_to(goal)
	if not _suppress and not occupied and not interact and _use_in <= 0.0 and (gun == null or not gun.is_charging()):
		occupied = _try_item(pawn, game, enemy, distance)
	if occupied:
		if pawn.primed != null or pawn.equipped_slot == 4:
			aim = _throw_aim
			fire = pawn.primed == null or pawn.prime_time < _release_after
		elif pawn._spell == null and pawn._strike_time < 0.0:
			fire = true
	elif gun != null:
		var def := gun.definition
		var charge := def.charge_shot
		var reach := def.projectile_range if charge == null else charge.orb_speed * charge.orb_lifetime
		if enemy != null and not _suppress and def.beam == null and charge == null:
			aim += enemy.velocity * minf(0.55, distance / maxf(1, def.projectile_speed)) * 0.55 * skill
		if enemy != null:
			aim += point.direction_to(aim).orthogonal() * _error * clampf(distance / 720.0, 0.55, 1.6)
		if threatened and not gun.is_reloading() and _pause <= 0 and charge == null and not def.beam is SustainedBeamDefinition:
			_burst -= delta
			if _burst <= 0:
				_pause = randf_range(0.26, 0.57) + (1.0 - skill) * 0.3
				_burst = randf_range(1.2, 2.3) * skill
		reload = gun.reserve_ammo > 0 and (gun.magazine_ammo <= 0 or ((not threatened or _pause > 0.0) and gun.magazine_ammo * 2 < def.magazine_size))
		has_shot = threatened and distance <= reach and (enemy == null or _reaction >= REACTION[level])
		fire = has_shot and not reload and not gun.is_reloading() and _pause <= 0
	if interact:
		_progress_point = Vector2.INF
		_escape_time = 0
		return
	if _strafe_time <= 0 and threatened:
		_strafe_time = randf_range(0.28, 0.64)
		var toward := point.direction_to(aim)
		var side := toward.orthogonal() * (-1 if randf() < 0.5 else 1)
		if not game.navigation.can_travel(point, point + side * 200):
			side = -side
		_strafe = (side + toward * clampf((distance - 730) / 440.0, -1, 1)).normalized()
		if level < 2 and randf() > DODGE[level]:
			_strafe = Vector2.ZERO
		_cover = Vector2.INF
		if carried == null and (reload or (gun != null and gun.is_reloading()) or _pause > 0):
			_cover = game.navigation.nearby_cover(point, aim, game.combat)
	if threatened and carried == null and not empty and not is_instance_valid(target_drop):
		direction = point.direction_to(_cover) if _cover.is_finite() and point.distance_to(_cover) > 35 else _strafe
		if direction.is_zero_approx():
			_progress_point = Vector2.INF
			_escape_time = 0.0
			return
		if not game.navigation.can_travel(point, point + direction * 90):
			direction = _open_direction(game.navigation, point)
	else:
		_follow(game.navigation, point, goal, not supporting and carried == null and not is_instance_valid(target_drop))
		if not threatened and not occupied:
			aim = point + direction * 300
	_check_in -= delta
	if _check_in <= 0:
		if point.distance_to(_progress_point) < 42 and point.distance_to(goal) > 90:
			_escape = _open_direction(game.navigation, point)
			_escape_time = randf_range(0.25, 0.48)
			_route.clear()
		_progress_point = point
		_check_in = 0.52
	if _escape_time > 0:
		direction = _escape
	if carried == null:
		_space_allies(game,pawn)


func _choose_gun(pawn: DemoPawn) -> void:
	var best := -1
	var rank := -1
	for slot in pawn.guns.size():
		var gun := pawn.get_gun_in_slot(slot)
		if gun != null and gun.magazine_ammo + gun.reserve_ammo > 0 and gun.definition.drop_rank > rank:
			best = slot
			rank = gun.definition.drop_rank
	pawn.equip(maxi(0, best))


func _scavenge(game: DemoMatch, pawn: DemoPawn) -> ItemDrop:
	var best: ItemDrop
	var best_squared := 820.0 * 820.0
	var origin := pawn.global_position
	for node: ItemDrop in game.get_tree().get_nodes_in_group(ItemDrop.GROUP):
		if not game.is_ancestor_of(node):
			continue
		var d := origin.distance_squared_to(node.global_position)
		if d > best_squared or node.is_queued_for_deletion() or not pawn.can_take(node.definition):
			continue
		if node.definition is GunDefinition:
			if node.gun != null and node.gun.magazine_ammo + node.gun.reserve_ammo == 0:
				continue
			if pawn.get_gun_in_slot(1) != null and node.definition.drop_rank <= pawn.equipped_gun.definition.drop_rank:
				continue
		if node.definition is MeleeDefinition and pawn.melee != null:
			continue
		if game.combat.wall_hit(pawn.global_position, node.global_position).is_empty():
			best = node
			best_squared = d
	return best


func _try_item(pawn: DemoPawn, game: DemoMatch, enemy: DemoPawn, distance: float) -> bool:
	_use_in = randf_range(0.35, 0.74)
	if enemy != null and pawn.melee != null and distance < pawn.melee.reach and pawn._melee_cooldown <= 0:
		pawn.equip(2)
		return true
	for i in pawn.cards.slots.size():
		var card := pawn.cards.item_at(i) as SpellCardDefinition
		if card == null or pawn._spell_cooldown > 0:
			continue
		if card.effect == SpellCardDefinition.Effect.SELF_HEAL and pawn.health > pawn.max_health * 0.68:
			continue
		if card.effect == SpellCardDefinition.Effect.INVISIBILITY and enemy == null:
			continue
		if card.effect == SpellCardDefinition.Effect.HASTE and enemy == null and pawn.global_position.distance_to(aim) < 250.0:
			continue
		if not card.targets_self() and enemy == null:
			continue
		if card.aim_status(pawn, aim, game.combat) != SpellCardDefinition.Aim.READY:
			continue
		pawn.equip(3)
		pawn.select_stack(i)
		pawn.ice_angle = pawn.global_position.angle_to_point(aim) + PI / 2
		return true
	if enemy != null and pawn._grenade_cooldown <= 0:
		for i in pawn.grenades.slots.size():
			var grenade := pawn.grenades.item_at(i) as GrenadeDefinition
			if grenade == null or distance > grenade.throw_range * 1.15 or distance < 230:
				continue
			_item_target = enemy
			_throw_aim = enemy.global_position
			_release_after = minf(grenade.fuse * 0.72, grenade.full_power_time * grenade.power_for_distance(distance))
			pawn.equip(4)
			pawn.select_stack(i)
			pawn._fire_blocked_until_release = false
			return true
	return false


func _follow(nav: DemoNavigation, point: Vector2, goal: Vector2, vary: bool) -> void:
	if _route.is_empty() or _destination.distance_to(goal) > 190:
		_destination = goal
		_route = nav.destination_path(point, goal)
		if vary and point.distance_to(goal) > 2400 and randf() < 0.8:
			var middle := point.lerp(goal, randf_range(0.27, 0.65))
			middle += point.direction_to(goal).orthogonal() * randf_range(-2900, 2900)
			if nav.point_is_clear(middle):
				var first := nav.destination_path(point, middle)
				var second := nav.destination_path(middle, goal)
				if not first.is_empty() and not second.is_empty():
					_route = first + second
	while not _route.is_empty() and point.distance_to(_route[0]) < 24:
		_route.remove_at(0)
	if not _route.is_empty():
		direction = point.direction_to(_route[0])
	elif point.distance_to(goal) > 1 and nav.can_travel(point, goal):
		direction = point.direction_to(goal)


func _open_direction(nav: DemoNavigation, point: Vector2) -> Vector2:
	var angle := randf() * TAU
	for i in 8:
		var side := Vector2.from_angle(angle + i * TAU / 8)
		if nav.can_travel(point, point + side * 145):
			return side
	return Vector2.ZERO
