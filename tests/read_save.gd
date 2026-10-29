extends "res://tests/playthrough.gd"

func _run() -> void:
	create_timer(20.0).timeout.connect(func() -> void: quit(1))
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or not args[0].begins_with("user://tests/") or args[1] not in ["natural", "stabilized", "sealed"]:
		push_error("请提供测试存档路径和模式；不允许读取玩家实际存档。")
		quit(1)
		return
	var store: RefCounted = load("res://scripts/save_store.gd").new(args[0])
	var result: Dictionary = store.load_progress()
	_check(result.status == "valid", "子进程能解析已写入文件")
	if result.status != "valid":
		quit(1)
		return
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = args[0]
	root.add_child(game)
	current_scene = game
	player = game.get_node("World/Player")
	await _frames(4)
	_check(game.start_panel.visible and paused, "独立进程启动后提供继续入口")
	_click_button(game.continue_button)
	await _frames(4)
	var expected: Dictionary = result.data
	_check(game.road.entrance_mode == args[1] and game.handling_component_location == expected.handling_component_location, "入口与组件跨进程恢复")
	_check(game.old_record_found and game.ending_returned and game.player_has_spatial_meter, "调查结果与工具跨进程恢复")
	_check(game.markers.points.size() == expected.markers.size(), "标记数量跨进程恢复")
	for marker: Dictionary in expected.markers:
		_check(game.markers.points[int(marker.id)] == Vector2(marker.x, marker.y), "标记编号与位置恢复")
	_check(game.investigation.total_passages == int(expected.investigation.total_passages) and game.investigation.passages == expected.investigation.passages, "实验历史跨进程保持")
	_check(player.position.distance_to(Vector2(expected.player.x, expected.player.y)) < 1.0 and player.flashlight_on == expected.player.flashlight, "位置和手电跨进程保持")
	_check(not paused and not player.movement_locked and not game.road.travelling, "读档没有残留移动锁或转场")
	game.get_node("World/RoadAnomaly").cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	await process_frame
	print("Read-save %s: %d checks, %d failures" % [args[1], checks, failures])
	quit(1 if failures > 0 else 0)
