extends Node

static var streams: Dictionary = {}
@onready var player: CharacterBody2D = get_parent().get_node("Player")
@onready var game: Node = get_parent().get_parent()
var ambience_a := AudioStreamPlayer.new()
var ambience_b := AudioStreamPlayer.new()
var foley := AudioStreamPlayer.new()
var cue := AudioStreamPlayer.new()
var current_region: String = ""
var fade: Tween
var last_position: Vector2
var step_distance: float = 0.0
var random := RandomNumberGenerator.new()

func _ready() -> void:
	random.randomize()
	for output: AudioStreamPlayer in [ambience_a, ambience_b]:
		output.bus = &"Ambience"
		add_child(output)
	for output: AudioStreamPlayer in [foley, cue]:
		output.bus = &"SFX"
		output.max_polyphony = 2
		add_child(output)
	foley.stream = _effect("step")
	cue.stream = _effect("latch")
	last_position = player.position
	for id: String in ["district", "reservoir", "station"]:
		if not streams.has(id):
			streams[id] = _ambience(id)

func _physics_process(_delta: float) -> void:
	if game.region != current_region:
		current_region = game.region
		_crossfade(streams[current_region])
	var distance := player.position.distance_to(last_position)
	last_position = player.position
	if player.movement_locked or distance > 30.0:
		step_distance = 0.0
		return
	step_distance += distance
	if step_distance >= 72.0:
		step_distance = fmod(step_distance, 72.0)
		foley.pitch_scale = random.randf_range(0.93, 1.07)
		foley.volume_db = random.randf_range(-3.0, -1.0)
		foley.play()

func feedback() -> void:
	if not get_tree().paused:
		cue.pitch_scale = random.randf_range(0.95, 1.05)
		cue.play()

func _crossfade(stream: AudioStream) -> void:
	if fade != null and fade.is_running():
		fade.kill()
	ambience_b.stop()
	ambience_b.stream = stream
	ambience_b.volume_db = -50.0
	ambience_b.play()
	fade = create_tween().set_parallel(true)
	fade.tween_property(ambience_a, "volume_db", -50.0, 1.0)
	fade.tween_property(ambience_b, "volume_db", 0.0, 1.0)
	fade.chain().tween_callback(ambience_a.stop)
	var previous := ambience_a
	ambience_a = ambience_b
	ambience_b = previous

func _effect(kind: String) -> AudioStreamWAV:
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = 22050
	var count := 3307 if kind == "step" else 4409
	var data := PackedByteArray()
	data.resize(count * 2)
	var source := RandomNumberGenerator.new()
	source.seed = 917
	var low: float = 0.0
	for index in count:
		var time := index / 22050.0
		low = lerpf(low, source.randf_range(-1.0, 1.0), 0.22)
		var envelope := minf(1.0, time * 400.0) * exp(-time * (40.0 if kind == "step" else 24.0))
		var tone := sin(TAU * (105.0 if kind == "step" else 690.0) * time)
		data.encode_s16(index * 2, int((low * 0.7 + tone * 0.3) * envelope * 6500.0))
	sound.data = data
	return sound

func _ambience(id: String) -> AudioStreamWAV:
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = 22050
	sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sound.loop_begin = 0
	sound.loop_end = 176400
	var data := PackedByteArray()
	data.resize(sound.loop_end * 2)
	var source := RandomNumberGenerator.new()
	source.seed = id.hash()
	var low: float = 0.0
	for index in sound.loop_end:
		var time := index / 22050.0
		low = lerpf(low, source.randf_range(-1.0, 1.0), 0.012)
		var wind := low * (0.35 + 0.15 * sin(TAU * time / 8.0))
		var tone: float = sin(TAU * (110.0 if id == "district" else 82.5) * time) * (0.025 if id == "station" else 0.008)
		if id == "reservoir":
			wind *= 1.5 + 0.5 * sin(TAU * time / 4.0)
		var seam := minf(1.0, minf(time, 8.0 - time) * 5.0)
		data.encode_s16(index * 2, int(clampf((wind + tone) * seam, -0.3, 0.3) * 11000.0))
	sound.data = data
	return sound

func _exit_tree() -> void:
	for output: AudioStreamPlayer in [ambience_a, ambience_b, foley, cue]:
		output.stop()
