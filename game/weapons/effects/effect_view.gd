extends RefCounted

## For effects which refresh throughout their lifetime. Test canvas bounds
## before building vertices. Never skip a physics tick, expiry or damage.
static func intersects(effect: Node2D, radius: float, reach := 0.0) -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	var bounds := Rect2(-radius, -radius, radius * 2.0 + reach, radius * 2.0)
	# Transform the entire footprint, including the far end of a beam.
	var screen := effect.get_global_transform_with_canvas() * bounds
	return effect.get_viewport_rect().grow(64.0).intersects(screen)
