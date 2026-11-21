extends "res://tests/slice.gd"

const Chapter := preload("res://scripts/chapter_one.gd")
const GameUI := preload("res://scripts/game_ui.gd")

var shorts: Array[String] = []

func _lead() -> Dictionary:
	return game._current_lead()

func _expect(label: String, fragment: String = "") -> Dictionary:
	await _frames(3)
	var lead := _lead()
	var short: String = lead.short
	_check(not short.is_empty() and short.length() <= 22, label + "：短目标非空且不超过22字（%s）" % short)
	_check(fragment.is_empty() or fragment in short, label + "：短目标说明当前动作 " + fragment)
	_check(lead.region in ["opening", "district", "reservoir", "station"] and not str(lead.detail).is_empty(), label + "：地区明确且保留原长句")
	var bounds: Rect2 = game.prologue.RECT if lead.region == "opening" else Rect2(0, 0, 2600, 1800)
	_check(lead.point == null or bounds.has_point(lead.point), label + "：目标点在所属地区范围内")
	_check(str(lead.route).is_empty() == (lead.region == game._lead_here()), label + "：只在跨地区时给出去法")
	_check(game.opening_goal.visible and game.opening_goal.text == short, label + "：非模态时HUD常驻线索行")
	# HUD v2 folds the route line away a few seconds after a change; the text stays current and never shows when empty.
	_check(game.lead_route.text == lead.route and (not game.lead_route.visible or not str(lead.route).is_empty()), label + "：去法行与线索一致")
	_check(root.get_visible_rect().encloses(game.opening_goal.get_global_rect()) and game.opening_goal.size.y + 1 >= game.opening_goal.get_minimum_size().y, label + "：线索行完整在屏内")
	if not shorts.has(short):
		shorts.append(short)
	return lead

func _place(point: Vector2) -> void:
	super._place(point)
	game._frame_player()
	var camera: Camera2D = player.get_node("Camera2D")
	camera.reset_smoothing()
	camera.force_update_scroll()

func _gap(label: String) -> void:
	var mark: Dictionary = game._lead_field_mark()
	var top: Vector2 = game.get_viewport().get_canvas_transform() * mark.get("anchor", Vector2.ZERO)
	if mark.has("actor") and mark.actor.caption_visible():
		top.y = minf(top.y, game.lead_marker.caption_baseline(mark.actor) - preload("res://scripts/art.gd").font().get_ascent(game.lead_marker.NAME_SIZE))
	var gap: float = top.y - game.lead_marker.marker_bottom().y
	_check(game.lead_marker.mode == "marker" and gap >= 0.0 and gap <= 8.0 and absf(top.x - game.lead_marker.marker_bottom().x) < 0.5, label + "：菱形下尖紧贴目标上沿（%.1f 像素）" % gap)

func _modal_hides(label: String) -> void:
	await _frames(2)
	_check(not game.opening_goal.visible and not game.lead_route.visible and game.lead_marker.mode.is_empty(), label + "打开时隐藏线索行与现场标记")

func _run() -> void:
	var small: bool = OS.get_cmdline_user_args().has("--small")
	root.size = Vector2i(960, 600) if small else Vector2i(1280, 800)
	create_timer(240.0).timeout.connect(func() -> void:
		push_error("线索指引测试超时")
		quit(1)
	)
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	_check(game.preferences.values.lead_guide and game.preference_toggles.lead_guide.button_pressed, "线索指引默认开启并有设置开关")
	if small:
		game._set_preference(true, "large_text")
		await _frames(2)
	await _modal_hides("开场自语")
	_key(KEY_ESCAPE)
	await _frames(3)
	var lead := await _expect("清点间未分开", "湿纸")
	_check(lead.target == "plate" and lead.point == game.prologue.POINTS.plate, "目标点取自清点间既有交互点")
	_check(game.lead_marker.mode == "marker", "同屏目标上方显示现场标记")
	await _gap("清点间湿纸")
	await _capture("lead-room-marker")
	game.prologue.awakened = true
	await _expect("清点间纸又贴回", "与旧铜盘分开")
	_check(game.hud.lead_expand_left > 0.0 and game.hud.lead_tag.modulate.a > 0.99, "目标变化时线索签展开并恢复全不透明")
	await _capture("lead-change-highlight")
	await _frames(300)
	_check(game.hud.lead_expand_left == 0.0 and not game.lead_route.visible, "约4秒后收回为一行")
	game.prologue.contact = false
	await _expect("清点间冷影未散", "残单")
	game.prologue.receipt_taken = true
	await _expect("清点间凭条已收", "急信")
	game.prologue.request_read = true
	await _expect("清点间可出发", "动身前往山口")
	_check(game._save_progress(), "清点间进度可保存")
	await _resume_fixture()
	await _frames(3)
	_check(game.opening_goal.visible and "动身前往山口" in game.opening_goal.text and game.hud.lead_expand_left == 0.0, "读档后的首次显示不算目标变化")
	game.prologue.departed = true
	game._depart_opening()
	lead = await _expect("出门先看留字", "前人留字")
	_check(lead.target == "briefing" and lead.point == game.world.ACTIVITIES.briefing, "初到山口线索指向前院木屋留字")
	game.investigation.add_fact("briefing", "已读前院木屋前人留字。")
	lead = await _expect("出门找林岚", "南墙外")
	_check(lead.region == "district" and lead.target == "resident" and lead.point == game.district.resident_body.position, "林岚线索指向她的实际岗位")
	_place(game.district.resident_body.global_position + Vector2(0, 120))
	await _frames(4)
	_check(game.lead_marker.mode == "marker" and game.lead_marker.safe_rect().has_point(game.lead_marker.screen_point), "林岚在屏内时头顶显示标记")
	await _gap("林岚")
	var lan: Node2D = game.district.resident_body
	var caption_top: float = game.lead_marker.caption_baseline(lan) - preload("res://scripts/art.gd").font().get_ascent(game.lead_marker.NAME_SIZE)
	# HUD v2 shows a name only while the player is lined up with that person; from here the marker sits on her head.
	_check(not lan.caption_visible() and absf(game.lead_marker.screen_point.y - (game.get_viewport().get_canvas_transform() * lan.to_global(Vector2(0, lan.mark_top()))).y) < 0.5 and caption_top < game.lead_marker.screen_point.y, "未对准时不显示林岚名牌，标记贴头顶")
	await _capture("lead-district-marker")
	_place(game.district.resident_body.global_position + Vector2(0, 60))
	await _frames(4)
	_check(game._interaction_target().get("id") == "resident" and game.lead_marker.mode.is_empty(), "E 交互框选中目标时标记让位")
	_key(KEY_TAB)
	await _modal_hides("调查记录")
	_check(game.journal_lead_title.text == "当前线索：" + str(lead.short) and game.journal_lead_detail.text == lead.detail and game.journal_lead_title.is_visible_in_tree(), "调查记录固定显示当前线索块")
	var parsed: String = game.journal_text.get_parsed_text()
	_check("异常初现" in parsed and "[b]" not in parsed and "[/b]" not in parsed, "调查记录不外露 BBCode 标记")
	_check("清退04" in parsed and "急信" in parsed, "凭条与口信原文照常显示")
	await _capture("lead-journal")
	_key(KEY_TAB)
	await _frames(2)
	_key(KEY_M)
	await _modal_hides("地图")
	_check(game.field_map.lead_mark().get("label") == "线索" and game.field_map.lead_mark().get("point") == lead.point, "地图在同地区目标处标“线索”")
	await _capture("lead-map")
	_key(KEY_M)
	await _frames(2)
	_key(KEY_ESCAPE)
	await _modal_hides("暂停菜单")
	_key(KEY_ESCAPE)
	await _frames(2)
	game.district.met_lan = true
	_place(Vector2(480, 1050))
	lead = await _expect("去找水塔图纸", "监测点")
	_check(lead.point == game.field_map.landmarks()["监测点"] and not game.field_map.landmarks().has("旧建筑"), "未到旧建筑前线索只指向已知监测点")
	_check(game.field_map.lead_mark().get("point") == game.field_map.landmarks()["监测点"], "地图线索落在已知地标，不暴露旧院")
	await _frames(3)
	var safe: Rect2 = game.lead_marker.safe_rect()
	_check(game.lead_marker.mode == "arrow" and safe.grow(1).has_point(game.lead_marker.screen_point), "屏外目标在屏幕边缘画方位箭头")
	for index: int in 2:
		_check(not game.hud_panels[index].get_global_rect().has_point(game.lead_marker.screen_point), "边缘箭头避开 HUD 角落 %d" % index)
	await _capture("lead-edge-arrow")
	game._set_preference(false, "lead_guide")
	await _frames(3)
	_check(not game.opening_goal.visible and game.lead_marker.mode.is_empty() and game.field_map.lead_mark().is_empty(), "关闭指引后线索行、现场与地图标记都不显示")
	await _capture("lead-guide-off")
	_key(KEY_TAB)
	await _frames(2)
	_check(game.journal_lead_title.text == "当前线索：" + str(lead.short), "关闭指引后调查记录仍保留当前线索")
	_key(KEY_TAB)
	await _frames(2)
	game._set_preference(true, "lead_guide")
	game.investigation.add_fact("visited_O", "已亲自抵达隐藏旧建筑。")
	lead = await _expect("压制旧院水塔", "异常溢出")
	_check(lead.target == "tower_rift" and lead.point == game.world.RIFT_POINT, "到旧院后线索先指向水塔裂隙")
	game.investigation.add_fact("rift_suppressed", "已压制水塔下的异常溢出。")
	lead = await _expect("搜寻老陈下落", "老陈")
	_check(lead.target == "watch" and lead.point == game.world.ACTIVITIES.watch, "压制后线索指向怀表落点")
	game.investigation.add_fact("watch_picked", "已取得老陈的怀表。")
	lead = await _expect("带怀表见林岚", "林岚")
	_check(lead.target == "resident", "怀表在手时先找林岚")
	game.district.watch_returned = true
	_place(Vector2(2010, 1605))
	await _frames(3)
	_key(KEY_E)
	await _frames(3)
	await _close_document()
	await _frames(2)
	var hint: Label = game.hint
	_check(hint.text == "已收入调查记录，可按 Tab 重读。", "读完纸本后底部提示不再放全文")
	_check(root.get_visible_rect().encloses(hint.get_global_rect()) and hint.get_line_count() * hint.get_line_height() <= hint.size.y, "关闭纸本后提示完整可读")
	await _capture("lead-paper-closed-hint")
	lead = await _expect("带对照去水库", "周弥")
	_check(lead.region == "reservoir" and lead.route == "在回声水库 · 据点南侧出发牌可前往", "目标在其他地区时给出去法")
	_check(game.field_map.lead_mark().get("label") == "前往回声水库" and game.field_map.lead_mark().get("point") == game.world.ACTIVITIES.expedition, "地图把跨地区线索标在本地出发牌")
	_check(game.lead_marker.mode.is_empty(), "跨地区时不在现场标记")
	await _capture("lead-other-region")
	game._travel_region("reservoir")
	lead = await _expect("水库交对照", "周弥")
	_check(lead.target == "keeper" and lead.point == game.reservoir.resident_body.position, "周弥线索指向其实际岗位")
	_place(game.reservoir.resident_body.global_position + Vector2(0, 150))
	await _frames(4)
	var anchor: Vector2 = game.get_viewport().get_canvas_transform() * game._lead_field_mark().anchor
	_check(game.lead_marker.mode == "marker" and absf(game.lead_marker.screen_point.x - anchor.x) < 0.5 and game.lead_marker.screen_point.y <= anchor.y + 0.5 and anchor.y < (game.get_viewport().get_canvas_transform() * player.global_position).y, "目标人物在屏内时头顶显示标记")
	await _gap("周弥")
	await _capture("lead-field-marker")
	game.investigation.add_fact("keeper_materials", "已当面将山口检修对照交给周弥。")
	lead = await _expect("泵房原附页", "泵房")
	_check(lead.point == game.reservoir.POINTS.reservoir_archive, "泵房目标取自既有交互点")
	game.reservoir.archive_found = true
	lead = await _expect("前往校准站", "校准站")
	_check(lead.route == "在山顶校准站 · 先从码头返回据点再前往" and game.field_map.lead_mark().get("point") == game.reservoir.POINTS.reservoir_return, "水库到校准站的去法与码头标记")
	game._travel_region("station")
	lead = await _expect("未进站房", "北侧栈道")
	_check(lead.point == game.field_map.landmarks()["北侧栈道"] and not game.field_map.landmarks().has("沈砚"), "未到站房前线索只指向已知栈道")
	game.station.records_read = true
	lead = await _expect("找沈砚", "沈砚")
	game.station.met_shen = true
	await _expect("交接附件", "沈砚")
	for step: Array in [["shen_handover", "求助副本"], ["help_dispatched", "检修班"], ["help_courier", "回信"], ["contact_reply", "搬运登记"], ["clearance_register", "回单"], ["meeting_prepared", "约见回单"], ["meeting_notified", "联络员"]]:
		game.investigation.add_fact(step[0], "测试推进：" + str(step[0]))
		lead = await _expect("主线 " + str(step[0]), step[1])
		var direct: bool = step[0] in ["contact_reply", "meeting_prepared"]
		_check(("可随检修班直达，或经据点前往" in str(lead.route)) == direct, "只在检修班直达真实可用时写直达去法：" + str(step[0]) + " " + str(lead.route))
		if lead.region != game.region and lead.region != "opening":
			game._travel_region(lead.region)
			await _expect("到达 " + str(step[0]), step[1])
	game.verification.arrive()
	lead = await _expect("许澄到场", "许澄")
	_check(lead.target == "liaison" and lead.region == "reservoir", "许澄线索指向东岸来访位")
	game.investigation.add_fact("liaison_met", game.verification.MET)
	await _expect("出示原页", "许澄")
	game.verification.state.documents = true
	await _expect("同回清点间", "清点间")
	game.verification.state.active = true
	game.prologue.set_active(true)
	player.position = game.prologue.position + game.prologue.START_POSITION
	game.verification._sync_actor()
	game._set_camera_region()
	lead = await _expect("清点间核物", "旧盘")
	_check(lead.region == "opening" and lead.target == "plate", "核物线索指向原台边")
	game.investigation.add_fact("object_provenance", game.verification.PROVENANCE)
	await _expect("说明冷影", "冷影")
	game.verification.state.reported = true
	await _expect("开始对照", "对照")
	game.verification.state.phase = "blind"
	lead = await _expect("比较封套一", "封套")
	_check(lead.target == "sleeve_0", "先指向尚未比较的封套")
	game.verification.state.observed = 1
	lead = await _expect("比较封套二", "封套")
	_check(lead.target == "sleeve_1", "再指向另一件封套")
	game.verification.state.observed = 3
	lead = await _expect("指认", "指认")
	_check(lead.point == null, "两件都比较后不替玩家指出盘在哪一件")
	for phase: Array in [["reveal", "换位"], ["ready_contact", "接触"], ["contact", "放回"], ["touching", "分开"], ["separated", "变化"]]:
		game.verification.state.phase = phase[0]
		await _expect("核验 " + str(phase[0]), phase[1])
	game.verification.state.phase = "complete"
	game.investigation.add_fact("perception_verified", game.verification.VERIFIED)
	await _expect("核验完成", "余货")
	game.investigation.add_fact("remainder_trace", Chapter.TEXT.remainder_trace)
	lead = await _expect("清点间内的下一步", "束签")
	_check(lead.route == "在回声水库 · 从门口随许澄返回" and game.field_map.lead_mark().is_empty(), "清点间内的跨地区去法")
	game.verification.leave()
	game._set_camera_region()
	for id: String in Chapter.PRE:
		if game.chapter.has_fact(id):
			continue
		lead = await _expect("第一章 " + id)
		if lead.region != game.region and lead.region != "opening":
			game._travel_region(lead.region)
			lead = await _expect("第一章到达 " + id)
		if id == "transfer_stopped":
			game.chapter.state.plan = "quiet"
			lead = await _expect("消音方案", "消音闸")
			_check(lead.point == game.reservoir.POINTS.reservoir_muffle, "消音方案先指向消音闸")
			game.reservoir.silenced = true
			lead = await _expect("消音后停拆", "分线器")
		if id == "people_safe":
			_check("陪周弥" in lead.short and lead.target == "keeper", "护送途中线索跟随周弥")
			game.chapter.state.escort_step = Chapter.ESCORT.size()
			await _expect("到达停步点", "当面确认")
		if id == "custody_origin":
			game.verification.state.active = true
			game.prologue.set_active(true)
			player.position = game.prologue.position + game.prologue.START_POSITION
			game.verification._sync_actor()
			lead = await _expect("原台边保管", "纸盘")
			_check(lead.target == "plate" and lead.region == "opening", "原台边保管指向旧盘")
			game.verification.leave()
			game._set_camera_region()
		game.investigation.add_fact(id, Chapter.TEXT[id])
		if id == "site_mandate":
			game.chapter.state.plan = "bank"
		if id == "transfer_stopped":
			game.chapter.state.escort_start = "bank"
	await _frames(3)
	_check(_lead().short.is_empty() and not game.opening_goal.visible, "第一章收束后线索行退回现状")
	_key(KEY_TAB)
	await _frames(2)
	_check(game.journal_lead_detail.text == "暂无主线线索，可自由调查。", "无主线线索时记录块给出自由调查说明")
	_key(KEY_TAB)
	await _frames(2)
	print("LEAD_SHORTS=" + JSON.stringify(shorts))
	game.road.cue.stop()
	game.reservoir.cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path.get_basename() + "_legacy.json"
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	_check(_lead().short.is_empty() and not game.opening_goal.visible and game.field_map.lead_mark().is_empty(), "旧式非主线调查不显示线索")
	game.road.cue.stop()
	game.reservoir.cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Lead guidance: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
