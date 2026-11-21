extends "res://tests/slice.gd"

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(5)
	_check(get_nodes_in_group("environment_buildings").size() == 7, "三地区六处建筑以七个屋体呈现")
	for building: Node2D in get_nodes_in_group("environment_buildings"):
		_check(is_equal_approx(building.roof.scale.x, building.roof.scale.y) and is_equal_approx(building.facade.scale.x, building.facade.scale.y), "屋顶和墙面按原图比例缩放")
		var roof_end: Vector2 = building.roof.to_global(building.roof.get_rect().end)
		var wall_start: Vector2 = building.facade.to_global(building.facade.get_rect().position)
		var wall_end: Vector2 = building.facade.to_global(building.facade.get_rect().end)
		_check(is_equal_approx(roof_end.y, wall_start.y) and is_equal_approx(wall_end.y, building.get_parent().global_position.y + building.footprint.end.y), "图像拼接连续，墙脚对齐既有占地")
	_check(await _walk_to(Vector2(480, 980)), "从前院实际走到屋前")
	Input.action_press("move_up")
	await _frames(30)
	Input.action_release("move_up")
	_check(player.position.y >= 952.5 and player.position.y < 956.0, "原屋体碰撞仍阻挡向北穿墙")
	await _capture("building-front-preview")
	for point: Vector2 in [Vector2(700, 980), Vector2(700, 700), Vector2(480, 700)]:
		_check(await _walk_to(point), "沿屋外实际绕到屋后：%s" % point)
	var base: Node2D = _base_building()
	_check(base.roof.z_index > player.z_index and base.roof.modulate.a < 1.0 and base.facade.modulate.a == 1.0, "屋后有正确遮挡，仅减淡屋顶，墙面保持实体")
	await _capture("building-back-preview")
	_mouse(MOUSE_BUTTON_LEFT, Vector2(520, 700))
	await _frames(3)
	_check(game.markers.points.get(1, Vector2.INF).is_equal_approx(Vector2(520, 700)), "屋顶投影下的实际空地仍可放置标记")
	_check(game._save_progress(), "屋后位置可以正常保存")
	await _resume_fixture()
	_check(player.position.distance_to(Vector2(480, 700)) < 4.0 and game.markers.points.get(1, Vector2.INF).is_equal_approx(Vector2(520, 700)), "继续保留屋后位置和标记，不因图像变高回退")
	_check(get_nodes_in_group("environment_buildings").size() == 7 and _base_building().roof.modulate.a < 1.0, "继续恢复遮挡且不重复屋体")
	for point: Vector2 in [Vector2(700, 700), Vector2(700, 1050)]:
		_check(await _walk_to(point), "实际返回前院：%s" % point)
	await _interact_at(game.world.ACTIVITIES.workbench)
	_check(game.activity_panel.visible and game.activity_id == "workbench", "屋体调整后仍可实际使用工作台")
	_key(KEY_ESCAPE)
	# 以下明确布置跨区画面；路线的实际取得由完整 campaign 验证。
	game.district.archive_found = true
	game._travel_region("reservoir")
	_place(Vector2(5100, 620))
	await _frames(5)
	await _capture("building-reservoir-preview")
	game.reservoir.archive_found = true
	game._travel_region("station")
	for point: Vector2 in [Vector2(6650, 250), Vector2(7400, 250), Vector2(7400, 350), Vector2(7700, 380)]:
		_check(await _walk_to(point), "沿北侧栈道实际走到站房后方：%s" % point)
	await _capture("building-station-back-preview")
	game.road.cue.stop()
	game.reservoir.cue.stop()
	game.queue_free()
	await process_frame
	_check(get_nodes_in_group("environment_buildings").is_empty(), "退出不遗留屋体节点")
	OS.delay_msec(100)
	print("Buildings: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func _base_building() -> Node2D:
	for building: Node2D in get_nodes_in_group("environment_buildings"):
		if building.art_index == 0:
			return building
	return null
