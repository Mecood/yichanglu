extends "res://tests/service_event.gd"

var phase: String = "新开局"

func _check(condition: bool, label: String) -> void:
	super._check(condition, label)
	if not condition:
		print("Campaign stopped in phase: " + phase)
		quit(1)

func _capture(name: String) -> void:
	await super._capture(name if name.begins_with("campaign-") else "campaign-" + name)

func _run() -> void:
	create_timer(550.0).timeout.connect(func() -> void:
		push_error("连续调查测试超时：" + phase)
		quit(1)
	)
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	_check(not game.monitor_installed and not game.spatial_meter_upgraded and not game.old_record_found, "从没有奖励的新调查开始")
	phase = "工厂配重与监测台"
	await _factory_campaign()
	phase = "水库检修笼"
	await _interact_at(Vector2(460, 1200))
	_click_button(_activity_button("前往回声"))
	await _frames(4)
	await _service_journey()
	phase = "仪器升级"
	await _upgrade_journey()
	phase = "道路、报告与可撤销处理"
	await _road_campaign()
	phase = "水库档案与永久改造"
	await _water_campaign()
	phase = "校准站与公开后的三位居民"
	await _station_campaign()
	phase = "研究、封存与全地区重载"
	await _outcomes_campaign()
	game.road.cue.stop()
	game.reservoir.cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Campaign: %d checks, %d failures; fixture: %s" % [checks, failures, fixture_path])
	quit(1 if failures > 0 else 0)

func _factory_campaign() -> void:
	for point in [Vector2(700, 1000), Vector2(700, 670), Vector2(340, 670)]:
		_check(await _walk_to(point), "从南门走向配重 %s" % point)
	await _interact_at(Vector2(340, 460))
	await _interact_at(Vector2(520, 400))
	await _interact_at(Vector2(610, 540))
	_check(game.district.weight_location == "source" and not game.district.lamp_on, "取回唯一配重、放在 A 台并关车间灯")
	_check(await _walk_to(Vector2(610, 395)), "对准工厂门洞")
	_check(await _walk_to(Vector2(850, 395)), "映射负载打开工厂门，实际穿过")
	await _interact_at(Vector2(900, 550))
	await _frames(190)
	_check(game.district.hoist.raised, "配重驱动绞盘到顶部扣")
	_check(await _walk_to(Vector2(850, 400)), "沿检修坑西侧走到北缘")
	await _interact_at(Vector2(970, 410))
	await _interact_at(Vector2(820, 525))
	_check(game.district.met_lan and game.district.hoist.module_taken, "实际取记录器，并认识已经换岗的林岚")
	_key(KEY_ESCAPE)
	await _interact_at(Vector2(910, 245))
	for point in [Vector2(1100, 250), Vector2(1100, 670), Vector2(730, 1000)]:
		_check(await _walk_to(point), "从东检修口回据点 %s" % point)
	await _interact_at(Vector2(370, 1000))
	_click_button(_activity_button("安装现场"))
	await _frames(3)
	_key(KEY_ESCAPE)
	await _interact_at(Vector2(550, 1120))
	_click_button(_activity_button("将当前"))
	await _frames(3)
	_check(game.monitor_installed and game.investigation.facts.has("monitor_snapshot"), "用实际取得物安装监测台并留快照")
	await _capture("campaign-monitor-preview")
	_key(KEY_ESCAPE)

func _road_campaign() -> void:
	_check(await _walk_to(Vector2(2120, 500), true), "远距仪器升级后关灯跨过 M")
	_check(await _arrive_at("O"), "本次第一次亲历旧建筑")
	_check(await _walk_to(Vector2(1850, 1605)), "从返回口绕到旧建筑南侧")
	await _interact_at(Vector2(2010, 1605))
	await _interact_at(Vector2(2300, 1590))
	_check(game.old_record_found and game.investigation.facts.has("archive_endpoint"), "亲自读旧记录与接收箱，不预先获得发送端证据")
	for point in [Vector2(1850, 1605), Vector2(1850, 1440)]:
		_check(await _walk_to(point, point.y == 1440), "返回 O 接缝 %s" % point)
	_check(await _arrive_at("M"), "O 返回 M")
	await _set_light(true)
	_check(await _walk_to(Vector2(2120, 500), true), "开灯跨 M 回据点")
	_check(await _arrive_at("B") and game.ending_returned, "带旧记录形成局部结论")
	await _interact_at(Vector2(370, 1000))
	_click_button(_activity_button("领取"))
	await _frames(3)
	_key(KEY_ESCAPE)
	_check(await _walk_to(Vector2(700, 1200)), "走到据点返回口")
	_check(await _walk_to(Vector2(700, 1090), true), "B 返回 M")
	_check(await _arrive_at("M"), "组件带到控制箱")
	await _interact_at(Vector2(2260, 610))
	for mode in ["安装稳定", "安装封闭"]:
		_click_button(_activity_button(mode))
		await _frames(3)
		_check(game.handling_component_location == "installed", "实际安装处理组件：" + mode)
		_click_button(_activity_button("拆除"))
		await _frames(3)
	_check(game.road.entrance_mode == "natural" and game.handling_component_location == "inventory", "两种处理均可拆除，组件没有重复或丢失")
	_key(KEY_ESCAPE)
	_check(await _walk_to(Vector2(2120, 590)), "沿接缝南侧回去")
	_check(await _walk_to(Vector2(2120, 500), true), "恢复自然道路后回据点")
	_check(await _arrive_at("B"), "自然道路返程仍有效")

func _water_campaign() -> void:
	await _interact_at(Vector2(460, 1200))
	_click_button(_activity_button("前往回声"))
	await _frames(4)
	await _interact_at(Vector2(3840, 960))
	await _frames(80)
	_check(await _walk_to(Vector2(4750, 960)), "检修支线后仍按原桥接线过桥")
	await _interact_at(Vector2(4700, 830))
	await _interact_at(Vector2(5100, 620))
	await _interact_at(Vector2(4840, 1150))
	_check(game.reservoir.bridge_latched and game.reservoir.silenced and game.reservoir.archive_found, "取得水库档案，再独立固定桥与消音")
	_check(await _walk_to(Vector2(5050, 1120)), "从西侧接近换岗后的周弥")
	await _interact_at(Vector2(5340, 1120))
	_check(game.reservoir.met_keeper and game.reservoir.service.latched, "周弥仍在真实检修笼岗位")
	_key(KEY_ESCAPE)
	await _capture("campaign-water-upgrades-preview")
	for point in [Vector2(5050, 1120), Vector2(4750, 960), Vector2(3840, 960)]:
		_check(await _walk_to(point), "消音后沿固定桥返回 %s" % point)
	await _interact_at(Vector2(3450, 1200))

func _choose(outcome: String) -> void:
	_click_button(_activity_button(game.station.OUTCOME_NAMES[outcome]))
	await _frames(3)
	_check(game.pending_outcome == outcome, "预览方案：" + outcome)
	_click_button(_activity_button("确认方案"))
	await _frames(3)
	_check(game.station.disposition == outcome and game.store.error.is_empty(), "确认方案并自动保存：" + outcome)
	_key(KEY_ESCAPE)

func _station_campaign() -> void:
	await _interact_at(Vector2(460, 1200))
	_click_button(_activity_button("前往山顶"))
	await _frames(4)
	await _interact_at(Vector2(6900, 1000))
	await _set_light(true)
	_key(KEY_E)
	await _frames(55)
	await _set_light(false)
	_key(KEY_E)
	await _frames(55)
	_check(game.station.gate_open, "全部升级在身时仍须满足实际双条件开闸")
	_check(await _walk_to(Vector2(7400, 1000)), "从校准窗口走入内间")
	await _interact_at(Vector2(7800, 1000))
	_check(not game.station.met_shen and not game.station.records_read and _activity_button("公开记录").disabled, "初到终端不代替交谈或阅读")
	_check("先与沈砚交谈并查看" in game.activity_content.get_child(1).text, "尚未接触人物或纸本时说明两项现场内容")
	_key(KEY_ESCAPE)
	await _interact_at(Vector2(8040, 680))
	_check(game.station.records_read and not game.station.met_shen, "本次先读原始纸，不把阅读当作已见到沈砚")
	_check("已核对两端纸本" in game.aftermath.report_evidence(), "旧接收箱与发送簿由同一调查亲历核对")
	await _interact_at(Vector2(7800, 1000))
	for name: String in ["公开记录", "保留现场研究", "封存集中校准器"]:
		_check(_activity_button(name).disabled, "纸本先行但尚未交谈时方案不可确认：" + name)
	_check("纸已收录" in game.activity_content.get_child(1).text and "先与沈砚交谈" in game.activity_content.get_child(1).text, "终端只提示尚未完成的交谈")
	await _capture("campaign-paper-first-terminal-preview")
	_key(KEY_ESCAPE)
	_check(game._save_progress(), "纸本先行的中途状态可保存")
	await _resume_fixture()
	_check(game.station.records_read and not game.station.met_shen and game.station.disposition == "unresolved", "继续保留先读纸、未见人、未选方案的独立状态")
	await _interact_at(Vector2(7680, 720))
	var reply: String = game.activity_content.get_child(1).text
	_check(game.station.met_shen and "先看桌上的校准纸" not in reply and "先与桌上的发送簿对照" not in reply, "后见沈砚承认纸本已经读过，不倒退提示步骤")
	_check("已核对两端纸本" in reply, "交谈呈现已经亲历的两端对照")
	await _capture("campaign-paper-first-shen-preview")
	_key(KEY_ESCAPE)
	await _interact_at(Vector2(7800, 1000))
	_check(not _activity_button("公开记录").disabled and "可以预览" in game.activity_content.get_child(1).text, "补完交谈后终端允许预览，不再要求重复阅读")
	await _choose("published")
	await _interact_at(Vector2(7680, 720))
	_click_button(_activity_button("协作便车：山口"))
	await _frames(4)
	_check(game.region == "district", "沈砚协作便车返回山口")
	for point in [Vector2(1060, 1140), Vector2(1100, 250), Vector2(850, 250), Vector2(850, 485)]:
		_check(await _walk_to(point), "回到检修中林岚身边 %s" % point)
	await _interact_at(Vector2(820, 525))
	_click_button(_activity_button("协作便车：回声"))
	await _frames(4)
	_check(game.region == "reservoir", "工厂换岗后的林岚协作便车有效")
	for point in [Vector2(3840, 960), Vector2(4750, 960), Vector2(5050, 1120)]:
		_check(await _walk_to(point), "走到检修中的周弥 %s" % point)
	await _interact_at(Vector2(5340, 1120))
	_click_button(_activity_button("协作便车：山顶"))
	await _frames(4)
	_check(game.region == "station", "检修笼换岗后的周弥协作便车有效")
	for point in [Vector2(6650, 250), Vector2(7400, 250), Vector2(7400, 1000)]:
		_check(await _walk_to(point), "通过北侧栈道回终端 %s" % point)

func _outcomes_campaign() -> void:
	await _interact_at(Vector2(7800, 1000))
	await _choose("research")
	_key(KEY_3)
	_mouse(MOUSE_BUTTON_LEFT, player.position + Vector2(40, 0))
	await _frames(55)
	_check(game.selected_tool == "emitter" and game.station.response_off > 7.0, "研究能力与两种已安装升级共存，仍按实际灯光响应")
	_check(game._save_progress(), "研究状态保存")
	await _resume_fixture()
	_check(game.monitor_installed and game.spatial_meter_upgraded and game.selected_tool == "emitter", "中途重新启动恢复三种实际能力")
	await _interact_at(Vector2(7800, 1000))
	await _choose("sealed")
	_check(game.selected_tool == "none" and not game.station.gate_open, "封存只收回便携发射器，关闭集中闸门")
	await _capture("campaign-sealed-all-upgrades-preview")
	for point in [Vector2(7400, 250), Vector2(6650, 250), Vector2(6550, 1100)]:
		_check(await _walk_to(point), "封存后仍能离开校准站 %s" % point)
	await _interact_at(Vector2(6550, 1200))
	await _interact_at(Vector2(550, 1120))
	_click_button(_activity_button("将当前"))
	await _frames(3)
	_check("水库" in game._monitor_reading() and "校准站" in game._monitor_reading(), "同一监测台现在读取亲历的全部地区")
	await _capture("campaign-final-monitor-preview")
	_key(KEY_ESCAPE)
	_check(game._save_progress(), "全部取得物、改造、档案和结论保存")
	await _resume_fixture()
	_check(game.region == "district" and game.monitor_installed and game.spatial_meter_upgraded, "终章后继续保留地区与两种升级")
	_check(game.district.hoist.module_taken and game.district.hoist.raised and game.district.weight_location == "source", "实际取得的记录器、顶部扣与唯一配重位置保持")
	_check(game.reservoir.service.cache_taken and game.reservoir.service.latched and game.reservoir.bridge_latched and game.reservoir.silenced, "检修笼零件、撑杆、固定桥和消音同时保持")
	_check(game.station.disposition == "sealed" and game.old_record_found and game.handling_component_location == "inventory", "最终结论、道路记录和返还组件保持")
	_check("已核对两端纸本" in game.aftermath.report_evidence(), "两端纸本对照在同一存档重载后保持")
