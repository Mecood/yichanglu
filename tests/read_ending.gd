extends "res://tests/slice.gd"

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or not args[0].begins_with("user://tests/") or args[1] not in ["published", "research", "sealed"]:
		push_error("需要测试存档路径和结局方案")
		quit(1)
		return
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = args[0]
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	_check(game.boot_result.status == "valid" and game.start_panel.visible, "独立进程找到结局后存档")
	_click_button(game.continue_button)
	await _frames(4)
	_check(game.station.disposition == args[1] and game.station.met_shen and game.station.records_read, "方案与故事发现正确恢复")
	_check(game.region == "station" and player.get_node("Camera2D").limit_left == 6000 and not paused, "恢复第三地区和可操作状态")
	_check(game.station.pulses.is_empty() and not game.station.gate_open, "不恢复临时实验响应")
	for body: StaticBody2D in get_nodes_in_group("resident_bodies"):
		_check(body.cooperation_available == (args[1] == "published"), "旧存档直接恢复当前方案的同行标记")
	_check(game.aftermath.nearby_activity(game.aftermath.BOARDS.station) == "aftermath" and str(game.station.OUTCOME_NAMES[args[1]]) in game.aftermath.summary(), "旧存档无需额外旗标即可读取当前交接单")
	_check(game.reservoir.bridge_latched and game.reservoir.silenced and game.district.archive_found, "原地区状态未被结局覆写")
	_check(str(game.station.OUTCOME_NAMES[args[1]]) in game.investigation.facts.current_outcome, "当前调查结论一致")
	await _interact_at(Vector2(7680, 720))
	_check((_activity_button("协作便车") != null) == (args[1] == "published"), "协作便车只在公开方案下可用")
	_key(KEY_ESCAPE)
	_key(KEY_3)
	_check((game.selected_tool == "emitter") == (args[1] == "research"), "便携工具只在研究方案下可选")
	if args[1] == "research":
		_mouse(MOUSE_BUTTON_LEFT, player.position + Vector2(40, 0))
		await _frames(3)
		_check(not game.station.pulses.is_empty(), "独立进程继续后便携工具可实际使用")
	game.road.cue.stop()
	game.reservoir.cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Read ending %s: %d checks, %d failures" % [args[1], checks, failures])
	quit(1 if failures > 0 else 0)
