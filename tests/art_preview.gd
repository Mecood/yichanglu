extends "res://tests/playthrough.gd"

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	var sheet := preload("res://scripts/art_regions.gd")
	for prefix: String in ["ENVIRONMENT", "INVESTIGATOR", "RESIDENTS", "FACTORY_HOIST", "IRON_WEIGHT", "WEIGHT_RACK", "RECEIVER"]:
		var texture: Texture2D = sheet[prefix]
		for region: Rect2 in sheet[prefix + "_REGIONS"]:
			_check(Rect2(Vector2.ZERO, texture.get_size()).encloses(region) and region.size.x > 10 and region.size.y > 10, "图集有效区域：" + prefix)
	await _capture("art-base-preview")
	# 以下只为视觉审阅布置取景，规则和实际步行另由流程测试覆盖。
	_place(Vector2(610, 540))
	await _frames(3)
	await _capture("art-factory-preview")
	game.district.archive_found = true
	game._travel_region("reservoir")
	_place(Vector2(4750, 1000))
	await _frames(3)
	await _capture("art-reservoir-preview")
	game.reservoir.archive_found = true
	game._travel_region("station")
	_place(Vector2(7800, 900))
	await _frames(3)
	await _capture("art-station-preview")
	game.reservoir.cue.stop()
	game.road.cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Art preview: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
