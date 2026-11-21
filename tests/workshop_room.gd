extends "res://tests/slice.gd"

var capture_stage := "source-room"

func _check(condition: bool, label: String) -> void:
	super._check(condition, label)
	if not condition:
		print("ROOM_STOPPED_AT=", player.position)
		quit(1)

func _capture(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var camera: Camera2D = player.get_node("Camera2D")
	camera.reset_smoothing()
	camera.force_update_scroll()
	await _frames(3)
	RenderingServer.force_draw(false)
	var folder := "res://artifacts/workshop-room-2026-11-14/" + capture_stage + "/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	_check(root.get_texture().get_image().save_png(folder + name + ".png") == OK, "保存真实运行图：" + name)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		capture_stage = args[0]
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	if capture_stage.begins_with("structure-v2"):
		for light: PointLight2D in game.district.room.warm_lights + game.district.room.window_lights:
			light.energy = 0.0
	game.selected_tool = "none"
	game._refresh_inventory()
	await _frames(5)
	for point: Vector2 in [Vector2(700, 1000), Vector2(700, 670), Vector2(340, 670), Vector2(340, 540)]:
		_check(await _walk_to(point), "新开局实际由南门走入：" + str(point))
	await _capture("south-door")
	# A separate inspection camera shows the complete shell; gameplay views stay native.
	var overview := Camera2D.new()
	overview.position = Vector2(590, 230)
	game.world.add_child(overview)
	overview.make_current()
	game.get_node("UI").hide()
	await _capture("whole-room")
	game.get_node("UI").show()
	overview.queue_free()
	player.get_node("Camera2D").make_current()
	_check(await _walk_to(Vector2(580, 430)), "实际走到西工位日常机位")
	await _capture("source-workbay")
	for point: Vector2 in [Vector2(340, 575), Vector2(340, 670), Vector2(1100, 670), Vector2(1100, 250), Vector2(910, 250), Vector2(850, 450)]:
		_check(await _walk_to(point), "东普通检修路线：" + str(point))
	await _capture("receiver-hoist")
	var archive: Vector2 = game.district.POINTS.factory_archive
	_check(await _walk_to(archive + Vector2(0, 35)), "靠近记录/备件背景")
	await _capture("records-spares")
	if capture_stage.ends_with("-views"):
		game.road.cue.stop()
		game.queue_free()
		await process_frame
		print("Workshop room views: %d checks, %d failures; stage %s" % [checks, failures, capture_stage])
		quit(1 if failures else 0)
		return
	_check(game._nearby_activity() == "factory_archive", "靠墙桌前普通步行接近纸本E目标")
	_key(KEY_E)
	await _frames(3)
	_check(game.district.archive_found and game.activity_panel.visible and game.activity_id == "document", "原档案事实仍由真实E读取并打开原文档")
	_key(KEY_ESCAPE)
	await _frames(3)
	_check(game._save_progress(), "收录档案后隔离保存")
	await _resume_fixture()
	game.selected_tool = "none"
	game._refresh_inventory()
	_check(game.district.archive_found and game.district.activity_name("factory_archive") == "重读事故档案", "读档保留档案已取状态，不再画可取纸本")
	await _capture("records-collected")
	_check(await _walk_to(Vector2(910, 245)), "原档案245位置成为正常通行地面")
	if game.district.get("room") != null:
		await _fixture_contacts()
		await _old_room_positions()
	game.road.cue.stop()
	game.queue_free()
	await process_frame
	print("Workshop room: %d checks, %d failures; stage %s; fixture %s" % [checks, failures, capture_stage, fixture_path])
	quit(1 if failures else 0)

func _fixture_contacts() -> void:
	for point: Vector2 in [Vector2(1100, 250), Vector2(1100, 670), Vector2(340, 670), Vector2(340, 540)]:
		_check(await _walk_to(point), "按普通检修路线回西间，不横穿隔墙")
	for id: String in game.district.room.fixtures.keys() + ["factory_archive"]:
		if id == "incoming":
			for point: Vector2 in [Vector2(640, player.position.y), Vector2(640, 310)]:
				_check(await _walk_to(point), "从长料龛沿隔断东端真实离开再往进料车")
		if id.begins_with("repair_"):
			for point: Vector2 in [Vector2(640, 214), Vector2(640, 310)]:
				_check(await _walk_to(point), "从与外墙相接隔断东端绕回工作台前")
		if id == "spares":
			for point: Vector2 in [Vector2(340, 575), Vector2(340, 670), Vector2(1100, 670), Vector2(1100, 250), Vector2(910, 250)]:
				_check(await _walk_to(point), "按双入口真实绕行到备件架")
		var body: StaticBody2D = game.district.props[id] if id == "factory_archive" else game.district.room.fixtures[id]
		var front: Vector2 = body.position + Vector2(0, body.footprint.end.y + (20 if id in ["repair_bench", "stock_rack"] else 40))
		if id == "repair_backing":
			front = body.position + Vector2(0, -35)
		_check(await _walk_to(front), "实际走到新布景前方：" + id)
		var direction := "move_down" if id == "repair_backing" else "move_up"
		Input.action_press(direction)
		await _frames(15)
		Input.action_release(direction)
		await _frames(3)
		var local: Vector2 = body.to_local(player.position)
		var touches: bool = local.y <= body.footprint.position.y - 12.9 and local.y > body.footprint.position.y - 15 if id == "repair_backing" else local.y >= body.footprint.end.y + 12.9 and local.y < body.footprint.end.y + 15
		_check(touches, "实际脚底被家具实体挡住：" + id)
		var hit := player.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(player.position, body.to_global(Vector2(local.x, body.footprint.get_center().y)), 1))
		_check(not hit.is_empty() and hit.collider == body, "手电射线遇到相同脚部实体：" + id)
		var shape: CollisionShape2D = body.get_child(0)
		var caster: LightOccluder2D = shape.get_node("ShadowCaster")
		_check(caster.visible and caster.occluder.polygon.size() == 4, "相同脚部生成有效遮光：" + id)
		_check((body.z_index > player.z_index and body.modulate.a < 1.0) if id == "repair_backing" else (body.z_index < player.z_index and body.modulate.a == 1.0), "家具与角色按脚部前后排序：" + id)
		_check(game.markers.placement_error(body.to_global(body.footprint.get_center())) != "", "工具不投放到家具脚部：" + id)
		if id == "repair_backing":
			continue
		if id in ["spares", "factory_archive"]:
			_check(not game.world.walkable_position(body.position + Vector2(0, body.footprint.position.y - 18)), "靠墙家具背后没有虚构可走通道：" + id)
			continue
		var behind: Vector2 = body.position + Vector2(0, body.footprint.position.y - 18)
		if id.begins_with("repair_"):
			behind.y = 205
		if id.begins_with("repair_"):
			for waypoint: Vector2 in [Vector2(640, player.position.y), Vector2(640, behind.y)]:
				_check(await _walk_to(waypoint), "工作台背靠隔墙，从端部实际绕至后侧")
		_check(await _walk_to(behind), "实际绕行至家具后方：" + id)
		await _frames(3)
		_check(body.z_index > player.z_index and body.modulate.a < 1.0, "家具背后正确排序并减淡：" + id)

func _old_room_positions() -> void:
	for id: String in game.district.room.fixtures.keys() + ["factory_archive"]:
		var body: StaticBody2D = game.district.props[id] if id == "factory_archive" else game.district.room.fixtures[id]
		var point: Vector2 = body.position + body.footprint.get_center()
		var data: Dictionary = game._snapshot()
		data.player.x = point.x
		data.player.y = point.y
		data.markers = [{"id": 1, "x": point.x - 12, "y": point.y - 4}, {"id": 2, "x": point.x + 12, "y": point.y - 4}, {"id": 3, "x": point.x, "y": point.y + 12}]
		_check(game.store.write_progress(data), "布景覆盖独立旧档有效：" + id)
		await _resume_fixture()
		_check(game.world.walkable_position(player.position) and player.position.distance_to(point) <= 64, "人物在家具脚部旁安全恢复：" + id)
		_check(game.district.to_data() == data.district and game.investigation.to_data() == data.investigation and game.markers.points.keys() == [1, 2, 3], "保留规则状态/记录和三个编号")
		var targets: Array = game.markers.points.values()
		for index in targets.size():
			_check(game.world.walkable_position(targets[index]), "恢复标记避开家具真实脚部")
			for other in range(index):
				_check(targets[index].distance_to(targets[other]) >= 24, "恢复标记之间可区分")
		for target: Vector2 in targets:
			if id.begins_with("repair_") or id == "stock_rack":
				for waypoint: Vector2 in [Vector2(640, player.position.y), Vector2(640, target.y)]:
					_check(await _walk_to(waypoint), "旧档标记沿维修隔墙端部实际绕行")
			_check(await _walk_to(target), "恢复后实际走近该标记：" + id)
			var recovered: int = game.markers.nearest_marker()
			_check(recovered > 0, "真实射线可回收该编号")
			_key(KEY_E)
			await _frames(3)
			_check(not game.markers.points.has(recovered), "E实际回收编号：%d" % recovered)
			print("ROOM_RECOVERED=", id, ":", recovered, " position=", player.position)
		_check(game.markers.points.is_empty(), "三个标记实际依次收回")
		await _resume_fixture()
		_check(game.markers.points.is_empty(), "重载不复活已回收标记")
