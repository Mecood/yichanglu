extends "res://tests/slice.gd"

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	_check(get_nodes_in_group("resident_bodies").size() == 3, "三位居民各有一个身体")
	_check(await _walk_to(Vector2(700, 1000)), "绕开据点屋体")
	_check(await _walk_to(Vector2(700, 740)), "从山口场地接近林岚")
	_check(await _walk_to(Vector2(820, 740)), "停在人物南侧的交谈距离内")
	_key(KEY_E)
	await _frames(3)
	_check(game.activity_panel.visible and game.activity_id == "resident", "身体不会挡住对话射线")
	_key(KEY_ESCAPE)
	Input.action_press("move_up")
	await _frames(35)
	Input.action_release("move_up")
	_check(player.position.y >= 724.5 and player.position.y < 728, "实际移动被林岚的脚底碰撞阻挡")
	_check(game.district.resident_body.z_index < player.z_index, "玩家在南侧时画在人物前面")
	await _capture("resident-contact-preview")
	_check(await _walk_to(Vector2(870, 725)), "可以横向离开人物身体")
	_check(await _walk_to(Vector2(870, 650)), "从侧面绕到人物北侧")
	_check(await _walk_to(Vector2(820, 650)), "人物不是堵路的门槛")
	await _frames(2)
	_check(game.district.resident_body.z_index > player.z_index, "玩家在北侧时由人物正确遮挡")
	await _capture("resident-depth-preview")
	_check(await _walk_to(Vector2(950, 700)), "可离开交谈范围")
	_key(KEY_E)
	await _frames(3)
	_check(not game.activity_panel.visible, "距离之外不会触发旧人物对话")
	var barrier := StaticBody2D.new()
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(80, 8)
	collision.shape = shape
	barrier.position = Vector2(820, 720)
	barrier.add_child(collision)
	game.world.add_child(barrier)
	_check(await _walk_to(Vector2(950, 760)), "绕向临时遮挡南侧")
	_check(await _walk_to(Vector2(820, 760)), "不穿过人物接近遮挡")
	_check(await _walk_to(Vector2(820, 740)), "遮挡外仍处于名义交谈距离")
	_key(KEY_E)
	await _frames(3)
	_check(not game.activity_panel.visible and not game.district.resident_body.can_interact(player.position), "有墙时不能隔墙交谈")
	barrier.queue_free()
	await _frames(3)
	_key(KEY_E)
	await _frames(3)
	_check(game.activity_panel.visible, "移除遮挡后同位置可正常交谈")
	_key(KEY_ESCAPE)
	_mouse(MOUSE_BUTTON_LEFT, Vector2(820, 700))
	await _frames(3)
	_check(game.markers.points.is_empty(), "不能把地面标记放在人物身体里")
	await _state_and_save_cases()
	game.road.cue.stop()
	game.reservoir.cue.stop()
	game.queue_free()
	await process_frame
	_check(get_nodes_in_group("resident_bodies").is_empty(), "退出场景不遗留旧人物碰撞")
	OS.delay_msec(100)
	print("Residents: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)

func _state_and_save_cases() -> void:
	# 明确独立的状态/旧档边界布置，实际取得证据与改造由 district 流程覆盖。
	game.old_record_found = true
	game.handling_component_location = "installed"
	game.investigation.record_passage("M", false, "O")
	game.road.set_mode("stabilized")
	game.district.share_evidence()
	await _frames(3)
	_check(game.district.resident_body.global_position == Vector2(2180, 1605), "稳定后身体与人物地点同步到旧建筑")
	_check(not game.world.resident_blocks_position(Vector2(820, 700)), "离开后旧地点不会留下隐形墙")
	game.road.set_mode("sealed")
	await _frames(3)
	_check(game.district.resident_body.global_position == Vector2(745, 1000), "封闭后身体同步回据点")
	var data: Dictionary = game._snapshot()
	data.player.x = 745
	data.player.y = 1000
	_check(game.store.write_progress(data), "旧版允许的人物重叠位置写入独立兼容样本")
	await _resume_fixture()
	_check(player.position == Vector2(745, 1040) and not game.world.resident_blocks_position(player.position), "旧档重叠只挪到人旁安全空地")
	_check(game.old_record_found and game.district.shared_evidence and game.road.entrance_mode == "sealed" and game.investigation.total_passages == 1, "位置修复保留所有调查成果")
	_check(get_nodes_in_group("resident_bodies").size() == 3, "重载后仍只有三位居民")
	data = game._snapshot()
	data.region = "station"
	data.reservoir.archive_found = true
	data.player.x = 7212
	data.player.y = 1000
	game._apply_state(data)
	_check(player.position == Vector2(6550, 1100), "闭闸内位置仍回安全出发台，不被人物挪位规则改变")
	for region: String in ["station", "reservoir"]:
		if region == "reservoir":
			game._travel_region(region)
		var body: StaticBody2D = game.station.resident_body if region == "station" else game.reservoir.resident_body
		_place(body.global_position + Vector2(0, 50))
		await _frames(3)
		Input.action_press("move_up")
		await _frames(30)
		Input.action_release("move_up")
		_check(player.position.y >= body.global_position.y + 24.5 and player.position.y < body.global_position.y + 28, "新地区身体在正确全局坐标阻挡：" + region)
		_key(KEY_E)
		await _frames(3)
		_check(game.activity_id == ("shen" if region == "station" else "keeper") and game.activity_panel.visible, "停止在人旁后可真实交谈：" + region)
		_key(KEY_ESCAPE)
