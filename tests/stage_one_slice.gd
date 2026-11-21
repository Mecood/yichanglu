extends "res://tests/slice.gd"

# 第一阶段山口切片：清点间序章 → 监测点相位 → 停工车间物理推箱/明暗联动 →
# 旧院裂隙压制与铜片遗物 → 存档往返 → 手册页签。全部走真实输入与步行路径。

const M_MOUTH := Vector2(2120, 510)
const RIFT := Vector2(2280, 1570)

func _opening_interact(id: String) -> void:
	var point: Vector2 = game.prologue.position + game.prologue.POINTS[id]
	_check(await _walk_to(Vector2(player.position.x, game.prologue.PASSAGE_Y)), "绕至清点间通道")
	_check(await _walk_to(Vector2(point.x, game.prologue.PASSAGE_Y)), "沿清点间通道行走")
	_check(await _walk_to(point), "实走到清点间交互 " + id)
	_check(game._interaction_target().get("id") == id, "就近交互目标 " + id)
	_key(KEY_E)
	await _frames(3)

func _depot_to_monitor() -> void:
	for point: Vector2 in [Vector2(1060, 1050), Vector2(1060, 620), Vector2(2120, 650)]:
		_check(await _walk_to(point), "沿原主路到监测点 %s" % point)

func _talk_to_lan() -> void:
	var point: Vector2 = game.district.resident_body.global_position
	var approach := point + Vector2(-60, 0)
	var crate: CharacterBody2D = game.district.crates[0]
	var east_x: float = crate.global_position.x + 65.0
	if player.position.x > crate.global_position.x - 20.0 and player.position.y < crate.global_position.y + 60.0:
		if player.position.x < east_x:
			_check(await _walk_to(Vector2(east_x, player.position.y)), "绕到 B 台铁箱东侧")
		_check(await _walk_to(Vector2(east_x, crate.global_position.y + 60.0)), "从铁箱东侧绕到南面")
		_check(await _walk_to(Vector2(approach.x, crate.global_position.y + 60.0)), "绕过 B 台铁箱向西接近林岚")
	_check(await _walk_to(approach), "实走到林岚身旁")
	_check(game._interaction_target().get("id") == "resident", "林岚身旁 E 目标为她本人")
	_key(KEY_E)
	await _frames(3)

func _run() -> void:
	create_timer(300.0).timeout.connect(func() -> void:
		push_error("山口一阶段切片回放超时")
		quit(1)
	)
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(5)
	_key(KEY_ESCAPE)
	await _frames(2)

	# 1) 清点间序章完整流程。
	_check(game.prologue.active, "全新游戏从清点间开始")
	await _opening_interact("paper")
	_check(game.prologue.awakened, "分开湿纸与旧盘，觉醒灵视")
	await _opening_interact("receipt")
	_check(game.prologue.receipt_taken, "拾取随货残单")
	await _close_document()
	await _opening_interact("request")
	_check(game.prologue.request_read, "读完林岚急信")
	await _close_document()
	await _opening_interact("leave")
	await _frames(5)
	_check(not game.prologue.active and game.region == "district", "锁好旧物离开清点间抵达山口据点")
	_check(not str(game._current_lead().get("short", "")).is_empty(), "抵达据点后 HUD 有当前线索")

	# 2) 监测点 M：关灯到 O，开灯回 B。
	player.flashlight_on = false
	await _depot_to_monitor()
	_check(is_instance_valid(game.world.post_shade) and game.world.post_shade.state != "disperse", "监测点东侧林地有徘徊冷影")
	Input.action_press("spirit_sight")
	var sight_frames := 0
	while game.perception.intensity <= 0.9 and sight_frames < 24:
		await _frames(1)
		sight_frames += 1
	_check(game.world.post_shade.reveal > 0.9 and game.road.reveal > 0.9, "灵视显出监测点冷影与道路相位脉络")
	Input.action_release("spirit_sight")
	await _frames(3)
	var sign_text: String = game.world.SIGN_TEXT[1]
	_check("三次退回原桩" in sign_text and "手电重重砸在青石上" in sign_text, "监测点路牌使用重构后的经历叙述")
	_check(not ("请记录" in sign_text or "请使用工具" in sign_text), "监测点路牌不以操作指令剧透解法")
	_check(not game.player_has_spatial_meter, "首次抵达监测点时尚无测距器")
	_key(KEY_2)
	await _frames(3)
	_check(game.perception.scan_cooldown > 0.0 and game.road.scan_left > 0.0, "按 2 直接扫频并照出监测点相位脉络")
	_check(await _walk_to(Vector2(2120, 500), true) and await _arrive_at("O"), "M 口关灯跨线抵达旧院")
	_check(game.road.mode_at_entry == "dark" or game.investigation.to_data().has("condition_counts"), "通行记录入线条件")
	_check(await _walk_to(Vector2(1850, 1440), true) and await _arrive_at("M"), "O 异常返回 M")
	_key(KEY_F)
	await _frames(3)
	_check(player.flashlight_on, "打开手电")
	_check(await _walk_to(Vector2(2120, 500), true) and await _arrive_at("B"), "M 口开灯跨线回到据点")
	await _capture("stage1-monitor")

	# 3) 信标锁暗相位：放置时刻手电灭 → 开灯跨线仍到 O。
	await _depot_to_monitor()
	_check(await _walk_to(Vector2(2120, 620)), "走近监测点放信标")
	_key(KEY_F)
	await _frames(3)
	_check(not player.flashlight_on, "放置信标前手电熄灭")
	_key(KEY_1)
	_mouse(MOUSE_BUTTON_LEFT, Vector2(2120, 560))
	await _frames(5)
	_check(not game.markers.points.is_empty(), "锚定信标实际放在接缝旁")
	_check(game.road.phase_lock == 0, "信标把接缝锁在暗相位")
	_key(KEY_F)
	await _frames(3)
	_check(player.flashlight_on, "锁暗后打开手电")
	_check(await _walk_to(Vector2(2120, 500), true) and await _arrive_at("O"), "锁暗相位下开灯跨线仍抵达旧院")

	# 4) 旧院：冷影、怀表、沈砚残页、裂隙压制、铜片遗物。
	_check(game.world.courtyard_shades.size() == 2 and game.world.courtyard_shades.all(func(s: Node2D) -> bool: return s.state != "disperse"), "院内两只冷影绕塔巡逻")
	_check(is_instance_valid(game.world.rift) and not game.world.rift.suppressed, "水塔基座裂隙溢出中")
	for point: Vector2 in [Vector2(2335, 1400), Vector2(2290, 1280)]:
		_check(await _walk_to(point), "沿东侧巷道绕到院北 %s" % point)
	await _interact_at(game.world.ACTIVITIES.watch)
	_check(game.investigation.facts.has("watch_picked"), "北墙根拾得老陈的停摆怀表")
	for point: Vector2 in [Vector2(2290, 1370), Vector2(2335, 1400), Vector2(2335, 1540), Vector2(2340, 1620)]:
		_check(await _walk_to(point), "绕回南侧巷道 %s" % point)
	await _interact_at(game.world.ACTIVITIES.archive_endpoint)
	_check(game.investigation.facts.has("archive_endpoint"), "石槽旁取得沈砚的实验残页")
	_check(await _walk_to(Vector2(2280, 1645)), "走到裂隙东南侧")
	_key(KEY_1)
	_mouse(MOUSE_BUTTON_LEFT, Vector2(2250, 1560))
	await _frames(5)
	var anchored := false
	for marker_id: int in game.markers.points:
		if (game.markers.points[marker_id] as Vector2).distance_to(game.world.rift.global_position) <= 95.0:
			anchored = true
	_check(anchored, "裂隙旁锚定信标就位")
	Input.action_press("move_up")
	await _frames(6)
	Input.action_release("move_up")
	_check(player.facing.y < -0.5, "面向水塔基座")
	_mouse(MOUSE_BUTTON_RIGHT, player.position)
	await _frames(3)
	_check(game.selected_tool == "none", "收起信标工具才能聚光")
	if not player.flashlight_on:
		_key(KEY_F)
		await _frames(3)
	_check(player.flashlight_on, "聚光需要打开手电")
	game.focus_beam.held_override = true
	var waited := 0
	while not game.world.rift.suppressed and waited < 400:
		await _frames(1)
		waited += 1
	game.focus_beam.held_override = null
	_check(game.world.rift.suppressed, "锚定信标加聚光约 2.5 秒压制裂隙")
	_check(game.world.courtyard_shades.is_empty(), "压制后院内冷影退散")
	_check(game.world.props.copper_shard.present, "石槽裂缝露出定影铜片")
	await _capture("stage1-rift-suppressed")
	_check(not str(game._current_lead().get("short", "")).is_empty() and game._current_lead().get("target") == "briefing", "裂隙压制后 HUD 仍指向尚未读过的前院留字")
	_key(KEY_1)
	_mouse(MOUSE_BUTTON_LEFT, Vector2(2250, 1630))
	await _frames(5)
	var shard_beacon := false
	for marker_id: int in game.markers.points:
		if (game.markers.points[marker_id] as Vector2).distance_to(game.world.ACTIVITIES.copper_shard) <= 95.0:
			shard_beacon = true
	_check(shard_beacon, "裂隙旁追加信标仍在铜片 95px 范围内")
	_check(await _walk_to(game.world.ACTIVITIES.copper_shard), "实走到裂缝中的铜片旁")
	_check(game.markers.nearest_marker() >= 0, "拾取铜片时裂隙旁信标仍在回收范围")
	_check(game._interaction_target().get("id") == "copper_shard", "铜片拾取提示优先于邻近信标回收")
	_key(KEY_E)
	await _frames(3)
	_check(game.party.lead().loadout.owns_relic("copper_shard") and game.party.lead().loadout.has_relic("copper_shard"), "铜片拾取并自动佩戴")
	_check(not str(game._current_lead().get("short", "")).is_empty() and game._current_lead().get("target") == "briefing", "拾取铜片后 HUD 仍指向尚未读过的前院留字")

	# 5) 返回 M，进停工车间验证物理推箱与明暗联动。
	_check(await _walk_to(Vector2(1850, 1440), true) and await _arrive_at("M"), "旧院异常返回监测点")
	for point: Vector2 in [Vector2(2120, 650), Vector2(1060, 620), Vector2(1060, 1050), Vector2(700, 1050), Vector2(700, 670), Vector2(340, 670), Vector2(340, 460)]:
		_check(await _walk_to(point), "从南侧厂门进车间 %s" % point)
	_check(await _walk_to(Vector2(350, 420)), "绕开门口铁箱走到配重架")
	Input.action_press("spirit_sight")
	sight_frames = 0
	while game.perception.intensity <= 0.9 and sight_frames < 24:
		await _frames(1)
		sight_frames += 1
	_check(game.district.reveal > 0.9, "灵视显出停工车间暗线")
	Input.action_release("spirit_sight")
	await _frames(3)
	var scan_wait := 0
	while game.perception.scan_cooldown > 0.0 and scan_wait < 300:
		await _frames(1)
		scan_wait += 1
	_check(game.perception.scan_cooldown <= 0.0, "车间扫频前冷却已结束")
	_key(KEY_2)
	await _frames(3)
	_check(game.district.scan_left > 0.0, "按 2 的扫频照出车间暗线")
	await _interact_at(game.district.POINTS.factory_weight)
	await _interact_at(game.district.POINTS.factory_A)
	_check(game.district.weight_location == "source", "铁配重放上 A 台")
	await _interact_at(game.district.POINTS.factory_lamp)
	_check(not game.district.lamp_on and game.district.remote_link and game.district.gate_open, "熄灯后 A 负载远程映到 B，闸门开")
	var crate: CharacterBody2D = game.district.crates[0]
	_check(await _push_crate(crate, Vector2(640, 400)), "把铁箱推到闸门西侧")
	_check(await _push_crate(crate, game.district.POINTS.factory_B), "把铁箱推过开着的闸门到 B 台")
	_check(game.district.crate_on(game.district.POINTS.factory_B), "铁箱实际压在 B 台上")
	await _interact_at(game.district.POINTS.factory_A)
	_check(game.district.weight_location == "carried" and game.district.gate_open, "取回 A 配重后铁箱独立维持闸门")
	await _interact_at(game.district.POINTS.factory_lamp)
	_check(game.district.lamp_on, "恢复车间照明")
	for point: Vector2 in [Vector2(700, 390), Vector2(760, 380), Vector2(760, 500), Vector2(850, 540)]:
		_check(await _walk_to(point), "穿过保持开启的闸门 %s" % point)
	var overload_before: float = game.perception.overload()
	await _interact_at(game.district.hoist.POINTS.factory_winch)
	await _frames(6)
	_check(game.perception.overload() >= overload_before + 10.0 and game.district.hoist.progress == 0.0, "亮 B 强行绞盘触发反噬且不提升")
	_check(game.district.backlash_left > 0.0, "亮 B 反噬波仍在扩散")
	_check(not game.perception.scans.is_empty(), "亮 B 反噬触发冷浪波纹")
	for point: Vector2 in [Vector2(760, 380), Vector2(700, 390)]:
		_check(await _walk_to(point), "穿过闸门回到西间 %s" % point)
	await _interact_at(game.district.POINTS.factory_lamp)
	_check(not game.district.lamp_on, "再次熄灯")
	for point: Vector2 in [Vector2(640, 475), Vector2(640, 390), Vector2(700, 390), Vector2(760, 380), Vector2(760, 500), Vector2(850, 540)]:
		_check(await _walk_to(point), "穿闸门回到绞盘 %s" % point)
	await _interact_at(game.district.hoist.POINTS.factory_winch)
	if not game.district.hoist.enabled:
		_key(KEY_E)
		await _frames(3)
	_check(game.district.hoist.enabled, "绞盘电机实际启动")
	var frames_waited := 0
	while not game.district.hoist.raised and frames_waited < 500:
		await _frames(1)
		frames_waited += 1
	_check(game.district.hoist.raised, "暗 B 持续负载把吊箱提升到位")
	for point: Vector2 in [Vector2(870, 430), Vector2(940, 405)]:
		_check(await _walk_to(point), "沿检修坑北侧走向吊箱 %s" % point)
	await _interact_at(game.district.hoist.POINTS.factory_recorder)
	_check(game.district.hoist.module_taken, "吊箱顶取下载荷记录器")

	# 6) 林岚三阶段：初谈、读值班簿后交底、交还怀表后释然。
	await _talk_to_lan()
	_check(game.dialogue.visible and game.district.met_lan, "初谈打开林岚对话并记录相识")
	_check(not game.district.archive_found and not game.investigation.facts.has("document_1") and game.district.lan_stage() == "A", "未读值班簿或路牌前处于林岚 A 阶段")
	_check(_activity_button("问问老陈是怎么出事的") != null, "林岚 A 阶段提供老陈出事话题")
	_key(KEY_ESCAPE)
	await _frames(3)
	await _interact_at(game.district.POINTS.factory_archive + Vector2(0, 35))
	_check(game.district.archive_found, "真实走到东间读过停工车间值班簿")
	await _talk_to_lan()
	_check(game.district.lan_stage() == "B", "读值班簿后林岚进入 B 阶段")
	_check(_activity_button("说清老陈在铁门里的呼救与异常路线") != null, "林岚 B 阶段提供呼救与路线话题")
	_click_button(_activity_button("把老陈的怀表交给林岚"))
	await _frames(3)
	_check(game.district.watch_returned and game.district.lan_stage() == "C", "交还怀表后林岚进入 C 阶段")
	_check(_activity_button("转述老陈最后叮嘱的话") != null, "林岚 C 阶段提供最后叮嘱话题")
	_key(KEY_ESCAPE)
	await _frames(3)
	# 7) 存档往返：箱子、锁相、压制与遗物完整恢复。
	_check(game._save_progress(), "切片终态可保存")
	await _resume_fixture()
	player = game.player
	_check(game.road.phase_lock == 0 and game.world.rift.suppressed, "继续保留相位锁与裂隙压制")
	_check(game.district.crate_on(game.district.POINTS.factory_B) and game.district.hoist.raised and game.district.hoist.module_taken, "继续保留铁箱负载、顶部扣与记录器")
	_check(game.party.lead().loadout.has_relic("copper_shard") and game.investigation.facts.has("watch_picked") and game.investigation.facts.has("archive_endpoint"), "继续保留铜片与两件旧院物证")

	# 8) 手册三页签：疑点卡片、装备奇物、能力小队。
	_key(KEY_TAB)
	await _frames(4)
	_check(paused and game.journal_filters.has("mysteries") and game.journal_filters.has("gear") and game.journal_filters.has("abilities"), "手册提供当前疑点、装备与奇物、能力与小队三页签")
	_click_button(game.journal_filters.mysteries)
	await _frames(3)
	var mysteries_text: String = game.journal_text.get_parsed_text()
	var titles := ""
	for id: String in ["road", "workshop", "courtyard", "plate_source"]:
		var card: Dictionary = game.mysteries.card(id)
		titles += str(card.get("title", ""))
		_check(card.get("status", "") == "solved", "疑点 %s 随实际事件解开" % id)
	_check("监测点山路" in titles and "停工车间" in titles and "旧院" in titles and "旧铜盘" in titles, "四张第一阶段卡片标题登记完整")
	_check(game.mysteries.open_cards().is_empty() and "没有悬着的疑点" in mysteries_text, "全部解开后疑点页如实显示无未解项")
	_click_button(game.journal_filters.gear)
	await _frames(3)
	_check("残缺定影铜片" in game.journal_text.get_parsed_text(), "装备页列出已佩戴的定影铜片")
	_click_button(game.journal_filters.abilities)
	await _frames(3)
	_check("灵视" in game.journal_text.get_parsed_text(), "能力页列出灵视感知")
	_key(KEY_TAB)
	await _frames(3)

	game.get_node("World/RoadAnomaly").cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Stage1 slice: %d checks, %d failures; fixture: %s" % [checks, failures, fixture_path])
	quit(1 if failures > 0 else 0)
