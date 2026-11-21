extends "res://tests/slice.gd"

func _run() -> void:
	create_timer(300.0).timeout.connect(func() -> void: quit(1))
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	var focus: Node2D = game.get_node_or_null("World/InteractionFocus")
	_check(focus != null, "现场显示当前 E 目标，而不是仅有底部动作文字")
	if focus != null:
		await _journey_focus(focus)
	game.road.cue.stop()
	game.reservoir.cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Interaction focus: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func _place(point: Vector2) -> void:
	super._place(point)
	game._frame_player()
	var camera: Camera2D = player.get_node("Camera2D")
	camera.reset_smoothing()
	camera.force_update_scroll()

func _expect(focus: Node2D, kind: String, id: Variant) -> void:
	await _frames(3)
	_check(focus.visible and focus.target.get("kind") == kind and focus.target.get("id") == id, "现场框选当前 E 目标：%s %s；实际 %s；暂停 %s，位置 %s" % [kind, id, focus.target, paused, player.position])
	_check(focus.target == game._interaction_target() and focus.target.get("bounds", Rect2()).has_area(), "框选和 E 使用同一只读查询及有效范围")

func _check_pixel(focus: Node2D) -> void:
	if DisplayServer.get_name() == "headless" or focus.target.is_empty():
		return
	player.get_node("Camera2D").reset_smoothing()
	player.get_node("Camera2D").force_update_scroll()
	await process_frame
	RenderingServer.force_draw(false)
	var corner: Vector2 = root.get_stretch_transform() * focus.get_global_transform_with_canvas() * (focus.target.bounds.position + Vector2(0, -4))
	var frame := root.get_texture().get_image()
	_check(Rect2(Vector2.ZERO, frame.get_size()).has_point(corner), "目标角标位于实际视口内")
	if Rect2(Vector2.ZERO, frame.get_size()).has_point(corner):
		_check(frame.get_pixelv(Vector2i(corner)).v > 0.7, "角标确实绘制到画面：%s，像素 %s" % [focus.target.id, corner])

func _journey_focus(focus: Node2D) -> void:
	_check(await _walk_to(game.world.ACTIVITIES.workbench + Vector2(0, 25)), "新调查实际走到工作台旁")
	await _expect(focus, "activity", "workbench")
	var prop: StaticBody2D = game.world.props.workbench
	_check(focus.target.bounds == Rect2(prop.to_global(prop.bounds.position), prop.bounds.size), "框选沿用工作台真实图像范围")
	var facts: Dictionary = game.investigation.to_data()
	for index in 50:
		game._interaction_target()
	_check(facts == game.investigation.to_data(), "寻找可操作目标不制造调查记录")
	await _frames(250)
	_check(game.hint.text == "E  " + focus.target.label, "底部动作文字和框选一致")
	await _check_pixel(focus)
	await _capture("interaction-workbench-preview")
	_key(KEY_E)
	await _frames(3)
	_check(game.activity_id == "workbench" and paused and not focus.visible and focus.target.is_empty(), "E 实际打开所选工作台，菜单期间隐藏框选")
	_key(KEY_ESCAPE)
	await _expect(focus, "activity", "workbench")
	_mouse(MOUSE_BUTTON_LEFT, player.position + Vector2(30, 10))
	await _expect(focus, "marker", 1)
	await _capture("interaction-marker-priority-preview")
	_key(KEY_E)
	await _frames(3)
	_check(game.markers.points.is_empty() and not paused, "标记优先时 E 实际回收，不打开背后设备")
	await _expect(focus, "activity", "workbench")
	_check(game.message_remaining > 0.0, "动作反馈仍显示时，框选已更新到下一次 E 的目标")
	_check(game._save_progress(), "框选期间正常保存进度")
	await _resume_fixture()
	focus = game.interaction_focus
	await _expect(focus, "activity", "workbench")
	_check(not game._snapshot().has("interaction_target"), "临时框选不写入保存格式")
	_check(await _walk_to(game.world.SIGNS[0] + Vector2(0, 40)), "实际走到弯路口实物牌旁")
	await _expect(focus, "sign", 0)
	_key(KEY_E)
	await _frames(3)
	_check(game.investigation.facts.has("document_0"), "路牌框选的 E 实际取得对应记录")
	for point: Vector2 in [Vector2(700, 1000), Vector2(700, 670), Vector2(780, 700)]:
		_check(await _walk_to(point), "实际走到林岚身旁：%s" % point)
	await _expect(focus, "activity", "resident")
	await _check_pixel(focus)
	var resident: StaticBody2D = game.district.resident_body
	var font: Font = load("res://scripts/art.gd").font()
	var width: float = font.get_string_size(resident.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var caption := Rect2(resident.global_position + Vector2(-width / 2.0, -50 - font.get_ascent(18)), Vector2(width, font.get_height(18)))
	_check(not focus.badge_rect().intersects(caption), "E 键徽标不遮住人物姓名")
	await _capture("interaction-resident-preview")
	_key(KEY_E)
	await _frames(3)
	_check(game.district.met_lan and game.activity_id == "resident" and not focus.visible, "人物框选实际交谈，交谈遮罩隐藏框选")
	_key(KEY_ESCAPE)
	for point: Vector2 in [Vector2(player.position.x, 740), Vector2(1060, 740), Vector2(1060, 1050)]:
		_check(await _walk_to(point), "沿人物南侧离开工厂前往设备棚：%s" % point)
	await _interact_at(game.world.ACTIVITIES.parts)
	await _expect(focus, "activity", "parts")
	_check(game.meter_parts_collected and focus.target.label == "检查零件空箱", "实际拾取后框选动作随空箱状态更新")
	_check(await _walk_to(Vector2(1060, 1100)), "实际走到新路口牌回收范围外的空地")
	await _frames(3)
	_check(not focus.visible and focus.target.is_empty(), "没有附近目标时不画远处任务标记")
	# 以下明确布置换岗、遮挡与地区边界；全部状态取得另由新调查 campaign 验证。
	game.district.hoist.raised = true
	game.district.hoist.progress = 1.0
	game.district._sync_resident()
	_place(Vector2(874, 535))
	await _expect(focus, "activity", "factory_winch")
	await _capture("interaction-winch-nearest-preview")
	game.markers.points[1] = game.district.hoist.POINTS.factory_winch + Vector2(0, 8)
	await _expect(focus, "activity", "factory_winch")
	_check(player.position.distance_to(game.markers.points[1]) < game.markers.RECOVER_REACH, "遮挡样本在真实回收距离内，不能因太远冒充射线遮挡")
	_check(game.markers.nearest_marker() == -1, "设备后被遮挡的标记不抢占 E 或框选")
	game.markers.points.clear()
	_place(Vector2(854, 530))
	await _expect(focus, "activity", "resident")
	_check(focus.target.bounds.has_point(game.district.resident_body.global_position), "人物换岗后框选跟随实际位置")
	_place(Vector2(970, 410))
	await _expect(focus, "activity", "factory_recorder")
	_check(focus.target.bounds.get_center() == game.district.hoist.cargo_position(), "吊箱框选与实际提升位置同源")
	game.district.archive_found = true
	game._travel_region("reservoir")
	_place(Vector2(5343, 955))
	await _expect(focus, "activity", "reservoir_service_latch")
	_place(Vector2(5325, 935))
	await _expect(focus, "activity", "reservoir_service_cache")
	game.reservoir.service.latched = true
	game.reservoir._sync_keeper()
	_place(Vector2(5300, 1120))
	await _expect(focus, "activity", "keeper")
	_check(focus.target.bounds.has_point(game.reservoir.resident_body.global_position), "水库人物换岗也跟随实际位置")
	game.reservoir.archive_found = true
	game._travel_region("station")
	_place(Vector2(7800, 1000))
	await _expect(focus, "activity", "station_terminal")
	root.size = Vector2i(960, 600)
	var feedback: String = game.hint.text
	_check(game.message_remaining > 0.0 and not feedback.is_empty(), "字号切换前有近期现场反馈")
	game._set_preference(true, "large_text")
	await _frames(4)
	_check(game.hint.text == feedback, "字号调整保留仍在显示的反馈，不短暂变为空白")
	_key(KEY_ESCAPE)
	await _frames(3)
	_key(KEY_ESCAPE)
	await _expect(focus, "activity", "station_terminal")
	await _check_pixel(focus)
	await _capture("interaction-terminal-small-preview")
	for code: Key in [KEY_M, KEY_TAB, KEY_H, KEY_ESCAPE]:
		_key(code)
		await _frames(3)
		var panel: Control = {KEY_M: game.map_panel, KEY_TAB: game.journal_panel, KEY_H: game.help_panel, KEY_ESCAPE: game.pause_panel}[code]
		_check(panel.visible and paused and not focus.visible and focus.target.is_empty(), "地图/记录/手册/暂停实际打开并隐藏框选：%s" % code)
		_key(KEY_ESCAPE)
		await _expect(focus, "activity", "station_terminal")
	player.movement_locked = true
	await _frames(3)
	_key(KEY_E)
	await _frames(3)
	_check(not focus.visible and not game.activity_panel.visible, "行动锁定时不框选、不响应 E")
	player.movement_locked = false
	game.road.waiting_for_release = true
	# 直接查询边界，不把被下一物理步自动释放的状态当作持续等待。
	_check(game._interaction_target().is_empty(), "等待松开方向键时不发布不能执行的 E 目标")
	game.road.waiting_for_release = false
	game.station.met_shen = true
	game.station.records_read = true
	_check(game.station.choose("published"), "明确的交接单方案边界可配置")
	_place(game.aftermath.BOARDS.station + Vector2(0, 40))
	await _expect(focus, "activity", "aftermath")
	_key(KEY_E)
	await _frames(3)
	_check(game.activity_panel.visible and game.activity_id == "aftermath" and not focus.visible, "终章交接单的框选和实际 E 一致")
	_key(KEY_ESCAPE)
