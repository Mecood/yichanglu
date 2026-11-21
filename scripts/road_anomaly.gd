extends Node2D

const Art := preload("res://scripts/art.gd")
const EnvironmentProp := preload("res://scripts/environment_prop.gd")
const PATH := preload("res://assets/art/slice-path-25d-v1.png")

signal passage_started
signal passage_progress(opacity: float)
signal arrived(exit_id: String)
signal blocked
signal mode_changed(mode: String)

const GroundCover := preload("res://scripts/ground_cover.gd")
const SURVEY_MARKS := preload("res://assets/art/yard-v2/survey-ground-marks.png")
const SURVEY_STAKE := preload("res://assets/art/yard-v2/survey-stake.png")
const SIDE_RIBBON := preload("res://assets/art/yard-v2/side-ribbon.png")
const SURVEY_STAKE_RECT := Rect2(-4.75, -41, 20, 43)
const MOUTHS := {"B": Vector2(700, 1100), "M": Vector2(2120, 510), "O": Vector2(1850, 1450)}
const EXIT_NAMES := {"B": "调查据点", "M": "道路监测点", "O": "隐藏旧建筑"}
const LANDING_OFFSET := Vector2(0, 100)
const BARRIER_SIZE := Vector2(156, 26)

@export_range(0.2, 10.0) var travel_seconds: float = 0.65
@onready var player: CharacterBody2D = $"../Player"
var travelling: bool = false
var waiting_for_release: bool = false
var completed_passages: int = 0
var current_exit: String = "B"
var destination: String = ""
var source_exit: String = ""
var light_at_entry: bool = true
var elapsed: float = 0.0
var previous_position: Vector2
var relocated: bool = false
var entrance_mode: String = "natural"
var mode_at_entry: String = "natural"
# phase_lock：锚定信标锁住接缝相位（-1 无锁 / 0 锁暗 / 1 锁亮），替代通行时的手电状态。
var phase_lock: int = -1
var reveal: float = 0.0
var scan_left: float = 0.0
var vein_phase: float = 0.0
var barrier_shape := CollisionShape2D.new()
var font: Font
var cue := AudioStreamPlayer.new()
var light_cue: AudioStreamWAV
var dark_cue: AudioStreamWAV

func _ready() -> void:
	process_physics_priority = 1
	previous_position = player.position
	font = Art.font()
	cue.bus = &"SFX"
	add_child(cue)
	light_cue = _make_cue(true)
	dark_cue = _make_cue(false)
	player.flashlight_changed.connect(_on_flashlight_changed)
	var barrier := StaticBody2D.new()
	var shape := RectangleShape2D.new()
	shape.size = BARRIER_SIZE
	barrier.position = MOUTHS["M"]
	barrier_shape.shape = shape
	barrier_shape.disabled = true
	barrier.add_child(barrier_shape)
	add_child(barrier)
	for exit_id: String in MOUTHS:
		var mouth: Vector2 = MOUTHS[exit_id]
		for side: float in [-1.0, 1.0]:
			# Every crossing keeps its two post collisions but reads as a surveyed seam: stakes, side ribbons and chalk marks.
			add_child(EnvironmentProp.new(mouth + Vector2(side * 83, 0), SURVEY_STAKE_RECT, Rect2(-4, -4, 8, 8), player, _draw_stake))
			if exit_id == "B":
				add_child(GroundCover.new(mouth + Vector2(side * 83, 50), SURVEY_STAKE, Vector2(9.5, 82), player))
	add_to_group("occult_reveal")

func set_reveal(intensity: float) -> void:
	reveal = clampf(intensity, 0.0, 1.0)
	queue_redraw()

func scan_reveal(seconds: float) -> void:
	scan_left = maxf(scan_left, seconds)
	queue_redraw()

func occult_anchor_points() -> Array[Vector2]:
	var points: Array[Vector2] = []
	points.assign(MOUTHS.values())
	return points

# 任一锚定信标落在监测点接缝旁时，以放置时刻的手电明暗锁相；移开全部信标后解锁。
func refresh_phase_lock(marker_node: Node2D) -> void:
	var anchored := false
	for marker_id: int in marker_node.points:
		if (marker_node.points[marker_id] as Vector2).distance_to(MOUTHS["M"]) <= 95.0:
			anchored = true
	if anchored:
		if phase_lock < 0:
			phase_lock = int(player.flashlight_on)
	else:
		phase_lock = -1
	queue_redraw()

func _draw_stake(canvas: CanvasItem) -> void:
	canvas.draw_texture_rect(SURVEY_STAKE, SURVEY_STAKE_RECT, false)

func _draw_post(canvas: CanvasItem) -> void:
	Art.slice_prop(canvas, 6, Rect2(-10, -48, 20, 48))

func _physics_process(delta: float) -> void:
	scan_left = maxf(0.0, scan_left - delta)
	if not Art.reduced_motion:
		vein_phase += delta * 1.7
	if reveal > 0.3 or scan_left > 0.0:
		queue_redraw()
	if travelling:
		_advance_passage(delta)
		return
	if waiting_for_release:
		previous_position = player.position
		if Input.get_vector("move_left", "move_right", "move_up", "move_down").is_zero_approx():
			waiting_for_release = false
			player.movement_locked = false
		return
	var point := player.position
	for exit_id: String in MOUTHS:
		var mouth: Vector2 = MOUTHS[exit_id]
		# 只接受由南向北跨线，插值检查交点而不是身体边缘。
		if previous_position.y > mouth.y and point.y <= mouth.y:
			var fraction := (previous_position.y - mouth.y) / (previous_position.y - point.y)
			var crossing_x := lerpf(previous_position.x, point.x, fraction)
			if absf(crossing_x - mouth.x) <= 65.0:
				_begin_passage(exit_id)
				break
	previous_position = point

func _begin_passage(source: String) -> void:
	if source == "M" and entrance_mode == "sealed":
		blocked.emit()
		return
	# 在跨线这一刻保存结果，之后切灯不再重算。
	mode_at_entry = entrance_mode
	source_exit = source
	light_at_entry = player.flashlight_on
	if source == "M" and phase_lock >= 0:
		light_at_entry = phase_lock == 1
	destination = ("B" if light_at_entry else "O") if source == "M" else "M"
	if source == "M" and entrance_mode == "stabilized":
		destination = "O"
	travelling = true
	elapsed = 0.0
	relocated = false
	player.movement_locked = true
	player.velocity = Vector2.ZERO
	passage_started.emit()

func _advance_passage(delta: float) -> void:
	elapsed += delta
	var progress := clampf(elapsed / travel_seconds, 0.0, 1.0)
	if progress >= 0.5 and not relocated:
		player.position = MOUTHS[destination] + LANDING_OFFSET
		player.facing = Vector2.DOWN
		player.get_node("Camera2D").reset_smoothing()
		relocated = true
	var opacity := minf(progress * 5.0, (1.0 - progress) * 5.0)
	passage_progress.emit(clampf(opacity, 0.0, 1.0))
	if progress >= 1.0:
		travelling = false
		waiting_for_release = true
		previous_position = player.position
		current_exit = destination
		completed_passages += 1
		passage_progress.emit(0.0)
		arrived.emit(current_exit)

func nearby_mouth(point: Vector2) -> String:
	for exit_id: String in MOUTHS:
		if point.distance_to(MOUTHS[exit_id]) <= 170.0:
			return exit_id
	return ""

func _on_flashlight_changed(_enabled: bool) -> void:
	queue_redraw()
	if entrance_mode == "natural" and not travelling and player.position.distance_to(MOUTHS["M"]) <= 220.0:
		cue.stream = light_cue if player.flashlight_on else dark_cue
		cue.play()

func _make_cue(two_pulses: bool) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	var samples := PackedByteArray()
	var count := 6615
	samples.resize(count * 2)
	for index in count:
		var time := float(index) / 22050.0
		var pulse_time := fmod(time, 0.15) if two_pulses else time
		var pulse_length := 0.11 if two_pulses else 0.25
		var envelope := sin(PI * clampf(pulse_time / pulse_length, 0.0, 1.0))
		var frequency := 660.0 if two_pulses else 330.0
		var value := int(sin(TAU * frequency * time) * envelope * 7000.0)
		samples.encode_s16(index * 2, value)
	stream.data = samples
	return stream

func walkable_position(point: Vector2) -> bool:
	return entrance_mode != "sealed" or not Rect2(MOUTHS.M - BARRIER_SIZE * 0.5, BARRIER_SIZE).grow(14).has_point(point)

func _draw() -> void:
	for exit_id: String in MOUTHS:
		var mouth: Vector2 = MOUTHS[exit_id]
		draw_texture_rect(SURVEY_MARKS, Rect2(mouth - Vector2(74, 96), Vector2(148, 152)), false)
		for side: float in [-1.0, 1.0]:
			draw_texture_rect(SIDE_RIBBON, Rect2(mouth + Vector2(side * 83 - 5, -30), Vector2(10, 50)), false)
		# M keeps its distinct sealed barrier and stabilized markers on top of the survey marks.
		if exit_id == "M" and entrance_mode == "sealed":
			draw_rect(Rect2(mouth - BARRIER_SIZE * 0.5, BARRIER_SIZE), Color("b09a77"))
			for x in range(-70, 65, 25):
				draw_line(mouth + Vector2(x, -12), mouth + Vector2(x + 16, 12), Color("513f31"), 4)
		elif exit_id == "M" and entrance_mode == "stabilized":
			draw_line(mouth + Vector2(-65, 0), mouth + Vector2(65, 0), Color("91d8cb"), 7)
			draw_rect(Rect2(mouth + Vector2(-94, -15), Vector2(16, 35)), Color("91d8cb"))
			draw_rect(Rect2(mouth + Vector2(78, -15), Vector2(16, 35)), Color("91d8cb"))
		# The crossing's name no longer floats over the road; the approach prompt at the seam says where it leads.
	var shown := maxf(reveal, 0.55 if scan_left > 0.0 else 0.0)
	if shown > 0.3:
		_draw_phase_veins(shown)

# 灵视/扫频显形下，监测点接缝浮出一条微动的相位脉络，指向当前实际去向。
func _draw_phase_veins(shown: float) -> void:
	var mouth: Vector2 = MOUTHS["M"]
	var lit: bool = (phase_lock == 1) if phase_lock >= 0 else player.flashlight_on
	var dir: Vector2 = (MOUTHS["B" if lit else "O"] - mouth).normalized()
	var normal := Vector2(-dir.y, dir.x)
	var vein := PackedVector2Array()
	for index: int in 8:
		var t := float(index) / 7.0
		vein.append(mouth + dir * (16.0 + t * 140.0) + normal * sin(vein_phase + float(index) * 1.31) * (2.0 + t * 6.0))
	var color := Color("e4c883") if lit else Color("91d8cb")
	draw_polyline(vein, Color(color, 0.55 * shown), 2.0, true)
	var echo := PackedVector2Array()
	for index: int in 6:
		var t := float(index) / 5.0
		echo.append(mouth + dir * (8.0 + t * 74.0) + normal * sin(vein_phase * 1.3 + float(index) * 2.0) * 2.0)
	draw_polyline(echo, Color(color, 0.28 * shown), 1.0, true)

func to_data() -> Dictionary:
	return {"phase_lock": phase_lock}

func from_data(data: Variant) -> void:
	phase_lock = int(data.get("phase_lock", -1)) if data is Dictionary else -1

func set_mode(mode: String) -> void:
	entrance_mode = mode
	barrier_shape.set_deferred("disabled", mode != "sealed")
	queue_redraw()
	mode_changed.emit(mode)
