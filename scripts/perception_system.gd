extends Node

# Spirit sight and mental overload. Hold right mouse / Space (or tap, by setting) to see; the view cools and the
# sight intensity 0..1 is broadcast to every node in "occult_reveal". Overload 0..100 rises with sight and near
# shades, falls slowly in the dark and fast inside warm safe lights; at 100 the investigator reels for 0.8 s and
# comes to at the nearest warm light (progress and items untouched).
const SIGHT_ACTION := "spirit_sight"
const GAIN_SIGHT := 10.0
const FALL_DARK := 8.0
const FALL_SAFE := 28.0
const DAZE_SECONDS := 0.8
const ATTRACT_RADIUS := 520.0

var game: Node
var player: CharacterBody2D
var active: bool = false
var toggled: bool = false
var intensity: float = 0.0
var daze_left: float = 0.0
var grace_left: float = 0.0
var scan_cooldown: float = 0.0
var scans: Array[Dictionary] = []
var attract_timer: float = 0.0
var heartbeat_timer: float = 0.0
var overlay := ColorRect.new()
var heartbeat := AudioStreamPlayer.new()

func setup(owner_game: Node) -> void:
	game = owner_game
	player = game.player
	if not InputMap.has_action(SIGHT_ACTION):
		InputMap.add_action(SIGHT_ACTION)
		var space := InputEventKey.new()
		space.physical_keycode = KEY_SPACE
		InputMap.action_add_event(SIGHT_ACTION, space)
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/spirit_sight.gdshader")
	overlay.material = material
	overlay.visible = false
	layer.add_child(overlay)
	heartbeat.stream = _heartbeat_stream()
	heartbeat.bus = &"SFX"
	heartbeat.volume_db = -14.0
	add_child(heartbeat)

static func _heartbeat_stream() -> AudioStreamWAV:
	# Two soft low thumps (lub-dub), procedurally generated; no sample files.
	var rate := 22050
	var data := PackedByteArray()
	data.resize(int(rate * 0.5) * 2)
	for index in int(rate * 0.5):
		var t := float(index) / rate
		var thump := 0.0
		for start: float in [0.0, 0.22]:
			var local := t - start
			if local >= 0.0 and local < 0.16:
				thump += sin(TAU * 52.0 * local) * exp(-local * 26.0) * (1.0 if start == 0.0 else 0.7)
		data.encode_s16(index * 2, int(clampf(thump * 0.6, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav

func lead() -> Dictionary:
	return game.party.lead()

func overload() -> float:
	return float(lead().overload)

func set_overload(value: float) -> void:
	var member := lead()
	member.overload = clampf(value, 0.0, float(member.max_overload))

func blocked() -> bool:
	return game.prologue.active or game.road.travelling or game._lead_blocked() or daze_left > 0.0

func wants_sight() -> bool:
	if game.preferences.values.get("sight_toggle", false):
		return toggled
	return Input.is_action_pressed(SIGHT_ACTION) or (Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and game.selected_tool == "none")

func _unhandled_input(event: InputEvent) -> void:
	if not game.preferences.values.get("sight_toggle", false) or blocked():
		return
	var right: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and game.selected_tool == "none"
	if (event.is_action_pressed(SIGHT_ACTION) and not event.is_echo()) or right:
		toggled = not toggled

func in_safe_light(point: Vector2) -> bool:
	return not nearest_safe(point, true).is_empty()

# Nearest warm light; with only_inside, just a light whose pool contains the point.
func nearest_safe(point: Vector2, only_inside: bool = false) -> Dictionary:
	var best: Dictionary = {}
	for zone: Node in get_tree().get_nodes_in_group("safe_light_zones"):
		var centre: Vector2 = (zone as Node2D).global_position
		var distance := centre.distance_to(point)
		var radius: float = float(zone.get_meta("zone_radius", 0.0))
		if only_inside and distance >= radius:
			continue
		if best.is_empty() or distance < best.distance:
			best = {"point": centre, "distance": distance, "radius": radius}
	return best

func multiplier() -> float:
	return lead().loadout.get_overload_multiplier()

# Overload change per second at the current state (positive rises, negative recovers).
func overload_rate(point: Vector2, sight_on: bool) -> float:
	var rise := GAIN_SIGHT if sight_on else 0.0
	if grace_left <= 0.0:
		for threat: Node in get_tree().get_nodes_in_group("threat_entities"):
			rise += threat.aura_at(point)
	if rise > 0.0:
		return rise * multiplier()
	return -(FALL_SAFE if in_safe_light(point) else FALL_DARK)

func tick(delta: float) -> void:
	active = not blocked() and wants_sight()
	if not active and game.preferences.values.get("sight_toggle", false) and blocked():
		toggled = false
	intensity = move_toward(intensity, 1.0 if active else 0.0, delta / 0.25)
	player.speed_multiplier = 0.75 if active else 1.0
	for node: Node in get_tree().get_nodes_in_group("occult_reveal"):
		if node.has_method("set_reveal"):
			node.set_reveal(intensity)
	lead().skills.tick(delta)
	scan_cooldown = maxf(0.0, scan_cooldown - delta)
	grace_left = maxf(0.0, grace_left - delta)
	for index in range(scans.size() - 1, -1, -1):
		scans[index].age += delta
		if scans[index].age >= 0.9:
			scans.remove_at(index)
	if daze_left > 0.0:
		daze_left -= delta
		if daze_left <= 0.0:
			_rebound()
	elif not game.prologue.active and not game.road.travelling:
		set_overload(overload() + overload_rate(player.global_position, active) * delta)
		if overload() >= float(lead().max_overload):
			daze_left = DAZE_SECONDS
			player.movement_locked = true
	# Past the whisper threshold the nearby shades start to drift towards the investigator.
	attract_timer = maxf(0.0, attract_timer - delta)
	if overload() >= lead().loadout.whisper_threshold() and attract_timer <= 0.0:
		attract_timer = 1.0
		for threat: Node in get_tree().get_nodes_in_group("threat_entities"):
			if (threat as Node2D).global_position.distance_to(player.global_position) <= ATTRACT_RADIUS:
				threat.attract(player.global_position)
	heartbeat_timer = maxf(0.0, heartbeat_timer - delta)
	if overload() > 50.0 and heartbeat_timer <= 0.0 and not get_tree().paused:
		heartbeat_timer = 1.2
		heartbeat.play()
	var pressure: float = overload() / float(lead().max_overload)
	overlay.visible = intensity > 0.001 or pressure > 0.5
	var material := overlay.material as ShaderMaterial
	material.set_shader_parameter("intensity", intensity)
	material.set_shader_parameter("overload", pressure)
	material.set_shader_parameter("breath", 0.0 if game.preferences.values.reduced_motion else 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.0025))

func _process(delta: float) -> void:
	if is_instance_valid(game) and game.session_ready:
		tick(delta)

func _rebound() -> void:
	var safe := nearest_safe(player.global_position)
	player.movement_locked = false
	set_overload(50.0)
	grace_left = 7.0
	toggled = false
	if game.has_method("_perception_rebound"):
		game._perception_rebound(safe.get("point", player.global_position))

# Scanner sweep: a visible ripple and a brief outline on hidden things within the radius. No overload cost.
func scan(origin: Vector2) -> bool:
	if scan_cooldown > 0.0:
		return false
	var settings: Dictionary = preload("res://scripts/loadout_system.gd").item("anomaly_scanner")
	scan_cooldown = float(settings.get("cooldown", 4.0))
	var radius: float = float(settings.get("radius", 360.0))
	scans.append({"origin": origin, "age": 0.0, "radius": radius})
	for node: Node in get_tree().get_nodes_in_group("occult_reveal"):
		if not node.has_method("scan_reveal"):
			continue
		var in_range := false
		if node.has_method("occult_anchor_points"):
			var anchors: Array[Vector2] = node.occult_anchor_points()
			for point: Vector2 in anchors:
				if point.distance_to(origin) <= radius:
					in_range = true
					break
		else:
			in_range = (node as Node2D).global_position.distance_to(origin) <= radius
		if in_range:
			node.scan_reveal(float(settings.get("reveal_seconds", 2.5)))
	return true
