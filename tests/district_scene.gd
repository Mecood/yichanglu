extends "res://tests/slice.gd"

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(5)
	await _capture("district-scene-base-preview")
	for point: Vector2 in [Vector2(700, 1050), Vector2(700, 670), Vector2(340, 670), Vector2(340, 640)]:
		_check(await _walk_to(point), "从据点前院实际走向车间南门：%s" % point)
	await _capture("district-scene-factory-approach-preview")
	for point: Vector2 in [Vector2(700, 670), Vector2(700, 1050), Vector2(1060, 1050), Vector2(1260, 1020)]:
		_check(await _walk_to(point), "沿前院和设备棚支路实际步行：%s" % point)
	await _capture("district-scene-shed-preview")
	for point: Vector2 in [Vector2(1060, 1050), Vector2(700, 1050), Vector2(480, 1050)]:
		_check(await _walk_to(point), "沿主路返回据点：%s" % point)
	root.size = Vector2i(960, 600)
	game._set_preference(true, "large_text")
	await _frames(5)
	_key(KEY_ESCAPE)
	await _frames(3)
	_key(KEY_ESCAPE)
	await _frames(4)
	await _capture("district-scene-small-preview")
	_check(game._save_progress(), "实际走过前院和支路后保存有效")
	await _resume_fixture()
	_check(player.position.distance_to(Vector2(480, 1050)) < 15.0 and game.region == "district", "场景调整后继续恢复刚才步行位置")
	game.road.cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("District scene: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
