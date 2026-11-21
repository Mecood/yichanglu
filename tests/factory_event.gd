extends "res://tests/slice.gd"

var initial: Dictionary

func _run() -> void:
	create_timer(300.0).timeout.connect(func() -> void:
		push_error("工厂绞盘流程测试超时")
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
	initial = game._snapshot()
	await _manual_load_journey()
	if failures == 0:
		await _monitor_journey()
		await _weight_journey()
		await _boundaries()
	game.road.cue.stop()
	game.reservoir.cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Factory event: %d checks, %d failures; fixture: %s" % [checks, failures, fixture_path])
	quit(1 if failures > 0 else 0)

func _manual_load_journey() -> void:
	_check(not game.world.nearby_activity(game.world.ACTIVITIES.monitor) == "monitor", "未安装时据点没有虚假的监测台交互")
	for point in [Vector2(1060, 1000), Vector2(1100, 250), Vector2(910, 250), game.district.POINTS.factory_B]:
		_check(await _walk_to(point), "从开放检修口走入东间 %s" % point)
	await _frames(190)
	_check(game.district.receiver_loaded and game.district.hoist.progress == 0.0, "B 台有足压但未启动绞盘时不提升")
	_check(await _walk_to(Vector2(900, 480)), "走到检修坑左侧")
	Input.action_press("move_right")
	await _frames(30)
	Input.action_release("move_right")
	_check(player.position.x < 928 and player.position.x > 920, "检修坑实体边界阻止玩家踩入")
	_check(await _walk_to(Vector2(795, 580)), "从检修坑旁走到未来检修岗位南侧")
	for point: Vector2 in [Vector2(820, 525), Vector2(820, 565), Vector2(780, 525)]:
		_mouse(MOUSE_BUTTON_LEFT, point)
		await _frames(3)
	_check(game.markers.points.size() == 3 and game.markers.points.get(1, Vector2.INF).is_equal_approx(Vector2(820, 525)), "实际放置三个标记，其中一个位于尚无人占用的检修岗位")
	_check(await _walk_to(Vector2(900, 510)), "从标记回收范围外走到绞盘控制柄")
	_key(KEY_E)
	await _frames(90)
	_check(game.district.hoist.enabled and game.district.hoist.progress == 0.0, "启动请求没有负载也不会凭空吊起箱子")
	_key(KEY_E)
	await _frames(3)
	_check(not game.district.hoist.enabled, "先停用绞盘电机再离开东间")
	_check(not game.district.gate_open, "离开 B 台后闸门重新关闭")
	# 东间无法独自维持负载：绕南门进西间，熄灯后配重压 A 台建立远程联动。
	for point: Vector2 in [Vector2(910, 250), Vector2(1100, 250), Vector2(1100, 670), Vector2(1100, 1000), Vector2(700, 1000), Vector2(700, 670), Vector2(340, 670), Vector2(340, 540)]:
		_check(await _walk_to(point), "绕出检修口经南门进西间 %s" % point)
	await _interact_at(game.district.POINTS.factory_lamp)
	_check(not game.district.lamp_on, "车间熄灯后绞盘才能在 B 台咬合")
	await _interact_at(game.district.POINTS.factory_weight)
	await _interact_at(game.district.POINTS.factory_A)
	_check(game.district.remote_link and game.district.gate_open, "暗处 A 台配重远程映到 B，闸门打开")
	# 把铁箱推过闸门压上 B 台；取回配重后闸门仍由铁箱独立保持。
	var crate: CharacterBody2D = game.district.crates[0]
	_check(await _push_crate(crate, Vector2(640, 400)), "把铁箱推到闸门西侧")
	_check(await _push_crate(crate, game.district.POINTS.factory_B), "把铁箱推过闸门压上 B 台")
	await _interact_at(game.district.POINTS.factory_A)
	_check(game.district.weight_location == "carried" and game.district.gate_open, "取回配重后铁箱独立维持闸门")
	# 穿过闸门回东间，把铁箱拉下 B 台改由自己站立供给负载。
	for point: Vector2 in [Vector2(700, 390), Vector2(745, 390), Vector2(830, 360)]:
		_check(await _walk_to(point), "穿过闸门回到东间 %s" % point)
	for step: int in 3:
		crate.pull_toward(Vector2(770, 400))
		await _frames(2)
	_check(not game.district.crate_on(game.district.POINTS.factory_B) and not game.district.gate_open, "拉动铁箱离开 B 台后闸门重新关闭")
	_check(await _walk_to(Vector2(900, 510)), "回到绞盘控制柄")
	_key(KEY_E)
	await _frames(3)
	_check(game.district.hoist.enabled and game.district.hoist.progress == 0.0, "重新启动绞盘，尚未供给负载")
	_check(await _walk_to(game.district.POINTS.factory_B), "自己站 B 台供给负载")
	await _frames(75)
	_check(game.district.hoist.progress > 0.35 and not game.district.hoist.raised, "持续足压逐渐提升，未立刻跳到完成")
	_key(KEY_ESCAPE)
	await _frames(3)
	var held: float = game.district.hoist.progress
	await _frames(90)
	_check(paused and is_equal_approx(game.district.hoist.progress, held), "暂停菜单冻结绞盘实际提升比例")
	_key(KEY_ESCAPE)
	await _frames(3)
	_check(not paused and game.district.hoist.progress > held, "返回现场后从原位置继续提升")
	await _capture("factory-hoist-moving-preview")
	_check(await _walk_to(Vector2(850, 550)), "中途离开 B 台")
	await _frames(140)
	_check(game.district.hoist.progress == 0.0 and not game.district.hoist.raised, "负载中断后缓慢回落")
	_check(await _walk_to(game.district.POINTS.factory_B), "可重试，无耗材或惩罚")
	_key(KEY_F)
	await _frames(190)
	_check(game.district.hoist.raised and game.district.hoist.progress == 1.0 and not game.district.lamp_on, "持续三秒暗台负载触发顶部机械扣，手电不改变车间条件")
	_check(not game.district.archive_found and not game.district.met_lan and not game.player_has_spatial_meter, "不要求读档案、人物对话或仪器")
	_check(game.district.resident_body.position == Vector2(820, 525), "林岚实际进入东间检查，身体同步")
	_check(game.markers.points.get(1) != Vector2(820, 525) and not game.world.resident_blocks_position(game.markers.points.get(1, Vector2.ZERO)), "换岗保护先前放下的标记，不让人物站在标记上")
	_check(game.markers.points.size() == 3 and game.markers.points.get(2, Vector2.INF).is_equal_approx(Vector2(820, 565)) and game.markers.points.get(3, Vector2.INF).is_equal_approx(Vector2(780, 525)), "只迁开被覆盖的标记，保留三个编号和其他位置")
	var saved: Dictionary = game.store.load_progress()
	var saved_point := Vector2.ZERO
	for marker: Dictionary in saved.data.markers:
		if int(marker.id) == 1:
			saved_point = Vector2(marker.x, marker.y)
	_check(saved.status == "valid" and saved_point == game.markers.points[1] and saved_point != Vector2(820, 525), "换岗事件的自动保存已包含安全标记位置")
	await _capture("resident-relocated-markers-preview")
	for route: Array in [[Vector2(900, 525)], [Vector2(900, 580), Vector2(820, 580)], [Vector2(748, 580), Vector2(748, 525)]]:
		for target: Vector2 in route:
			_check(await _walk_to(target), "实际侧绕人物走到迁位后标记旁：%s" % target)
		_key(KEY_E)
		await _frames(3)
	_check(game.markers.points.is_empty(), "迁位后的三个标记均可实际按 E 收回")
	_check(await _walk_to(Vector2(748, 395)), "从北侧绕过检修岗位再前往吊箱")
	await _interact_at(Vector2(970, 410))
	_check(game.district.hoist.module_taken and not game.district.receiver_loaded, "取走记录器后无需继续压台")
	_key(KEY_E)
	await _frames(3)
	_check("已经取走" in game.hint.text, "不能重复获得记录器")
	await _capture("factory-hoist-raised-preview")
	await _interact_at(game.district.POINTS.factory_archive + Vector2(0, 35))
	_check(game.district.archive_found, "见她前先翻过东间值班簿")
	await _interact_at(Vector2(820, 525))
	_check(game.dialogue.visible and game.district.met_lan and "吊箱" in _dialogue_text(), "可以先操作现场，读过值班簿后她正面回应吊起的吊箱")
	_key(KEY_ESCAPE)
	_check(game._save_progress(), "吊箱与物品可保存")
	await _resume_fixture()
	_check(game.district.hoist.raised and game.district.hoist.module_taken and game.district.resident_position() == Vector2(820, 525), "重启保留顶部扣、唯一物品及人物位置")

func _monitor_journey() -> void:
	for point in [Vector2(900, 250), Vector2(1100, 250), Vector2(1100, 670), Vector2(730, 1000)]:
		_check(await _walk_to(point), "从开放检修口返回据点 %s" % point)
	await _interact_at(game.world.ACTIVITIES.workbench)
	_check(not _activity_button("安装现场").disabled and not game.player_has_spatial_meter, "现场监测不要求先制作手持仪器")
	_click_button(_activity_button("安装现场"))
	await _frames(3)
	_check(game.monitor_installed and game.world.monitor_installed and _activity_button("安装现场").disabled, "实际按钮安装一次并生成据点设施")
	_check(game.world.nearby_activity(game.world.ACTIVITIES.workbench - Vector2(80, 0)) == "workbench" and game.world.nearby_activity(game.world.ACTIVITIES.workbench - Vector2(80.5, 0)).is_empty(), "保留设施 80 像素边界，不扩大交互距离")
	_key(KEY_ESCAPE)
	_check(await _walk_to(Vector2(470, 1000)), "实际走入监测台与交接单的交互重叠区")
	game.message_remaining = 0.0
	await _frames(3)
	_check(game.hint.text == "E  读取现场监测台", "重叠区提示距离更近的监测台")
	_key(KEY_E)
	await _frames(3)
	_check(game.activity_panel.visible and game.activity_id == "monitor", "E 打开提示中的最近设施，不被较远交接单抢占")
	_key(KEY_ESCAPE)
	_check(await _walk_to(Vector2(525, 1050)), "实际走向重叠区另一侧的交接单")
	_key(KEY_E)
	await _frames(3)
	_check(game.activity_panel.visible and game.activity_id == "briefing", "交接单更近时仍可正常选择它")
	_key(KEY_ESCAPE)
	await _interact_at(game.world.ACTIVITIES.monitor)
	_check(game.activity_id == "monitor" and paused, "据点新设施可从现场 E 打开，阅读时暂停")
	_check("车间" in game._monitor_reading() and "水库" not in game._monitor_reading() and "校准站" not in game._monitor_reading(), "只显示已到访现场，不提前泄露地区设备")
	_click_button(_activity_button("将当前"))
	await _frames(3)
	_check(game.investigation.facts.has("monitor_snapshot") and "A 台负载" in game.investigation.facts.monitor_snapshot, "真实按钮把当前设备信号记为快照")
	await _capture("field-monitor-preview")
	_key(KEY_ESCAPE)
	_key(KEY_M)
	await _frames(3)
	_check(game.field_map.landmarks().has("调查据点 · 监测台"), "安装后的据点设施合并进据点图注，避免相邻文字重叠")
	_key(KEY_M)
	_check(game._save_progress(), "据点设施与快照可保存")
	await _resume_fixture()
	_check(game.monitor_installed and game.world.nearby_activity(game.world.ACTIVITIES.monitor) == "monitor" and game.district.hoist.module_taken, "重启恢复设施、交互与已用物品")
	_check(game.world.nearby_activity(Vector2(470, 1000)) == "monitor", "继续后重叠区仍按实际距离选择")
	await _capture("field-monitor-world-preview")
	# 保留供独立进程继续的真实步行样本，再从初始状态重走配重方案。
	var store := preload("res://scripts/save_store.gd").new(fixture_path + ".monitor.json")
	_check(store.write_progress(game._snapshot()), "保存独立进程样本")

func _weight_journey() -> void:
	game._apply_state(initial)
	await _frames(3)
	for point in [Vector2(700, 1000), Vector2(700, 670), Vector2(340, 670), Vector2(340, 540)]:
		_check(await _walk_to(point), "第二条路线从南门接近工厂 %s" % point)
	await _interact_at(game.district.POINTS.factory_weight)
	await _interact_at(game.district.POINTS.factory_A)
	await _interact_at(game.district.POINTS.factory_lamp)
	_check(game.district.weight_location == "source" and not game.district.lamp_on, "真实搬运配重留在暗处 A 台")
	_check(await _walk_to(Vector2(610, 395)), "靠近已开门洞")
	_check(await _walk_to(Vector2(850, 395)), "用映射负载实际穿过闸门")
	await _interact_at(Vector2(900, 550))
	await _frames(75)
	_check(game.district.hoist.progress > 0.35 and not game.district.hoist.raised, "实际配重负载下先逐渐提升，尚未锁定")
	_key(KEY_E)
	await _frames(90)
	_check(not game.district.hoist.enabled and game.district.receiver_loaded and game.district.hoist.progress == 0.0, "实际停止电机后即使B仍有负载也回落，不把载荷中断冒充停电")
	await _capture("factory-hoist-stopped-preview")
	_key(KEY_E)
	await _frames(190)
	_check(game.district.hoist.raised and game.district.receiver_loaded and player.position.distance_to(game.district.POINTS.factory_B) > 100.0, "暗处 A 台配重可无人值守维持绞盘")
	await _interact_at(game.district.POINTS.factory_archive + Vector2(0, 35))
	_check(game.district.archive_found, "新的检修坑和绞盘不阻碍原始档案路线")

func _boundaries() -> void:
	var saved: Dictionary = game._snapshot()
	# 以下为独立边界布置；不计作上面的两条实际步行路线。
	game.district.weight_location = "receiver"
	game.district.lamp_on = true
	game.district.hoist.from_data(game.district.FactoryHoist.DEFAULTS)
	game.district._sync_resident()
	game.district.hoist.interact("factory_winch")
	await _frames(80)
	_check(game.district.hoist.progress == 0.0 and not game.district.hoist.raised, "亮着的 B 台实体负载被机构弹开，不再提升")
	game.district.lamp_on = false
	await _frames(80)
	_check(game.district.hoist.progress > 0.35 and not game.district.hoist.raised, "暗处 B 台的实体配重驱动绞盘")
	_check(game._save_progress(), "提升中保存")
	await _resume_fixture()
	_check(game.district.hoist.enabled and not game.district.hoist.raised and game.district.hoist.progress < 0.15, "重载保留开关但清除尚未扣住的瞬态提升比例")
	await _frames(190)
	_check(game.district.hoist.raised, "恢复后的有效负载仍能完成提升")
	game.district.met_lan = true
	game.district.shared_evidence = true
	game.road.set_mode("stabilized")
	_check(game.district.resident_position() == Vector2(2180, 1605), "已有稳定道路出行优先于工厂检修岗位")
	game.road.set_mode("sealed")
	_check(game.district.resident_position() == Vector2(745, 1000), "已有封闭后据点整理位置保持")
	game.road.set_mode("natural")
	_check(game.district.resident_position() == Vector2(820, 525), "恢复自然后回到已可检修的东间")
	game._apply_state(saved)
	var valid: Dictionary = game._snapshot()
	for field in ["monitor", "raised", "enabled", "type"]:
		var invalid := valid.duplicate(true)
		match field:
			"monitor": invalid.monitor_installed = true
			"raised":
				invalid.district.hoist.raised = false
				invalid.district.hoist.module_taken = true
			"enabled": invalid.district.hoist.enabled = "true"
			"type": invalid.district.hoist = false
		_check(not game.store.valid_data(invalid), "拒绝不一致的工厂或监测字段：" + field)
	var legacy := valid.duplicate(true)
	legacy.erase("monitor_installed")
	legacy.district.erase("hoist")
	var body := JSON.stringify(legacy)
	var legacy_store := preload("res://scripts/save_store.gd").new(fixture_path + ".legacy.json")
	for version in [1, 2]:
		_check(legacy_store._write_file(legacy_store.path, JSON.stringify({"version": version, "payload": body, "checksum": body.sha256_text()})), "构造旧版真实 JSON 封装")
		var loaded: Dictionary = legacy_store.load_progress()
		_check(loaded.status == "valid", "读取旧版封装 %d" % version)
		game._apply_state(loaded.data)
		_check(not game.monitor_installed and not game.district.hoist.raised and not game.district.hoist.module_taken and game.district.archive_found, "旧档不给新物品，保留既有工厂档案")
	legacy.player.x = 970
	legacy.player.y = 490
	game._apply_state(legacy)
	_check(game.world.walkable_position(player.position) and not game.district.hoist.PIT.grow(14).has_point(player.position) and game.district.archive_found, "原来位于新增检修坑的旧档回退安全位置，已有进度保留")
	game._apply_state(saved)
	game.monitor_installed = true
	game.district.hoist.module_taken = true
	game.investigation.add_fact("region_reservoir", "已到访水库，边界样本。")
	game.reservoir.bridge_latched = true
	game.reservoir.silenced = true
	_check("桥固定" in game._monitor_reading() and "声路消音" in game._monitor_reading() and "校准站" not in game._monitor_reading(), "已到访水库显示实际改造，未到访校准站保持隐藏")
	game.investigation.add_fact("region_station", "已到访校准站，边界样本。")
	game.station.response_on = 2.5
	game.station.response_off = 4.0
	_check("上台 2.5 秒 / 下台 4.0 秒" in game._monitor_reading(), "监测读取当前响应，未伪造成已完成实验")
	root.size = Vector2i(960, 600)
	game._set_preference(true, "large_text")
	await _frames(6)
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	game._open_activity("monitor")
	await _frames(4)
	_check(root.get_visible_rect().encloses(_activity_button("返回现场").get_global_rect()), "全地区大字监测在小窗口仍可返回")
	await _capture("field-monitor-small-preview")
	_key(KEY_ESCAPE)
	game._set_preference(false, "large_text")
	await _frames(6)
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	game._apply_state(saved)
	_check(game._save_progress(), "边界验证后恢复有效进度")
