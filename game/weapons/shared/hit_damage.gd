class_name HitDamage
extends RefCounted

static func apply(target: Object, attack: Dictionary, amount: float, point: Vector2, incoming := Vector2.ZERO) -> bool:
	var applied := false
	if target.has_method(&"take_damage"):
		var hit := attack.duplicate()
		hit["incoming"] = incoming.normalized()
		applied = target.take_damage(hit, amount, point)
	elif target.has_method(&"apply_hit"):
		target.apply_hit(roundi(amount))
		applied = true
	if applied:
		OutpostAudio.play_hitmarker_if_local(target, attack)
	return applied

static func origin(shooter: CharacterBody2D, kind: StringName, allow_self := false, item: ItemDefinition = null) -> Dictionary:
	if item == null and shooter.has_method(&"active_item"):
		item = shooter.active_item()
	return {
		"source": shooter.get_instance_id(),
		"team": shooter.get_team_id() if shooter.has_method(&"get_team_id") else -1,
		"kind": kind,
		"item": item,
		"life": shooter.life_serial if shooter is DemoPawn else 0,
		"allow_self": allow_self,
	}
