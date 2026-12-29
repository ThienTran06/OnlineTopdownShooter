extends RefCounted
## Replicate visuals; never call launch(), AI or hit detection on a client.
const Mask := preload("res://game/weapons/effects/spell_mask.gd")
const Ice := preload("res://game/weapons/effects/ice_wall.gd")
const Field := preload("res://game/weapons/effects/grenade_field.gd")
const Flash := preload("res://game/weapons/effects/frag_flash.gd")
const Grave := preload("res://game/playtest/grave_marker.gd")
const DustFrames := preload("res://game/weapons/effects/dust_spawn_frames.tres")
const ElectricFrames := preload("res://game/weapons/effects/electric_explosion_frames.tres")
var game: DemoMatch
var catalog: Array[ItemDefinition]
var frames: Array[SpriteFrames] = []
var beams: Array[BeamDefinition] = []
var active := {}
const Trails := preload("res://game/network/straight_trails.gd")
var _lines: Trails
var _spares: Array[Sprite2D] = []


func setup(world: DemoMatch, items: Array[ItemDefinition]) -> void:
	game = world
	catalog = items
	for item in items:
		if item is GunDefinition:
			if item.beam: beams.append(item.beam)
			if item.impact_frames: frames.append(item.impact_frames)
		if item is SpellCardDefinition and item.effect_frames:
			frames.append(item.effect_frames)
	frames.append(DustFrames)
	frames.append(ElectricFrames)


func capture() -> Array:
	var rows := []
	for node in game.get_children() + game.combat.get_children():
		if node.is_queued_for_deletion(): continue
		var id := node.get_instance_id()
		if node is Projectile:
			rows.append([id, "bullet", node.global_position, node.rotation, catalog.find(node._definition), node.frame, node.self_modulate.a, node.trail.points, node.trail.modulate.a])
		elif node is Mask:
			var sprite := node.get_child(0) as AnimatedSprite2D
			if frames.has(sprite.sprite_frames):
				rows.append([id, "spell", node.global_transform, frames.find(sprite.sprite_frames), sprite.animation, sprite.frame, sprite.scale, node.parts])
		elif node is AnimatedSprite2D and frames.has(node.sprite_frames):
			rows.append([id, "impact", node.global_transform, frames.find(node.sprite_frames), node.animation, node.frame, node.z_index])
		elif node is BeamFlash:
			rows.append([id, "flash", node.global_position, node.endpoint, beams.find(node._style)])
		elif node is ThrownGrenade and is_instance_valid(node._art):
			rows.append([id, "grenade", node._art.global_transform, catalog.find(node.definition), node._trail.points, node._trail.global_transform])
		elif node is Field:
			rows.append([id, "field", node.global_position, catalog.find(node.definition), node.age, node.flames])
		elif node is FragShard:
			rows.append([id, "frag", node.global_transform, catalog.find(node._definition), node._trail.points])
		elif node is SmokeCloud:
			rows.append([id, "smoke", node.global_position, catalog.find(node.definition), node.age])
		elif node is Ice:
			rows.append([id, "ice", node.global_transform, node._size, node._duration, node._elapsed, node.parts])
		elif node is DemoBlast:
			rows.append([id, "blast", node.global_transform, node.extents, node.rectangular, node.ice, node.lifespan, node.warning, node._age, node.parts])
		elif node is Flash:
			rows.append([id, "burst", node.global_position])
		elif node is ChargeOrb:
			rows.append([id, "orb", node.global_position, catalog.find(node._definition), node._charge.orb_diameter])
		elif node is SurfacePixelBurst:
			if node._elapsed < 0.12:
				rows.append([id, "pixels", node.global_position, node._primary_color, node._offsets.size(), node._size_scale, node.slide, node.flight > 0.2])
		elif node is BloodOoze:
			rows.append([id, "blood", node.global_position, node.direction, node.ends.size(), game.combat.pawns.find(node.victim)])
		elif node is Grave and is_instance_valid(node.pawn):
			rows.append([id, "grave", node.global_position, game.combat.pawns.find(node.pawn)])
		elif node == game.boss:
			rows.append([id, "boss", node.global_position, node.rig.rotation, node.health, node.state, node._windup, node._since_shot, node.rig.modulate, node.barrel.position, node.flash_art.modulate.a, -2 if node.suppressing else game.combat.pawns.find(node.target), node._sweep_axis])
	for i in game.combat.pawns.size():
		var gun := game.combat.pawns[i].equipped_gun
		if not is_instance_valid(gun): continue
		var beam := gun._sustained_beam
		if is_instance_valid(beam):
			rows.append([beam.get_instance_id(), "beam", beam.global_transform, i, beam.is_firing, beam._length, beam._animation_time, beam._ribbon_phase, beam._charge_time, beam._contact, beam._has_contact])
		if gun.is_charging():
			var c := gun.definition.charge_shot
			rows.append([gun._charge_visual.get_instance_id(), "windup", gun._charge_visual.global_position, catalog.find(gun.definition), c.orb_diameter if gun.is_charge_ready() else c.preview_diameter, i])
	return rows


func _create(row: Array) -> Node2D:
	var node: Node2D
	match row[1]:
		"bullet":
			if row[4] < 0: return null
			var gun := catalog[row[4]] as GunDefinition
			var sprite: Sprite2D = _spares.pop_back() if not _spares.is_empty() else Sprite2D.new()
			sprite.texture = gun.projectile_texture
			sprite.hframes = gun.projectile_frame_count
			sprite.scale = Vector2.ONE * gun.projectile_scale
			sprite.z_index = 3
			if sprite.is_inside_tree():
				sprite.show()
				return sprite
			node = sprite
		"spell":
			var mask := Mask.new()
			mask.parts = row[7]
			mask.z_index = 8
			var art := AnimatedSprite2D.new()
			art.sprite_frames = frames[row[3]]
			art.animation = row[4]
			art.scale = row[6]
			mask.add_child(art)
			node = mask
		"impact":
			var sprite := AnimatedSprite2D.new()
			sprite.sprite_frames = frames[row[3]]
			sprite.z_index = row[6]
			sprite.play(row[4])
			node = sprite
		"grenade":
			var sprite := Sprite2D.new()
			var grenade := catalog[row[3]] as GrenadeDefinition
			sprite.texture = grenade.thrown_texture if grenade.thrown_texture else grenade.inventory_icon
			sprite.self_modulate = grenade.art_tint
			var trail := Line2D.new()
			sprite.add_child(trail)
			trail.top_level = true
			Projectile.style_trail(trail, grenade.throw_trail_width, grenade.throw_trail_color)
			sprite.z_index = 7
			node = sprite
		"field":
			var field := Field.new()
			field.definition = catalog[row[3]] as GrenadeDefinition
			node = field
		"frag":
			var shard := FragShard.new()
			shard.setup(Vector2.RIGHT, catalog[row[3]], {}, {})
			node = shard
		"flash":
			if row[4] < 0: return null
			var flash := BeamFlash.new()
			game.add_child(flash)
			flash.show_between(row[2], row[3], beams[row[4]])
			return flash
		"smoke":
			var cloud := SmokeCloud.new()
			cloud.definition = catalog[row[3]]
			game.combat.smokes.append(cloud)
			node = cloud
		"ice":
			var wall := Ice.new()
			wall._size = row[3]
			wall._duration = row[4]
			wall.z_index = 4
			wall.build(row[6])
			game.combat.add_child(wall)
			wall.set_physics_process(false)
			return wall
		"blast": node = DemoBlast.new()
		"burst": node = Flash.new()
		"pixels":
			var pixels := SurfacePixelBurst.new()
			game.add_child(pixels)
			pixels.trigger(row[2], Vector2.ZERO, Vector2.UP, row[3], row[4], row[5], 140 if row[7] else 70, row[6], row[7])
			# This local animation continues after its network event is removed.
			return null
		"blood":
			var blood := BloodOoze.new()
			game.add_child(blood)
			blood.trigger(row[2], row[3], row[4])
			return blood
		"grave":
			var grave := Grave.new()
			game.add_child(grave)
			grave.place(game.combat.pawns[row[3]], Vector2.ZERO)
			return grave
		"orb", "windup":
			node = Node2D.new()
			ChargeOrb.add_visual(node, catalog[row[3]].charge_shot, row[4])
		"boss":
			node = game.boss_scene.instantiate()
			game.boss = node
			game.combat.boss = node
		"beam":
			var gun := game.combat.pawns[row[3]].equipped_gun
			if not gun: return null
			var beam := SustainedBeam.new()
			beam._gun = gun
			beam._style = gun.definition.beam
			beam.z_index = 6
			node = beam
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	game.add_child(node)
	node.set_physics_process(false)
	if node is SmokeCloud or node is DemoBlast:
		node.set_process(false)
	return node


func apply(rows: Array) -> void:
	if not is_instance_valid(_lines):
		_lines = Trails.new()
		game.add_child(_lines)
		_lines.set_process(false)
	_lines.begin(rows.size())
	var seen := {}
	for row in rows:
		var id: int = row[0]
		seen[id] = true
		if not active.has(id):
			active[id] = _create(row)
		var node = active[id]
		if not is_instance_valid(node): continue
		match row[1]:
			"bullet":
				node.global_position = row[2]
				node.rotation = row[3]
				node.frame = row[5]
				node.self_modulate.a = row[6]
				var points: PackedVector2Array = row[7]
				var def := catalog[row[4]] as GunDefinition
				if points.size() == 2:
					_lines.add_trail(points, def, row[8])
				elif points.size() > 2:
					if node.get_child_count() == 0:
						var line := Line2D.new()
						line.top_level = true
						line.z_index = 1
						Projectile.configure_trail(line,row[2],def)
						node.add_child(line)
					node.get_child(0).global_transform = Transform2D.IDENTITY
					node.get_child(0).points = points
					node.get_child(0).modulate.a = row[8]
				if node.get_child_count(): node.get_child(0).visible = points.size() > 2
			"grenade":
				node.global_transform = row[2]
				node.get_child(0).points = row[4]
				node.get_child(0).global_transform = row[5]
			"frag":
				node.global_transform = row[2]
				node._trail.points = row[4]
			"spell":
				node.global_transform = row[2]
				node.get_child(0).frame = row[5]
			"impact":
				node.global_transform = row[2]
				node.frame = row[5]
			"smoke", "field":
				node.global_position = row[2]
				node.age = row[4]
				if node is Field:
					if row[5] != null:
						node.flames = row[5]
					node.refresh_art()
				else:
					node.queue_redraw()
			"blast":
				node.global_transform = row[2]
				node.extents = row[3]
				node.rectangular = row[4]
				node.ice = row[5]
				node.lifespan = row[6]
				node.warning = row[7]
				node._age = row[8]
				node.parts = row[9]
				node.queue_redraw()
			"ice":
				node.global_transform = row[2]
				node._elapsed = row[5]
				node.facets.refresh()
			"burst", "grave": node.global_position = row[2]
			"orb", "windup":
				node.global_position = row[2]
				ChargeOrb.size_visual(node.get_child(0), row[4])
			"boss":
				node.global_position = row[2]
				node.rig.rotation = row[3]
				node.health = row[4]
				node.state = row[5]
				node._windup = row[6]
				node._since_shot = row[7]
				node.rig.modulate = row[8]
				node.barrel.position = row[9]
				node.flash_art.modulate.a = row[10]
				node.suppressing = row[11] == -2
				node.target = game.combat.pawns[row[11]] if row[11] >= 0 else null
				node._sweep_axis = row[12]
				node.queue_redraw()
			"beam":
				node.global_transform = row[2]
				node.is_firing = row[4]
				node._length = row[5]
				node._animation_time = row[6]
				node._ribbon_phase = row[7]
				node._charge_time = row[8]
				node._contact = row[9]
				node._has_contact = row[10]
				node.queue_redraw()
	_lines.finish()
	for id in active.keys():
		if seen.has(id): continue
		var node = active[id]
		if is_instance_valid(node):
			if node is SmokeCloud: game.combat.smokes.erase(node)
			if node == game.boss:
				game.boss = null
				game.combat.boss = null
			if node is Sprite2D and node.z_index == 3 and not node.get_child_count() and _spares.size() < 192:
				node.hide()
				_spares.append(node)
			else:
				node.queue_free()
		active.erase(id)
