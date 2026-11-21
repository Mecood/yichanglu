extends "res://tests/slice.gd"

var evidence_path := "res://artifacts/opening-guidance-2026-11-17/camera-drift-fix-01/%d-%d/" % [OS.get_process_id(), Time.get_ticks_usec()]

func _room_points() -> Array[Vector2]:
	return [
		game.prologue.position + Vector2(24, 48),
		game.prologue.position + Vector2(210, 118),
		game.prologue.position + Vector2(356, 188),
	]

func _project(point: Vector2) -> Vector2:
	return root.get_canvas_transform() * point

func _fixed_projection(points: Array[Vector2]) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for point: Vector2 in points:
		result.append(_project(point))
	return result

func _check_fixed(points: Array[Vector2], before: Array[Vector2], label: String) -> void:
	for index in points.size():
		_check(_project(points[index]).distance_to(before[index]) < 0.25, "%s：固定点%d屏幕位置不漂移" % [label, index + 1])

func _move_and_check(action: String, frames: int, points: Array[Vector2], before: Array[Vector2], label: String) -> void:
	var start := player.position
	Input.action_press(action)
	for frame in frames:
		await _frames(1)
		_check_fixed(points, before, "%s第%d帧" % [label, frame + 1])
	Input.action_release(action)
	await _frames(3)
	_check(player.position.distance_to(start) > 8.0, "%s实际输入使人物移动" % label)
	_check_fixed(points, before, label)

func _capture(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	RenderingServer.force_draw(false)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(evidence_path))
	_check(root.get_texture().get_image().save_png(evidence_path + label + ".png") == OK, "保存镜头证据：" + label)

func _prepare_opening() -> void:
	await _frames(5)
	_key(KEY_ESCAPE)
	await _frames(4)
	_check(game.prologue.active and not game.opening_intro and not paused, "跳过开场后仍在清点间且可操作")

func _run_room_case(label: String) -> void:
	await _frames(4)
	var camera: Camera2D = player.get_node("Camera2D")
	_check(not camera.position_smoothing_enabled, label + "室内关闭相机平滑")
	var points := _room_points()
	var before := _fixed_projection(points)
	await _move_and_check("move_right", 18, points, before, label + "向右")
	await _move_and_check("move_up", 14, points, before, label + "急停后向上")
	await _move_and_check("move_left", 18, points, before, label + "反向")
	await _move_and_check("move_down", 14, points, before, label + "贴近南侧")
	await _capture(label)

func _run() -> void:
	create_timer(180.0).timeout.connect(func() -> void:
		push_error("室内镜头锁定专项超时")
		quit(1)
	)
	fixture_path = "/tmp/paseo-camera-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	root.size = Vector2i(1280, 800)
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _prepare_opening()
	await _run_room_case("opening-1280-normal")
	var saved: bool = game._save_progress()
	_check(saved, "室内连续移动后可保存")
	await _resume_fixture()
	_check(not player.get_node("Camera2D").position_smoothing_enabled, "继续清点间仍保持固定镜头")
	var points := _room_points()
	var before := _fixed_projection(points)
	await _move_and_check("move_right", 12, points, before, "继续档向右")
	game._set_preference(true, "large_text")
	game._set_preference(true, "reduced_motion")
	root.size = Vector2i(960, 600)
	await _frames(5)
	await _run_room_case("continue-960-large-reduced")

	# Xu Cheng reuses the same physical room after the handoff; keep the camera assertion on that path.
	game.verification.state.arrived = true
	game.verification.state.documents = true
	game.verification.state.active = true
	game.prologue.set_active(true)
	game.verification._sync_actor()
	player.position = game.prologue.position + game.prologue.START_POSITION
	await _frames(4)
	_check(not player.get_node("Camera2D").position_smoothing_enabled, "许澄核验同室保持固定镜头")
	points = _room_points()
	before = _fixed_projection(points)
	await _move_and_check("move_left", 12, points, before, "许澄在场向左")
	await _capture("xu-cheng-room-960-large")

	# Leave through the real door interaction, then verify normal outdoor follow returns.
	game.verification.state.active = false
	game.prologue.set_active(true)
	game.prologue.awakened = true
	game.prologue.contact = false
	game.prologue.receipt_taken = true
	game.prologue.request_read = true
	player.position = game.prologue.position + game.prologue.POINTS.leave
	await _frames(3)
	_key(KEY_E)
	await _frames(5)
	var camera: Camera2D = player.get_node("Camera2D")
	_check(not game.prologue.active and camera.position_smoothing_enabled, "离开清点间后恢复室外平滑跟随")
	var outdoor_point := Vector2(1000, 1050)
	var outdoor_before := _project(outdoor_point)
	var outdoor_start := player.position
	Input.action_press("move_right")
	await _frames(30)
	Input.action_release("move_right")
	await _frames(4)
	_check(player.position.distance_to(outdoor_start) > 80.0, "离开房间后WASD仍能实际移动")
	_check(_project(outdoor_point).distance_to(outdoor_before) > 20.0, "室外固定点随镜头正常跟随而改变屏幕位置")
	await _capture("outdoor-follow-960-large")
	game.get_node("World/RoadAnomaly").cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Indoor camera lock: %d checks, %d failures; evidence: %s; fixture: %s" % [checks, failures, evidence_path, fixture_path])
	quit(1 if failures > 0 else 0)
