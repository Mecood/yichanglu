extends "res://tests/slice.gd"

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(5)
	_check(await _walk_to(Vector2(370, 1050)), "从新调查实际走到工作台南侧")
	Input.action_press("move_up")
	await _frames(30)
	Input.action_release("move_up")
	await _frames(2)
	_check(player.position.y >= 998.0 and player.position.y < 1003.0, "工作台脚部实体挡住北行，不穿过桌子后才撞上房屋")
	var hit: Dictionary = player.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(player.position, player.position + Vector2(0, -205), 1))
	_check(not hit.is_empty() and hit.collider.is_in_group("prop_bodies"), "前方手电首先遇到工作台实体")
	await _capture("prop-workbench-contact-preview")
	_check(get_nodes_in_group("prop_bodies").size() == 28, "三地共 28 个道具实体，不重复添加")
	for body: StaticBody2D in get_nodes_in_group("prop_bodies"):
		if body.present:
			var center: Vector2 = body.to_global(body.footprint.get_center())
			_check(game.world.prop_blocks_position(center) and game.world.walkable_position(game.world.separate_from_blocker(center)), "实体占地明确，旧坐标有附近安全位置：%s" % body.global_position)
	_check(game.markers.placement_error(Vector2(370, 975)) != "", "工作台内部不能放置标记")
	_key(KEY_E)
	await _frames(3)
	_check(game.activity_panel.visible and game.activity_id == "workbench", "碰到桌脚后仍能实际 E 操作工作台")
	_key(KEY_ESCAPE)
	for point: Vector2 in [Vector2(440, 1050), Vector2(440, 975), Vector2(420, 975)]:
		_check(await _walk_to(point), "实际侧绕到工作台后方：%s" % point)
	await _frames(3)
	_check(game.world.props.workbench.z_index > player.z_index and game.world.props.workbench.modulate.a < 1.0, "桌后正确遮挡并减淡，仍能看见人物")
	await _capture("prop-workbench-behind-preview")
	_check(await _walk_to(Vector2(440, 1050)) and await _walk_to(Vector2(370, 1015)), "侧绕返回桌前")
	await _frames(3)
	_check(game.world.props.workbench.z_index < player.z_index and game.world.props.workbench.modulate.a == 1.0, "桌前恢复完整图像并画在角色身后")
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
	data.markers = [{"id": 1, "x": 526, "y": 1105}, {"id": 2, "x": 550, "y": 1105}, {"id": 3, "x": 574, "y": 1105}]
	_check(game.store.write_progress(data), "安装前空地标记边界样本合法")
	await _resume_fixture()
	_check(not game.world.props.monitor.present and not game.world.prop_blocks_position(Vector2(550, 1105)), "未安装的监测台没有隐藏碰撞")
	await _interact_at(Vector2(370, 1000))
	_click_button(_activity_button("安装现场"))
	await _frames(3)
	_check(game.monitor_installed and game.world.props.monitor.present and game.world.props.monitor.collision_layer == 1, "实际安装按钮同步图像与碰撞")
	await _check_markers("新监测台")
	_key(KEY_ESCAPE)
	await _recover_markers()
	await _resume_fixture()
	_check(game.monitor_installed and game.world.props.monitor.present and game.markers.points.is_empty() and get_nodes_in_group("prop_bodies").size() == 28, "保存继续保留监测台且不复活标记或重复实体")
	data = game._snapshot()
	data.player.x = 550
	data.player.y = 1105
	data.markers = [{"id": 1, "x": 550, "y": 1105}]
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
	for point: Vector2 in [Vector2(520, 400), Vector2(850, 400), Vector2(4050, 920), Vector2(7100, 800)]:
		_check(not game.world.prop_blocks_position(point), "承重台和地面接收盘仍能踩踏：%s" % point)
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
