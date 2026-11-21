extends "res://tests/playthrough.gd"

func _activity_button(prefix: String) -> Button:
	if game.dialogue.visible:
		for child in game.dialogue.topics.get_children():
			if child is Button and child.text.begins_with(prefix):
				return child
	for child in game.activity_content.get_children():
		if child is Button and child.text.begins_with(prefix):
			return child
	if game.activity_content.has_meta("overlay"):
		var overlay := game.activity_content.get_meta("overlay") as Control
		var footer: HBoxContainer = overlay.get_meta("document_footer") as HBoxContainer if overlay.has_meta("document_footer") else null
		var fixed_close := footer.get_meta("document_close") as Button if footer != null else null
		if is_instance_valid(fixed_close) and fixed_close.text.begins_with(prefix):
			return fixed_close
	return null

func _dialogue_text() -> String:
	var text := ""
	for page: Dictionary in game.dialogue.pages:
		text += page.text
	return text

func _interact_at(point: Vector2, keep_document_open: bool = false) -> void:
	var approach := point
	for body: StaticBody2D in get_nodes_in_group("resident_bodies"):
		if body.global_position.distance_to(point) < 1.0:
			var offset: Vector2 = player.position - point
			approach += Vector2(signf(offset.x) * 40, 0) if absf(offset.x) >= absf(offset.y) else Vector2(0, signf(offset.y) * 40)
			break
	_check(await _walk_to(approach), "实际走到交互点附近 %s" % point)
	var marker_first: bool = game.markers.nearest_marker() >= 0
	_key(KEY_E)
	await _frames(3)
	if marker_first:
		_key(KEY_E)
		await _frames(3)
	# 回放读完纸本后实际按 Esc 返回，再继续步行；人物/操作菜单保持打开。
	if not keep_document_open and game.activity_panel.visible and game.activity_id == "document":
		await _close_document()

func _resume_fixture(expected_status: String = "valid") -> void:
	game.get_node("World/RoadAnomaly").cue.stop()
	game.queue_free()
	# Let the old UI tree finish deferred layout/redraw callbacks before a new
	# scene is attached.  One frame is insufficient after repeated dialog/paper
	# rebuilds in the graphical station journey.
	await process_frame
	await process_frame
	OS.delay_msec(100)
	await process_frame
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	root.add_child(game)
	current_scene = game
	player = game.get_node("World/Player")
	await _frames(4)
	_check(game.start_panel.visible and paused and game.boot_result.status == expected_status, "重启显示 %s 存档入口" % expected_status)
	if expected_status in ["valid", "backup"]:
		_click_button(game.continue_button)
		await _frames(4)
		_check(not paused and not game.start_panel.visible and not player.movement_locked, "继续后可正常行动")

func _run() -> void:
	create_timer(300.0).timeout.connect(func() -> void:
		push_error("完整切片测试超时")
		quit(1)
	)
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.get_node("World/Player")
	await _frames(4)
	_check(await _slice_journey(), "完整切片流程正常结束")
	game.get_node("World/RoadAnomaly").cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	await process_frame
	print("Slice: %d checks, %d failures; fixture: %s" % [checks, failures, fixture_path])
	quit(1 if failures > 0 else 0)

func _slice_journey() -> bool:
	_check(await _walk_to(Vector2(1060, 1050)), "可先走设备棚方向")
	await _interact_at(game.world.ACTIVITIES.parts)
	_check(game.meter_parts_collected and not game.player_has_spatial_meter, "E 取得一套零件")
	_key(KEY_E)
	await _frames(2)
	_check(game.meter_parts_collected, "零件不能重复拾取")
	await _interact_at(game.world.ACTIVITIES.workbench)
	_check(game.activity_panel.visible, "工作台打开制作界面")
	_check(_activity_button("领取") == null, "尚未亲历道路时不提前展示处理组件")
	_click_button(_activity_button("组装"))
	await _frames(3)
	_check(game.player_has_spatial_meter and _activity_button("组装").disabled, "真实按钮完成制作并禁止重复")
	game._activity_action("craft")
	_check(game.player_has_spatial_meter and game.handling_component_location == "unissued", "重复制作不改变组件状态")
	_key(KEY_ESCAPE)
	await _interact_at(game.world.ACTIVITIES.parts)
	_check("已组装" in game.hint.text and "可回据点工作台组装" not in game.hint.text, "制作后检查空零件箱不再要求重复组装")
	_check(game._activity_name("parts") == "检查零件空箱", "零件取得后现场提示明确检查空箱")
	_check(await _walk_to(Vector2(1060, 1050)), "制作后返回山路")
	_check(await _walk_to(Vector2(1060, 620)), "沿普通路前往 M")
	_check(await _walk_to(Vector2(2120, 590)), "走近接缝测量")
	_key(KEY_2)
	_mouse(MOUSE_BUTTON_LEFT, Vector2(2120, 510))
	await _frames(3)
	_check("双回波" in game.hint.text and not ("隐藏旧建筑" in game.hint.text), "仪器先提供特征，不泄露未知地名")
	_check(game.get_node("World/Markers").points.is_empty(), "测量不会同时放标记")
	await _set_light(false)
	_mouse(MOUSE_BUTTON_LEFT, Vector2(2120, 510))
	await _frames(3)
	_check("单回波" in game.hint.text, "原地切灯可比较仪器结果")
	await _capture("meter-preview")
	_check(await _walk_to(Vector2(2120, 500), true), "仪器辅助后进入道路")
	_check(await _arrive_at("O"), "工具路线独立抵达 O")
	_check(await _walk_to(Vector2(1850, 1605)), "绕过旧建筑")
	await _interact_at(Vector2(2010, 1605))
	_check(game.old_record_found, "取得前任记录")
	_check(await _walk_to(Vector2(1850, 1605)), "可回到返回口侧")
	_check(await _walk_to(Vector2(1850, 1440), true), "从 O 返回")
	_check(await _arrive_at("M"), "返回 M")
	await _set_light(true)
	_check(await _walk_to(Vector2(2120, 500), true), "开灯利用返程捷径")
	_check(await _arrive_at("B") and game.ending_returned, "带回记录形成局部结尾")
	await _interact_at(game.world.ACTIVITIES.workbench)
	_check("可领取" in _activity_button("领取").text, "已经取得记录时组件说明可领取")
	_click_button(_activity_button("领取"))
	await _frames(3)
	_check(game.handling_component_location == "inventory" and _activity_button("领取").disabled, "组件只领取一次")
	_check("已携带" in _activity_button("领取").text, "已领取的组件说明实际去向，不再要求取得记录")
	_key(KEY_ESCAPE)
	_check(await _walk_to(Vector2(700, 1200)), "走到 B 返回口")
	_check(await _walk_to(Vector2(700, 1090), true), "用捷径返回监测点")
	_check(await _arrive_at("M"), "到 M 后可改造入口")
	await _interact_at(Vector2(2260, 610))
	_click_button(_activity_button("安装稳定"))
	await _frames(3)
	_check(game.road.entrance_mode == "stabilized" and game.handling_component_location == "installed", "安装稳定模式和扣除组件同步")
	await _capture("stabilized-choice-preview")
	_key(KEY_ESCAPE)
	_key(KEY_1)
	_mouse(MOUSE_BUTTON_LEFT, Vector2(2220, 650))
	await _frames(3)
	_check(game.markers.points.size() == 1, "改造后可留下现场标记")
	_check(game._save_progress(), "稳定状态保存成功")
	_save_resume_case("stabilized")
	await _resume_fixture()
	_check(game.road.entrance_mode == "stabilized" and game.player_has_spatial_meter and game.markers.points.size() == 1 and game.old_record_found and game.ending_returned, "稳定状态、工具、记录和标记都恢复")
	await _capture("continue-stabilized-preview")
	var natural_count: int = game.investigation.condition_counts[true]
	_check(await _walk_to(Vector2(2120, 500), true), "开灯进入已稳定道路")
	_check(await _arrive_at("O"), "稳定后开灯也到 O")
	_check(game.investigation.condition_counts[true] == natural_count, "改造结果不污染自然规则的实验统计")
	_check(await _walk_to(Vector2(1850, 1440), true), "稳定后仍可从 O 返回")
	_check(await _arrive_at("M"), "稳定状态的返回不受影响")
	await _interact_at(Vector2(2260, 610))
	_click_button(_activity_button("拆除"))
	await _frames(3)
	_check(game.handling_component_location == "inventory" and game.road.entrance_mode == "natural", "拆除返还同一个组件")
	_click_button(_activity_button("安装封闭"))
	await _frames(3)
	_key(KEY_ESCAPE)
	_check(game._save_progress(), "封闭状态保存成功")
	_save_resume_case("sealed")
	await _resume_fixture()
	_check(game.road.entrance_mode == "sealed" and game.handling_component_location == "installed", "封闭状态恢复")
	_check(game.road.barrier_shape.get_node("ShadowCaster").visible, "封闭围挡实际参与手电遮挡")
	await _capture("sealed-preview")
	_check(await _walk_to(Vector2(2120, 590)), "可接近封闭入口")
	Input.action_press("move_up")
	await _frames(45)
	Input.action_release("move_up")
	await _frames(2)
	_check(not game.road.travelling and player.position.y > 530, "实体围挡阻挡角色，不能触发通行")
	_key(KEY_2)
	_mouse(MOUSE_BUTTON_LEFT, Vector2(2120, 510))
	await _frames(2)
	_check("通路关闭" in game.hint.text, "仪器反馈跟随封闭状态")
	_check(await _walk_to(Vector2(1060, 620)), "封闭后普通山路仍可离开")
	_check(await _walk_to(Vector2(1060, 1050)), "普通路返回据点方向")
	await _interact_at(game.world.ACTIVITIES.workbench)
	_key(KEY_ESCAPE)
	_check(game.old_record_found and game.player_has_spatial_meter, "封闭不删除既得记录与工具")
	# natural 状态也逐项验证读档。
	_check(await _walk_to(Vector2(1060, 620)), "沿普通路重新前往监测点")
	await _interact_at(Vector2(2260, 610))
	_click_button(_activity_button("拆除"))
	await _frames(3)
	_key(KEY_ESCAPE)
	game._save_progress()
	_save_resume_case("natural")
	await _resume_fixture()
	_check(game.road.entrance_mode == "natural" and game.handling_component_location == "inventory", "原状与返还组件可继续")
	_check(not game.road.barrier_shape.get_node("ShadowCaster").visible, "拆除围挡后不留下隐形阴影")
	_check(await _walk_to(Vector2(2120, 500), true), "拆除后可重新跨线")
	_check(await _arrive_at("B"), "拆除后开灯恢复回据点")
	_check(await _test_storage_edges(), "存档异常测试正常结束")
	return true

func _test_storage_edges() -> bool:
	game._save_progress()
	game._save_progress()
	var before := FileAccess.get_file_as_string(fixture_path)
	var invalid: Dictionary = game._snapshot()
	invalid.entrance_mode = "sealed"
	_check(not game.store.write_progress(invalid) and FileAccess.get_file_as_string(fixture_path) == before,
		"非法组件/入口组合不能覆盖有效文件")
	var malformed: Dictionary = game._snapshot()
	malformed.player_has_spatial_meter = true
	malformed.meter_parts_collected = false
	_check(not game.store.valid_data(malformed), "拒绝缺失材料却拥有工具的坏档")
	malformed = game._snapshot()
	malformed.markers = [{"id": 1, "x": 500, "y": 1100}, {"id": 1, "x": 550, "y": 1100}]
	_check(not game.store.valid_data(malformed), "拒绝重复标记编号")
	var parser := JSON.new()
	parser.parse(before)
	var altered: Dictionary = parser.data
	altered.checksum = "wrong"
	var changed_file := FileAccess.open(fixture_path, FileAccess.WRITE)
	changed_file.store_string(JSON.stringify(altered))
	changed_file.close()
	_check(game.store.load_progress().status == "backup", "校验和错误时使用备份而非接受坏档")
	parser.parse(before)
	altered = parser.data
	altered.version = 999
	changed_file = FileAccess.open(fixture_path, FileAccess.WRITE)
	changed_file.store_string(JSON.stringify(altered))
	changed_file.close()
	_check(game.store.load_progress().status == "backup", "未知存档版本不能直接载入")
	var file := FileAccess.open(fixture_path, FileAccess.WRITE)
	file.store_string("{broken")
	file.close()
	await _resume_fixture("backup")
	_check(game.player_has_spatial_meter and game.old_record_found and game.road.entrance_mode == "natural", "主档损坏可显式恢复有效备份")
	_check(game.store.load_progress().status == "valid", "恢复后重新建立有效主档")
	await _capture("recovered-preview")
	# 写入失败通过返回值反馈，不破坏另一个有效文件。
	var blocker_path := fixture_path + ".blocker"
	file = FileAccess.open(blocker_path, FileAccess.WRITE)
	file.store_string("block")
	file.close()
	var blocked_store: RefCounted = load("res://scripts/save_store.gd").new(blocker_path + "/slot.json")
	_check(not blocked_store.write_progress(game._snapshot()) and not blocked_store.error.is_empty(), "无法写入时明确报告失败")
	var previous_path: String = game.store.path
	game.store.path = blocker_path + "/slot.json"
	game._quit_game()
	await _frames(2)
	_check(game.quit_confirm.visible and paused, "退出写入失败时保留窗口并暂停现场")
	_click_button(game.quit_confirm.get_cancel_button())
	await _frames(2)
	_check(not game.quit_confirm.visible and not paused, "取消失败退出后恢复原现场")
	game.store.path = previous_path
	_check(game._save_progress(), "修复路径后可以继续保存")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(blocker_path))
	for suffix in ["", ".bak"]:
		file = FileAccess.open(fixture_path + suffix, FileAccess.WRITE)
		file.store_string("broken")
		file.close()
	await _resume_fixture("corrupt")
	_check(game.continue_button.disabled and not game.session_ready, "双档损坏时不静默清空或进入游戏")
	await _capture("corrupt-save-preview")
	_key(KEY_TAB)
	_key(KEY_ESCAPE)
	await _frames(2)
	_check(game.start_panel.visible and paused, "损坏存档界面不能用 Esc/Tab 绕过")
	_click_button(game.new_game_button)
	await _frames(2)
	_click_button(game.restart_confirm.get_cancel_button())
	await _frames(2)
	_check(FileAccess.get_file_as_string(fixture_path) == "broken", "取消新游戏不改坏档原件")
	_click_button(game.new_game_button)
	await _frames(2)
	_click_button(game.restart_confirm.get_ok_button())
	await process_frame
	await process_frame
	await _frames(4)
	game = current_scene
	player = game.get_node("World/Player")
	_check(not game.old_record_found and not game.player_has_spatial_meter and game.road.entrance_mode == "natural" and game.store.load_progress().status == "valid",
		"确认新游戏后清空进度并写入有效存档")
	return true

func _save_resume_case(mode: String) -> void:
	var fixture_store: RefCounted = load("res://scripts/save_store.gd").new(fixture_path + "." + mode + ".json")
	_check(fixture_store.write_progress(game._snapshot()), "保存独立进程的 %s 读档样本" % mode)
