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
	_check(game.boot_result.status == "valid" and game.start_panel.visible, "独立进程找到监测台样本")
	_click_button(game.continue_button)
	await _frames(4)
	_check(game.monitor_installed and game.world.monitor_installed and not paused, "安装状态与现场设施恢复")
	_check(game.district.hoist.raised and game.district.hoist.module_taken and game.district.hoist.progress == 1.0, "顶部机械扣及一次性物品恢复")
	_check(game.district.resident_body.position == Vector2(820, 525), "居民身体恢复到检修岗位")
	_key(KEY_E)
	await _frames(3)
	_check(game.activity_panel.visible and game.activity_id == "monitor", "继续后可实际 E 打开监测台")
	_check("车间" in game._monitor_reading() and "水库" not in game._monitor_reading() and "校准站" not in game._monitor_reading(), "地区知识边界跨进程保留")
	_click_button(_activity_button("将当前"))
	await _frames(3)
	_check(game.investigation.facts.has("monitor_snapshot") and game._save_progress(), "跨进程仍能采样并保存")
	_key(KEY_ESCAPE)
	var before: Vector2 = player.position
	Input.action_press("move_right")
	await _frames(12)
	Input.action_release("move_right")
	_check(player.position.x > before.x + 20.0, "返回现场后实际移动正常")
	game.road.cue.stop()
	game.reservoir.cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Read factory: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
