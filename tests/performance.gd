extends "res://tests/playthrough.gd"

func _run() -> void:
	Engine.max_fps = 60
	if DisplayServer.get_name() == "headless":
		push_error("性能取样需要图形模式")
		quit(1)
		return
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(10)
	# 明确的运行取样，工具和结论的实际取得由 campaign 验证。
	game.meter_parts_collected = true
	game.player_has_spatial_meter = true
	game._refresh_inventory()
	game.station.records_read = true
	game.station.met_shen = true
	_check(game.station.choose("published"), "明确的运行样本启用结论交接桌")
	await _frames(3)
	for region: String in game.aftermath.props:
		var prop: StaticBody2D = game.aftermath.props[region]
		_check(prop.present and prop.collision_layer == 1, "取样包含已出现的交接桌：" + region)
	for sample: String in ["district", "factory", "reservoir", "station"]:
		var region: String = "district" if sample == "factory" else sample
		if region == "reservoir":
			game.district.archive_found = true
			game._travel_region(region)
		elif region == "station":
			game.reservoir.archive_found = true
			game._travel_region(region)
		_place({"district": Vector2(2120, 600), "factory": Vector2(610, 395), "reservoir": Vector2(4750, 960), "station": Vector2(6900, 1050)}[sample])
		player.get_node("Camera2D").reset_smoothing()
		player.get_node("Camera2D").force_update_scroll()
		await _frames(4)
		var area: Node2D = {"district": game.world, "reservoir": game.reservoir, "station": game.station}[region]
		if sample == "factory":
			area = game.district
		var terrain: Node2D = area if sample == "district" else area.get_node("Terrain")
		var redraws: Array[int] = [0]
		var dynamic_redraws: Array[int] = [0]
		terrain.draw.connect(func() -> void: redraws[0] += 1)
		area.draw.connect(func() -> void: dynamic_redraws[0] += 1)
		terrain.queue_redraw()
		await _frames(4)
		RenderingServer.force_draw(false)
		_check(redraws[0] > 0, "取样地形确实绘制过：" + sample)
		for tool: String in ["marker", "meter"]:
			game._select_tool(tool)
			var point: Vector2 = player.position + Vector2(60, 0) if tool == "marker" else {"district": Vector2(2120, 510), "factory": Vector2(520, 400), "reservoir": Vector2(4750, 1000), "station": Vector2(6900, 1000)}[sample]
			var motion := InputEventMouseMotion.new()
			motion.position = root.get_canvas_transform() * point
			motion.global_position = motion.position
			root.push_input(motion, true)
			var before: int = redraws[0]
			var dynamic_before: int = dynamic_redraws[0]
			await _frames(120)
			_check(redraws[0] == before and (sample == "district" or dynamic_redraws[0] > dynamic_before), "动态设备更新期间不重建静态地形：%s %s" % [sample, tool])
			var preview: Node2D = game.get_node("World/ToolPreview")
			_check(preview.active and preview.valid, "取样期间真实执行有效目标预览：%s %s" % [sample, tool])
			var cpu_ms := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			var draw_calls := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			print("Performance %s %s: %d FPS, process %.3f ms, %d draw calls, %.2f MiB static memory" % [sample, tool, Engine.get_frames_per_second(), cpu_ms, draw_calls, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
			_check(is_finite(cpu_ms) and cpu_ms < 100.0 and Engine.get_frames_per_second() >= 40, "本机图形取样没有明显卡顿：%s %s" % [sample, tool])
	for region: String in ["district", "reservoir", "station"]:
		game._travel_region(region)
		var body: StaticBody2D = {"district": game.district.resident_body, "reservoir": game.reservoir.resident_body, "station": game.station.resident_body}[region]
		_place(body.global_position + Vector2(-50, 0))
		player.get_node("Camera2D").reset_smoothing()
		player.get_node("Camera2D").force_update_scroll()
		game._select_tool("marker")
		var motion := InputEventMouseMotion.new()
		motion.position = root.get_canvas_transform() * (player.position + Vector2(-60, 0))
		motion.global_position = motion.position
		root.push_input(motion, true)
		await _frames(120)
		var preview: Node2D = game.get_node("World/ToolPreview")
		_check(body.facing_index == 1 and body.can_interact(player.position, 70.0) and preview.active and preview.valid, "近距离取样实际执行人物朝向查询和有效工具预览：" + region)
		var cpu_ms := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		print("Performance %s resident: %d FPS, process %.3f ms, %d draw calls, %.2f MiB static memory" % [region, Engine.get_frames_per_second(), cpu_ms, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
		_check(is_finite(cpu_ms) and cpu_ms < 100.0 and Engine.get_frames_per_second() >= 40, "本机近距离人物取样没有明显卡顿：" + region)
	game.road.cue.stop()
	game.reservoir.cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Performance checks: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
