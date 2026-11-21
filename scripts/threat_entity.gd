extends Node2D

# ThreatEntity base: a cold shade that patrols, notices, closes in and disperses. Barely visible normally, it shows
# under spirit sight or a scanner sweep, presses on the mind within its aura, loses stability in a focused beam,
# and will not step into an anchor ring or a warm safe light. take_damage() is the hook for later companions/relics.
const GROUP := "threat_entities"
const STATES := ["patrol", "alert", "approach", "disperse"]

var state: String = "patrol"
var patrol_points: Array[Vector2] = []
var patrol_index: int = 0
var speed: float = 70.0
var notice_radius: float = 220.0
var aura_radius: float = 160.0
# Extra overload per second at the centre of the aura (scaled down to zero at its edge).
var aura_rate: float = 20.0
var max_stability: float = 100.0
var stability: float = 100.0
var max_hp: float = 100.0
var hp: float = 100.0
var disperse_seconds: float = 6.0
var disperse_left: float = 0.0
var reveal: float = 0.0
var scan_left: float = 0.0
var attract_point = null
var target: Node2D

func _init() -> void:
	add_to_group(GROUP)
	add_to_group("occult_reveal")

func set_reveal(intensity: float) -> void:
	reveal = clampf(intensity, 0.0, 1.0)
	queue_redraw()

func scan_reveal(seconds: float) -> void:
	scan_left = maxf(scan_left, seconds)
	queue_redraw()

# How strongly the shade is drawn: a faint stir by default, full under sight, half while a sweep lingers.
func visibility() -> float:
	if state == "disperse":
		return 0.0
	return maxf(0.06, maxf(reveal, 0.55 if scan_left > 0.0 else 0.0))

# Overload added per second to someone standing at point.
func aura_at(point: Vector2) -> float:
	if state == "disperse":
		return 0.0
	var distance := point.distance_to(global_position)
	return 0.0 if distance >= aura_radius else aura_rate * (1.0 - distance / aura_radius)

func attract(point: Vector2) -> void:
	if state != "disperse":
		attract_point = point
		state = "alert"

func take_damage(amount: float, source_tags: Array = []) -> void:
	if state == "disperse":
		return
	if "combat_suppress" in source_tags or "occult_seal" in source_tags:
		hp = maxf(0.0, hp - amount)
	stability = maxf(0.0, stability - amount)
	if stability <= 0.0 or hp <= 0.0:
		_disperse()

func _disperse() -> void:
	state = "disperse"
	disperse_left = disperse_seconds
	attract_point = null

static func _zone_blocks(tree: SceneTree, point: Vector2) -> bool:
	for field: Node in tree.get_nodes_in_group("anchor_fields"):
		if field.has_method("anchors") and field.anchors(point):
			return true
	for group: String in ["anchor_zones", "safe_light_zones"]:
		for zone: Node in tree.get_nodes_in_group(group):
			var radius: float = float(zone.get_meta("zone_radius", 0.0))
			if radius > 0.0 and (zone as Node2D).global_position.distance_to(point) < radius:
				return true
	return false

func can_enter(point: Vector2) -> bool:
	return not is_inside_tree() or not _zone_blocks(get_tree(), point)

func step(delta: float) -> void:
	scan_left = maxf(0.0, scan_left - delta)
	if state == "disperse":
		disperse_left -= delta
		if disperse_left <= 0.0:
			state = "patrol"
			stability = max_stability
		queue_redraw()
		return
	# A focused beam on the shade drains its stability.
	if is_inside_tree():
		for beam: Node in get_tree().get_nodes_in_group("focus_beams"):
			if beam.has_method("beam_hits") and beam.beam_hits(global_position):
				take_damage(float(beam.get_meta("stability_drain", 30.0)) * delta, ["light"])
	if state == "disperse":
		return
	var goal = null
	if is_instance_valid(target) and target.global_position.distance_to(global_position) <= notice_radius:
		state = "approach"
		goal = target.global_position
	elif attract_point != null:
		state = "alert"
		goal = attract_point
		if global_position.distance_to(attract_point) < 8.0:
			attract_point = null
	else:
		state = "patrol"
		if not patrol_points.is_empty():
			goal = patrol_points[patrol_index]
			if global_position.distance_to(goal) < 6.0:
				patrol_index = (patrol_index + 1) % patrol_points.size()
	if goal != null:
		var next: Vector2 = global_position.move_toward(goal, speed * delta)
		if can_enter(next):
			global_position = next
	queue_redraw()

func _physics_process(delta: float) -> void:
	step(delta)

const FRAMES := [preload("res://assets/art/stage1/cold-shadow-01.png"), preload("res://assets/art/stage1/cold-shadow-02.png"), preload("res://assets/art/stage1/cold-shadow-03.png"), preload("res://assets/art/stage1/cold-shadow-04.png")]
const FRAME_SECONDS := 0.6
const BLEND_SECONDS := 0.12

func _process(_delta: float) -> void:
	queue_redraw()

static var _glow: Texture2D

# 1A shade frames (256x256, pivot 128,224, 2 px per world px): 01->04 every 0.6 s with a 0.12 s cross-fade.
# Idle is a faint stir (~0.14), spirit sight / scan reveal lifts it to 0.9; reduced motion holds frame 01.
# A cold teal core appears only while meaningfully revealed (scan/sight) so the ink mist reads as an entity.
func _draw() -> void:
	var alpha := visibility()
	if alpha <= 0.0:
		return
	var shown: float = lerpf(0.14, 0.9, clampf((alpha - 0.06) / 0.94, 0.0, 1.0)) if alpha > 0.06 else 0.14
	if alpha > 0.3:
		if _glow == null:
			_glow = preload("res://scripts/art.gd").soft_disc(Color(0.5, 0.88, 0.95, 0.85))
		draw_texture_rect(_glow, Rect2(-Vector2(80, 150), Vector2(160, 180)), false, Color(1, 1, 1, shown * 0.85))
	var rect := Rect2(-Vector2(64, 112), Vector2(128, 128))
	if preload("res://scripts/art.gd").reduced_motion:
		draw_texture_rect(FRAMES[0], rect, false, Color(1, 1, 1, shown))
		return
	var clock: float = fmod(Time.get_ticks_msec() / 1000.0, FRAME_SECONDS * 4.0)
	var index: int = int(clock / FRAME_SECONDS)
	var into: float = clock - index * FRAME_SECONDS
	var blend: float = clampf((into - (FRAME_SECONDS - BLEND_SECONDS)) / BLEND_SECONDS, 0.0, 1.0)
	draw_texture_rect(FRAMES[index], rect, false, Color(1, 1, 1, shown * (1.0 - blend)))
	if blend > 0.0:
		draw_texture_rect(FRAMES[(index + 1) % 4], rect, false, Color(1, 1, 1, shown * blend))
