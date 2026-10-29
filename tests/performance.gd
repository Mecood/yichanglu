extends "res://tests/playthrough.gd"

func _run() -> void:
	Engine.max_fps = 60
	if DisplayServer.get_name() == "headless":
		push_error("性能取样需要图形模式")
		quit(1)
		return
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(10)
	for region: String in ["district", "reservoir", "station"]:
		if region == "reservoir":
			game.district.archive_found = true
			game._travel_region(region)
			_place(Vector2(4750, 960))
		elif region == "station":
			game.reservoir.archive_found = true
			game._travel_region(region)
			_place(Vector2(7800, 1000))
		await _frames(120)
		var cpu_ms := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		var draw_calls := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		print("Performance %s: %d FPS, process %.3f ms, %d draw calls, %.2f MiB static memory" % [region, Engine.get_frames_per_second(), cpu_ms, draw_calls, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
		_check(is_finite(cpu_ms) and cpu_ms < 100.0 and Engine.get_frames_per_second() >= 40, "本机图形取样没有明显卡顿：" + region)
	game.road.cue.stop()
	game.reservoir.cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Performance checks: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
