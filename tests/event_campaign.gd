extends "res://tests/slice.gd"

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3:
		push_error("需要故事、检修笼与工厂的三个测试专用存档")
		quit(1)
		return
	var samples: Array[Dictionary] = []
	for path: String in args:
		if not path.begins_with("user://tests/"):
			push_error("只允许读取测试样本")
			quit(1)
			return
		var result: Dictionary = preload("res://scripts/save_store.gd").new(path).load_progress()
		if result.status != "valid":
			push_error("组合回归输入必须是有效测试样本：" + path)
			quit(1)
			return
		samples.append(result.data)
	# 合并真实分段流程产出的状态，专测功能组合；不冒充一次无间断新开局。
	var combined: Dictionary = samples[0].duplicate(true)
	combined.player = samples[2].player.duplicate(true)
	combined.region = "district"
	combined.district.hoist = samples[2].district.hoist.duplicate(true)
	combined.district.met_lan = samples[2].district.met_lan
	combined.monitor_installed = samples[2].monitor_installed
	combined.reservoir.service = samples[1].reservoir.service.duplicate(true)
	combined.player_has_spatial_meter = samples[1].player_has_spatial_meter
	combined.meter_parts_collected = samples[1].meter_parts_collected
	combined.spatial_meter_upgraded = samples[1].spatial_meter_upgraded
	combined.selected_tool = "marker"
	for sample: Dictionary in samples.slice(1):
		combined.investigation.facts.merge(sample.investigation.facts, true)
	var store := preload("res://scripts/save_store.gd").new(fixture_path)
	if not store.write_progress(combined):
		push_error("组合样本未通过状态校验：" + store.error)
		quit(1)
		return
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	_check(game.boot_result.status == "valid", "第三版组合样本可加载")
	_click_button(game.continue_button)
	await _frames(4)
	_check(game.monitor_installed and game.spatial_meter_upgraded and game.district.hoist.module_taken and game.reservoir.service.cache_taken, "监测台、两种取得物与远距升级同时保留")
	_check(game.station.disposition == "published", "组合保留真实公开方案")
	await _interact_at(game.world.ACTIVITIES.expedition)
	_click_button(_activity_button("前往回声"))
	await _frames(4)
	for point in [Vector2(3840, 960), Vector2(4750, 960), Vector2(5050, 1120)]:
		_check(await _walk_to(point), "带全部工具走到改址后的周弥 %s" % point)
	await _interact_at(Vector2(5340, 1120))
	_check(game.activity_id == "keeper" and _activity_button("协作便车：山顶") != null, "检修笼换岗后仍可使用公开方案便车")
	_click_button(_activity_button("协作便车：山顶"))
	await _frames(4)
	_check(game.region == "station" and game.monitor_installed and game.spatial_meter_upgraded, "真实便车进入第三地区，所有升级保留")
	for point in [Vector2(6620, 250), Vector2(7450, 250), Vector2(7450, 720)]:
		_check(await _walk_to(point), "由北侧栈道接近沈砚 %s" % point)
	await _interact_at(Vector2(7680, 720))
	_click_button(_activity_button("协作便车：山口"))
	await _frames(4)
	_check(game.region == "district", "沈砚便车仍可返回据点")
	for point in [Vector2(1060, 1140), Vector2(1100, 250), Vector2(850, 250), Vector2(850, 485)]:
		_check(await _walk_to(point), "由东检修口找检修中的林岚 %s" % point)
	await _interact_at(Vector2(820, 525))
	_check(game.activity_id == "resident" and _activity_button("协作便车：回声") != null, "绞盘换岗后林岚仍可提供地区便车")
	_click_button(_activity_button("协作便车：回声"))
	await _frames(4)
	_check(game.region == "reservoir" and game._save_progress(), "第三位居民便车与跨区保存有效")
	await _resume_fixture()
	_check(game.monitor_installed and game.spatial_meter_upgraded and game.district.hoist.raised and game.reservoir.service.latched and game.station.disposition == "published", "组合往返重启后没有丢失任何地区事件或结论")
	game.road.cue.stop()
	game.reservoir.cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Event campaign: %d checks, %d failures; fixture: %s" % [checks, failures, fixture_path])
	quit(1 if failures > 0 else 0)
