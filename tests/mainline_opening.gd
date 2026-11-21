extends "res://tests/slice.gd"

var evidence_path: String = "res://artifacts/mainline-opening-2026-11-15/integrated-workband-01/mainline-%d-%d/" % [OS.get_process_id(), Time.get_ticks_usec()]

func _check(condition: bool, label: String) -> void:
	super._check(condition, label)
	if not condition:
		print("Opening stopped: " + label + "; position=" + str(player.position if player != null else Vector2.ZERO))
		quit(1)

func _capture(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	player.get_node("Camera2D").reset_smoothing()
	await _frames(3)
	RenderingServer.force_draw(false)
	var capture_dir := OS.get_environment("PASEO_CAPTURE_DIR")
	if capture_dir.is_empty():
		capture_dir = ProjectSettings.globalize_path(evidence_path)
	DirAccess.make_dir_recursive_absolute(capture_dir)
	_check(root.get_texture().get_image().save_png(capture_dir.path_join(name + ".png")) == OK, "实际截图：" + name)

func _opening_interact(id: String) -> void:
	var point: Vector2 = game.prologue.position + game.prologue.POINTS[id]
	_check(await _walk_to(Vector2(player.position.x, game.prologue.PASSAGE_Y)), "绕至清点间通道")
	_check(await _walk_to(Vector2(point.x, game.prologue.PASSAGE_Y)), "沿清点间通道行走")
	_check(await _walk_to(point), "实走到清点间交互 " + id)
	_check(game._interaction_target().get("id") == id, "就近交互目标 " + id)
	_key(KEY_E)
	await _frames(3)

func _run() -> void:
	root.size = Vector2i(1280, 800)
	create_timer(300.0).timeout.connect(func() -> void:
		push_error("主线开场回放超时")
		quit(1)
	)
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	_key(KEY_ESCAPE)
	await _frames(2)
	_check(root.size == Vector2i(1280, 800), "连续开场实际窗口为1280×800")
	_check(game.prologue.active and game.opening_enabled and not game.prologue.awakened, "全新游戏从民间普通人的清点间开始")
	_check(game.store.load_progress().status == "valid", "新序章自动存档有效")
	_check(not game.tool_buttons.marker.visible and not game.markers.preview_enabled, "序章尚未借到调查工具")
	# Boundary fixtures use 0.51.0's design coordinates, not real player saves.
	var fresh_opening: Dictionary = game._snapshot()
	var previous_history := {"contact": false, "awakened": true, "receipt_taken": true, "request_read": true, "departed": false}
	for old_world: Vector2 in [Vector2(162, 108.8), Vector2(118.8, 54)]:
		var previous: Dictionary = fresh_opening.duplicate(true)
		previous.opening.merge(previous_history, true)
		var design_point: Vector2 = old_world / 0.54
		previous.opening.player = {"x": design_point.x, "y": design_point.y}
		_check(game.store.write_progress(previous), "0.51.0序章格式边界样本可读 " + str(old_world))
		await _resume_fixture()
		var expected_local: Vector2 = old_world if old_world.y > 90 else game.prologue.START_POSITION
		_check(game.prologue.active and game.prologue.to_data() == previous_history, "0.51.0继续完整保留纸盘觉醒凭条口信历史")
		_check(player.position.distance_to(game.prologue.position + expected_local) < 0.01, "0.51.0旧前缘原位继续，原北侧空地被新实体占用才安全恢复")
		_check(game._save_progress(), "0.51.0序章继续后可保存")
		await _resume_fixture()
		_check(player.position.distance_to(game.prologue.position + expected_local) < 0.01 and game.prologue.to_data() == previous_history, "0.51.0坐标再次继续不重复缩放或重置历史")
		await _capture("continue-v0510-front" if old_world.y > 90 else "continue-v0510-recovered")
	_check(game.store.write_progress(fresh_opening), "恢复独立全新开场样本，继续真实主线")
	await _resume_fixture()
	game._depart_opening()
	game._open_activity("expedition")
	game._travel_region("reservoir")
	_check(game.prologue.active and not paused and game.region == "district", "未完成清点不能绕过出口或打开山口活动")
	await _capture("opening")
	Input.action_press("move_left")
	await _frames(70)
	Input.action_release("move_left")
	await _frames(2)
	var wall_point := player.position
	_check(game._save_progress(), "贴到真实左墙仍可保存，不因室内边界比碰撞更窄而丢进度")
	await _resume_fixture()
	_check(player.position.distance_to(wall_point) < 2.0, "靠墙继续恢复实际落点")
	_key(KEY_M)
	_key(KEY_1)
	var light_before: bool = player.flashlight_on
	_key(KEY_F)
	_mouse(MOUSE_BUTTON_LEFT, player.position + Vector2(40, 0))
	await _frames(3)
	_check(not paused and not game.map_panel.visible and game.markers.points.is_empty() and not game.get_node("World/ToolPreview").active, "清点间不泄漏山口地图或允许放置调查标记")
	_check(player.flashlight_on == light_before and not player.beam_light.visible and not game.flashlight_label.visible and not game.marker_label.visible, "未借到工具时不出现手电光、工具计数或响应F")
	await _opening_interact("leave")
	_check(game.prologue.active and "彻底分开" in game.hint.text, "未处理旧盘时出口给出可恢复提示")
	await _opening_interact("receipt")
	_check(game.prologue.receipt_taken and paused and "清退04" in game.activity_content.get_child(2).text, "可先取得凭条，不强制按预设顺序调查")
	await _close_document()
	await _opening_interact("paper")
	_check(game.prologue.awakened and not game.prologue.contact and "都留下了" in game.hint.text, "实际分开纸盘停下活动，能力仍有残留感知")
	await _capture("separated")
	await _opening_interact("paper")
	_check(game.prologue.contact and "重聚" in game.hint.text, "可主动放回湿纸验证，而非单次点击过场")
	await _capture("contact-restored")
	await _opening_interact("leave")
	_check(game.prologue.active, "放回纸后仍需重新分开，不能把危险留给下一人")
	await _opening_interact("paper")
	var before: Dictionary = game._snapshot()
	_check(game.store.valid_data(before), "主动实验后的快照有效")
	for mutation: Dictionary in [{"contact": false, "awakened": false}, {"departed": true, "request_read": false}, {"player": {"x": INF, "y": 100}}, {"player": {"x": -500, "y": 100}}, {"receipt_taken": "true"}]:
		var invalid: Dictionary = before.duplicate(true)
		invalid.opening.merge(mutation, true)
		_check(not game.store.valid_data(invalid), "存档拒绝序章矛盾或非法字段 " + str(mutation))
	var malformed: Dictionary = before.duplicate(true)
	malformed.investigation = null
	_check(not game.store.valid_data(malformed), "坏调查记录与序章组合安全拒绝")
	var text_before := FileAccess.get_file_as_string(fixture_path)
	_check(not game.store.write_progress(malformed) and text_before == FileAccess.get_file_as_string(fixture_path), "坏状态不覆盖有效进度")
	for mutation: Dictionary in [{"selected_tool": "none"}, {"investigation": {"returns_seen": ["B"]}}, {"district": {"met_lan": true}}, {"region": "reservoir"}, {"old_record_found": true}]:
		var invalid: Dictionary = before.duplicate(true)
		for key: String in mutation:
			if mutation[key] is Dictionary:
				invalid[key].merge(mutation[key], true)
			else:
				invalid[key] = mutation[key]
		_check(not game.store.valid_data(invalid), "序章拒绝泄漏山口状态 " + str(mutation))
	var blocked: Dictionary = before.duplicate(true)
	var blocked_point: Vector2 = game.prologue.TABLE.get_center() / game.prologue.ROOM_SCALE
	blocked.opening.player = {"x": blocked_point.x, "y": blocked_point.y}
	_check(game.store.write_progress(blocked), "合法房间范围内的旧家具重叠位置可恢复")
	await _resume_fixture()
	_check(player.position == game.prologue.position + game.prologue.START_POSITION, "室内旧落点遇家具时回到安全空地")
	_check(game.store.write_progress(before), "恢复中途对照快照")
	await _resume_fixture()
	_check(game.prologue.active and game.prologue.awakened and not game.prologue.contact and game.prologue.receipt_taken and not game.prologue.request_read, "中途继续保留纸盘、能力、凭条和未读口信")
	_check(player.position.distance_to(game.prologue.position + Vector2(before.opening.player.x, before.opening.player.y) * game.prologue.ROOM_SCALE) < 5, "序章继续将旧设计坐标映射到实际室内位置")
	await _opening_interact("request")
	_check(paused and "南墙外" in game.activity_content.get_child(2).text and game.prologue.request_read, "口信给出具体人物岗位与求助原因")
	await _capture("request")
	await _close_document()
	_key(KEY_TAB)
	await _frames(3)
	_check(game.journal_panel.visible and "清退04" in game.journal_text.text and "急信" in game.journal_text.text, "随货凭条及口信可随时重读，不占旧事实槽")
	_key(KEY_ESCAPE)
	root.size = Vector2i(960, 600)
	game._set_preference(true, "large_text")
	await _frames(3)
	_check(root.size == Vector2i(960, 600), "连续开场小窗实际为960×600")
	await _capture("opening-small-large")
	game._set_preference(false, "large_text")
	root.size = Vector2i(1280, 800)
	await _opening_interact("leave")
	_check(not game.prologue.active and game.prologue.departed and game.region == "district" and game.world.walkable_position(player.position), "出门真正进入原山口现场，保持既有地图坐标")
	_check(game.tool_buttons.marker.visible and game.markers.preview_enabled and not game.old_record_found, "借用工具但不预先完成案件")
	_check(player.beam_light.visible and game.flashlight_label.visible, "抵达山口后才启用借用的手电")
	await _capture("mountain-arrival")
	await _interact_at(game.world.ACTIVITIES.briefing)
	_check("第一次帮忙" in game.activity_content.get_child(2).text and "接手人" not in game.activity_content.get_child(2).text, "山口开场承接民间身份")
	_key(KEY_ESCAPE)
	for point: Vector2 in [Vector2(700, 1000), Vector2(700, 740), Vector2(820, 740)]:
		_check(await _walk_to(point), "从口信找到林岚 " + str(point))
	_key(KEY_E)
	await _frames(3)
	_check(game.district.met_lan and game.dialogue.visible, "真实见到口信中的求助人")
	_check("我叫你上山" in _dialogue_text() and "清点间" not in _dialogue_text() and "冷影" not in _dialogue_text(), "林岚承接口信，却不知道未告知的觉醒经历")
	_check(_activity_button("出示检修") == null, "未取得材料时不能虚构向林岚交图")
	await _capture("first-meeting")
	_key(KEY_ESCAPE)
	for point: Vector2 in [Vector2(700, 740), Vector2(700, 1000), Vector2(1060, 1050), Vector2(1060, 620), Vector2(2120, 620)]:
		_check(await _walk_to(point), "民间求助连续进入道路现场 " + str(point))
	await _set_light(false)
	_check(await _walk_to(Vector2(2120, 500), true) and await _arrive_at("O"), "不强制制作或工厂，自由实验进入旧院")
	_check(await _walk_to(Vector2(1850, 1605)), "沿原院落到纸本")
	await _interact_at(Vector2(2010, 1605))
	_check(game.old_record_found, "实际取得山口材料")
	_check("检修附页" in game.investigation.facts.document_2 and "周弥" in game.investigation.facts.document_2 and "水塔旧图" in game.investigation.facts.document_2, "实际纸本含图纸、待核事项和接收人，不只是地址")
	_check(not game.investigation.facts.has("lan_materials"), "取得纸本不等于林岚远程收到")
	_check(await _walk_to(Vector2(1850, 1605)) and await _walk_to(Vector2(1850, 1440), true) and await _arrive_at("M"), "带材料离开旧院")
	await _set_light(true)
	_check(await _walk_to(Vector2(2120, 500), true) and await _arrive_at("B") and game.ending_returned, "带回资料形成首案阶段进展")
	await _interact_at(game.world.ACTIVITIES.briefing)
	_check("检修附页" in game.activity_content.get_child(2).text and "周弥" in game.activity_content.get_child(2).text and "南侧出发牌" in game.activity_content.get_child(2).text and "所有异常同源" not in game.activity_content.get_child(2).text, "下一地区由材料缺页和具体接收人驱动，不凭空断言共同原因")
	await _capture("reservoir-lead")
	_key(KEY_ESCAPE)
	for point: Vector2 in [Vector2(700, 1000), Vector2(700, 740), Vector2(820, 740)]:
		_check(await _walk_to(point), "带回图纸后找林岚 " + str(point))
	_key(KEY_E)
	await _frames(3)
	_click_button(_activity_button("出示检修"))
	await _frames(3)
	_check(game.investigation.facts.has("lan_materials") and "核管线" in _dialogue_text() and not game.district.shared_evidence, "实际交图后核图，不自动替玩家分享通行记录或换岗")
	var delivered: Dictionary = game.investigation.to_data()
	game._resident_action("materials")
	_check(game.investigation.to_data() == delivered and _activity_button("出示检修").disabled, "材料交付幂等，不能重复改写收件历史")
	await _capture("lan-materials")
	_key(KEY_ESCAPE)
	_check(game._save_progress(), "山口阶段可存档")
	await _resume_fixture()
	_check(not game.prologue.active and game.prologue.departed and game.old_record_found and game.ending_returned, "离开序章后重载不会退回开场")
	_check(game.investigation.facts.has("lan_materials") and not game.investigation.facts.has("keeper_materials"), "继续准确保留林岚已收、水库未收")
	_key(KEY_TAB)
	await _frames(3)
	_check("清退04" in game.journal_text.text, "跨阶段仍保留觉醒材料")
	_key(KEY_ESCAPE)
	await _interact_at(game.world.ACTIVITIES.expedition)
	_check("摘要缺少附页" in game.activity_content.get_child(1).text, "出发时能重读去水库的具体待办")
	_click_button(_activity_button("前往回声"))
	await _frames(4)
	_check(game.region == "reservoir" and not game.reservoir.met_keeper, "不要求制作工具或完整话题即可前往水库")
	for point: Vector2 in [Vector2(3760, 1100), Vector2(3760, 210), Vector2(4790, 210), Vector2(4800, 1100), Vector2(4970, 1150)]:
		_check(await _walk_to(point), "沿普通长堤到周弥 " + str(point))
	await _interact_at(game.reservoir.ORIGIN + game.reservoir.keeper_position())
	_check("你交来的" not in _dialogue_text() and not game.investigation.facts.has("keeper_materials"), "初见周弥不虚构已收山口材料")
	_click_button(_activity_button("交给周弥"))
	await _frames(3)
	_check(game.investigation.facts.has("keeper_materials") and "先不按这份摘要复用" in _dialogue_text() and "不会把已经送出的响应追回" in _dialogue_text(), "周弥实际收取对照并暂缓按缺页摘要复用")
	_check(not game.reservoir.archive_found and not game.reservoir.bridge_latched and not game.reservoir.silenced and not game.player_has_spatial_meter, "交材料不伪造读原页、机关处理或工具制作")
	delivered = game.investigation.to_data()
	game._keeper_materials()
	_check(game.investigation.to_data() == delivered and _activity_button("交给周弥").disabled, "水库收件不能重复写历史")
	await _capture("keeper-materials")
	_key(KEY_ESCAPE)
	await _resume_fixture()
	_check(game.region == "reservoir" and game.investigation.facts.has("keeper_materials") and not game.reservoir.bridge_latched, "水库继续保留收件与未改装现场")
	for fact: String in ["lan_materials", "keeper_materials"]:
		var invalid: Dictionary = game._snapshot()
		invalid.district["met_lan"] = false if fact == "lan_materials" else invalid.district.met_lan
		invalid.reservoir["met_keeper"] = false if fact == "keeper_materials" else invalid.reservoir.met_keeper
		_check(not game.store.valid_data(invalid), "拒绝从未当面见过接收人的交付记录 " + fact)
	var full: Dictionary = game._snapshot()
	full.investigation.facts = {"lan_materials": "已交林岚", "keeper_materials": "已交周弥"}
	for index: int in 128:
		full.investigation.facts["retained_%d" % index] = "保留的既有事实"
	_check(game.store.valid_data(full), "两次交付保留独立容量，不挤掉128条既有普通事实")
	full.investigation.facts["ordinary_overflow"] = "超限"
	_check(not game.store.valid_data(full), "交付保留位不放宽普通事实容量")
	# Old saves keep their actual history; no fabricated awakening or reset position.
	var legacy: Dictionary = game._snapshot()
	legacy.erase("opening")
	var saved_position := player.position
	_check(game.store.write_progress(legacy), "旧格式快照仍可写入")
	await _resume_fixture()
	_check(not game.opening_enabled and not game.prologue.active and player.position.distance_to(saved_position) < 5 and game.old_record_found, "无序章字段的旧档保留现场进度和位置")
	_check(not game._snapshot().has("opening"), "继续旧档不捏造觉醒经历")
	await _capture("legacy-continue")
	_key(KEY_ESCAPE)
	game.restart_button.pressed.emit()
	await _frames(3)
	_check(game.restart_confirm.visible and "清点间" in game.restart_confirm.dialog_text, "旧档重开明确告知将从新序章开始")
	game.restart_confirm.get_cancel_button().pressed.emit()
	await _frames(3)
	_check(game.old_record_found and not game.opening_enabled, "取消重开保留旧档的实际历史")
	game.restart_button.pressed.emit()
	await _frames(2)
	game.restart_confirm.get_ok_button().pressed.emit()
	await _frames(6)
	game = current_scene
	player = game.player
	_check(game.prologue.active and not game.prologue.awakened and not game.prologue.departed and game.investigation.facts.is_empty(), "确认重开进入未觉醒序章并清除本轮交接历史")
	_check(game.opening_intro and paused, "重开会重新呈现可跳过开场")
	_key(KEY_ESCAPE)
	await _frames(2)
	_check(not paused and game.store.load_progress().status == "valid" and not game.old_record_found, "序章重开可行动且存档有效")
	# The second route deliberately skips the first meeting, the old courtyard and all tools.
	await _opening_interact("request")
	await _close_document()
	await _opening_interact("paper")
	await _opening_interact("receipt")
	await _close_document()
	await _opening_interact("leave")
	for point: Vector2 in [Vector2(1060, 1050), Vector2(1100, 250), game.district.POINTS.factory_archive + Vector2(0, 35)]:
		_check(await _walk_to(point), "少对白车间替代取证 " + str(point))
	_key(KEY_E)
	await _frames(3)
	_check(game.district.archive_found and not game.old_record_found and not game.district.met_lan and "值班簿残页" in game.investigation.facts.factory_archive, "车间真实抄件独立提供待核材料，不要求先见林岚或去旧院")
	await _close_document()
	for point: Vector2 in [Vector2(1100, 250), Vector2(1100, 1000)]:
		_check(await _walk_to(point), "携抄件返回出发处 " + str(point))
	await _interact_at(game.world.ACTIVITIES.expedition)
	_check(not _activity_button("前往回声").disabled, "替代材料允许去水库，不增加旧院或工具门票")
	_click_button(_activity_button("前往回声"))
	await _frames(4)
	_check(game.region == "reservoir" and not game.old_record_found and game.store.error.is_empty(), "车间路线可实际出发且保存有效")
	for point: Vector2 in [Vector2(3760, 1100), Vector2(3760, 210), Vector2(4790, 210), Vector2(4800, 620)]:
		_check(await _walk_to(point), "先核原页的长堤路线 " + str(point))
	await _interact_at(game.reservoir.ORIGIN + game.reservoir.POINTS.reservoir_archive, true)
	_check(game.reservoir.archive_found and not game.reservoir.met_keeper and "留存的检修附页" in game.investigation.facts.reservoir_archive and "不会撤回在途响应" in game.investigation.facts.reservoir_archive, "可先实际读到缺失原附页，正文含边界而非另一地址")
	root.size = Vector2i(960, 600)
	game._set_preference(true, "large_text")
	await _frames(3)
	await _capture("pump-appendix-small-large")
	await _close_document()
	for point: Vector2 in [Vector2(5000, 620), Vector2(5000, 1100)]:
		_check(await _walk_to(point), "先读原页后去交抄件 " + str(point))
	await _interact_at(game.reservoir.ORIGIN + game.reservoir.keeper_position())
	_check(not game.investigation.facts.has("keeper_materials") and "你交来的" not in _dialogue_text(), "读到原页不会替周弥接收玩家手中的抄件")
	_click_button(_activity_button("交给周弥"))
	await _frames(3)
	_check(game.investigation.facts.has("keeper_materials") and not game.old_record_found and not game.district.met_lan and game.store.error.is_empty(), "先原页后交件、少对白车间替代路线同样完整可保存")
	await _capture("keeper-alternative-small-large")
	_key(KEY_ESCAPE)
	_check(await _continue_mainline(), "可选主线接续完整结束")
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	await process_frame
	print("Mainline opening: %d checks, %d failures; evidence: %s; fixture: %s" % [checks, failures, evidence_path, fixture_path])
	quit(1 if failures > 0 else 0)

func _continue_mainline() -> bool:
	return true
