extends SceneTree

var failures: int = 0
var checks: int = 0
var game: Node
var player: CharacterBody2D
var fixture_path: String = "user://tests/run_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]

func _initialize() -> void:
	Engine.max_fps = 0
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(label)

func _frames(count: int) -> void:
	for index in count:
		await physics_frame

func _close_document() -> void:
	_check(paused and game.activity_panel.visible and game.activity_id == "document", "现场文档打开并暂停")
	_key(KEY_ESCAPE)
	await _frames(3)
	_check(not paused and not game.activity_panel.visible, "读完文档后 Esc 返回现场")

func _travel(actions: Array[String], start: Vector2, count: int = 30) -> float:
	player.position = start
	game.get_node("World/RoadAnomaly").previous_position = start
	await _frames(2)
	for action in actions:
		Input.action_press(action)
	await _frames(count)
	for action in actions:
		Input.action_release(action)
	await _frames(2)
	return player.position.distance_to(start)

func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	root.push_input(event, true)
	var release := InputEventKey.new()
	release.physical_keycode = code
	release.keycode = code
	release.pressed = false
	root.push_input(release, true)

func _run() -> void:
	create_timer(120.0).timeout.connect(func() -> void:
		push_error("测试超时或遇到未处理错误")
		quit(1)
	)
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	await _frames(3)
	player = game.get_node("World/Player")
	_check(await _test_movement(), "移动测试未完成")
	_check(await _test_input_and_pause(), "输入/暂停测试未完成")
	_check(await _test_road(), "异常道路测试未完成")
	_check(_test_log_data(), "调查记录数据测试未完成")
	_check(await _test_markers_and_journal(), "标记与记录面板测试未完成")
	_check(await _test_restart(), "重开测试未完成")
	game.get_node("World/RoadAnomaly").cue.stop()
	game.queue_free()
	await process_frame
	# 固定帧率测试比音频线程快，给混音线程释放已停止播放的资源。
	OS.delay_msec(100)
	await process_frame
	print("Smoke: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)

func _test_movement() -> bool:
	var start := Vector2(580, 1200)
	var straight := await _travel(["move_right"], start)
	_check(straight > 80.0 and player.position.x > start.x, "D 应向右移动")
	var diagonal := await _travel(["move_right", "move_down"], start)
	_check(absf(diagonal - straight) < 5.0, "斜向移动不应更快")
	await _travel(["move_left"], start)
	_check(player.position.x < start.x, "A 应向左移动")
	await _travel(["move_up"], start)
	_check(player.position.y < start.y, "W 应向上移动")
	await _travel(["move_down"], start)
	_check(player.position.y > start.y, "S 应向下移动")
	await _travel(["move_up"], Vector2(450, 980))
	_check(player.position.y >= 952.0 and player.position.y < 960.0, "角色不能穿过据点建筑")
	await _travel(["move_left"], Vector2(25, 1200))
	_check(player.position.x >= 12.0, "角色不能穿过地图左边界")
	await _travel(["move_right"], Vector2(2575, 900))
	_check(player.position.x <= 2588.0, "角色不能穿过地图右边界")
	await _travel(["move_up"], Vector2(1200, 25))
	_check(player.position.y >= 12.0, "角色不能穿过地图上边界")
	await _travel(["move_down"], Vector2(1200, 1775))
	_check(player.position.y <= 1788.0, "角色不能穿过地图下边界")
	return true

func _test_input_and_pause() -> bool:
	player.position = game.world.SIGNS[0] + Vector2(0, 40)
	game.get_node("World/RoadAnomaly").previous_position = player.position
	await _frames(3)
	_key(KEY_E)
	await _frames(2)
	_check("调查据点" in game.hint.text and not paused, "E 应显示附近路牌信息")
	_key(KEY_F)
	await _frames(2)
	_check(not player.flashlight_on and "关闭" in game.flashlight_label.text, "F 应切换手电并同步 HUD")
	_key(KEY_ESCAPE)
	await _frames(2)
	_check(paused and game.pause_panel.visible, "Esc 应暂停并显示菜单")
	var frozen := player.position
	Input.action_press("move_right")
	_key(KEY_F)
	await _frames(10)
	Input.action_release("move_right")
	_check(player.position.is_equal_approx(frozen), "暂停时角色不能移动")
	_check(not player.flashlight_on, "暂停时手电不能被切换")
	_key(KEY_ESCAPE)
	await _frames(2)
	_check(not paused and not game.pause_panel.visible, "Esc 应恢复游戏")
	_check(await _travel(["move_right"], Vector2(580, 1200), 10) > 20.0, "恢复后应能继续移动")
	return true

func _place(point: Vector2) -> void:
	player.position = point
	game.get_node("World/RoadAnomaly").previous_position = point

func _set_light(enabled: bool) -> void:
	if player.flashlight_on != enabled:
		_key(KEY_F)
	await _frames(2)

func _cross(source: String, enabled: bool, expected: String) -> void:
	var road: Node2D = game.get_node("World/RoadAnomaly")
	_place(road.MOUTHS[source] + Vector2(0, 30))
	await _set_light(enabled)
	var count: int = road.completed_passages
	Input.action_press("move_up")
	await _frames(14)
	_check(road.travelling, "跨过 %s 接缝应开始通行" % source)
	await _frames(320)
	_check(road.current_exit == expected and road.completed_passages == count + 1,
		"%s 手电 %s 应且仅应到达 %s 一次" % [source, enabled, expected])
	var landing: Vector2 = road.MOUTHS[expected] + Vector2(0, 100)
	_check(player.position.distance_to(landing) < 1.0, "落点应在返回接缝之外")
	await _frames(40)
	_check(road.completed_passages == count + 1 and player.position.distance_to(landing) < 1.0,
		"一直按着前进不能连续传送")
	Input.action_release("move_up")
	await _frames(3)
	_check(not player.movement_locked, "松开方向键后应恢复移动")

func _test_road() -> bool:
	var road: Node2D = game.get_node("World/RoadAnomaly")
	_check(not game.old_record_found, "首次通行前没有阅读旧记录")
	await _cross("M", false, "O")
	_check(not game.old_record_found, "不读记录也允许首次正确通行到 O")
	await _travel(["move_down"], player.position, 14)
	await _travel(["move_right"], player.position, 40)
	_check(player.position.distance_to(Vector2(2050, 1590)) < 90.0, "从 O 落点可绕过建筑走到记录桌")
	await _frames(3)
	_key(KEY_E)
	await _frames(2)
	var record: String = game.investigation.facts.get("document_2", "")
	_check(game.old_record_found and "检修对照" in record and "回声水库" in record and "按 Tab 重读" in game.hint.text, "O 的沈砚纸本可查看并取得水库材料")
	await _close_document()
	_key(KEY_E)
	await _frames(2)
	_check(game.old_record_found, "重复查看记录保留已读状态")
	await _close_document()
	for index in 3:
		await _cross("M", true, "B")
		await _cross("M", false, "O")
	for exit_id: String in ["B", "O"]:
		await _cross(exit_id, true, "M")
		await _cross(exit_id, false, "M")
	var count: int = road.completed_passages
	_place(road.MOUTHS["M"] + Vector2(90, 30))
	Input.action_press("move_up")
	await _frames(20)
	Input.action_release("move_up")
	await _frames(2)
	_check(road.completed_passages == count and not road.travelling, "接缝宽度之外不能触发")
	_place(road.MOUTHS["M"] - Vector2(0, 30))
	Input.action_press("move_down")
	await _frames(20)
	Input.action_release("move_down")
	await _frames(2)
	_check(not road.travelling, "由北向南跨线不触发")
	_place(road.MOUTHS["M"] + Vector2(0, 45))
	await _set_light(false)
	await _set_light(true)
	_check(not road.travelling, "原地开关手电不会传送")
	_check(road.light_cue.data != road.dark_cue.data, "两种反馈音应具有不同波形")
	# 跨线后切灯、暂停、按交互，都不能改变此次目的地或重触发。
	_place(road.MOUTHS["M"] + Vector2(0, 30))
	Input.action_press("move_up")
	await _frames(14)
	_check(road.travelling and road.destination == "B", "开灯跨线时锁定 B")
	_key(KEY_F)
	_key(KEY_E)
	await _frames(3)
	_check(not player.flashlight_on and road.destination == "B", "转场中切灯不重算目的地")
	_key(KEY_ESCAPE)
	await _frames(2)
	var frozen_time: float = road.elapsed
	var frozen_position := player.position
	await _frames(20)
	_check(paused and road.elapsed == frozen_time and player.position == frozen_position,
		"暂停时转场计时和玩家位置冻结")
	_key(KEY_ESCAPE)
	await _frames(320)
	_check(road.current_exit == "B" and road.completed_passages == count + 1,
		"恢复后仍只完成原来的 B 通行")
	Input.action_release("move_up")
	await _frames(3)
	return true

func _mouse(button: MouseButton, point: Vector2) -> void:
	var screen := root.get_canvas_transform() * point
	var motion := InputEventMouseMotion.new()
	motion.position = screen
	motion.global_position = screen
	root.push_input(motion, true)
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = pressed
		event.position = screen
		event.global_position = screen
		root.push_input(event, true)

func _test_log_data() -> bool:
	var log_data: RefCounted = load("res://scripts/investigation_log.gd").new()
	_check(not ("隐藏旧建筑" in log_data.render()), "空档案不能泄露隐藏地点")
	log_data.add_fact("paper", "旧试验纸")
	log_data.add_fact("paper", "旧试验纸")
	_check(log_data.facts.size() == 1, "重复查看不重复添加事实")
	log_data.record_passage("M", true, "B")
	_check(not ("隐藏旧建筑" in log_data.render()), "仅开灯通行不能提前公布关灯目的地")
	log_data.record_passage("M", false, "O")
	_check("开灯时回到据点，关灯时抵达隐藏旧建筑" in log_data.render(), "两组实际结果后才能总结")
	for index in 20:
		log_data.record_passage("B", true, "M")
	_check(log_data.passages.size() == 12 and log_data.total_passages == 22, "记录只保留最近 12 次，累计计数保留")
	_check(log_data.condition_counts[true] == 1 and log_data.condition_counts[false] == 1,
		"返回通行不混入 M 条件实验计数")
	_check("据点的返回口通向" in log_data.render(), "只总结实际经历的返回路径")
	_check("跨线时手电开启" in game.investigation.passages.back(), "转场切灯后记录仍使用跨线时的快照")
	return true

func _test_markers_and_journal() -> bool:
	var markers: Node2D = game.get_node("World/Markers")
	_place(Vector2(580, 1200))
	player.get_node("Camera2D").reset_smoothing()
	await _frames(3)
	_mouse(MOUSE_BUTTON_LEFT, Vector2(625, 1200))
	await _frames(3)
	_check(markers.points.size() == 1, "真实左键事件可以在脚边放置标记")
	_check(markers.try_place(Vector2(580, 1245)), "可以放置第二个标记")
	_check(markers.try_place(Vector2(535, 1200)), "可以放置第三个标记")
	_check(not markers.try_place(Vector2(580, 1155)) and markers.points.size() == 3, "第四个标记被拒绝")
	_place(Vector2(625, 1225))
	await _frames(2)
	_key(KEY_E)
	await _frames(2)
	_check(markers.points.size() == 2 and "1 / 3" in game.marker_label.text, "E 回收并同步可用数量")
	_check(not markers.try_place(Vector2(900, 1200)), "不能远距离放标记")
	_place(Vector2(450, 980))
	await _frames(2)
	_check(not markers.try_place(Vector2(450, 930)), "不能放入建筑碰撞体")
	_place(Vector2(1720, 1250))
	await _frames(2)
	_check(not markers.try_place(Vector2(1790, 1250)), "不能隔墙放入旧建筑")
	_place(Vector2(580, 1200))
	player.get_node("Camera2D").reset_smoothing()
	await _frames(3)
	_mouse(MOUSE_BUTTON_RIGHT, Vector2(625, 1200))
	await _frames(2)
	_mouse(MOUSE_BUTTON_LEFT, Vector2(625, 1200))
	await _frames(2)
	_check(not markers.preview_enabled and markers.points.size() == 2, "右键取消后左键不会放置")
	_key(KEY_1)
	await _frames(2)
	_check(markers.preview_enabled, "按 1 可重新选择标记")
	# 打开记录之前点击的待处理操作不能在关面板后补发。
	_mouse(MOUSE_BUTTON_LEFT, Vector2(625, 1200))
	_key(KEY_TAB)
	await _frames(3)
	_check(paused and game.journal_panel.visible, "Tab 打开记录并暂停现场")
	_check(not markers.pending_placement, "打开记录取消未执行的放置请求")
	var frozen_position := player.position
	var previous_light: bool = player.flashlight_on
	var previous_points: Dictionary = markers.points.duplicate()
	Input.action_press("move_right")
	_key(KEY_F)
	_key(KEY_E)
	_mouse(MOUSE_BUTTON_LEFT, Vector2(625, 1200))
	await _frames(10)
	Input.action_release("move_right")
	_check(player.position == frozen_position and player.flashlight_on == previous_light and markers.points == previous_points,
		"阅读时移动、手电、回收和放置均不影响现场")
	_check("通行实验" in game.journal_text.text and "观察事实" in game.journal_text.text, "面板展示真实调查数据")
	_key(KEY_TAB)
	await _frames(3)
	_check(not paused and not game.journal_panel.visible and markers.points.size() == 2, "Tab 可关闭记录且不补发点击")
	_key(KEY_TAB)
	await _frames(2)
	_key(KEY_ESCAPE)
	await _frames(2)
	_check(not paused and not game.journal_panel.visible and not game.pause_panel.visible, "Esc 只关闭记录，不叠加暂停菜单")
	var retained: Dictionary = markers.points.duplicate()
	await _cross("B", true, "M")
	await _cross("M", true, "B")
	_check(markers.points == retained, "异常往返后标记保留在原世界位置")
	_place(Vector2(580, 1200))
	_check(not markers.try_place(Vector2(580, 1235)), "相邻标记不能重叠放置")
	return true

func _test_restart() -> bool:
	_key(KEY_ESCAPE)
	await _frames(2)
	var marker_count: int = game.get_node("World/Markers").points.size()
	var fact_count: int = game.investigation.facts.size()
	game.restart_button.pressed.emit()
	await _frames(2)
	_check(game.restart_confirm.visible and paused, "重开先显示确认框，世界仍暂停")
	game.restart_confirm.get_cancel_button().pressed.emit()
	await _frames(3)
	_check(not game.restart_confirm.visible and paused and game.pause_panel.visible, "取消重开回到暂停菜单")
	_check(game.get_node("World/Markers").points.size() == marker_count and game.investigation.facts.size() == fact_count,
		"取消重开保留进度")
	game.resume_button.pressed.emit()
	_place(game.get_node("World/RoadAnomaly").MOUTHS["M"] + Vector2(0, 30))
	await _set_light(false)
	Input.action_press("move_up")
	await _frames(14)
	_key(KEY_ESCAPE)
	await _frames(2)
	Input.action_release("move_up")
	_check(paused and game.get_node("World/RoadAnomaly").travelling, "转场中也可暂停并请求重开")
	game.restart_button.pressed.emit()
	await _frames(2)
	var previous_id := game.get_instance_id()
	game.restart_confirm.get_ok_button().pressed.emit()
	await process_frame
	await process_frame
	await _frames(3)
	game = current_scene
	player = game.get_node("World/Player")
	_check(game.get_instance_id() != previous_id and not is_instance_id_valid(previous_id), "确认重开真正替换旧场景")
	_check(not paused and not game.pause_panel.visible and not game.journal_panel.visible,
		"重开后没有残留暂停或记录面板")
	_check(game.get_node("World/Markers").points.is_empty() and not game.old_record_found,
		"重开清除全部标记和已读档案")
	_check(game.investigation.facts.is_empty() and game.investigation.total_passages == 0,
		"重开清除实验历史与规律")
	_check(player.flashlight_on and player.position.distance_to(Vector2(480, 1050)) < 1.0 and not player.movement_locked,
		"重开恢复初始位置、手电和移动")
	_check(await _travel(["move_right"], player.position, 10) > 20.0, "重开后仍可正常操作")
	return true
