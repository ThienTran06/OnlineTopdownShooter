extends RefCounted
## The wire format uses catalog indices only. No resource paths or scene objects from peers.
const Effects := preload("res://game/network/outpost_effects.gd")
var game: DemoMatch
var catalog: Array[ItemDefinition] = []
var fx := Effects.new()
var drops := {}
var _item_indices := {}
# Immutable after publish. Teams share a reference only after receiving identical public data.
var _previous: Array[Dictionary] = [{}, {}]
var equipment := {}
var dummies: Array[PlaytestDummy] = []


func setup(world: DemoMatch) -> void:
	game = world
	catalog.assign(game.loot_table.items)
	_previous = [{}, {}]
	for weapon in game.respawn_guns:
		if not catalog.has(weapon):
			catalog.append(weapon)
	catalog.append(preload("res://game/boss/gorilla_minigun.tres"))
	_item_indices.clear()
	for i in catalog.size():
		if not _item_indices.has(catalog[i]):
			_item_indices[catalog[i]] = i
	for child in game.combat.get_children():
		if child is PlaytestDummy:
			dummies.append(child)
	fx.setup(world, catalog)


func item_id(def: ItemDefinition) -> int:
	return _item_indices.get(def, -1)


func item(index: int) -> ItemDefinition:
	return catalog[index] if index >= 0 and index < catalog.size() else null


func capture() -> Array:
	var pawns := []
	var flags := []
	var loot := []
	var targets := []
	for p in game.combat.pawns:
		pawns.append(_pawn_state(p))
	for f in game.flags:
		flags.append([f.state, f.global_position, game.combat.pawns.find(f.carrier), game.combat.pawns.find(game._capture_pawns[f.team])])
	for drop: ItemDrop in game.get_tree().get_nodes_in_group(ItemDrop.GROUP):
		if game.is_ancestor_of(drop) and not drop.is_queued_for_deletion():
			loot.append([drop.get_instance_id(), drop.global_position, item_id(drop.definition), drop.quantity])
	for target in dummies:
		targets.append([target.health, target.dps, target.total_damage, target.last_total])
	return [game.state, game.countdown, game.time_left, game.scores, game.phases, game.center_phase,
			game.winner, game.capture_time, game.boss_remaining, pawns, flags, loot, targets, fx.capture()]


## The carrier's flag and fired rounds are public. Keep the hidden actor's transform
## and weapon windup off the opposing connection, leaving the shared capture intact.
func for_team(state: Array, team: int) -> Array:
	var result := state
	for i in game.combat.pawns.size():
		var p := game.combat.pawns[i]
		if p.team_id == team or not p.is_stealthed():
			continue
		if is_same(result, state):
			result = state.duplicate()
			result[9] = state[9].duplicate()
			result[13] = state[13].duplicate()
		var row: Array = state[9][i].duplicate()
		row[0] = Vector2(-10000, -10000)
		row[1] = 0.0
		row[2] = Vector2.ZERO
		row[7] = -1
		row[31] = Vector2.INF
		result[9][i] = row
		for effect in result[13].duplicate():
			if (effect[1] in ["windup", "blood"] and effect[5] == i) or (effect[1] == "beam" and effect[3] == i and not effect[4]):
				result[13].erase(effect)
	return result


## Only omit fields which the receiver retains exactly. Full state on join,
## on the first packet after a reset, and periodically for resynchronization.
func packet_for(state: Array, team: int, keyframe: bool) -> Array:
	var filtered := for_team(state, team)
	var prev := _previous[team]
	var next := {}
	var packet := filtered.duplicate()
	next.loot = filtered[11]
	if not keyframe and prev.get("loot") == next.loot:
		packet[11] = null
	var actors: Array = filtered[9].duplicate()
	for i in actors.size():
		var gear: Array = actors[i][15]
		next[i] = gear
		if not keyframe and prev.get(i) == gear:
			actors[i] = actors[i].duplicate()
			actors[i][15] = null
	packet[9] = actors
	var effects: Array = filtered[13].duplicate()
	for i in effects.size():
		var row: Array = effects[i]
		if row[1] != "field" and row[1] != "ice":
			continue
		var id: int = row[0]
		var idx := 5 if row[1] == "field" else 6
		next[id] = row[idx]
		if not keyframe and prev.get(id) == row[idx]:
			effects[i] = row.duplicate()
			effects[i][idx] = null
	packet[13] = effects
	_previous[team] = next
	return packet


## Build both packets before sending. Never share a packet while an actor is concealed.
## A join or a skipped delta detaches that team and forces one common keyframe.
func packets_for_room(state: Array, keyframe: bool) -> Array:
	for pawn in game.combat.pawns:
		if pawn.is_stealthed():
			return [packet_for(state, 0, keyframe), packet_for(state, 1, keyframe)]
	var shared := packet_for(state, 0, keyframe or not is_same(_previous[0], _previous[1]))
	_previous[1] = _previous[0]
	return [shared, shared]


func reset_peer(team: int) -> void:
	_previous[team] = {}


func _pack_box(box: ConsumableBox) -> PackedInt32Array:
	var slots := PackedInt32Array([box.selected])
	for i in box.slots.size():
		if box.item_at(i) != null:
			slots.append_array([i, item_id(box.item_at(i)), box.count_at(i)])
	return slots


func _pawn_state(p: DemoPawn) -> Array:
	var gear := [p.equipped_slot, item_id(p.melee), _pack_box(p.cards), _pack_box(p.grenades)]
	var ammo := []
	for gun in p.guns:
		gear.append(item_id(gun.definition) if gun else -1)
		ammo.append([gun.magazine_ammo, gun.reserve_ammo, gun.reload_timer.time_left] if gun else [])
	return [p.global_position, p.visual.rotation, p.velocity, p.health, p.alive, p.respawn_remaining,
		p.spawn_protection, p.base_team, p.flag_cooldown, p.kills, p.deaths, p.captures, p.kill_streak,
		p.reward_charge, p.revealed_for, gear, ammo, p.prime_time, p._strike_time, p._strike_hit,
		p._spell_delay, p.frost.remaining, p.frost.factor, p.life_serial, p._spell_cooldown,
		p.cloak_left, p.haste_left, p.haste_bonus, p.heal_serial, p.shot_serial, p.guns.find(p.shot_gun) if is_instance_valid(p.shot_gun) else -1, p.radar_point,
		p.heal_left, p.heal_amount, p.buff_order, p.buff_lengths, p.burn_left, p.hit_flash, p.is_cloak_exposed()]


func apply(data: Array) -> void:
	game.state = data[0]
	game.countdown = data[1]
	game.time_left = data[2]
	game.scores = data[3]
	game.phases = data[4]
	game.center_phase = data[5]
	game.winner = data[6]
	game.capture_time = data[7]
	game.boss_remaining = data[8]
	for i in game.combat.pawns.size():
		_apply_pawn(game.combat.pawns[i], data[9][i])
	for i in 2:
		var f := game.flags[i]
		var desc: Array = data[10][i]
		f.state = desc[0]
		f.global_position = desc[1]
		f.carrier = game.combat.pawns[desc[2]] if desc[2] >= 0 else null
		if f.carrier != null:
			f.carrier.carrying_flag = true
			f.carrier.carrying_own_flag = f.team == f.carrier.team_id
		game._capture_pawns[i] = game.combat.pawns[desc[3]] if desc[3] >= 0 else null
	if data[11] != null:
		_apply_drops(data[11])
	for i in dummies.size():
		var values: Array = data[12][i]
		var target := dummies[i]
		if target.health != values[0] or target.dps != values[1]:
			target.health = values[0]
			target.dps = values[1]
			target.total_damage = values[2]
			target.last_total = values[3]
			target._refresh_target()
			target.queue_redraw()
	fx.apply(data[13])
	var me := game.player
	for unit in game.combat.pawns:
		unit.update_visibility(me, game.combat)
	me.get_node("PreviewCamera").update_smoke(game.combat.smoke_depth(me.global_position), 1.0/30.0, not me.alive)
	game._refresh_player_targets()


func _apply_drops(rows: Array) -> void:
	var seen := {}
	for row in rows:
		var id: int = row[0]
		seen[id] = true
		if not is_instance_valid(drops.get(id)) or drops[id].is_queued_for_deletion():
			var def := item(row[2])
			if def != null:
				drops[id] = ItemDrop.spawn(game.world_drops, row[1], def, row[3])
		else:
			var drop: ItemDrop = drops[id]
			if drop.global_position != row[1]:
				drop.global_position = row[1]
			if drop.quantity != row[3]:
				drop.quantity = row[3]
				drop.queue_redraw()
	for id in drops.keys():
		if not seen.has(id):
			if is_instance_valid(drops[id]):
				drops[id].queue_free()
			drops.erase(id)


func _unpack_box(box: ConsumableBox, slots: PackedInt32Array) -> void:
	box.clear()
	for i in range(1, slots.size(), 3):
		box.slots[slots[i]] = {"item": item(slots[i+1]), "count": slots[i+2]}
	box.selected = slots[0]


func _apply_gear(p: DemoPawn, gear: Array) -> void:
	p.equipped_slot = gear[0]
	p.melee = item(gear[1]) as MeleeDefinition
	_unpack_box(p.cards, gear[2])
	_unpack_box(p.grenades, gear[3])
	for i in 2:
		var gun := p.guns[i]
		var def := item(gear[4+i]) as GunDefinition
		if gun:
			gun.hide()
			if gun.definition != def:
				gun.queue_free()
				p.guns[i] = null
		if p.guns[i] == null and def != null:
			p.guns[i] = p._make_gun(def)
	p._refresh_equipment()
	equipment[p] = gear


func _apply_pawn(p: DemoPawn, row: Array) -> void:
	var before := p.global_position
	p.global_position = row[0]
	p.visual.rotation = row[1]
	p.velocity = row[2]
	p.health = row[3]
	p.alive = row[4]
	p.respawn_remaining = row[5]
	p.spawn_protection = row[6]
	p.base_team = row[7]
	p.flag_cooldown = row[8]
	p.kills = row[9]
	p.deaths = row[10]
	p.captures = row[11]
	p.kill_streak = row[12]
	p.reward_charge = row[13]
	p.revealed_for = row[14]
	p.carrying_flag = false
	p.carrying_own_flag = false
	var fired: bool = p.life_serial == row[23] and p.shot_serial != row[29]
	p.shot_serial = row[29]
	p.radar_point = row[31]
	p.heal_left = row[32]
	p.heal_amount = row[33]
	p.buff_order = row[34]
	p.buff_lengths = row[35]
	p.burn_left = row[36]
	p.hit_flash = row[37]
	var was_hidden := p.is_stealthed()
	p.cloak_left = row[25]
	p._network_cloak_exposed = bool(row[38]) if row.size() > 38 else false
	p.haste_left = row[26]
	p.haste_bonus = row[27]
	if p.heal_serial != row[28] and p.alive and p.life_serial == row[23]:
		p.add_child(preload("res://game/weapons/effects/heal_rays.gd").new())
	p.heal_serial = row[28]
	p.collision_layer = 2 if p.alive and (not p.is_stealthed() or p.team_id == game.player.team_id) else 0
	if p.alive and not was_hidden and not p.is_stealthed() and p.life_serial == row[23]:
		p._update_water_ripples(1.0/30.0, before.distance_to(p.global_position))
	p.life_serial = row[23]
	p._spell_cooldown = row[24]
	p.prime_time = row[17]
	p._strike_time = row[18]
	p._strike_hit = row[19]
	p._spell_delay = row[20]
	p.frost.remaining = row[21]
	p.frost.factor = row[22]
	var was_primed := p.primed != null
	p.primed = null
	if row[15] != null and equipment.get(p, []) != row[15]:
		_apply_gear(p, row[15])
	p._spell = p.cards.selected_item() as SpellCardDefinition if p._spell_delay >= 0 else null
	if p.prime_time > 0:
		p.primed = p.grenades.selected_item() as GrenadeDefinition
		if p.primed: p._pose_throw()
	elif was_primed:
		p._refresh_equipment()
	if p.floating_weapon.visible:
		p._bob_time += 1.0/30.0
		p.floating_weapon.sample_attack(maxf(0.0, p._strike_time), p._strike_hit, p._bob_time)
	for i in 2:
		var gun := p.guns[i]
		if gun == null: continue
		var ammo: Array = row[16][i]
		if fired and i == row[30] and gun.definition.muzzle_flash_enabled and gun.visible:
			var def := gun.definition
			gun.muzzle_flash.trigger(def.muzzle_flash_color, def.muzzle_flash_scale, def.muzzle_flash_duration, def.muzzle_flash_strip)
		gun.magazine_ammo = ammo[0]
		gun.reserve_ammo = ammo[1]
		if ammo[2] > 0:
			gun.reload_timer.start(ammo[2])
			gun.reload_timer.wait_time = gun.definition.reload_duration
			gun.reload_timer.paused = true
		else:
			gun.reload_timer.stop()
