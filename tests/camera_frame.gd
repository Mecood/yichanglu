extends "res://tests/slice.gd"

func _hud_rects() -> Array[Rect2]:
	# HUD v2: the four always-present HUD blocks (lead tag, carried tools, message note, quick buttons).
	var rects: Array[Rect2] = []
	for panel: Control in game.hud_panels:
		rects.append(panel.get_global_rect())
	return rects

func _visible_target(point: Vector2, size: Vector2) -> bool:
	var screen: Vector2 = root.get_canvas_transform() * point
	var projected: Vector2 = size * player.get_node("Camera2D").zoom
	var rect := Rect2(screen - projected * Vector2(0.5, 0.7), projected)
	if not root.get_visible_rect().encloses(rect):
		return false
	for hud: Rect2 in _hud_rects():
		if hud.intersects(rect):
			return false
	return true

func _frame_case(point: Vector2, target: Vector2, label: String, capture: bool = false) -> void:
	_place(point)
	var camera: Camera2D = player.get_node("Camera2D")
	camera.reset_smoothing()
	camera.force_update_scroll()
	await _frames(6)
	var person_visible := _visible_target(player.position, Vector2(48, 80))
	var target_visible := _visible_target(target, Vector2(32, 48))
	_check(person_visible, "人物完整可见且不被 HUD 遮挡：" + label)
	_check(target_visible, "鼠标标记目标完整可见且不被 HUD 遮挡：" + label)
	if capture:
		await _capture("camera-frame-" + label + "-preview")
	if not person_visible or not target_visible:
		return
	_mouse(MOUSE_BUTTON_LEFT, target)
	await _frames(3)
	_check(game.markers.points.size() == 1, "真实视口内可点击放置标记：" + label)
	if player.position.distance_to(target) > 50.0:
		_check(await _walk_to(player.position.lerp(target, 0.5)), "走近远处标记进入实际回收距离：" + label)
	_key(KEY_E)
	await _frames(3)
	_check(game.markers.points.is_empty(), "真实键盘可回收边缘标记：" + label)

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	_check(await _walk_to(Vector2(1000, 1050)) and await _walk_to(Vector2(1000, 1755)), "从新调查真实步行抵达山口最南侧")
	await _frame_case(player.position, Vector2(1000, 1780), "walk-south", true)
	_check(await _walk_to(Vector2(1000, 1500)), "沿实际地面返回南边取景过渡处")
	for action: String in ["move_down", "move_up"]:
		var start: Vector2 = player.position
		var previous: Vector2 = root.get_canvas_transform() * player.position
		var clear := true
		Input.action_press(action)
		for frame in 60:
			await _frames(1)
			var screen: Vector2 = root.get_canvas_transform() * player.position
			clear = clear and _visible_target(player.position, Vector2(48, 80)) and screen.distance_to(previous) < 24.0
			previous = screen
		Input.action_release(action)
		_check(clear, "连续移动进入/离开边缘时人物无遮挡且取景没有大幅跳变：" + action)
		_check(player.position.distance_to(start) > 180.0, "取景没有阻断实际角色移动：" + action)
	# 下面明确布置地区与边角，仅测试取景，不冒称实际取得了跨区路线。
	game.district.archive_found = true
	game.reservoir.archive_found = true
	for size: Vector2i in [Vector2i(1280, 800), Vector2i(960, 600)]:
		root.size = size
		for large: bool in [false, true]:
			if game.preferences.values.large_text != large:
				game._set_preference(large, "large_text")
				await _frames(6)
				_key(KEY_ESCAPE)
				_key(KEY_ESCAPE)
			for region: String in ["district", "reservoir", "station"]:
				if game.region != region:
					game._travel_region(region)
				var x: float = {"district": 0.0, "reservoir": 3000.0, "station": 6000.0}[region]
				var corners := [Vector2(45, 45), Vector2(2555, 45), Vector2(45, 1755), Vector2(2555, 1755), Vector2(110, 110), Vector2(2490, 110), Vector2(1800, 110), Vector2(1000, 1690)]
				var targets := [Vector2(20, 20), Vector2(2580, 20), Vector2(20, 1780), Vector2(2580, 1780), Vector2(20, 110), Vector2(2580, 110), Vector2(1800, 20), Vector2(1000, 1780)]
				for i in corners.size():
					var label := "%s-%d-%s-%d" % [region, size.x, "large" if large else "normal", i]
					await _frame_case(Vector2(x, 0) + corners[i], Vector2(x, 0) + targets[i], label, size.x == 960 and large and i == 3)
	_check(game._save_progress(), "边角操作后正常保存")
	await _resume_fixture()
	_check(_visible_target(player.position, Vector2(48, 80)), "继续调查后人物取景恢复且无遮挡")
	game.road.cue.stop()
	game.reservoir.cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Camera frame: %d checks, %d failures; fixture: %s" % [checks, failures, fixture_path])
	quit(1 if failures > 0 else 0)
