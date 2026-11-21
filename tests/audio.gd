extends "res://tests/playthrough.gd"

func _peak(sound: AudioStreamWAV) -> float:
	var peak: float = 0.0
	for index in range(0, sound.data.size(), 2):
		peak = maxf(peak, absf(sound.data.decode_s16(index) / 32768.0))
	return peak

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	var soundscape: Node = game.get_node("World/Soundscape")
	for name: String in ["Master", "SFX", "Ambience"]:
		_check(AudioServer.get_bus_index(name) >= 0, "混音总线存在：" + name)
	for id: String in soundscape.streams:
		var sound: AudioStreamWAV = soundscape.streams[id]
		_check(sound.loop_mode == AudioStreamWAV.LOOP_FORWARD and sound.loop_end * 2 == sound.data.size(), "环境声循环长度正确：" + id)
		_check(_peak(sound) > 0.001 and _peak(sound) < 0.3, "合成环境声有有效信号且留有余量：" + id)
	_check(soundscape.foley.bus == &"SFX" and soundscape.ambience_a.bus == &"Ambience", "声音实际路由到对应总线")
	_check(_peak(soundscape.foley.stream) < 0.3 and _peak(soundscape.cue.stream) < 0.3, "脚步与交互声未源端削波")
	var before: Vector2 = player.position
	Input.action_press("move_right")
	await _frames(30)
	Input.action_release("move_right")
	_check(player.position.x > before.x + 70 and soundscape.foley.is_playing(), "实际行走触发有界复用的脚步播放器")
	if DisplayServer.get_name() != "headless":
		var master := AudioServer.get_bus_index("Master")
		var effect_index := AudioServer.get_bus_effect_count(master)
		var capture := AudioEffectCapture.new()
		capture.buffer_length = 0.5
		AudioServer.add_bus_effect(master, capture)
		await _frames(90)
		capture.clear_buffer()
		soundscape.feedback()
		await _frames(12)
		var samples := capture.get_buffer(capture.get_frames_available())
		var peak: float = 0.0
		var squares: float = 0.0
		for sample: Vector2 in samples:
			peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
			squares += sample.length_squared()
		_check(not samples.is_empty() and peak > 0.00001 and peak < 0.98, "实际混音流包含声音且没有接近削波")
		print("Realtime mix capture: %d stereo frames, peak %.6f, RMS %.6f" % [samples.size(), peak, sqrt(squares / maxf(1.0, samples.size() * 2.0))])
		AudioServer.remove_bus_effect(master, effect_index)
	game.road.cue.stop()
	game.reservoir.cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Audio: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
