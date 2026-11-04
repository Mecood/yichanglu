extends Node2D

const Art := preload("res://scripts/art.gd")

signal passage_started
signal passage_progress(opacity: float)
signal arrived(exit_id: String)
signal blocked
signal mode_changed(mode: String)

const MOUTHS := {"B": Vector2(700, 1100), "M": Vector2(2120, 510), "O": Vector2(1850, 1450)}
const EXIT_NAMES := {"B": "调查据点", "M": "道路监测点", "O": "隐藏旧建筑"}
const LANDING_OFFSET := Vector2(0, 100)
const BARRIER_SIZE := Vector2(156, 26)

@export_range(1.0, 10.0) var travel_seconds: float = 5.0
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

func _physics_process(delta: float) -> void:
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
		var active_light: bool = player.flashlight_on if is_instance_valid(player) else true
		var color := Color("e2c583") if exit_id == "M" and active_light else Color("87c7ce")
		Art.terrain_patch(self, PackedVector2Array([mouth + Vector2(-72, -96), mouth + Vector2(70, -96), mouth + Vector2(74, -28), mouth + Vector2(72, 56), mouth + Vector2(-70, 56), mouth + Vector2(-74, -15)]), Color("647064"), 137)
		for y: float in [-72.0, -38.0, 28.0]:
			draw_line(mouth + Vector2(-67, y), mouth + Vector2(67, y - 2), Color(0.13, 0.20, 0.17, 0.3), 1.5, true)
		for x: float in [-70.0, 70.0]:
			for y: float in [-68.0, -24.0, 24.0]:
				draw_rect(Rect2(mouth + Vector2(x - 5, y - 4), Vector2(10, 14)), Color("35483e"))
				draw_rect(Rect2(mouth + Vector2(x - 4, y - 5), Vector2(8, 11)), Color("a0a48b"))
		if exit_id == "M" and entrance_mode == "sealed":
			draw_rect(Rect2(mouth - BARRIER_SIZE * 0.5, BARRIER_SIZE), Color("b09a77"))
			for x in range(-70, 65, 25):
				draw_line(mouth + Vector2(x, -12), mouth + Vector2(x + 16, 12), Color("513f31"), 4)
		elif exit_id == "M" and entrance_mode == "stabilized":
			draw_line(mouth + Vector2(-65, 0), mouth + Vector2(65, 0), Color("91d8cb"), 7)
			draw_rect(Rect2(mouth + Vector2(-94, -15), Vector2(16, 35)), Color("91d8cb"))
			draw_rect(Rect2(mouth + Vector2(78, -15), Vector2(16, 35)), Color("91d8cb"))
		elif exit_id == "M" and not active_light:
			for x in range(-65, 65, 24):
				draw_line(mouth + Vector2(x, 0), mouth + Vector2(x + 12, 0), color, 4)
		else:
			draw_line(mouth + Vector2(-65, -4), mouth + Vector2(65, -4), color, 3)
			draw_line(mouth + Vector2(-65, 4), mouth + Vector2(65, 4), color, 3)
		draw_line(mouth + Vector2(0, 65), mouth + Vector2(0, 30), color, 2)
		draw_line(mouth + Vector2(0, 30), mouth + Vector2(-7, 39), color, 2)
		draw_line(mouth + Vector2(0, 30), mouth + Vector2(7, 39), color, 2)
		var title := "道路 ↑" if exit_id == "M" else "返回口 ↑"
		if exit_id == "M" and entrance_mode != "natural":
			title = "稳定入口 ↑" if entrance_mode == "stabilized" else "已封闭"
		draw_string(font, mouth + Vector2(-40, -110), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, color)

func set_mode(mode: String) -> void:
	entrance_mode = mode
	barrier_shape.set_deferred("disabled", mode != "sealed")
	queue_redraw()
	mode_changed.emit(mode)
