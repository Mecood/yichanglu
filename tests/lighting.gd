extends "res://tests/playthrough.gd"

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	_place(Vector2(650, 850))
	player.facing = Vector2.LEFT
	await _frames(4)
	_check(player.beam_outline.size() == 18, "手电建立射线扇形")
	for endpoint: Vector2 in player.beam_outline:
		_check(endpoint.x >= -31.0, "近墙截断光束，不穿入建筑")
	await _capture("flashlight-wall-preview")
	_place(Vector2(1060, 1050))
	player.facing = Vector2.RIGHT
	await _frames(3)
	_check(is_equal_approx(player.beam_outline[9].length(), 205.0), "空地保留原照射距离")
	_key(KEY_F)
	await _frames(3)
	_check(not player.flashlight_on and player.beam_outline.size() == 1, "关灯不再显示旧光束")
	game.road.cue.stop()
	game.reservoir.cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Lighting: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
