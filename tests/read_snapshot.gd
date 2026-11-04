extends "res://tests/slice.gd"

func _same(a: Variant, b: Variant) -> bool:
	if (a is int or a is float) and (b is int or b is float):
		return absf(float(a) - float(b)) < 0.01
	if a is Dictionary and b is Dictionary:
		if a.size() != b.size():
			return false
		for key: Variant in a:
			if not b.has(key) or not _same(a[key], b[key]):
				return false
		return true
	if a is Array and b is Array:
		if a.size() != b.size():
			return false
		for index in a.size():
			if not _same(a[index], b[index]):
				return false
		return true
	return a == b

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or args[0] != "user://tests/" + args[0].get_file() or not args[0].get_file().begins_with("cold_start_") or not args[0].ends_with(".json"):
		push_error("仅限冷启动测试副本，不允许读取玩家存档")
		quit(1)
		return
	var store: RefCounted = load("res://scripts/save_store.gd").new(args[0])
	var loaded: Dictionary = store.load_progress()
	_check(loaded.status == "valid", "冷启动副本是有效存档")
	if loaded.status != "valid":
		quit(1)
		return
	var expected: Dictionary = loaded.data
	var expected_preferences: RefCounted = load("res://scripts/preferences.gd").new(args[0].get_basename() + ".prefs.cfg")
	print("COLD_START_PID=%d" % OS.get_process_id())
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = args[0]
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	_check(game.boot_result.status == "valid" and game.start_panel.visible and paused and not game.get_node("World/ToolPreview").active, "新进程显示继续入口，工具预览不穿过启动菜单")
	_click_button(game.continue_button)
	await _frames(4)
	var restored: Dictionary = game._snapshot()
	for key: String in expected:
		if key != "investigation":
			_check(restored.has(key) and _same(expected[key], restored[key]), "跨进程完整恢复字段：" + key)
	for key: String in expected.investigation:
		if key != "facts":
			_check(_same(expected.investigation[key], restored.investigation[key]), "跨进程恢复调查历史：" + key)
	for key: String in expected.investigation.facts:
		_check(restored.investigation.facts.get(key) == expected.investigation.facts[key], "保留原事实正文：" + key)
	_check(_same(expected_preferences.values, game.preferences.values), "独立偏好文件恢复，不重置设置")
	_check(not paused and not player.movement_locked and not game.road.travelling and not game.markers.pending_placement, "继续后没有残留暂停、通行或工具操作")
	_check(game.reservoir.pulses.is_empty() and game.reservoir.echo_remaining == 0.0 and game.reservoir.service.remaining == 0.0 and game.station.pulses.is_empty() and game.station.response_on == 0.0 and game.station.response_off == 0.0, "不补造在途信号或临时接收响应")
	_check(game.district.gate_shape.disabled == game.district.gate_open and game.reservoir.gate_shape.disabled == game.reservoir.gate_open and game.reservoir.service.gate_shape.disabled == game.reservoir.service.gate_open and game.station.gate_shape.disabled == game.station.gate_open, "四处门态与实际碰撞同步")
	_check(game.district.resident_body.global_position == game.district.resident_position() and game.reservoir.resident_body.global_position == game.reservoir.ORIGIN + game.reservoir.keeper_position(), "居民身体与当前岗位同步")
	var camera: Camera2D = player.get_node("Camera2D")
	var origin: int = {"district": 0, "reservoir": 3000, "station": 6000}[game.region]
	_check(camera.limit_left == origin and camera.limit_right == origin + 2600, "地区镜头边界恢复")
	var light_before: bool = player.flashlight_on
	_key(KEY_F)
	await _frames(3)
	_check(player.flashlight_on != light_before, "冷启动继续后手电按键实际生效")
	_key(KEY_3)
	await _frames(3)
	_check((game.selected_tool == "emitter") == (game.station.disposition == "research"), "冷启动继续后便携工具权限与当前方案一致")
	var before: Vector2 = player.position
	Input.action_press("move_right")
	await _frames(8)
	Input.action_release("move_right")
	await _frames(2)
	_check(player.position.x > before.x + 10.0, "冷启动继续后实际输入可移动")
	var pending_log: Dictionary = {}
	if game.station.disposition == "research" and game.region == "station":
		pending_log = game.investigation.to_data()
		_mouse(MOUSE_BUTTON_LEFT, player.position + Vector2(40, 0))
		await _frames(3)
		_check(not game.station.pulses.is_empty() and _same(pending_log, game.investigation.to_data()), "继续后能实际发射，在途期间不记录抵达")
	await _capture("cold-start-preview")
	var final_position: Vector2 = player.position
	root.close_requested.emit()
	var saved: Dictionary = store.load_progress()
	_check(saved.status == "valid" and Vector2(saved.data.player.x, saved.data.player.y).distance_to(final_position) < 0.01, "正常关闭保存实际末次位置")
	if not pending_log.is_empty():
		_check(_same(pending_log, saved.data.investigation), "在途正常退出不补写尚未发生的实验结果")
	print("Read snapshot: %d checks, %d failures" % [checks, failures])
	if failures > 0:
		quit(1)
