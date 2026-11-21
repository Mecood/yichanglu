extends "res://tests/slice.gd"

func _run() -> void:
	create_timer(180.0).timeout.connect(func() -> void:
		push_error("人物交谈/朝向测试超时")
		quit(1)
	)
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	_check(get_nodes_in_group("resident_bodies").size() == 3, "三位居民各有一个身体")
	_check(await _walk_to(Vector2(700, 1000)), "绕开据点屋体")
	_check(await _walk_to(Vector2(700, 740)), "从山口场地接近林岚")
	_check(await _walk_to(Vector2(820, 740)), "停在人物南侧的交谈距离内")
	await _frames(3)
	_check(game.district.resident_body.get("facing_index") == 0, "从南侧接近时林岚面向玩家")
	_key(KEY_E)
	await _frames(3)
	var paused_phase: Variant = game.district.resident_body.get("idle_phase")
	await _frames(30)
	_check(paused_phase is float and game.district.resident_body.get("idle_phase") == paused_phase, "交谈暂停也冻结待机呼吸相位")
	_check(game.dialogue.visible and game.activity_id == "resident", "身体不会挡住对话射线")
	_key(KEY_ESCAPE)
	Input.action_press("move_up")
	await _frames(35)
	Input.action_release("move_up")
	_check(player.position.y >= 724.5 and player.position.y < 728, "实际移动被林岚的脚底碰撞阻挡")
	_check(game.district.resident_body.z_index < player.z_index, "玩家在南侧时画在人物前面")
	await _capture("resident-contact-preview")
	_check(await _walk_to(Vector2(870, 725)), "可以横向离开人物身体")
	await _frames(3)
	_check(game.district.resident_body.get("facing_index") == 2, "从东侧接近时人物面向右侧")
	for point: Vector2 in [Vector2(870, 750), Vector2(775, 750), Vector2(775, 669), Vector2(790, 650)]:
		_check(await _walk_to(point), "绕过贴墙工作台，从西侧林隙走到人物北侧：%s" % point)
	await _frames(2)
	_check(game.district.resident_body.get("facing_index") == 3, "走到北侧时人物转身，显示背面而非正脸")
	_check(game.district.resident_body.z_index > player.z_index, "玩家在北侧时由人物正确遮挡")
	await _capture("resident-depth-preview")
	_check(await _walk_to(Vector2(770, 650)) and await _walk_to(Vector2(770, 700)), "实际从左侧接近人物")
	await _frames(3)
	_check(game.district.resident_body.get("facing_index") == 1, "人物面向左侧来客")
	_check(await _walk_to(Vector2(770, 650)), "从北侧离开，继续绕过人物")
	_check(await _walk_to(Vector2(950, 700)), "可离开交谈范围")
	_key(KEY_E)
	await _frames(3)
	_check(not game.dialogue.visible, "距离之外不会触发旧人物对话")
	var barrier := StaticBody2D.new()
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(80, 8)
	collision.shape = shape
	barrier.position = Vector2(820, 720)
	barrier.add_child(collision)
	game.world.add_child(barrier)
	for point: Vector2 in [Vector2(950, 740), Vector2(750, 740), Vector2(750, 760)]:
		_check(await _walk_to(point), "沿看护岗位西侧绕过用品与临时遮挡：%s" % point)
	_check(await _walk_to(Vector2(820, 760)), "不穿过人物接近遮挡")
	_check(await _walk_to(Vector2(820, 740)), "遮挡外仍处于名义交谈距离")
	var previous_facing: Variant = game.district.resident_body.get("facing_index")
	_check(await _walk_to(Vector2(840, 740)), "在遮挡后的交谈距离内横向移动")
	_key(KEY_E)
	await _frames(3)
	_check(not game.dialogue.visible and not game.district.resident_body.can_interact(player.position), "有墙时不能隔墙交谈")
	_check(previous_facing is int and game.district.resident_body.get("facing_index") == previous_facing, "人物不会隔墙追踪玩家朝向")
	barrier.queue_free()
	await _frames(3)
	_key(KEY_E)
	await _frames(3)
	_check(game.dialogue.visible, "移除遮挡后同位置可正常交谈")
	_check(game.district.resident_body.get("facing_index") == 0, "移除遮挡后面向南侧玩家")
	_key(KEY_ESCAPE)
	_mouse(MOUSE_BUTTON_LEFT, Vector2(820, 700))
	await _frames(3)
	_check(game.markers.points.is_empty(), "不能把地面标记放在人物身体里")
	await _state_and_save_cases()
	await _relocation_boundaries()
	await _orientation_samples()
	await _atlas_preview()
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
	data.markers = [{"id": 1, "x": 745, "y": 1000}, {"id": 2, "x": 745, "y": 1040}, {"id": 3, "x": 785, "y": 1000}]
	_check(game.store.write_progress(data), "旧版允许的人物重叠位置写入独立兼容样本")
	await _resume_fixture()
	_check(player.position == Vector2(745, 1040) and not game.world.resident_blocks_position(player.position), "旧档重叠只挪到人旁安全空地")
	_check(game.markers.points.size() == 3 and game.markers.points[1] != Vector2(745, 1000) and not game.world.resident_blocks_position(game.markers.points[1]), "旧档中的人物重叠标记也安全迁开，三个编号保留")
	_check(game.markers.points[2] == Vector2(745, 1040) and game.markers.points[3] == Vector2(785, 1000) and game.markers.points[1].distance_to(game.markers.points[2]) >= 24.0 and game.markers.points[1].distance_to(game.markers.points[3]) >= 24.0, "旧档标记迁位避开其他标记，不重复迁动安全位置")
	await _capture("resident-legacy-marker-repair-preview")
	game.markers.points.clear()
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
		_check(game.activity_id == ("shen" if region == "station" else "keeper") and game.dialogue.visible, "停止在人旁后可真实交谈：" + region)
		_key(KEY_ESCAPE)
		var post := body.global_position
		var legacy: Dictionary = game._snapshot()
		legacy.markers = [{"id": 1, "x": post.x, "y": post.y}]
		_check(game.store.write_progress(legacy), "写入独立旧标记重叠样本：" + region)
		await _resume_fixture()
		_check(game.markers.points.has(1) and game.markers.points[1] != post and game.world.walkable_position(game.markers.points[1]), "新地区旧标记也避开人物，保留编号：" + region)
		game.markers.points.clear()

func _relocation_boundaries() -> void:
	# 明确的岗位/旧占地边界样本；绞盘实际放置与收回另由 factory_event 覆盖。
	var original: Dictionary = game._snapshot()
	_key(KEY_ESCAPE)
	await _frames(2)
	game.region = "district"
	game._set_camera_region()
	for mode: String in ["stabilized", "sealed", "natural"]:
		var post: Vector2 = {"stabilized": Vector2(2180, 1605), "sealed": Vector2(745, 1000), "natural": Vector2(820, 700)}[mode]
		_seed_post(post)
		game.handling_component_location = "inventory" if mode == "natural" else "installed"
		game.road.set_mode(mode)
		_check_post("林岚 " + mode)
		var markers: Dictionary = game.markers.points.duplicate()
		var position_before := player.position
		game.district._sync_resident()
		_check(game.markers.points == markers and player.position == position_before, "相同岗位不重复迁动人物或标记：" + mode)
	game.region = "reservoir"
	game._set_camera_region()
	for latched: bool in [true, false]:
		_seed_post(Vector2(5340, 1120) if latched else Vector2(5010, 1150))
		if latched:
			game.markers.points = {1: Vector2(5327, 1111), 2: Vector2(5353, 1111), 3: Vector2(5340, 1135)}
		game.reservoir.interact("reservoir_service_latch")
		_check(game.reservoir.service.latched == latched, "实际撑杆操作同步周弥岗位")
		_check_post("周弥 " + str(latched))
	game._apply_state(original)
	_key(KEY_ESCAPE)
	await _frames(3)
	_check(not paused and game.store.valid_data(game._snapshot()), "岗位边界样本结束后恢复原有效调查，退出暂停")

func _seed_post(point: Vector2) -> void:
	_check(not game.world.resident_blocks_position(point), "即将到达的岗位当前无人占用")
	_place(point)
	game.markers.points = {1: point, 2: point + Vector2(0, 40), 3: point + Vector2(40, 0)}

func _check_post(label: String) -> void:
	_check(paused and game.world.walkable_position(player.position), "暂停中换岗即刻保护玩家位置：" + label)
	var clear: bool = game.markers.points.size() == 3 and game.markers.points.has(1) and game.markers.points.has(2) and game.markers.points.has(3)
	for id: int in game.markers.points:
		clear = clear and game.world.walkable_position(game.markers.points[id])
		for other: int in game.markers.points:
			if id != other:
				clear = clear and game.markers.points[id].distance_to(game.markers.points[other]) >= 24.0
	_check(clear, "三个标记均为可达空地且互不重叠：" + label)
	_check(game._save_progress() and game.store.load_progress().status == "valid", "换岗保护后可正常保存并继续：" + label)

func _place(point: Vector2) -> void:
	super._place(point)
	game._frame_player()
	var camera: Camera2D = player.get_node("Camera2D")
	camera.reset_smoothing()
	camera.force_update_scroll()

func _orientation_samples() -> void:
	# 明确的地区/换岗视觉边界，实际抵达和取得仍由完整 campaign 验证。
	var art := preload("res://scripts/art.gd")
	var sheet := preload("res://scripts/art_regions.gd")
	_check(sheet.RESIDENTS_REGIONS.size() == 12 and sheet.RESIDENTS_PIVOTS.size() == 12, "三位居民各有四个独立方向帧")
	_check(sheet.RESIDENTS.get_image().has_mipmaps(), "人物贴图使用实际导入的 mipmap")
	for region: String in ["district", "reservoir", "station"]:
		game.region = region
		game._set_camera_region()
		var body: StaticBody2D = {"district": game.district.resident_body, "reservoir": game.reservoir.resident_body, "station": game.station.resident_body}[region]
		var position_before := body.global_position
		var offsets: Array[Vector2] = [Vector2(0, 50), Vector2(-50, 0), Vector2(50, 0), Vector2(0, -50)]
		for direction in 4:
			_place(body.global_position + offsets[direction])
			await _frames(3)
			_check(body.facing_index == direction and body.can_interact(player.position, 70.0), "人物在正确地区面向当前可交谈玩家：%s %d" % [region, direction])
			_check(body.global_position == position_before and body.get_child(0).shape.radius == 12.0, "转身不挪身体或改变碰撞半径")
			if direction in [0, 3]:
				await _capture("resident-" + region + ("-front-preview" if direction == 0 else "-back-preview"))
		_place(body.global_position + Vector2(55, 50))
		await _frames(3)
		_check(body.facing_index == 2, "进入相反象限时不因滞回保持背向：" + region)
		_place(body.global_position + Vector2(50, 55))
		await _frames(3)
		_check(body.facing_index == 2, "斜向边界的小幅变化不反复切帧：" + region)
		_place(body.global_position + Vector2(40, 60))
		await _frames(3)
		_check(body.facing_index == 0, "跨出边界后正常转向：" + region)
		art.reduced_motion = true
		var phase: float = body.idle_phase
		await _frames(20)
		_check(body.idle_phase == phase, "减少动效时冻结待机相位：" + region)
		art.reduced_motion = false
		await _frames(3)
		_check(not is_equal_approx(body.idle_phase, phase), "恢复动效后继续待机：" + region)

func _atlas_preview() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var art := preload("res://scripts/art.gd")
	var layer := CanvasLayer.new()
	layer.layer = 50
	root.add_child(layer)
	var board := Node2D.new()
	board.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	board.draw.connect(func() -> void:
		board.draw_rect(Rect2(0, 0, 1280, 800), Color("d8d6bc"))
		board.draw_string(art.font(true), Vector2(45, 48), "居民方向审阅 · 原生 55 / 放大 110", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color("29473f"))
		for person in 3:
			for direction in 4:
				var point := Vector2(115 + direction * 280, 210 + person * 245)
				art.resident(board, person, point, direction, 0.0)
				board.draw_set_transform(point + Vector2(95, -12), 0.0, Vector2(2, 2))
				art.resident(board, person, Vector2.ZERO, direction, 0.0)
				board.draw_set_transform(Vector2.ZERO)
				board.draw_line(point + Vector2(-45, 12), point + Vector2(145, 12), Color("9b9d83"), 1.0)
				board.draw_string(art.font(), point + Vector2(-45, 45), ["林岚", "周弥", "沈砚"][person] + " · " + ["南", "西", "东", "北"][direction], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("29473f"))
	)
	layer.add_child(board)
	await _frames(3)
	await _capture("resident-directions-native-preview")
	layer.queue_free()
	await process_frame
