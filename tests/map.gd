extends "res://tests/playthrough.gd"

func _map_wall_at(point: Vector2) -> bool:
	for rect: Rect2 in game.field_map.walls():
		if rect.has_point(point):
			return true
	return false

func _check_detour(area: Node2D, title: String) -> void:
	var blocked: Array[Vector2] = []
	for index in range(1, area.DETOUR.size()):
		var start: Vector2 = area.DETOUR[index - 1]
		var finish: Vector2 = area.DETOUR[index]
		var samples := ceili(start.distance_to(finish) / 20.0)
		for sample in samples + 1:
			var point: Vector2 = area.ORIGIN + start.lerp(finish, float(sample) / samples)
			if not game.world.walkable_position(point):
				blocked.append(point)
	_check(blocked.is_empty(), title + "地图与地面共用路线，沿线按人物半径采样可走：%s" % str(blocked))
	var reached: bool = true
	for point: Vector2 in area.DETOUR:
		if not await _walk_to(area.ORIGIN + point):
			reached = false
			break
	_check(reached and not area.gate_open, title + "实际按键沿绕行地标抵达，未开实验闸")

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	_mouse(MOUSE_BUTTON_LEFT, Vector2(525, 1050))
	await _frames(3)
	_key(KEY_M)
	await _frames(3)
	_check(game.map_panel.visible and paused, "M 打开地区图并暂停")
	_check(not game.field_map.landmarks().has("旧建筑") and game.field_map.landmarks().has("调查据点"), "未亲历的隐藏旧建筑不提前标出")
	_check(not _map_wall_at(Vector2(1760, 1200)), "未知旧建筑的围墙也不提前画出")
	_check(not _map_wall_at(Vector2(340, 610)) and not _map_wall_at(Vector2(1030, 250)), "工厂南门和东检修口在地图保留实际缺口")
	_check(not _map_wall_at(game.district.GATE.get_center()) and game.field_map.gates().has(game.district.GATE), "工厂闸位置独立于实墙表示")
	_check(game.field_map.landmarks()["出发牌"] == game.world.ACTIVITIES.expedition, "据点出发牌标在实际交互位置")
	_check(game.map_panel.is_ancestor_of(root.gui_get_focus_owner()), "地图有独立键盘焦点范围")
	await _capture("field-map-district-preview")
	_key(KEY_ESCAPE)
	await _frames(3)
	_check(not paused and not game.map_panel.visible, "地图 Esc 返回现场")
	# 只为地图状态与取景设置证据；实际取得证据由完整流程测试覆盖。
	game.investigation.add_fact("visited_O", "已亲历旧建筑。")
	_key(KEY_M)
	await _frames(3)
	_check(game.field_map.landmarks().has("旧建筑"), "亲历后地图补上旧建筑")
	_check(_map_wall_at(Vector2(1760, 1200)), "亲历后才补上旧建筑围墙")
	_key(KEY_M)
	game.district.archive_found = true
	game._travel_region("reservoir")
	await _frames(3)
	_mouse(MOUSE_BUTTON_LEFT, Vector2(3490, 1100))
	await _frames(3)
	_key(KEY_M)
	await _frames(3)
	_check(game.field_map.origin() == Vector2(3000, 0) and game.field_map.landmarks().has("北岸长堤"), "水库地图使用本地坐标并给出绕行地理线索")
	_check(game.field_map.landmarks()["返程码头"] == game.reservoir.POINTS.reservoir_return, "返程码头对齐实际返程交互点")
	_check(not _map_wall_at(game.reservoir.service.GATE.get_center()) and game.field_map.gates().has(game.reservoir.service.GATE), "检修笼入口保留缺口并标出闸位")
	var gate_marks: Array[Rect2] = game.field_map.gates()
	game.reservoir.gate_open = true
	_check(game.field_map.gates() == gate_marks, "地图只画闸位，不泄露远端实时开闭")
	game.reservoir.gate_open = false
	_check(game.markers.points.size() == 2, "看地图不会回收或复制两地标记")
	await _capture("field-map-reservoir-preview")
	root.size = Vector2i(960, 600)
	game._set_preference(true, "large_text")
	await _frames(4)
	_check(game.map_panel.visible and paused, "调整字号保留已经打开的地图和暂停状态")
	_check(root.get_visible_rect().encloses(game.map_close.get_global_rect()), "最低窗口可关闭地图")
	await _capture("field-map-small-preview")
	_key(KEY_M)
	await _frames(3)
	await _check_detour(game.reservoir, "水库")
	game.reservoir.archive_found = true
	game._travel_region("station")
	await _frames(3)
	_key(KEY_M)
	await _frames(3)
	_check(game.field_map.origin() == Vector2(6000, 0) and game.field_map.landmarks().has("北侧栈道"), "校准站地图提供另一条实体通路")
	_check(not game.station.met_shen and not game.field_map.landmarks().has("沈砚"), "尚未见到沈砚时，地图不把旧信推测当作本人位置")
	_check(not _map_wall_at(game.station.GATE.get_center()) and game.field_map.gates().has(game.station.GATE), "校准站分隔墙保留实际闸口，不再画成连续墙")
	_check(game.field_map.landmarks()["出发台"] == game.station.POINTS.station_return, "出发台对齐实际返程交互点")
	await _capture("field-map-station-preview")
	_key(KEY_M)
	await _frames(3)
	await _check_detour(game.station, "校准站")
	_key(KEY_ESCAPE)
	await _frames(3)
	_key(KEY_M)
	await _frames(3)
	_key(KEY_ESCAPE)
	await _frames(3)
	_check(paused and game.pause_panel.visible and not game.map_panel.visible, "从暂停看地图，返回后仍暂停")
	game.road.cue.stop()
	game.reservoir.cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Map: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
