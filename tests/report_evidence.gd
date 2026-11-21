extends "res://tests/station.gd"

var phase: String = "新开局"

func _run() -> void:
	create_timer(500.0).timeout.connect(func() -> void:
		push_error("报告现场流程超时：%s，位置 %s" % [phase, player.position])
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
	_check(not game.field_map.landmarks().has("D-04 接收箱") and "D-04" not in game.investigation.render(), "未调查时地图与日志不代替玩家发现接收端")
	game._set_preference(true, "large_text")
	await _frames(4)
	_key(KEY_ESCAPE)
	await _frames(3)
	_key(KEY_ESCAPE)
	root.size = Vector2i(960, 600)
	await _frames(4)
	for point: Vector2 in [Vector2(1060, 1050), Vector2(1060, 620), Vector2(2120, 620)]:
		_check(await _walk_to(point), "独立走普通山路：%s" % point)
	await _set_light(false)
	_check(await _walk_to(Vector2(2120, 500), true) and await _arrive_at("O"), "无档案与工具前置，实际关灯抵达旧建筑")
	phase = "先读接收端"
	for point: Vector2 in [Vector2(1850, 1605), Vector2(2300, 1605)]:
		_check(await _walk_to(point), "沿院内可走空地接近旧箱：%s" % point)
	await _capture("report-endpoint-world-small-preview")
	await _interact_at(game.world.ACTIVITIES.archive_endpoint, true)
	_check(paused and game.document_fact_id == "archive_endpoint" and game.investigation.facts.archive_endpoint == game.world.ARCHIVE_REPORT, "实际 E 打开残页并收录同一正文")
	_check(not game.old_record_found and game._knows_reservoir() and game.handling_component_location == "unissued", "沈砚残页指明水库去向但不发放组件")
	_check(not game.station.met_shen and "尚未核对发送簿" in game.aftermath.report_evidence() and "不能证明写信人此刻" in game.investigation.facts.archive_endpoint, "先读残页留存袋不宣布当前找到沈砚或完成发送端核对")
	_check(game.field_map.landmarks().has("D-04 接收箱"), "实际发现后地图才标出箱位")
	_check(root.get_visible_rect().encloses(_activity_button("返回现场").get_global_rect()), "新纸本在最低窗口大字下可返回")
	await _capture("report-endpoint-paper-small-preview")
	await _close_document()
	_key(KEY_M)
	await _frames(4)
	_check(paused and game.map_panel.visible, "实际打开地区图查看新发现的位置")
	await _capture("report-endpoint-map-small-preview")
	_key(KEY_ESCAPE)
	await _frames(3)
	_check(not paused and not game.map_panel.visible, "从新箱位地图返回继续调查")
	var recorded: Dictionary = game.investigation.to_data()
	await _interact_at(game.world.ACTIVITIES.archive_endpoint)
	_check(game.investigation.to_data() == recorded, "重复读取不复制事实或奖励")
	_check(game._save_progress(), "只有接收端事实时可保存")
	await _resume_fixture()
	_check(game.investigation.to_data() == recorded and not game.station.records_read, "继续后保留原信，未补出发送端证据")
	await _interact_at(Vector2(2010, 1605))
	_check(game.old_record_found and game._knows_reservoir(), "独立读前任记录后才取得原水库路线")
	_check(await _walk_to(Vector2(1850, 1605)), "回到旧建筑返回口一侧")
	_check(await _walk_to(Vector2(1850, 1440), true) and await _arrive_at("M"), "从旧建筑实际返回监测点")
	await _set_light(true)
	_check(await _walk_to(Vector2(2120, 500), true) and await _arrive_at("B"), "按原规则回据点")
	await _interact_at(game.world.ACTIVITIES.briefing)
	var briefing: String = game.activity_content.get_child(2).text
	_check("尚未当面找到沈砚" in briefing and "尚未核对发送簿" in briefing, "只有残页时实际回访交接单，不把残页当作已找到本人")
	await _capture("report-briefing-receiver-only-small-preview")
	_key(KEY_ESCAPE)
	await _interact_at(game.world.ACTIVITIES.expedition)
	_click_button(_activity_button("前往回声"))
	await _frames(4)
	phase = "泵房路线"
	for point: Vector2 in [Vector2(3650, 1100), Vector2(3760, 210), Vector2(4790, 210), Vector2(4800, 620)]:
		_check(await _walk_to(point), "桥闸未开也可走长堤：%s" % point)
	await _interact_at(Vector2(5100, 620))
	_check(game.reservoir.archive_found and not game.reservoir.gate_open and game.reservoir.pulses.is_empty(), "旧信不替代泵房路线，未实验仍可取原始记录")
	for point: Vector2 in [Vector2(4800, 620), Vector2(4790, 210), Vector2(3760, 210), Vector2(3650, 1100), Vector2(3450, 1100)]:
		_check(await _walk_to(point), "沿长堤实际返回：%s" % point)
	await _interact_at(Vector2(3450, 1200))
	await _interact_at(game.world.ACTIVITIES.expedition)
	_click_button(_activity_button("前往山顶"))
	await _frames(4)
	phase = "发送端核对"
	for point: Vector2 in [Vector2(6650, 250), Vector2(7400, 250), Vector2(7400, 720)]:
		_check(await _walk_to(point), "无需解实验也可接近沈砚：%s" % point)
	await _interact_at(Vector2(7680, 720))
	_check("带来了接收箱留存袋" in _dialogue_text() and "尚未核对发送簿" in game.aftermath.report_evidence(), "人物承认带来的留存袋，但不提前认定发送端也已核对")
	_check("已亲自找到沈砚" in game.aftermath.report_evidence() and "不能证明写信人此刻" not in game.aftermath.report_evidence(), "亲自交谈后，当前对照状态承认已经找到人")
	_check(game.dialogue.page_index == 0 and root.get_visible_rect().encloses(game.dialogue.speaker.get_global_rect()), "小窗口新对话初次打开从说话者和首段开始")
	await _capture("report-shen-early-small-preview")
	_key(KEY_ESCAPE)
	await _interact_at(Vector2(8040, 680), true)
	_check(game.station.REPORT_REFERENCE in game.investigation.facts.station_record and "已核对两端纸本" in game.aftermath.report_evidence(), "实际读含端号的发送簿后才形成对照")
	await _close_document()
	await _interact_at(Vector2(7800, 1000))
	_check(not _activity_button("公开记录").disabled, "新对照没有增加结论门槛")
	await _select_outcome("published")
	_key(KEY_ESCAPE)
	_check("已核对两端纸本" in game.aftermath.summary(), "已取得的两端材料进入交接单")
	# 明确布置旧版纸本边界：records_read 不是新增端号知识的替身。
	game.investigation.facts.station_record = "沈砚的校准纸：发出时的条件决定接收端。"
	_check(game._save_progress(), "写出保留旧版正文的明确兼容样本")
	await _resume_fixture()
	_check(game.station.records_read and "已核对两端纸本" not in game.aftermath.report_evidence(), "旧正文实际继续后，已读旗标仍不替代新增端号知识")
	await _interact_at(Vector2(7680, 720))
	_check("已核对两端纸本" not in _dialogue_text(), "旧纸本的已读状态不让新人物反馈虚构端号核对")
	_key(KEY_ESCAPE)
	await _interact_at(Vector2(8040, 680))
	_check("已核对两端纸本" in game.aftermath.report_evidence(), "旧正文样本实际重读发送簿后才补齐对照")
	_check(game._save_progress(), "重读后正常保存")
	await _resume_fixture()
	_check("已核对两端纸本" in game.aftermath.report_evidence() and game.station.disposition == "published", "材料与方案一起继续，未增加保存字段")
	game.road.cue.stop()
	game.reservoir.cue.stop()
	game.queue_free()
	await process_frame
	print("Report evidence: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
