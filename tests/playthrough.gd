extends "res://tests/smoke.gd"

func _walk_to(target: Vector2, enter_road: bool = false) -> bool:
	if game.world.prop_blocks_position(target):
		var approaches: Array[Vector2] = [target + Vector2(0, 40), target + Vector2(-40, 0), target + Vector2(40, 0), target + Vector2(0, -40)]
		approaches.sort_custom(func(a: Vector2, b: Vector2) -> bool: return player.position.distance_to(a) < player.position.distance_to(b))
		for point: Vector2 in approaches:
			if game.world.walkable_position(point):
				target = point
				break
	var road: Node2D = game.get_node("World/RoadAnomaly")
	var detour: Array[Vector2] = []
	for index in 1200:
		for action in ["move_left", "move_right", "move_up", "move_down"]:
			Input.action_release(action)
		if road.travelling:
			return enter_road
		if not detour.is_empty() and player.position.distance_to(detour[0]) < 5.1:
			detour.pop_front()
		if detour.is_empty():
			detour = _prop_detour(target)
		var offset := (target if detour.is_empty() else detour[0]) - player.position
		if absf(offset.x) <= 3.6 and absf(offset.y) <= 3.6:
			if detour.is_empty():
				return not enter_road
			continue
		if absf(offset.x) > 3.6:
			Input.action_press("move_right" if offset.x > 0.0 else "move_left")
		else:
			Input.action_press("move_down" if offset.y > 0.0 else "move_up")
		await _frames(1)
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(action)
	return false

# 回放遇到新实体时用方向键侧绕；只绕道具，不代替各地区已有门洞/长堤路线。
func _prop_detour(target: Vector2) -> Array[Vector2]:
	var start := player.position
	var horizontal: bool = absf(target.x - start.x) > 3.6
	var end := Vector2(target.x, start.y) if horizontal else target
	for body: StaticBody2D in get_nodes_in_group("prop_bodies"):
		if not body.present:
			continue
		var rect: Rect2 = Rect2(body.to_global(body.footprint.position), body.footprint.size).grow(13.0)
		var span := Rect2(start.min(end), (end - start).abs() + Vector2(0.01, 0.01))
		if not rect.intersects(span):
			continue
		rect = rect.grow(6.0)
		var options: Array = []
		for side: float in [rect.position.y, rect.end.y] if horizontal else [rect.position.x, rect.end.x]:
			var edge: float = (rect.end.x if end.x > start.x else rect.position.x) if horizontal else (rect.end.y if end.y > start.y else rect.position.y)
			var route: Array[Vector2] = []
			route.assign([Vector2(start.x, side), Vector2(edge, side), Vector2(edge, start.y)] if horizontal else [Vector2(side, start.y), Vector2(side, edge), Vector2(start.x, edge)])
			var previous := start
			var clear := true
			var distance := 0.0
			for point: Vector2 in route:
				var steps: int = ceili(previous.distance_to(point) / 6.0)
				for step in range(1, steps + 1):
					clear = clear and game.world.walkable_position(previous.lerp(point, float(step) / steps))
				distance += previous.distance_to(point)
				previous = point
			if clear:
				options.append({"route": route, "distance": distance})
		if not options.is_empty():
			options.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.distance < b.distance)
			return options[0].route
	return []

func _arrive_at(expected: String) -> bool:
	var road: Node2D = game.get_node("World/RoadAnomaly")
	for index in 400:
		if not road.travelling:
			await _frames(3)
			return road.current_exit == expected and not player.movement_locked
		await _frames(1)
	return false

func _capture(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	player.get_node("Camera2D").reset_smoothing()
	await process_frame
	# 锁屏/遮挡且界面静止时不一定继续重绘，主动绘制后读取视口。
	RenderingServer.force_draw(false)
	_check(root.get_texture().get_image().save_png("res://artifacts/" + name + ".png") == OK, "截图保存：" + name)

func _click_button(button: Button) -> void:
	if button == null:
		_check(false, "应存在可点击的目标按钮")
		return
	var viewport := button.get_viewport()
	var point := button.get_global_rect().get_center()
	if viewport is Window and viewport != root and viewport.is_embedded():
		point += Vector2(viewport.position)
		viewport = root
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = event.position
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		viewport.push_input(event, true)

func _run() -> void:
	create_timer(180.0).timeout.connect(func() -> void:
		push_error("完整流程测试超时")
		quit(1)
	)
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.get_node("World/Player")
	await _frames(4)
	_check(await _journey(), "完整流程应正常走完")
	game.get_node("World/RoadAnomaly").cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	await process_frame
	print("Playthrough: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)

func _journey() -> bool:
	var markers: Node2D = game.get_node("World/Markers")
	_mouse(MOUSE_BUTTON_LEFT, Vector2(525, 1050))
	await _frames(3)
	_check(markers.points.size() == 1, "出生点可实际点击放置标记")
	await _capture("marker-preview")
	_check(await _walk_to(Vector2(630, 1040)), "可走到据点路牌")
	_key(KEY_E)
	await _frames(2)
	_check("调查据点" in game.hint.text, "实际路线上可阅读据点提示")
	_check(await _walk_to(Vector2(1060, 1050)), "可沿山路向东")
	_check(await _walk_to(Vector2(1060, 620)), "可沿弯道向北")
	_check(await _walk_to(Vector2(2120, 620)), "无需传送即可走到监测点")
	_check(await _walk_to(Vector2(2120, 500), true), "实际前进跨过 M 接缝")
	_check(await _arrive_at("B"), "首次开灯回到据点")
	_check(markers.points.get(1) == Vector2(525, 1050), "原地标记证明回到同一个据点")
	await _capture("marker-return-preview")
	_check(await _walk_to(Vector2(560, 1050)), "可从落点走回原标记")
	_key(KEY_E)
	await _frames(2)
	_check(markers.points.is_empty(), "实际往返后按 E 回收原标记")
	_check(await _walk_to(Vector2(700, 1200)), "可抵达据点返回口南侧")
	_check(await _walk_to(Vector2(700, 1090), true), "可跨过据点返回接缝")
	_check(await _arrive_at("M"), "据点返回口实际返回 M")
	await _set_light(false)
	_key(KEY_TAB)
	await _frames(3)
	_check(game.journal_panel.visible and not ("隐藏旧建筑" in game.journal_text.text), "首次对照前记录不公布未知目的地")
	await _capture("journal-partial-preview")
	_key(KEY_TAB)
	await _frames(2)
	_check(await _walk_to(Vector2(2120, 500), true), "关灯后再次跨过 M 接缝")
	_check(await _arrive_at("O"), "实际关灯抵达旧建筑")
	_check(await _walk_to(Vector2(1850, 1605)), "旧建筑落点可向南绕开屋体")
	_check(await _walk_to(Vector2(2010, 1605)), "可走到记录桌附近")
	_key(KEY_E)
	await _frames(2)
	_check(game.old_record_found and "另一地区" in game.hint.text, "可实际阅读关键记录")
	await _close_document()
	_mouse(MOUSE_BUTTON_LEFT, Vector2(2010, 1640))
	await _frames(3)
	_check(markers.points.size() == 1, "旧建筑也可放置标记")
	await _capture("old-building-preview")
	_check(await _walk_to(Vector2(1850, 1605)), "可从桌前返回通路")
	_check(await _walk_to(Vector2(1850, 1440), true), "可由南向北跨过 O 返回口")
	_check(await _arrive_at("M"), "旧建筑返回 M，未被围墙困住")
	_key(KEY_TAB)
	await _frames(3)
	_check("开灯时回到据点，关灯时抵达隐藏旧建筑" in game.journal_text.text,
		"亲历两种结果后自动形成规律摘要")
	_check("另一地区" in game.journal_text.text and game.investigation.total_passages == 4, "日志保存旧记录及四次真实通行")
	await _capture("journal-preview")
	game.journal_text.scroll_to_line(maxi(0, game.journal_text.get_line_count() - 15))
	await _capture("journal-summary-preview")
	_key(KEY_TAB)
	await _frames(2)
	_check(not game.player_has_spatial_meter, "直接实验路线完成前不需要测距器")
	_check(await _walk_to(Vector2(1060, 620)), "先调查 M 后仍可走向设备棚")
	_check(await _walk_to(Vector2(1060, 1050)), "可沿普通路绕到设备棚下方")
	_check(await _walk_to(Vector2(1260, 1020)), "后置探索可以到 F")
	_key(KEY_E)
	await _frames(3)
	_check(game.meter_parts_collected, "先 M 后 F 也可拾取零件")
	_check(await _walk_to(Vector2(370, 1000)), "取得记录后可步行回工作台")
	_key(KEY_E)
	await _frames(3)
	for child in game.activity_content.get_children():
		if child is Button and child.text.begins_with("组装"):
			_click_button(child)
			break
	await _frames(3)
	_check(game.player_has_spatial_meter and game.ending_returned, "后置制作有效，普通路归来也能完成局部调查")
	await _capture("workbench-preview")
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	await _frames(2)
	await _capture("pause-preview")
	_click_button(game.restart_button)
	await _frames(2)
	_check(game.restart_confirm.visible, "鼠标点击重开按钮显示确认框")
	await _capture("restart-confirm-preview")
	_click_button(game.restart_confirm.get_cancel_button())
	await _frames(2)
	_check(not game.restart_confirm.visible and game.old_record_found, "鼠标取消重开保留调查进度")
	_click_button(game.restart_button)
	await _frames(2)
	_click_button(game.restart_confirm.get_ok_button())
	await process_frame
	await process_frame
	await _frames(3)
	game = current_scene
	player = game.get_node("World/Player")
	_check(game.investigation.total_passages == 0 and not game.old_record_found and game.get_node("World/Markers").points.is_empty(),
		"鼠标确认重开清除全部本轮状态")
	await _capture("restart-preview")
	if DisplayServer.get_name() != "headless":
		root.size = Vector2i(960, 600)
		await _frames(4)
		_key(KEY_TAB)
		await _frames(3)
		var bounds := root.get_visible_rect()
		_check(bounds.encloses(game.journal_close.get_global_rect()), "最小窗口下记录关闭按钮完整可见")
		await _capture("journal-small-window-preview")
		_key(KEY_TAB)
		_key(KEY_ESCAPE)
		await _frames(3)
		_check(bounds.encloses(game.restart_button.get_global_rect()), "最小窗口下重开按钮完整可见")
		await _capture("pause-small-window-preview")
	return true
