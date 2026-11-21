extends "res://tests/playthrough.gd"

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not args[0].begins_with("user://tests/"):
		push_error("需要测试存档路径，不能读取玩家默认存档")
		quit(1)
		return
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = args[0]
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	_check(game.boot_result.status == "valid" and game.start_panel.visible, "独立进程找到有效水库存档")
	_click_button(game.continue_button)
	await _frames(4)
	_check(game.region == "reservoir" and player.position.x >= 3000, "恢复新地图坐标")
	_check(game.reservoir.bridge_latched and game.reservoir.silenced and game.reservoir.archive_found and game.reservoir.met_keeper, "地区改变、人物和原始记录保留")
	_check(game.reservoir.gate_open and game.reservoir.pulses.is_empty() and game.reservoir.echo_remaining == 0.0, "固定桥保留，不创造临时回声")
	_check(player.get_node("Camera2D").limit_left == 3000 and not player.movement_locked and not paused, "恢复镜头与可操作状态")
	_check(game.markers.points.size() == 2 and game.markers.points[1].is_equal_approx(Vector2(525, 1050)) and game.markers.points[2].is_equal_approx(Vector2(3490, 1100)), "两地标记位置与编号恢复")
	_check(game.investigation.facts.has("reservoir_archive") and game.district.archive_found and not game.old_record_found, "工厂先行路线记录一致")
	var before: Vector2 = player.position
	Input.action_press("move_right")
	await _frames(12)
	Input.action_release("move_right")
	_check(player.position.x > before.x + 20.0, "跨进程继续后能实际移动")
	game.reservoir.cue.stop()
	game.road.cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Read campaign: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
