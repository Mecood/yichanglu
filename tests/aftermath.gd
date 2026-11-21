extends "res://tests/station.gd"

var phase: String = "启动"
var capture_pending: String = ""

func _run() -> void:
	create_timer(500.0).timeout.connect(func() -> void:
		push_error("结论现场流程测试超时：阶段 %s，等待截图 %s" % [phase, capture_pending])
		quit(1)
	)
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	_check(game.aftermath.nearby_activity(Vector2(600, 1320)).is_empty(), "尚未配置记录时没有虚假的结论告示交互")
	_check("沈砚" not in game.aftermath.summary(), "未形成结论时不提前揭示调查者故事")
	phase = "出发"
	await _departure()
	phase = "水库"
	await _reservoir_journey()
	phase = "故事与三个方案"
	await _station_journey()
	phase = "三地交接与重载"
	await _handoff_journey()
	phase = "派生边界"
	await _derived_boundaries()
	phase = "终章后回访接收端"
	await _late_report_journey()
	game.road.cue.stop()
	game.reservoir.cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Aftermath: %d checks, %d failures; fixture: %s" % [checks, failures, fixture_path])
	quit(1 if failures > 0 else 0)

func _capture(name: String) -> void:
	capture_pending = name
	await super._capture(name)
	capture_pending = ""

func _select_outcome(outcome: String) -> void:
	await super._select_outcome(outcome)
	for body: StaticBody2D in get_nodes_in_group("resident_bodies"):
		_check(body.cooperation_available == (outcome == "published"), "三位居民的同行标记同步当前方案：" + outcome)
	_check(_activity_button("查看当前") != null, "确认方案后可查看现场交接单")
	_click_button(_activity_button("查看当前"))
	await _frames(3)
	_check(game.activity_id == "aftermath" and paused, "真实终端按钮打开纸面交接单")
	var text: String = game.aftermath.summary()
	_check(not game.investigation.facts.has("archive_endpoint") and "尚未核对旧接收箱" in text and "已核对两端纸本" not in text, "漏掉接收端也能确认方案，但交接单不冒称已核对：" + outcome)
	_check(str(game.station.OUTCOME_NAMES[outcome]) in text and "桥已用闸钩固定" in text and "声路已消音" in text, "交接单总结当前方案和实际水库改造")
	_check("隐藏旧建筑" not in text and "尚无亲历通行" in text, "从工厂先行的路线仍不泄露未见出口")
	for id: String in ["resident", "keeper", "shen"]:
		_check(not game.aftermath.resident_response(id).is_empty(), "三位人物有与方案对应的回应：" + id)
	await _capture("aftermath-" + outcome + "-preview")
	_key(KEY_ESCAPE)
	await _frames(3)
	_check(not paused and not game.activity_panel.visible, "读完交接单返回现场")
	if outcome == "published":
		await _capture("aftermath-published-station-world-preview")
	_key(KEY_E)
	await _frames(3)
	_check(game.activity_id == "station_terminal", "原地 E 可重新进入终端，继续比较方案")

func _handoff_journey() -> void:
	await _interact_at(Vector2(600, 1320))
	_check(game.activity_id == "aftermath" and "封存集中校准器" in game.aftermath.summary(), "回到据点可实际读取当前封存交接单")
	_check(game.field_map.landmarks().has("据点 · 交接单"), "据点地图图注显示可读交接单")
	await _capture("aftermath-base-board-preview")
	_key(KEY_ESCAPE)
	_check(game._save_progress(), "读完交接单后可以保存")
	await _resume_fixture()
	_check(game.aftermath.nearby_activity(Vector2(600, 1320)) == "aftermath", "旧结构存档中的方案直接恢复派生交互，无新增存档旗标")
	_check(await _walk_to(Vector2(560, 1050)), "从交接板沿西侧通道绕过据点返回线")
	await _interact_at(game.world.ACTIVITIES.expedition)
	_check(game.activity_id == "expedition" and not game.road.travelling, "普通走到出发牌，不误入异常返回口")
	_click_button(_activity_button("前往回声"))
	await _frames(4)
	await _interact_at(Vector2(3590, 1320))
	_check(game.activity_id == "aftermath", "水库出发点也能读到同一方案交接单")
	_check(game.field_map.landmarks().has("码头 · 交接单"), "水库图注合并交接位置，不挤出相邻文字")
	_key(KEY_ESCAPE)
	await _interact_at(Vector2(3450, 1200))
	_check(await _walk_to(Vector2(560, 1050)), "水库返程后仍沿西侧通道走向出发牌")
	await _interact_at(game.world.ACTIVITIES.expedition)
	_check(game.activity_id == "expedition" and not game.road.travelling, "再次普通到达出发牌，保留原异常道路规则")
	_click_button(_activity_button("前往山顶"))
	await _frames(4)
	await _interact_at(Vector2(6690, 1320))
	_check(game.activity_id == "aftermath", "校准站出发点交接单实际可达")
	_check(game.field_map.landmarks().has("出发台 · 交接单"), "第三地区也标明交接位置")
	_key(KEY_ESCAPE)
	await _interact_at(Vector2(6900, 1000))
	_check("封存" in game._activity_name("station_source") and "发出" not in game._activity_name("station_source"), "封存设备提示不再邀请不可执行的发送")
	_check(game.station.pulses.is_empty() and "封存" in game.hint.text, "封存提示与实际拒绝新发送一致")
	await _capture("aftermath-sealed-source-preview")

func _late_report_journey() -> void:
	await _interact_at(Vector2(6550, 1200))
	_check(await _walk_to(Vector2(700, 1200)), "从据点走到原返回口")
	_check(await _walk_to(Vector2(700, 1090), true) and await _arrive_at("M"), "终章后实际返回监测点")
	await _set_light(false)
	_check(await _walk_to(Vector2(2120, 500), true) and await _arrive_at("O"), "终章不关闭原关灯道路")
	for point: Vector2 in [Vector2(1850, 1605), Vector2(2300, 1605)]:
		_check(await _walk_to(point), "晚到时仍可从院内抵达旧箱：%s" % point)
	await _interact_at(game.world.ACTIVITIES.archive_endpoint, true)
	_check(game.document_fact_id == "archive_endpoint" and "沈砚" in game.investigation.facts.archive_endpoint, "晚到旧院仍收录沈砚实验残页原文")
	_check(not game.old_record_found and game.station.disposition == "sealed", "新增现场不替代前任路线奖励，不改变已选方案")
	await _capture("report-late-paper-preview")
	await _close_document()
	_check(await _walk_to(Vector2(1850, 1605)), "看完旧箱后可回到返回口")
	_check(await _walk_to(Vector2(1850, 1440), true) and await _arrive_at("M"), "旧箱回访保留原返程")
	await _set_light(true)
	_check(await _walk_to(Vector2(2120, 500), true) and await _arrive_at("B"), "实际回到据点查看更新交接")
	await _interact_at(Vector2(600, 1320))
	_check(game.activity_id == "aftermath" and "报告对照" in game.activity_content.get_child(2).text, "真实据点告示显示补取得残页后的对照状态")
	await _capture("report-late-handoff-preview")
	_key(KEY_ESCAPE)
	_check(game._save_progress(), "终章后补取得证据正常保存")
	await _resume_fixture()
	_check(game.investigation.facts.has("archive_endpoint") and "报告对照" in game.aftermath.summary(), "晚到的残页随原方案继续")

func _derived_boundaries() -> void:
	var saved: Dictionary = game._snapshot()
	# 以下单独布置派生边界；不冒充上面的新开局与实际返程。
	game.district.hoist.raised = true
	game.district.hoist.module_taken = true
	game.monitor_installed = true
	_check("保险扣固定" in game.aftermath.summary() and "监测台已接好" in game.aftermath.summary(), "新增支线和据点设施按实际状态交接")
	var old_station: Dictionary = game.station.to_data()
	for outcome: String in ["published", "research", "sealed", "unresolved"]:
		var data := old_station.duplicate()
		data.disposition = outcome
		game.station.from_data(data)
		for body: StaticBody2D in get_nodes_in_group("resident_bodies"):
			_check(body.cooperation_available == (outcome == "published"), "读档通知刷新同行标记且不残留：" + outcome)
		_check((game.aftermath.nearby_activity(game.aftermath.BOARDS.station) == "aftermath") == (outcome != "unresolved"), "读档后在告示位置正确启用或隐藏交互")
	game.station.from_data(old_station)
	game.district.archive_found = false
	game.district.met_lan = false
	game.district.hoist.from_data(game.district.FactoryHoist.DEFAULTS)
	_check("尚无现场交接记录" in game.aftermath.summary() and "B 台负载" not in game.aftermath.summary(), "未调查工厂时交接单不替玩家公布绞盘规则")
	game._apply_state(saved)
	# 仅为三种告示的原生画面审阅摆位；实际接近交互已在上面完成。
	for outcome: String in ["published", "research", "sealed"]:
		var visual: Dictionary = saved.station.duplicate()
		visual.disposition = outcome
		game.station.from_data(visual)
		game._refresh_inventory()
		game.message_remaining = 0.0
		_place(Vector2(6770, 1420))
		await _frames(3)
		await _capture("aftermath-board-" + outcome + "-world-preview")
	game._apply_state(saved)
	_check(game.station.choose("research"), "单独布置可用便携工具的发送边界")
	player.flashlight_on = true
	var origin: Vector2 = game.station.to_local(player.global_position) - Vector2(0, 20)
	game.station.emit_pulse(true)
	_place(player.position + Vector2(100, 0))
	player.flashlight_on = false
	await _frames(3)
	_check(not game.station.pulses.is_empty() and game.station.pulses[0].origin.distance_to(origin) < 1.0, "校准站发送后移位仍保留原点")
	await _frames(52)
	_check(game.station.response_on > 7.0 and game.station.response_off == 0.0, "便携脉冲同时保留发送时灯光，不随之后移位切灯改变接收端")
	game._apply_state(saved)
	root.size = Vector2i(960, 600)
	game._set_preference(true, "large_text")
	await _frames(6)
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	game._open_activity("aftermath")
	await _frames(4)
	_check(root.get_visible_rect().encloses(_activity_button("返回现场").get_global_rect()), "小窗口大字交接单仍能返回")
	await _capture("aftermath-small-preview")
	_key(KEY_ESCAPE)
	game._set_preference(false, "large_text")
	await _frames(6)
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	game._apply_state(saved)
	_check(game._save_progress(), "派生边界恢复后仍可保存")
