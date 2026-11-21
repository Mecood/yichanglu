extends "res://tests/slice.gd"

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	# 明确布置旧档的合法封装和不安全坐标，不冒充实际取得记录或组件。
	var data: Dictionary = game._snapshot()
	data.old_record_found = true
	data.handling_component_location = "installed"
	data.entrance_mode = "sealed"
	data.current_exit = "M"
	data.player.x = 2120
	data.player.y = 510
	_check(game.store.write_progress(data), "旧档允许保存范围内的坐标，安全回退由场景负责")
	await _resume_fixture()
	_check(not game.world.walkable_position(Vector2(2120, 510)), "封闭道路围挡内不属于可站立地面")
	_check(player.position == game.road.MOUTHS.M + game.road.LANDING_OFFSET, "读档围挡内位置回到 M 的安全落点")
	_check(game.road.entrance_mode == "sealed" and game.handling_component_location == "installed" and game.old_record_found, "位置回退保留入口、同一组件及旧记录")
	_check("封闭" in game.hint.text and "控制箱" in game.hint.text, "封闭入口附近提示实际解除方法")
	var start: Vector2 = player.position
	Input.action_press("move_down")
	await _frames(12)
	Input.action_release("move_down")
	_check(player.position.y > start.y + 20.0, "恢复后可实际走离围挡")
	await _capture("road-restored-sealed-preview")
	for exit_id: String in ["B", "O"]:
		_place(game.road.MOUTHS[exit_id] + game.road.LANDING_OFFSET)
		await _frames(3)
		_check("沿箭头" in game.hint.text and "封闭" not in game.hint.text, "封闭 M 时返回口仍正常提示通行：" + exit_id)
		_check(await _walk_to(game.road.MOUTHS[exit_id] - Vector2(0, 10), true) and await _arrive_at("M"), "封闭 M 时真实跨过返回口仍到 M：" + exit_id)
		_check("封闭" in game.hint.text and "控制箱" in game.hint.text, "到达封闭 M 时即时说明后续路线：" + exit_id)
		if exit_id == "B":
			await _capture("road-sealed-return-preview")
		await _frames(310)
	_place(Vector2(2120, 570))
	await _frames(3)
	_mouse(MOUSE_BUTTON_LEFT, Vector2(2120, 534))
	await _frames(3)
	_check(game.markers.points.is_empty(), "围挡边缘的窄缝也遵循可站立空地放置规则")
	if not game.markers.points.is_empty():
		_key(KEY_E)
		await _frames(3)
	for mode: String in ["natural", "stabilized"]:
		data.entrance_mode = mode
		data.handling_component_location = "inventory" if mode == "natural" else "installed"
		_check(game.store.write_progress(data), "写入开放入口的同坐标旧档：" + mode)
		await _resume_fixture()
		_check(game.world.walkable_position(Vector2(2120, 510)) and player.position == Vector2(2120, 510), "开放入口不错误挪走合法位置：" + mode)
	await _factory_restore_cases()
	await _water_and_station_cases()
	_check(game._save_progress(), "边界检查后仍可保存")
	game.road.cue.stop()
	game.reservoir.cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Road restore: %d checks, %d failures; fixture: %s" % [checks, failures, fixture_path])
	quit(1 if failures > 0 else 0)

func _factory_restore_cases() -> void:
	var data: Dictionary = game._snapshot()
	data.entrance_mode = "natural"
	data.handling_component_location = "inventory"
	data.current_exit = "B"
	var centre: Vector2 = game.district.GATE.get_center()
	data.player.x = centre.x
	data.player.y = centre.y
	for location: String in ["source", "receiver", "rack"]:
		data.district.weight_location = location
		data.district.lamp_on = location != "source"
		var opened: bool = location != "rack"
		_check(game.store.write_progress(data), "构造工厂门洞位置与持久负载：" + location)
		await _resume_fixture()
		var safe: bool = player.position == centre if opened else (game.world.walkable_position(player.position) and player.position.distance_to(centre) <= 64.0 and not game.district.GATE.grow(14).has_point(player.position))
		_check(safe, "按实际持久负载保留原位或回退同间安全地面：" + location)
		_check(game.district.gate_open == opened and game.district.weight_location == location, "工厂门态与保存负载恢复一致：" + location)
		if opened and player.position == centre:
			if location == "source":
				await _capture("factory-restored-open-preview")
			_check(await _walk_to(Vector2(850, 395)), "恢复后可直接走出原本打开的门洞：" + location)

func _water_and_station_cases() -> void:
	var data: Dictionary = game._snapshot()
	data.region = "reservoir"
	for id: String in ["bridge", "service"]:
		for latched: bool in [true, false]:
			data.reservoir.bridge_latched = id == "bridge" and latched
			data.reservoir.service.latched = id == "service" and latched
			var point: Vector2 = game.reservoir.ORIGIN + (game.reservoir.GATE.get_center() if id == "bridge" else game.reservoir.service.GATE.get_center())
			data.player.x = point.x
			data.player.y = point.y
			var label := "%s-%s" % [id, latched]
			_check(game.store.write_progress(data), "写入水库闸口边界样本：" + label)
			await _resume_fixture()
			var expected: Vector2 = point if latched else game.reservoir.ORIGIN + game.reservoir.SPAWN
			_check(player.position == expected, "持久固定保留闸内位置，临时门关闭则回安全台：" + label)
			var gate: Node2D = game.reservoir if id == "bridge" else game.reservoir.service
			_check(gate.gate_open == latched and game.reservoir.pulses.is_empty(), "恢复实际固定门态，不虚构在途回声：" + label)
			if latched and player.position == point:
				Input.action_press("move_right")
				await _frames(12)
				Input.action_release("move_right")
				_check(player.position.x > point.x + 20.0, "恢复后可直接走出固定闸口：" + label)
	data.region = "station"
	data.reservoir.archive_found = true
	var point: Vector2 = game.station.ORIGIN + game.station.GATE.get_center()
	data.player.x = point.x
	data.player.y = point.y
	_check(game.store.write_progress(data), "写入校准站临时闸口旧位置")
	await _resume_fixture()
	_check(player.position == game.station.ORIGIN + game.station.SPAWN and not game.station.gate_open, "校准响应不持久化，关闭闸口内位置仍回安全台")
