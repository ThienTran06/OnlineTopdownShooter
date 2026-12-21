extends Resource
## Shared, read-only configuration. Spawn timers and random state belong to the match.
enum Mode { FIXED, PLAYTEST, STRICT }
const CATEGORIES := ["Gun", "Card", "Grenade", "Melee"]
const WEIGHTS := [40, 30, 20, 10]
const SIDE := [[70,30,0,0,0], [30,70,0,0,0], [30,50,20,0,0], [0,60,30,10,0], [0,20,60,20,0]]
const CENTER := [[0,50,50,0,0], [0,20,50,30,0], [0,0,45,45,10], [0,0,0,70,30]]

@export var items: Array[ItemDefinition]


static func category(item: ItemDefinition) -> int:
	if item is GunDefinition: return 0
	if item is SpellCardDefinition: return 1
	if item is GrenadeDefinition: return 2
	if item is MeleeDefinition: return 3
	return -1


func pool(rank: int, kind := -1) -> Array[ItemDefinition]:
	var result: Array[ItemDefinition] = []
	for item in items:
		if item != null and item.drop_rank == rank and category(item) >= 0 and (kind == -1 or category(item) == kind):
			result.append(item)
	return result


func missing_cells() -> PackedStringArray:
	var missing := PackedStringArray()
	for rank in range(1, 6):
		for kind in CATEGORIES.size():
			if pool(rank, kind).is_empty():
				missing.append("%s-R%d" % [CATEGORIES[kind], rank])
	return missing


static func pick_index(weights: Array, rng: RandomNumberGenerator) -> int:
	var total := 0
	for weight: int in weights:
		total += weight
	if total == 0:
		return -1
	var draw := rng.randi_range(0, total - 1)
	for i in weights.size():
		draw -= weights[i]
		if draw < 0:
			return i
	return -1


func select_item(rank: int, rng: RandomNumberGenerator, kind := -1) -> ItemDefinition:
	var options := pool(rank, kind)
	if options.is_empty():
		var placeholder := ItemDefinition.new()
		placeholder.display_name = "%s-R%d" % [CATEGORIES[kind] if kind >= 0 else "?", rank]
		placeholder.drop_rank = rank
		return placeholder
	var weights := []
	for item in options:
		weights.append(item.loot_weight)
	return options[pick_index(weights, rng)]


func roll(center: bool, phase: int, strict: bool, rng: RandomNumberGenerator) -> ItemDefinition:
	var profiles := CENTER if center else SIDE
	var kind := pick_index(WEIGHTS, rng) if strict else -1
	var rank := 1 + pick_index(profiles[clampi(phase, 0, profiles.size() - 1)], rng)
	if not strict:
		var available := WEIGHTS.duplicate()
		for k in CATEGORIES.size():
			if pool(rank, k).is_empty():
				available[k] = 0
		kind = pick_index(available, rng)
	return select_item(rank, rng, kind)
