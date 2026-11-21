extends "res://tests/slice.gd"

var evidence := "res://artifacts/workshop-room-2026-11-14/finalization/source-workshop/"

func _check(condition: bool, label: String) -> void:
	super._check(condition, label)
	if not condition:
		print("PLATE_STOPPED=", player.position)
		for index: int in player.get_slide_collision_count():
			var hit := player.get_slide_collision(index)
			print("PLATE_COLLIDER=", hit.get_collider().get_path(), " at=", hit.get_collider().global_position)
		quit(1)

func _capture(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var camera: Camera2D = player.get_node("Camera2D")
	camera.reset_smoothing()
	camera.force_update_scroll()
	await _frames(3)
	RenderingServer.force_draw(false)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(evidence))
	_check(root.get_texture().get_image().save_png(evidence + name + ".png") == OK, "实际运行截图：" + name)

func _route(points: Array[Vector2]) -> void:
	for point: Vector2 in points:
		_check(await _walk_to(point), "连续步行：" + str(point))

func _switch() -> void:
	var previous: bool = game.district.lamp_on
	await _route([Vector2(660, 495)])
	_check(game._nearby_activity() == "factory_lamp", "实际走到新壁侧开关并取得E焦点")
	_key(KEY_E)
	await _frames(3)
	_check(game.district.lamp_on != previous, "E实际切换原车间灯状态")

func _north_frame() -> void:
	var north: Vector2 = game.district.room.ORIGIN + game.district.room.PERIMETER[0] * game.district.room.SCALE
	var screen: Vector2 = root.get_canvas_transform() * north
	_check(screen.y >= -1 and screen.y <= root.get_visible_rect().size.y * 0.10, "北侧跟随保留小边距，不露大片室外空场")

func _mechanisms() -> void:
	await _route([game.district.POINTS.factory_B])
	_check(game.district.receiver_loaded and game.district.gate_open and not game.district.source_loaded, "B真实足压独立开闸，无工具或A负载门槛")
	await _route([Vector2(850, 445)])
	_check(not game.district.receiver_loaded and not game.district.gate_open, "离开B后真实负载消失，未启动绞盘不提升")
	await _route([Vector2(910, 410), Vector2(910, 275), Vector2(960, 275), Vector2(1100, 275), Vector2(1100, 740), Vector2(700, 740), Vector2(700, 670), Vector2(340, 670), Vector2(340, 540), Vector2(590, 420), game.district.POINTS.factory_A])
	_check(game.district.source_loaded and not game.district.receiver_loaded and not game.district.gate_open, "亮灯A实踩不传至B")
	await _switch()
	await _route([game.district.POINTS.factory_A])
	_check(game.district.source_loaded and game.district.receiver_loaded and game.district.gate_open, "暗灯A实踩传至B并开闸")
	await _switch()
	await _route([Vector2(430, 470)])
	_check(game._nearby_activity() == "factory_weight", "真实靠近同组配重槽")
	_key(KEY_E)
	await _frames(3)
	_check(game.district.weight_location == "carried", "E实际拿起唯一铁配重")
	await _route([game.district.POINTS.factory_A])
	_key(KEY_E)
	await _frames(3)
	await _route([Vector2(590, 420)])
	_check(game.district.weight_location == "source" and game.district.source_loaded and not game.district.receiver_loaded, "离床后A保持真实配重，亮灯不传载")
	await _switch()
	_check(game.district.receiver_loaded and game.district.gate_open, "暗灯真实配重传载，不要求玩家留台")
	await _route([Vector2(660, 378), Vector2(780, 378), Vector2(850, 445), Vector2(875, 550)])
	_check(game._nearby_activity() == "factory_winch", "过实际闸洞并绕柱体抵达控制柄")
	_key(KEY_E)
	await _frames(25)
	_check(game.district.hoist.enabled and game.district.hoist.progress > 0 and not game.district.hoist.raised, "真实负载启动绞盘，未到顶仍可取消")
	_key(KEY_E)
	await _frames(50)
	_check(not game.district.hoist.enabled and game.district.hoist.progress == 0 and not game.district.hoist.raised, "E停机后未锁箱实际回落")
	_key(KEY_E)
	await _frames(190)
	_check(game.district.hoist.raised, "持续实载提升到顶并锁定")
	await _route([Vector2(850, 445)])
	await _capture("hoist-raised")
	await _route([Vector2(910, 410), Vector2(970, 410)])
	_check(game._nearby_activity() == "factory_recorder", "真实吊箱旁E焦点对应32x24动态箱框")
	_key(KEY_E)
	await _frames(3)
	_check(game.district.hoist.module_taken, "E实际取回顶部记录器")
	await _route([Vector2(910, 410), Vector2(850, 445), Vector2(850, 565)])
	root.size = Vector2i(960, 600)
	game._set_preference(true, "large_text")
	await _frames(4)
	_check(game._nearby_activity() == "resident", "真实走近迁入车间的林岚，不移除人物碰撞")
	_key(KEY_E)
	await _frames(3)
	_check(game.dialogue.visible and game.activity_id == "resident", "小窗大字保留新室内岗位交谈")
	await _capture("lan-small-workshop")
	_key(KEY_ESCAPE)
	await _frames(3)
	_check(not paused and not game.dialogue.visible, "Esc一次结束新岗位交谈并恢复步行")
	root.size = Vector2i(1280, 800)
	game._set_preference(false, "large_text")
	await _frames(4)
	await _route([Vector2(850, 445), Vector2(780, 378), Vector2(660, 378)])
	await _switch()
	_check(not game.district.receiver_loaded and game.district.hoist.raised, "明暗条件失去传载后顶部保险扣保持锁定")
	await _route([Vector2(340, 575), Vector2(340, 655)])
	await _capture("south-exit")
	_check(player.self_modulate.is_equal_approx(Color.WHITE), "结束机关路线出屋恢复户外色调")

func _run() -> void:
	create_timer(180.0).timeout.connect(func() -> void: quit(1))
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		evidence = "res://artifacts/workshop-room-2026-11-14/" + args[0] + "/"
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	game.selected_tool = "none"
	game._refresh_inventory()
	await _frames(5)
	await _route([Vector2(700, 1000), Vector2(700, 670), Vector2(340, 670), Vector2(340, 540)])
	await _capture("south-door")
	_key(KEY_F)
	await _frames(3)
	_check(not player.flashlight_on, "灯光对照不使用手电补光")
	await _switch()
	await _route([Vector2(590, 420)])
	_check(player.self_modulate.is_equal_approx(game.district.room.INTERIOR_TINT), "室内人物与静态/动态设施采用相同基础光补偿")
	await _capture("normal-lamp-off")
	await _switch()
	await _route([Vector2(590, 420)])
	await _capture("normal-lamp-on")
	await _route([Vector2(340, 575), Vector2(340, 655)])
	_check(player.self_modulate.is_equal_approx(Color.WHITE), "出屋恢复户外人物原色")
	await _route([Vector2(1100, 655), Vector2(1100, 275), Vector2(960, 275), Vector2(850, 445)])
	await _capture("receiver-hoist")
	await _route([Vector2(910, 410), Vector2(910, 275), Vector2(868, 247)])
	_check(game._nearby_activity() == "factory_archive", "新档案桌前普通步行取得纸本E焦点")
	await _capture("archive-paper")
	_north_frame()
	_key(KEY_E)
	await _frames(3)
	_check(game.district.archive_found and game.activity_panel.visible and game.activity_id == "document", "新桌面E读取原事故档案事实")
	await _close_document()
	_check(game._save_progress(), "新档案已取隔离保存")
	await _resume_fixture()
	_check(game.district.archive_found, "重载保持已取，不复画纸本")
	game.selected_tool = "none"
	game._refresh_inventory()
	await _capture("archive-collected")
	_north_frame()
	root.size = Vector2i(960, 600)
	game._set_preference(true, "large_text")
	await _frames(4)
	await _capture("archive-small-large")
	_north_frame()
	_check(game._nearby_activity() == "factory_archive", "小窗大字仍能取得桌面纸本焦点")
	root.size = Vector2i(1280, 800)
	game._set_preference(false, "large_text")
	await _frames(4)
	await _mechanisms()
	await _old_positions()
	game.road.cue.stop()
	game.queue_free()
	await process_frame
	print("Workshop plate: %d checks, %d failures; fixture %s" % [checks, failures, fixture_path])
	quit(1 if failures else 0)

func _old_positions() -> void:
	var base: Dictionary = game._snapshot()
	for point: Vector2 in [Vector2(390, 180), Vector2(744, 300), Vector2(868, 205), Vector2(950, 480)]:
		var data: Dictionary = base.duplicate(true)
		data.player.x = point.x
		data.player.y = point.y
		data.markers = []
		for id: int in range(1, 4):
			var marker := point + Vector2((id - 1) * 24, 0)
			data.markers.append({"id": id, "x": marker.x, "y": marker.y})
		_check(game.store.write_progress(data), "写入隔离旧档重叠样本：" + str(point))
		await _resume_fixture()
		_check(game.world.walkable_position(player.position), "人物恢复至真实可行走地面")
		_check((player.position.x < game.district.GATE.get_center().x) == (point.x < game.district.GATE.get_center().x), "人物不跨关闭隔墙恢复")
		_check(game.markers.points.keys() == [1, 2, 3] and game.district.to_data() == data.district and game.investigation.to_data() == data.investigation, "保留三编号、机关状态和既有记录")
		for id: int in [1, 2, 3]:
			var target: Vector2 = game.markers.points[id]
			_check(game.world.walkable_position(target), "恢复编号可行走：%d" % id)
			for other: int in game.markers.points:
				if other != id:
					_check(target.distance_to(game.markers.points[other]) >= 24.0, "恢复编号互不重叠")
			_check(await _walk_to(target), "实际步行接近恢复编号：%d" % id)
			_check(game.markers.nearest_marker() == id, "真实回收射线取得原编号：%d" % id)
			_key(KEY_E)
			await _frames(3)
			_check(not game.markers.points.has(id), "E实际收回编号：%d" % id)
			print("PLATE_RECOVERED=", point, " id=", id, " actual=", player.position, " marker=", target)
		await _resume_fixture()
		_check(game.markers.points.is_empty() and game.district.to_data() == data.district, "收回后重载不复活编号且事实不变")
