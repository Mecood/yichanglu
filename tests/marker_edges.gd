extends "res://tests/slice.gd"

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	_check(await _walk_to(Vector2(45, 1050)), "从新调查实际走向地图西边")
	await _edge_case(Vector2(45, 1050), Vector2(10, 1050), Vector2(20, 1050), "山口西边实际步行")
	# 以下逐边隔离布置取景；不冒充无间断取得跨区路线的调查。
	game.district.archive_found = true
	game.reservoir.archive_found = true
	for region: String in ["district", "reservoir", "station"]:
		if game.region != region:
			game._travel_region(region)
		var x: float = {"district": 0.0, "reservoir": 3000.0, "station": 6000.0}[region]
		await _edge_case(Vector2(x + 45, 1100), Vector2(x + 10, 1100), Vector2(x + 20, 1100), region + " 西边")
		await _edge_case(Vector2(x + 2555, 1100), Vector2(x + 2590, 1100), Vector2(x + 2580, 1100), region + " 东边")
		await _edge_case(Vector2(x + 1800, 45), Vector2(x + 1800, 10), Vector2(x + 1800, 20), region + " 北边")
		await _edge_case(Vector2(x + 1000, 1755), Vector2(x + 1000, 1790), Vector2(x + 1000, 1780), region + " 南边")
	_check(game._save_progress(), "边界试验结束保存有效调查")
	await _resume_fixture()
	_check(game.markers.points.is_empty() and game.region == "station", "重载未留下被拒绝的标记，正常地区进度保留")
	game.road.cue.stop()
	game.reservoir.cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Marker edges: %d checks, %d failures; fixture: %s" % [checks, failures, fixture_path])
	quit(1 if failures > 0 else 0)

func _edge_case(stand: Vector2, rejected: Vector2, valid: Vector2, label: String) -> void:
	_place(stand)
	var camera: Camera2D = player.get_node("Camera2D")
	camera.reset_smoothing()
	camera.force_update_scroll()
	await _frames(3)
	_check(root.get_visible_rect().has_point(root.get_canvas_transform() * valid), "隔离布置后的鼠标目标仍在真实视口内：" + label)
	_mouse(MOUSE_BUTTON_LEFT, rejected)
	await _frames(3)
	_check(game.markers.points.is_empty(), "拒绝无法保存的边缘位置：" + label)
	_check(game._save_progress(), "尝试边缘放置后仍能自动保存：" + label)
	if label == "山口西边实际步行":
		await _capture("marker-edge-rejected-preview")
	if not game.markers.points.is_empty():
		_key(KEY_E)
		await _frames(3)
	_mouse(MOUSE_BUTTON_LEFT, valid)
	await _frames(3)
	_check(game.markers.points.size() == 1 and game.markers.points.values()[0].distance_to(valid) < 0.1, "相邻有效地面仍可放置：" + label)
	_check(game._save_progress(), "相邻有效标记可保存：" + label)
	if label in ["山口西边实际步行", "station 南边"]:
		await _capture("marker-edge-" + ("district" if label == "山口西边实际步行" else "station") + "-preview")
	_key(KEY_E)
	await _frames(3)
	_check(game.markers.points.is_empty(), "边缘附近的有效标记能正常回收：" + label)
