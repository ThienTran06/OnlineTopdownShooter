extends CharacterBody2D
## All gameplay runs on physics ticks. One attack alternates with one telegraph.
enum State { GUARD, TRACK, SWEEP, RETURNING, DOWN }
const BULLET := preload("res://game/weapons/projectiles/projectile.tscn")
const FLESH := preload("res://game/weapons/effects/blood_ooze.tscn")
const DEBRIS := preload("res://game/weapons/effects/surface_pixel_burst.tscn")
const IMPACT := preload("res://game/weapons/effects/surface_impact.tscn")

@export_group("Gorilla")
@export var max_health := 1500.0
@export var aggro_radius := 1550.0
@export var retaliation_radius := 3400.0
@export var leash := 880.0
@export var stop_range := 660.0
@export var move_speed := 220.0
@export var regen_per_second := 400.0
@export var reset_after := 5.0
@export var evaluate_every := 0.6
@export var threat_window := 4.0
@export_group("Minigun")
@export var bullet: GunDefinition
@export var attack_seconds := 1.65
@export var warning_seconds := 0.65
@export var shot_interval := 0.105
@export var enraged_interval := 0.073
@export var sweep_angle := 84.0
@export var turn_speed := 118.0
@export var mixed_at := 0.60
@export var enraged_at := 0.30

var health := 1500.0
var state := State.GUARD
var home: Vector2
var target: DemoPawn
var combat: DemoCombat
var _clock := 0.0
var _idle := 0.0
var _think_in := 0.0
var _threat: Array[Dictionary] = []
var _windup := 0.0
var _elapsed := 0.0
var _shot_in := 0.0
var _sweep_axis := 0.0
var _next_sweep := false
var _flash := 0.0
var _hit_flash := 0.0


func _ready() -> void:
	home = global_position
	health = max_health
	bullet = bullet.duplicate()
	bullet.display_name = "Gorilla · Minigun"


func get_team_id() -> int:
	return -1


func get_hit_surface() -> StringName:
	return &"flesh"


func take_damage(attack: Dictionary, amount: float, _point: Vector2) -> bool:
	if state == State.DOWN or attack.team < 0 or amount <= 0:
		return false
	health = maxf(0.0, health - amount)
	_hit_flash = 0.08
	var shooter := instance_from_id(attack.source) as DemoPawn if is_instance_id_valid(attack.source) else null
	if health <= 0:
		state = State.DOWN
		collision_layer = 0
		set_physics_process(false)
		get_parent().boss_defeated(self, shooter)
		queue_free()
	elif is_instance_valid(shooter) and state != State.RETURNING:
		_threat.append({"id": attack.source, "at": _clock, "damage": amount})
	return true


func _choose_target() -> DemoPawn:
	while not _threat.is_empty() and _clock - _threat.front().at > threat_window:
		_threat.pop_front()
	var totals := {}
	for hit in _threat:
		totals[hit.id] = totals.get(hit.id, 0.0) + hit.damage
	var best: DemoPawn
	var highest := -INF
	for pawn in combat.pawns:
		if not pawn.alive or pawn.spawn_protection > 0.0:
			continue
		var distance := global_position.distance_to(pawn.global_position)
		var recent: float = totals.get(pawn.get_instance_id(), 0.0)
		if distance > (retaliation_radius if recent > 0.0 else aggro_radius):
			continue
		if not combat.can_see_boss_target(global_position, pawn):
			continue
		var score := recent - distance * 0.00001
		if score > highest:
			best = pawn
			highest = score
	return best


func _return_home(delta: float) -> void:
	state = State.RETURNING
	target = null
	_threat.clear()
	health = minf(max_health, health + regen_per_second * delta)
	var travel := home - global_position
	velocity = travel.limit_length(move_speed * 2.0 * delta) / delta
	move_and_slide()
	if global_position.distance_to(home) < 2.0 and health >= max_health:
		state = State.GUARD
		_idle = 0.0
		_think_in = 0.0
		_next_sweep = false


func _prepare() -> void:
	state = State.SWEEP if _next_sweep and health <= max_health * mixed_at else State.TRACK
	_next_sweep = state == State.TRACK
	_windup = warning_seconds
	_elapsed = 0.0
	_shot_in = 0.0
	_sweep_axis = global_position.direction_to(target.global_position).angle()


func _physics_process(delta: float) -> void:
	if combat == null:
		return
	_clock += delta
	_flash = maxf(0, _flash - delta)
	_hit_flash = maxf(0, _hit_flash - delta)
	$Rig.modulate = Color.WHITE.lerp(Color(1.6,0.55,0.5), _hit_flash / 0.08)
	$Rig/Arms.position.y = -_flash * 48.0
	$Rig/Arms/Gun.modulate = Color(1.7,0.83,0.60) if health <= max_health * enraged_at else Color.WHITE
	queue_redraw()
	if state == State.RETURNING or global_position.distance_to(home) > leash:
		_return_home(delta)
		return
	_think_in -= delta
	if _think_in <= 0.0 or (target != null and not target.alive):
		_think_in = evaluate_every
		target = _choose_target()
	if target == null:
		velocity = Vector2.ZERO
		state = State.GUARD
		_idle += delta
		if _idle >= reset_after and (health < max_health or global_position.distance_to(home) > 2.0):
			_return_home(delta)
		return
	_idle = 0.0
	if state == State.GUARD:
		_prepare()
	var offset := target.global_position - global_position
	var sweeping := state == State.SWEEP
	velocity = offset.normalized() * move_speed if not sweeping and offset.length() > stop_range else Vector2.ZERO
	move_and_slide()
	var angle := offset.angle()
	if sweeping:
		angle = _sweep_axis + deg_to_rad(sweep_angle) * (clampf(_elapsed / attack_seconds, 0, 1) - 0.5)
	$Rig.rotation = rotate_toward($Rig.rotation, angle - PI/2, deg_to_rad(turn_speed) * delta)
	if _windup > 0.0:
		_windup = maxf(0.0, _windup - delta)
		return
	_elapsed += delta
	_shot_in -= delta
	if _shot_in <= 0:
		_shot_in += enraged_interval if health <= max_health * enraged_at else shot_interval
		_fire()
	if _elapsed >= attack_seconds:
		_prepare()


func _fire() -> void:
	var heading: Vector2 = $Rig.global_transform.y.normalized().rotated(randf_range(-0.025, 0.025))
	var muzzle: Vector2 = $Rig/Arms/Muzzle.global_position
	var attack := HitDamage.origin(self, &"minigun", false, bullet)
	var query := Projectile.make_hit_query(global_position, muzzle, 3, get_rid())
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	_flash = 0.052
	if not hit.is_empty():
		Projectile.resolve_hit(combat, IMPACT, bullet, hit, heading, FLESH, DEBRIS, attack)
		return
	var pellet := BULLET.instantiate() as Projectile
	combat.add_child(pellet)
	pellet.launch(muzzle, heading, bullet, get_rid(), 3, IMPACT, FLESH, DEBRIS, attack)


func _draw() -> void:
	if state == State.RETURNING:
		draw_arc(Vector2.ZERO, 132, 0, TAU, 36, Color("#75eeae"), 6)
		return
	if target == null:
		return
	var angle: float = $Rig.rotation + PI/2
	if _windup > 0:
		var tint := Color("#ffcb6e99")
		if state == State.SWEEP:
			var span := deg_to_rad(sweep_angle) * 0.5
			draw_arc(Vector2.ZERO, 360, _sweep_axis - span, _sweep_axis + span, 32, tint, 5)
			for side in [-1.0, 1.0]:
				var ray := Vector2.from_angle(_sweep_axis + span * side)
				draw_dashed_line(ray*180, ray*720, tint, 5, 26)
		else:
			var ray := Vector2.from_angle(angle)
			draw_dashed_line(ray*182, ray*820, tint, 5, 26)
	if _flash > 0.0:
		var tip := to_local($Rig/Arms/Muzzle.global_position)
		draw_set_transform(tip, angle)
		draw_colored_polygon(PackedVector2Array([Vector2(-10,-14), Vector2(26,-8), Vector2(63,0), Vector2(26,8), Vector2(-10,14)]), Color("#ffae42"))
		draw_rect(Rect2(0,-6,36,12), Color("#fff5c9"))
