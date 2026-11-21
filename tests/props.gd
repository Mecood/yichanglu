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
	var workbench: Vector2 = game.world.ACTIVITIES.workbench
	var monitor: Vector2 = game.world.ACTIVITIES.monitor
	_check(await _walk_to(workbench + Vector2(0, 70)), "从新调查实际走到工作台南侧")
	Input.action_press("move_up")
	await _frames(30)
	Input.action_release("move_up")
	await _frames(2)
	_check(player.position.y >= workbench.y - 2.0 and player.position.y < workbench.y + 3.0, "工作台脚部实体挡住北行，不穿过桌子后才撞上房屋")
	var hit: Dictionary = player.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(player.position, player.position + Vector2(0, -205), 1))
	_check(not hit.is_empty() and hit.collider.is_in_group("prop_bodies"), "前方手电首先遇到工作台实体")
	await _capture("prop-workbench-contact-preview")
	_check(get_nodes_in_group("prop_bodies").size() == 59, "原56道具实体再加怀表、铜片与旧院新增点，共59实体，不重复添加")
	for body: StaticBody2D in get_nodes_in_group("prop_bodies"):
		if body.present:
			var center: Vector2 = body.to_global(body.footprint.get_center())
			_check(game.world.prop_blocks_position(center) and game.world.walkable_position(game.world.separate_from_blocker(center)), "实体占地明确，旧坐标有附近安全位置：%s" % body.global_position)
	_check(game.markers.placement_error(workbench + Vector2(0, -25)) != "", "工作台内部不能放置标记")
	_key(KEY_E)
	await _frames(3)
	_check(game.activity_panel.visible and game.activity_id == "workbench", "碰到桌脚后仍能实际 E 操作工作台")
	_key(KEY_ESCAPE)
	_check(await _walk_to(workbench + Vector2(65, 35)), "可侧绕墙边工作台，门前搬运空地仍通畅")
	_check(await _walk_to(workbench + Vector2(0, 35)), "侧绕返回桌前")
	await _frames(3)
	_check(game.world.props.workbench.z_index < player.z_index and game.world.props.workbench.modulate.a == 1.0, "桌前完整图像画在角色身后")
	# 明确的旧档兼容样本：这些空地在新增桌脚之前可站立、可放标记。
	var data: Dictionary = game._snapshot()
	data.player = {"x": 370, "y": 975, "flashlight": true}
	data.markers = [{"id": 1, "x": 344, "y": 976}, {"id": 2, "x": 370, "y": 976}, {"id": 3, "x": 396, "y": 976}]
	_check(game.store.write_progress(data), "旧桌脚坐标样本通过正常存档校验")
	await _resume_fixture()
	_check(player.position.distance_to(Vector2(370, 975)) <= 64.0 and game.world.walkable_position(player.position), "旧人物只移到桌旁空地，不重开调查")
	_check(game.investigation.to_data() == data.investigation and game.markers.points.size() == 3, "调查记录与三个标记编号保留")
	await _check_markers("旧桌脚")
	await _capture("prop-legacy-restored-preview")
	await _recover_markers()
	# 安装条件是单独布置的边界样本；完整新调查的实际取得另由 campaign 验证。
	data = game._snapshot()
	data.district.hoist = {"raised": true, "enabled": true, "module_taken": true}
	data.markers = [{"id": 1, "x": monitor.x - 24, "y": monitor.y - 15}, {"id": 2, "x": monitor.x, "y": monitor.y - 15}, {"id": 3, "x": monitor.x + 24, "y": monitor.y - 15}]
	_check(game.store.write_progress(data), "安装前空地标记边界样本合法")
	await _resume_fixture()
	_check(not game.world.props.monitor.present and not game.world.prop_blocks_position(monitor + Vector2(0, -15)), "未安装的监测台没有隐藏碰撞")
	_check(await _walk_to(workbench + Vector2(0, 35)), "从不接触样本标记的位置操作工作台")
	_key(KEY_E)
	await _frames(3)
	_click_button(_activity_button("安装现场"))
	await _frames(3)
	_check(game.monitor_installed and game.world.props.monitor.present and game.world.props.monitor.collision_layer == 1, "实际安装按钮同步图像与碰撞")
	await _check_markers("新监测台")
	_key(KEY_ESCAPE)
	await _recover_markers()
	await _resume_fixture()
	_check(game.monitor_installed and game.world.props.monitor.present and game.markers.points.is_empty() and get_nodes_in_group("prop_bodies").size() == 59, "保存继续保留监测台且不复活标记或重复实体")
	data = game._snapshot()
	data.player.x = monitor.x
	data.player.y = monitor.y - 15
	data.markers = [{"id": 1, "x": monitor.x, "y": monitor.y - 15}]
	_check(game.store.write_progress(data), "已安装监测台内的旧坐标样本合法")
	await _resume_fixture()
	_check(game.world.walkable_position(player.position) and not game.world.prop_blocks_position(game.markers.points[1]), "继续时先恢复安装状态，再修复监测台内旧人物和标记")
	_check(await _walk_to(game.markers.points[1]), "实际接近已安装监测台旁的旧标记")
	_key(KEY_E)
	await _frames(3)
	_check(game.markers.points.is_empty(), "已安装监测台内的旧标记可收回")
	# 下列位置是物理边界取样，不冒称已经调查解锁这些地区。
	for id: String in ["reservoir_west", "station_terminal", "reservoir_service_cache"]:
		var body: StaticBody2D = game.reservoir.props.reservoir_west if id == "reservoir_west" else (game.station.props.station_terminal if id == "station_terminal" else game.reservoir.service.props.reservoir_service_cache)
		game.region = "station" if id == "station_terminal" else "reservoir"
		game._set_camera_region()
		_place(body.to_global(Vector2(0, body.footprint.end.y + 55)))
		await _frames(3)
		Input.action_press("move_up")
		await _frames(22)
		Input.action_release("move_up")
		await _frames(3)
		var local: Vector2 = body.to_local(player.position)
		_check(local.y >= body.footprint.end.y + 12.9 and local.y < body.footprint.end.y + 15.0, "实际输入被设备底座挡住：" + id)
		_check(body.can_interact(player.position, 70.0), "设备自身底座不遮断 E 操作：" + id)
		await _capture("prop-" + id + "-contact-preview")
	for point: Vector2 in [game.district.POINTS.factory_A, game.district.POINTS.factory_B, Vector2(4050, 920), Vector2(7100, 800)]:
		_check(not game.world.prop_blocks_position(point), "承重台和地面接收盘仍能踩踏：%s" % point)
	await _handoff_contact()
	game.road.cue.stop()
	game.reservoir.cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Props: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)

func _check_markers(label: String) -> void:
	_check(game.markers.points.keys() == [1, 2, 3], label + "保留三个编号")
	var points: Array = game.markers.points.values()
	for index in points.size():
		_check(game.world.walkable_position(points[index]), label + "标记移出实体")
		for other in range(index):
			_check(points[index].distance_to(points[other]) >= 24.0, label + "标记之间不重叠")

func _recover_markers() -> void:
	for point: Vector2 in game.markers.points.values().duplicate():
		_check(await _walk_to(point), "实际走到修复后的标记附近")
		_key(KEY_E)
		await _frames(3)
	_check(game.markers.points.is_empty(), "三枚旧标记均实际回收，容量完整")

func _handoff_contact() -> void:
	# 明确的结论物理样本；实际取得纸本/人物和方案另由 campaign 验证。
	game.region = "district"
	game._set_camera_region()
	_place(Vector2(600, 1355))
	game.station.records_read = true
	game.station.met_shen = true
	_check(game.station.choose("published"), "物理边界样本可生成公开交接桌")
	await _frames(3)
	Input.action_press("move_up")
	await _frames(22)
	Input.action_release("move_up")
	await _frames(3)
	_check(player.position.y >= 1309.9 and player.position.y < 1313.0, "交接桌脚部阻挡实际北行，不穿过桌面")
	var hit: Dictionary = player.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(player.position, player.position + Vector2(0, -150), 1))
	_check(not hit.is_empty() and hit.collider.is_in_group("prop_bodies"), "手电射线遇到交接桌底座")
	_check(game.aftermath.nearby_activity(player.position) == "aftermath", "桌脚不阻断交接单自身的 E 查询")
	_key(KEY_E)
	await _frames(3)
	_check(game.activity_id == "aftermath" and paused, "碰到交接桌后仍能实际打开交接单")
	_key(KEY_ESCAPE)
	await _frames(3)
	await _capture("handoff-public-contact-preview")
	for point: Vector2 in [Vector2(670, 1310), Vector2(670, 1250), Vector2(600, 1255)]:
		_check(await _walk_to(point), "实际绕到交接桌后方：%s" % point)
	await _frames(3)
	_check(game.aftermath.props.district.z_index > player.z_index and game.aftermath.props.district.modulate.a < 1.0, "桌后前后遮挡与减淡一致")
	await _capture("handoff-behind-preview")
	_key(KEY_E)
	await _frames(3)
	_check(game.activity_id == "aftermath" and paused, "从桌后也能实际读取，自身底座不误挡 E")
	_key(KEY_ESCAPE)
	await _handoff_lifecycle()

func _place(point: Vector2) -> void:
	super._place(point)
	game._frame_player()
	var camera: Camera2D = player.get_node("Camera2D")
	camera.reset_smoothing()
	camera.force_update_scroll()

func _handoff_lifecycle() -> void:
	# 以下路线/纸本条件为明确边界样本；放标记、确认方案、读单和回收使用实际输入。
	game.station.from_data({"records_read": true, "met_shen": true, "disposition": "unresolved"})
	game.district.archive_found = true
	game.reservoir.archive_found = true
	await _frames(3)
	for region: String in game.aftermath.BOARDS:
		var prop: StaticBody2D = game.aftermath.props[region]
		_check(not prop.present and prop.collision_layer == 0 and not game.world.prop_blocks_position(prop.to_global(prop.footprint.get_center())), "没有结论时无隐藏交接桌碰撞：" + region)
		game._travel_region(region)
		await _frames(3)
		var point: Vector2 = game.aftermath.BOARDS[region]
		_check(await _walk_to(point + Vector2(0, 30)), "实际走到尚无交接桌的空地：" + region)
		_key(KEY_1)
		_mouse(MOUSE_BUTTON_LEFT, point - Vector2(0, 31))
		await _frames(3)
		_check(game.markers.points.size() == game.aftermath.BOARDS.keys().find(region) + 1, "在未来桌脚空地实际放置标记：" + region)
	_place(Vector2(7800, 1000))
	await _frames(3)
	_key(KEY_E)
	await _frames(3)
	_check(game.activity_id == "station_terminal" and paused, "边界取景中的实际 E 打开方案终端")
	_click_button(_activity_button("公开记录"))
	await _frames(3)
	_click_button(_activity_button("确认方案"))
	await _frames(3)
	_check(game.station.disposition == "published" and game.markers.points.size() == 3, "实际确认方案，三枚远近标记均保留")
	_check_markers("交接桌出现")
	var moved: Dictionary = game.markers.points.duplicate()
	var saved: Dictionary = game.store.load_progress()
	_check(saved.status == "valid" and saved.data.markers.size() == 3, "确认方案的自动保存包含迁移后的三个标记")
	for marker: Dictionary in saved.data.markers:
		_check(Vector2(marker.x, marker.y) == moved[int(marker.id)], "自动保存写入实际迁移位置，未保留被压住的旧坐标")
	var redraws: Array[int] = [0]
	game.aftermath.props.station.draw.connect(func() -> void: redraws[0] += 1)
	for outcome: String in ["research", "sealed"]:
		var before: int = redraws[0]
		_click_button(_activity_button(game.station.OUTCOME_NAMES[outcome]))
		await _frames(3)
		_click_button(_activity_button("确认方案"))
		await _frames(3)
		_check(game.station.disposition == outcome and game.markers.points == moved and get_nodes_in_group("prop_bodies").size() == 59, "重选只切换方案，不重复迁移标记或添加实体：" + outcome)
		if DisplayServer.get_name() != "headless":
			_check(paused and redraws[0] > before, "暂停中重选也重绘桌上装饰，不留旧方案缓存：" + outcome)
	_key(KEY_ESCAPE)
	for region: String in game.aftermath.BOARDS:
		var prop: StaticBody2D = game.aftermath.props[region]
		_check(prop.present and prop.collision_layer == 1, "当前方案三处桌体均有实体：" + region)
		game._travel_region(region)
		await _frames(3)
		var point: Vector2 = moved[game.aftermath.BOARDS.keys().find(region) + 1]
		_check(await _walk_to(point), "实际接近迁移后的旧标记：" + region)
		_key(KEY_E)
		await _frames(3)
		_check(not game.markers.points.has(game.aftermath.BOARDS.keys().find(region) + 1), "实际收回该地区标记：" + region)
		_key(KEY_E)
		await _frames(3)
		_check(game.activity_id == "aftermath" and paused, "三地区交接桌仍能实际回访：" + region)
		_key(KEY_ESCAPE)
		await _frames(3)
		Input.action_press("move_up")
		await _frames(12)
		Input.action_release("move_up")
		await _frames(3)
		var front: float = game.aftermath.BOARDS[region].y
		_check(player.position.y >= front - 10.1 and player.position.y < front - 7.0, "该地区桌脚实际阻挡北行：" + region)
		await _capture("handoff-" + region + "-revisit-preview")
	_check(game.markers.points.is_empty(), "三处出现位置的标记全部实际找回")
	for region: String in game.aftermath.BOARDS:
		var data: Dictionary = game._snapshot()
		var point: Vector2 = game.aftermath.BOARDS[region] - Vector2(0, 31)
		data.region = region
		data.player.x = point.x
		data.player.y = point.y
		data.markers = [{"id": 1, "x": point.x - 24, "y": point.y}, {"id": 2, "x": point.x, "y": point.y}, {"id": 3, "x": point.x + 24, "y": point.y}]
		_check(game.store.write_progress(data), "旧档桌脚人物与三标记的合法样本：" + region)
		await _resume_fixture()
		_check(player.position.distance_to(point) <= 64.0 and game.world.walkable_position(player.position), "旧人物就近修复，未送回出发台：" + region)
		_check(game.investigation.to_data() == data.investigation and game.station.disposition == "sealed", "旧事实及结论保留：" + region)
		_check_markers("旧交接桌：" + region)
		if region == "district":
			await _capture("handoff-legacy-restored-preview")
		await _recover_markers()
	await _resume_fixture()
	_check(game.markers.points.is_empty() and get_nodes_in_group("prop_bodies").size() == 59, "再次继续不复活标记、不重复创建桌体")
	game.station.from_data({"records_read": true, "met_shen": true, "disposition": "unresolved"})
	var point: Vector2 = game.aftermath.BOARDS.station - Vector2(0, 31)
	_place(point)
	_check(game.station.choose("research"), "重新出现的状态边界可用")
	await _frames(3)
	_check(player.position.distance_to(point) <= 64.0 and game.world.walkable_position(player.position), "实时出现时也保护原空地上的人物")
