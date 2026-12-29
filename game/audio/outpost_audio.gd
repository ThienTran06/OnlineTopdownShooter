class_name OutpostAudio
extends RefCounted
## Central SFX registry and playback helper for TopdownFlag (Web Sample-friendly, headless-safe).

const SFX_DIR := "res://assets/Chosen assets from raw assets and gen assets/Audio/sfx/"
const BUS_FX := &"OutpostFX"
const BUS_UI := &"OutpostUI"
const BUS_MUSIC := &"OutpostMusic"
const MUSIC_DIR := "res://assets/Chosen assets from raw assets and gen assets/Audio/music/"
const MUSIC := {
	&"intro": "music_intro_map.ogg",
	&"match": "music_gungeon_anthem_loop.ogg",
}
const MAX_WORLD_VOICES := 22
const HITMARKER_COOLDOWN_MS := 45
const IMPACT_COOLDOWN_MS := 55
const BOUNCE_COOLDOWN_MS := 80
const HOVER_COOLDOWN_MS := 120
const CLICK_SUPPRESS_HOVER_MS := 200
const RELOAD_CLICK_LEAD_SEC := 0.25

const OGG_KEYS := [&"ambience_battlefield_loop", &"alternating_ambience_loop", &"grenade_smoke_pop", &"card_ice_wall_shatter", &"grenade_cryo_burst", &"grenade_incendiary_burst_v1", &"grenade_incendiary_burst_v2", &"weapon_switch_guns_v1"]

# Thời điểm tiếng click/khóa đạn cuối cùng của từng file reload (đo thực tế).
const RELOAD_CLICK_AT := {
	&"reload_pistol": 0.39,
	&"reload_smg": 0.34,
	&"reload_rifle_v1": 0.12,
	&"reload_rifle_v2": 0.48,
	&"reload_rifle_v3": 0.36,
	&"reload_energy": 0.74,
	&"reload_energy_v2": 0.20,
	&"reload_energy_lunar": 0.49,
}

const GUN_MAP := {
	"pistol_amber_beam_t3": &"gun_pistol_amber_beam",
	"pistol_cyan_beam_t3": &"gun_beam_cyan_loop",
	"pistol_cyan_beam_t5": &"gun_beam_cyan_loop",
	"pistol_energy": &"gun_pistol_energy",
	"pistol_rapid_t2": &"gun_pistol_rapid",
	"pistol_standard": &"gun_pistol_standard",
	"pistol_t1_glock": &"gun_pistol_glock",
	"pistol_t2_beretta_92": &"gun_pistol_beretta",
	"pistol_t2_m1911": &"gun_pistol_m1911",
	"pistol_violet_burst_t3": &"gun_pistol_violet",
	"pistol_violet_charge_t4": &"gun_pistol_violet_charge_fire",
	"pistol_violet_helix_t3": &"gun_pistol_violet",
	"pistol_violet_t2": &"gun_pistol_violet",
	"rifle_t1_ice_blue": &"gun_rifle_ice_blue",
	"rifle_t1_m4": &"gun_rifle_m4",
	"rifle_t1_navy_copper": &"gun_rifle_navy_copper",
	"rifle_t2_ak_47": &"gun_rifle_ak47",
	"rifle_t2_jade_pulse": &"gun_rifle_jade_pulse",
	"rifle_t3_aug": &"gun_rifle_aug",
	"rifle_t4_lunar_moth": &"gun_rifle_lunar_moth",
	"smg_t1_uzi": &"gun_smg_uzi",
	"smg_t2_mp5": &"gun_smg_mp5",
	"smg_t3_p90": &"gun_smg_p90",
	"sniper_01_sand_gold": &"gun_sniper_tactical",
	"sniper_02_tan_compact": &"gun_sniper_tactical_v2",
	"sniper_03_steel_blue": &"gun_sniper_steel_blue_t5_v2",
	"sniper_04_field_gray": &"gun_sniper_tactical_v3",
	"sniper_05_heavy_graphite": &"gun_sniper_heavy",
	"sniper_06_forest_green": &"gun_sniper_dmr",
	"sniper_07_olive_thumbhole": &"gun_sniper_dmr",
	"sniper_08_dark_steel": &"gun_sniper_heavy",
	"sniper_t5_solar_phoenix": &"gun_sniper_solar_phoenix_layered",
	"gorilla_minigun": &"gun_rifle_ak47",
}

const ENERGY_RELOAD_IDS := [
	"pistol_energy",
	"pistol_amber_beam_t3",
	"pistol_cyan_beam_t3",
	"pistol_cyan_beam_t5",
	"pistol_violet_t2",
	"pistol_violet_burst_t3",
	"pistol_violet_helix_t3",
	"pistol_violet_charge_t4",
	"rifle_t1_ice_blue",
	"rifle_t2_jade_pulse",
]

const RIFLE_RELOAD_KEYS := [&"reload_rifle_v1", &"reload_rifle_v2", &"reload_rifle_v3"]
const ENERGY_RELOAD_KEYS := [&"reload_energy", &"reload_energy_v2"]
const SWITCH_GUN_KEYS := [&"weapon_switch_guns_v1", &"weapon_switch_guns_v2"]
const SWITCH_MELEE_KEYS := [&"weapon_switch_melee_v1", &"weapon_switch_melee_v2"]
const PICKUP_MELEE_KEYS := [&"pickup_melee_v1", &"pickup_melee_v2", &"pickup_melee_v3"]
const BOUNCE_KEYS := [&"grenade_bounce_v1", &"grenade_bounce_v2"]
const INCENDIARY_KEYS := [&"grenade_incendiary_burst_v1", &"grenade_incendiary_burst_v2"]
const FOOTSTEP_MAP := {
	&"grass": [&"footstep_grass_01", &"footstep_grass_02", &"footstep_grass_03"],
	&"concrete": [&"footstep_concrete_01", &"footstep_concrete_02", &"footstep_concrete_03"],
	&"sand": [&"footstep_sand_01", &"footstep_sand_02", &"footstep_sand_03"],
	&"water": [&"footstep_water_01", &"footstep_water_02", &"footstep_water_03"],
}

static var _cache: Dictionary = {}
static var _loop_cache: Dictionary = {}
static var _music_cache: Dictionary = {}
static var _active_voices := 0
static var _last_impact_ms := 0
static var _last_bounce_ms := 0
static var _last_hover_ms := 0
static var _last_click_ms := 0
static var _last_hover_btn_id := 0
static var _hover_player: AudioStreamPlayer
static var _rng := RandomNumberGenerator.new()
static var _rng_ready := false


static func _enabled() -> bool:
	return not Engine.is_editor_hint() and DisplayServer.get_name() != "headless"


static func _ensure_ready() -> void:
	if not _rng_ready:
		_rng.randomize()
		_rng_ready = true
	for bus in [&"OutpostFX", &"OutpostUI", &"OutpostMusic"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)


static func _path_for(key: StringName) -> String:
	var name := String(key)
	if key in OGG_KEYS:
		return SFX_DIR + name + ".ogg"
	return SFX_DIR + name + ".wav"


static func get_stream(key: StringName, looping := false) -> AudioStream:
	if looping:
		if _loop_cache.has(key):
			return _loop_cache[key]
		var base := get_stream(key, false)
		if base == null:
			return null
		var dup := base.duplicate() as AudioStream
		if dup is AudioStreamWAV:
			var wav := dup as AudioStreamWAV
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = int(round(wav.get_length() * wav.mix_rate))
		elif dup is AudioStreamOggVorbis:
			(dup as AudioStreamOggVorbis).loop = true
		_loop_cache[key] = dup
		return dup
	if _cache.has(key):
		return _cache[key]
	var path := _path_for(key)
	if not ResourceLoader.exists(path):
		return null
	var stream := load(path) as AudioStream
	_cache[key] = stream
	return stream


static func _resource_id(definition: Resource) -> String:
	if definition == null or definition.resource_path.is_empty():
		return ""
	return definition.resource_path.get_file().get_basename()


static func resolve_gun_key(definition: GunDefinition) -> StringName:
	var id := _resource_id(definition)
	if GUN_MAP.has(id):
		return GUN_MAP[id]
	if id.begins_with("sniper_"):
		return &"gun_sniper_tactical"
	if id.begins_with("smg_"):
		return &"gun_smg_mp5"
	if id.begins_with("pistol_"):
		return &"gun_pistol_standard"
	return &"gun_rifle_m4"


static func resolve_reload_key(definition: GunDefinition) -> StringName:
	var id := _resource_id(definition)
	if id == "rifle_t4_lunar_moth":
		return &"reload_energy_lunar"
	if id in ENERGY_RELOAD_IDS:
		if definition != null and definition.reload_duration >= 1.6:
			return &"reload_energy"
		return ENERGY_RELOAD_KEYS[_rng.randi() % ENERGY_RELOAD_KEYS.size()]
	if id.begins_with("smg_"):
		if definition != null and definition.reload_duration >= 1.9:
			return &"reload_rifle_v1" if _rng.randf() < 0.5 else &"reload_rifle_v3"
		return &"reload_smg"
	if id.begins_with("pistol_"):
		return &"reload_pistol"
	if definition != null and definition.reload_duration <= 1.66:
		return &"reload_rifle_v2"
	return RIFLE_RELOAD_KEYS[_rng.randi() % RIFLE_RELOAD_KEYS.size()]


static func is_local_actor(actor: Node) -> bool:
	var cur := actor
	while cur != null:
		var parent := cur.get_parent()
		if parent != null and parent.get("player") == cur:
			return true
		if cur is DemoPawn and cur.name == &"Player" and (parent == null or parent.get("player") == null):
			return true
		cur = parent
	return false


static func _spawn_world(host: Node, world_pos: Vector2, stream: AudioStream, db: float, pitch: float, max_dist: float, priority := false) -> AudioStreamPlayer2D:
	if host == null or not host.is_inside_tree() or stream == null:
		return null
	if not priority and _active_voices >= MAX_WORLD_VOICES:
		return null
	var player := AudioStreamPlayer2D.new()
	player.stream = stream
	player.bus = BUS_FX
	player.volume_db = db
	player.pitch_scale = pitch
	player.max_distance = max_dist
	player.attenuation = 1.35
	player.global_position = world_pos
	if not priority:
		_active_voices += 1
		var release := func() -> void:
			if player.get_meta(&"voice_released", false):
				return
			player.set_meta(&"voice_released", true)
			_active_voices = maxi(0, _active_voices - 1)
		player.tree_exiting.connect(release)
		player.finished.connect(func() -> void:
			release.call()
			player.queue_free()
		)
	else:
		player.finished.connect(player.queue_free)
	host.add_child(player)
	player.global_position = world_pos
	player.play()
	return player


static func play_world(host: Node, world_pos: Vector2, key: StringName, pitch_jitter := 0.04, db := 0.0, max_dist := 1900.0, priority := false) -> void:
	if not _enabled():
		return
	_ensure_ready()
	var stream := get_stream(key)
	if stream == null:
		return
	var target := host.get_parent() if host is CharacterBody2D and host.get_parent() != null else host
	var pitch := 1.0 + _rng.randf_range(-pitch_jitter, pitch_jitter) if pitch_jitter > 0.0 else 1.0
	_spawn_world(target, world_pos, stream, db, pitch, max_dist, priority)


static func play_ui(host: Node, key: StringName, pitch_jitter := 0.0, db := 0.0) -> void:
	if not _enabled() or host == null or not host.is_inside_tree():
		return
	_ensure_ready()
	var stream := get_stream(key)
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = BUS_UI
	player.volume_db = db
	player.pitch_scale = 1.0 + _rng.randf_range(-pitch_jitter, pitch_jitter) if pitch_jitter > 0.0 else 1.0
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	player.finished.connect(player.queue_free)
	host.add_child(player)
	player.play()


static func play_impact(host: Node, world_pos: Vector2, surface: StringName = &"wall") -> void:
	if not _enabled():
		return
	var now := Time.get_ticks_msec()
	if now - _last_impact_ms < IMPACT_COOLDOWN_MS:
		return
	_last_impact_ms = now
	var key := &"impact_wall_stone"
	var db := -8.5
	if surface == &"ice":
		key = &"impact_ice_wall"
		db = -6.0
	elif surface == &"flesh":
		key = &"impact_flesh"
		db = -7.5
	play_world(host, world_pos, key, 0.08, db, 1400.0)


static func play_gun_shot(shooter: Node, definition: GunDefinition, world_pos: Vector2) -> void:
	if not _enabled() or shooter == null or definition == null:
		return
	_ensure_ready()
	var key := resolve_gun_key(definition)
	var id := _resource_id(definition)
	var is_local := is_local_actor(shooter)
	var is_heavy := id.begins_with("sniper_")
	var db := 0.0 if is_local else -3.8
	var max_dist := 2800.0 if is_heavy else 1950.0
	var base_pitch := 0.78 if id == "gorilla_minigun" else 1.0
	var pitch := base_pitch + _rng.randf_range(-0.045, 0.045)
	var world := shooter.get_parent() if shooter.get_parent() != null else shooter
	var stream := get_stream(key)
	if stream != null:
		_spawn_world(world, world_pos, stream, db, pitch, max_dist, is_local)


static func play_charge_fire(shooter: Node, world_pos: Vector2) -> void:
	if not _enabled() or shooter == null:
		return
	_ensure_ready()
	var is_local := is_local_actor(shooter)
	var world := shooter.get_parent() if shooter.get_parent() != null else shooter
	var stream := get_stream(&"gun_pistol_violet_charge_fire")
	if stream != null:
		_spawn_world(world, world_pos, stream, 0.0 if is_local else -3.0, _rng.randf_range(0.97, 1.03), 2400.0, is_local)


static func play_dry_fire(shooter: Node) -> void:
	if not _enabled() or not is_local_actor(shooter):
		return
	play_ui(shooter, &"gun_dry_fire", 0.04, -1.5)


static func play_weapon_switch(actor: Node, slot := 0) -> void:
	if not _enabled() or not is_local_actor(actor):
		return
	_ensure_ready()
	var key: StringName
	match slot:
		2:
			key = SWITCH_MELEE_KEYS[_rng.randi() % SWITCH_MELEE_KEYS.size()]
		3:
			key = &"weapon_switch_cards"
		4:
			key = &"weapon_switch_grenades"
		_:
			key = SWITCH_GUN_KEYS[_rng.randi() % SWITCH_GUN_KEYS.size()]
	play_ui(actor, key, 0.04, -2.0)


static func play_pickup(actor: Node, item: ItemDefinition) -> void:
	if not _enabled() or item == null or not is_local_actor(actor):
		return
	_ensure_ready()
	var key: StringName = &"pickup_gun_equip"
	if item is MeleeDefinition:
		key = PICKUP_MELEE_KEYS[_rng.randi() % PICKUP_MELEE_KEYS.size()]
	elif item is SpellCardDefinition:
		key = &"pickup_spellcards"
	elif item is GrenadeDefinition:
		key = &"pickup_grenades"
	play_ui(actor, key, 0.04, -1.0)


static func play_footstep(actor: Node, surface: StringName) -> void:
	if not _enabled() or actor == null:
		return
	_ensure_ready()
	var variants: Array = FOOTSTEP_MAP.get(surface, FOOTSTEP_MAP[&"grass"])
	var key: StringName = variants[_rng.randi() % variants.size()]
	var is_local := is_local_actor(actor)
	var db := -4.5 if is_local else -13.0
	if surface == &"grass" or surface == &"sand":
		db = -18.0 if is_local else -26.0
	play_world(actor, (actor as Node2D).global_position if actor is Node2D else Vector2.ZERO, key, 0.07, db, 1100.0, false)


static func play_grenade_pin(actor: Node) -> void:
	if not _enabled() or not is_local_actor(actor):
		return
	play_ui(actor, &"grenade_pin_pull", 0.04, -2.0)


static func play_grenade_throw(host: Node, world_pos: Vector2) -> void:
	play_world(host, world_pos, &"grenade_throw", 0.06, -1.5, 1600.0)


static func play_grenade_bounce(host: Node, world_pos: Vector2) -> void:
	if not _enabled():
		return
	var now := Time.get_ticks_msec()
	if now - _last_bounce_ms < BOUNCE_COOLDOWN_MS:
		return
	_last_bounce_ms = now
	_ensure_ready()
	var key: StringName = BOUNCE_KEYS[_rng.randi() % BOUNCE_KEYS.size()]
	play_world(host, world_pos, key, 0.08, -3.0, 1500.0)


static func play_grenade_detonate(host: Node, world_pos: Vector2, kind: int) -> void:
	if not _enabled():
		return
	_ensure_ready()
	var key: StringName = &"grenade_frag_explode"
	var max_dist := 2800.0
	match kind:
		GrenadeDefinition.Kind.HIGH_EXPLOSIVE:
			key = &"grenade_he_explode"
			max_dist = 3200.0
		GrenadeDefinition.Kind.SMOKE:
			key = &"grenade_smoke_pop"
			max_dist = 2000.0
		GrenadeDefinition.Kind.INCENDIARY:
			key = INCENDIARY_KEYS[_rng.randi() % INCENDIARY_KEYS.size()]
			max_dist = 2400.0
		GrenadeDefinition.Kind.CRYO:
			key = &"grenade_cryo_burst"
			max_dist = 2400.0
	play_world(host, world_pos, key, 0.05, 0.0, max_dist, true)


static func play_spell_cast(host: Node, world_pos: Vector2, effect: int, tier := 1) -> void:
	if not _enabled():
		return
	_ensure_ready()
	var key: StringName = &"card_ice_wall_cast"
	var base_pitch := 1.0
	match effect:
		SpellCardDefinition.Effect.SELF_HEAL:
			key = &"card_heal_cast"
		SpellCardDefinition.Effect.INVISIBILITY:
			key = &"card_invis_cast"
		SpellCardDefinition.Effect.HASTE:
			key = &"card_haste_cast"
		SpellCardDefinition.Effect.EXPLOSION:
			key = &"card_explosion_cast"
			base_pitch = 0.90 if tier >= 2 else 1.0
	var stream := get_stream(key)
	if stream != null:
		var target := host.get_parent() if host is CharacterBody2D and host.get_parent() != null else host
		_spawn_world(target, world_pos, stream, 0.0, base_pitch + _rng.randf_range(-0.025, 0.025), 2200.0, true)


static func play_kill_medal(host: Node, level: int) -> void:
	# Chỉ phát âm huy hiệu từ Double Kill trở lên (kill đơn dùng kill_confirm).
	if not _enabled() or level < 2:
		return
	var key: StringName = &"kill_streak_medal_v1"
	if level == 3:
		key = &"kill_streak_medal_v2"
	elif level >= 4:
		key = &"kill_streak_medal_v3"
	play_ui(host, key, 0.0, -0.5)


static func compute_reload_timing(reload_duration: float, key: StringName) -> Dictionary:
	var click_at: float = RELOAD_CLICK_AT.get(key, 1.0)
	var target_click := maxf(0.35, reload_duration - RELOAD_CLICK_LEAD_SEC)
	var pitch := clampf(click_at / target_click, 0.84, 1.18)
	var delay := maxf(0.0, target_click - (click_at / pitch))
	var actual_click := delay + (click_at / pitch)
	return {"pitch": pitch, "delay": delay, "actual_click": actual_click}


static func play_reload(owner_node: Node, shooter: Node, definition: GunDefinition) -> Node:
	if not _enabled() or owner_node == null or not owner_node.is_inside_tree() or definition == null:
		return null
	if not is_local_actor(shooter):
		return null
	_ensure_ready()
	var key := resolve_reload_key(definition)
	var stream := get_stream(key)
	if stream == null:
		return null
	var timing := compute_reload_timing(definition.reload_duration, key)
	var pitch: float = timing.pitch
	var delay: float = timing.delay

	var handle := Node.new()
	handle.name = &"ReloadAudio"
	owner_node.add_child(handle)

	var play_main := func() -> void:
		if not is_instance_valid(handle) or not handle.is_inside_tree():
			return
		var player := AudioStreamPlayer.new()
		player.stream = stream
		player.bus = BUS_FX
		player.volume_db = 0.5
		player.pitch_scale = pitch
		player.finished.connect(handle.queue_free)
		handle.add_child(player)
		player.play()

	if delay >= 0.12:
		var prep := get_stream(&"weapon_switch_guns_v1")
		if prep != null:
			var prep_player := AudioStreamPlayer.new()
			prep_player.stream = prep
			prep_player.bus = BUS_FX
			prep_player.volume_db = -9.0
			prep_player.pitch_scale = 1.05
			prep_player.finished.connect(prep_player.queue_free)
			handle.add_child(prep_player)
			prep_player.play()
		var timer := Timer.new()
		timer.one_shot = true
		timer.wait_time = delay
		timer.timeout.connect(play_main)
		handle.add_child(timer)
		timer.start()
	else:
		play_main.call()
	return handle


static func start_charge_loop(owner_node: Node, shooter: Node) -> AudioStreamPlayer2D:
	if not _enabled() or owner_node == null or not owner_node.is_inside_tree():
		return null
	_ensure_ready()
	# Chạy âm thanh gồng charge một lần thay vì lặp lại khi giữ lâu.
	var stream := get_stream(&"gun_pistol_violet_charge_loop", false)
	if stream == null:
		return null
	var player := AudioStreamPlayer2D.new()
	player.stream = stream
	player.bus = BUS_FX
	player.volume_db = -3.0 if is_local_actor(shooter) else -7.5
	player.max_distance = 1600.0
	player.finished.connect(player.queue_free)
	owner_node.add_child(player)
	player.play()
	return player


static func start_beam_loop(owner_node: Node, shooter: Node, definition: GunDefinition) -> AudioStreamPlayer2D:
	if not _enabled() or owner_node == null or not owner_node.is_inside_tree():
		return null
	_ensure_ready()
	var stream := get_stream(&"gun_beam_cyan_loop", true)
	if stream == null:
		return null
	var id := _resource_id(definition)
	var player := AudioStreamPlayer2D.new()
	player.stream = stream
	player.bus = BUS_FX
	player.volume_db = -2.5 if is_local_actor(shooter) else -7.0
	player.pitch_scale = 1.08 if id == "pistol_cyan_beam_t5" else 1.0
	player.max_distance = 1900.0
	owner_node.add_child(player)
	player.play()
	return player


static func start_boss_minigun_loop(boss: Node) -> AudioStreamPlayer2D:
	if not _enabled() or boss == null or not boss.is_inside_tree():
		return null
	_ensure_ready()
	var stream := get_stream(&"boss_minigun_loop", true)
	if stream == null:
		return null
	var player := AudioStreamPlayer2D.new()
	player.stream = stream
	player.bus = BUS_FX
	player.volume_db = -1.5
	player.max_distance = 2600.0
	player.attenuation = 1.25
	boss.add_child(player)
	player.play()
	return player


static func start_ambience(owner_node: Node, key: StringName = &"ambience_battlefield_loop", db := -5.0) -> AudioStreamPlayer:
	if not _enabled() or owner_node == null or not owner_node.is_inside_tree():
		return null
	_ensure_ready()
	var stream := get_stream(key, true)
	if stream == null:
		return null
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = BUS_FX
	player.volume_db = db
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	owner_node.add_child(player)
	player.play()
	return player


static func music_stream(key: StringName) -> AudioStream:
	if _music_cache.has(key):
		return _music_cache[key]
	if not MUSIC.has(key):
		return null
	var path: String = MUSIC_DIR + MUSIC[key]
	if not ResourceLoader.exists(path):
		return null
	var stream := load(path) as AudioStreamOggVorbis
	if stream != null:
		stream.loop = true
	_music_cache[key] = stream
	return stream


static func play_music(owner_node: Node, key: StringName, db := -9.0, fade := 1.0) -> AudioStreamPlayer:
	if not _enabled() or owner_node == null or not owner_node.is_inside_tree():
		return null
	var current := owner_node.get_node_or_null("Music") as AudioStreamPlayer
	if current != null:
		if current.get_meta(&"music_key", &"") == key:
			return current
		current.name = &"MusicOld"
		var out := current.create_tween()
		out.tween_property(current, "volume_db", -40.0, fade)
		out.tween_callback(current.queue_free)
	var stream := music_stream(key)
	if stream == null:
		return null
	_ensure_ready()
	var player := AudioStreamPlayer.new()
	player.name = &"Music"
	player.stream = stream
	player.bus = BUS_MUSIC
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	player.volume_db = -40.0 if fade > 0.0 else db
	player.set_meta(&"music_key", key)
	owner_node.add_child(player)
	player.play()
	if fade > 0.0:
		player.create_tween().tween_property(player, "volume_db", db, fade)
	return player


static func play_hitmarker_if_local(_target: Object, _attack: Dictionary) -> void:
	# Tạm tắt hitmarker theo yêu cầu playtest — chờ thay bộ âm thanh hit mới sau.
	return


static func _play_hover_once(btn: BaseButton) -> void:
	if not _enabled() or btn == null or not btn.is_inside_tree() or btn.disabled:
		return
	if btn.toggle_mode and btn.button_pressed:
		return
	var now := Time.get_ticks_msec()
	if now - _last_click_ms < CLICK_SUPPRESS_HOVER_MS:
		return
	var bid := btn.get_instance_id()
	if bid == _last_hover_btn_id or now - _last_hover_ms < HOVER_COOLDOWN_MS:
		return
	_ensure_ready()
	var stream := get_stream(&"ui_hover")
	if stream == null:
		return
	if is_instance_valid(_hover_player):
		_hover_player.stop()
		_hover_player.queue_free()
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = BUS_UI
	player.volume_db = -2.0
	player.pitch_scale = 1.0 + _rng.randf_range(-0.03, 0.03)
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	player.finished.connect(player.queue_free)
	btn.add_child(player)
	player.play()
	_hover_player = player
	_last_hover_btn_id = bid
	_last_hover_ms = now


static func wire_buttons(root: Node) -> void:
	if not _enabled() or root == null:
		return
	_ensure_ready()
	for node in root.find_children("*", "BaseButton", true, false):
		var btn := node as BaseButton
		if btn == null or btn.get_meta(&"outpost_audio_wired", false):
			continue
		btn.set_meta(&"outpost_audio_wired", true)
		btn.mouse_entered.connect(_play_hover_once.bind(btn))
		btn.mouse_exited.connect(func() -> void:
			if _last_hover_btn_id == btn.get_instance_id():
				_last_hover_btn_id = 0
		)
		btn.pressed.connect(func() -> void:
			_last_click_ms = Time.get_ticks_msec()
			_last_hover_btn_id = btn.get_instance_id()
			play_ui(btn, &"ui_click", 0.02, -1.0)
		)
