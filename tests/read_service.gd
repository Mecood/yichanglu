extends "res://tests/slice.gd"

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not args[0].begins_with("user://tests/"):
		push_error("需要测试专用存档路径")
		quit(1)
		return
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = args[0]
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	_check(game.boot_result.status == "valid" and game.start_panel.visible, "独立进程读取新版存档")
	_click_button(game.continue_button)
	await _frames(4)
	_check(not paused and game.spatial_meter_upgraded and game.player_has_spatial_meter, "恢复工具升级及可操作状态")
	_check(game.reservoir.service.cache_taken and game.reservoir.service.latched and game.reservoir.service.receiver_target == "bridge", "恢复接收头、撑杆与接线")
	_check(game.reservoir.resident_body.global_position == Vector2(5340, 1120), "恢复居民实际身体位置")
	_check(game.reservoir.service.gate_open and game.reservoir.service.remaining == 0.0 and game.reservoir.pulses.is_empty(), "持久撑杆开门，不伪造临时回声")
	_key(KEY_2)
	_mouse(MOUSE_BUTTON_LEFT, Vector2(2120, 510))
	await _frames(3)
	_check("单回波" in game.hint.text and "隐藏旧建筑" not in game.hint.text, "独立进程中远距读取仍遵守实际条件及已知地点")
	var before: Vector2 = player.position
	Input.action_press("move_right")
	await _frames(12)
	Input.action_release("move_right")
	_check(player.position.x > before.x + 20.0, "继续后实际移动正常")
	game.road.cue.stop()
	game.reservoir.cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Read service: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
