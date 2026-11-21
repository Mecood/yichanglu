extends "res://tests/mainline_release.gd"

var capture_index: int = 0

func _run() -> void:
	_check(DisplayServer.get_name() != "headless", "全程体验基线须图形运行，核验只按实际渲染判断")
	if DisplayServer.get_name() == "headless":
		return
	await super._run()

func _begin_journey() -> void:
	_check(not FileAccess.file_exists(fixture_path) and not FileAccess.file_exists(fixture_path + ".bak"), "唯一隔离路径从空档开始，不导入任何QA或玩家档")
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	_check(game.boot_result.status == "missing" and game.prologue.active and paused and game.opening_intro, "空档进入真实清点间短开场")
	await _capture("empty-save-auto-start")
	_key(KEY_ESCAPE)
	await _frames(2)
	_key(KEY_ESCAPE)
	await _frames(3)
	_click_button(game.restart_button)
	await _frames(3)
	_check(game.restart_confirm.visible and "清点间" in game.restart_confirm.dialog_text, "实际暂停菜单打开新游戏确认")
	await _capture("new-game-confirm")
	_click_button(game.restart_confirm.get_ok_button())
	await _frames(6)
	game = current_scene
	player = game.player
	_check(game.opening_intro and paused, "实际重开呈现新开场")
	for page in range(8):
		if not game.opening_intro:
			break
		_key(KEY_E)
		await _frames(2)
	_check(game.prologue.active and not game.prologue.awakened and game.investigation.facts.is_empty() and not paused, "实际确认后从未觉醒且无材料的新调查连续开始")
	_check_saved("确认新游戏")
	await _capture("opening")
	await _opening_interact("paper")
	_check(game.prologue.awakened and not game.prologue.contact, "亲手分开后仍有残痕")
	await _capture("first-separation")
	await _opening_interact("paper")
	_check(game.prologue.contact, "可主动放回重试")
	await _capture("contact-retry")
	await _opening_interact("paper")
	await _opening_interact("receipt")
	await _capture("clearance-slip")
	await _close_document()
	await _opening_interact("request")
	await _capture("lan-message")
	await _close_document()
	await _opening_interact("leave")
	await _walk_route([Vector2(700, 1000), Vector2(700, 740), Vector2(820, 740)], "按口信找林岚")
	_key(KEY_E)
	await _frames(3)
	_check(game.district.met_lan and game.dialogue.visible, "实际初见林岚")
	await _capture("lan-first-meeting")
	_key(KEY_ESCAPE)
	await _walk_route([Vector2(700, 740), Vector2(700, 1000), Vector2(1060, 1050), Vector2(1060, 620), Vector2(2120, 620)], "不用工厂或工具到山路")
	await _set_light(true)
	_check(await _walk_to(Vector2(2120, 500), true) and await _arrive_at("B"), "实际开灯通行发现回到据点")
	await _capture("road-light-on-return")
	await _walk_route([Vector2(700, 1200)], "从据点再试返回口")
	_check(await _walk_to(Vector2(700, 1090), true) and await _arrive_at("M"), "真实输入返回监测点")
	await _set_light(false)
	_check(await _walk_to(Vector2(2120, 500), true) and await _arrive_at("O"), "主动关灯比较后抵达旧院")
	await _walk_route([Vector2(1850, 1605)], "到旧院纸本")
	await _interact_at(Vector2(2010, 1605), true)
	_check(game.old_record_found and not game.investigation.facts.has("lan_materials"), "取得原材料尚未远程交图")
	await _capture("courtyard-materials")
	await _close_document()
	await _walk_route([Vector2(2340, 1620), Vector2(2335, 1540), Vector2(2335, 1400), Vector2(2290, 1370), Vector2(2290, 1280), Vector2(2260, 1260)], "携图到内插销")
	_check(game._interaction_target().get("id") == "courtyard_gate", "实际靠近内门而非直接改门状态")
	_key(KEY_E)
	await _frames(4)
	_check(game.world.courtyard_gate_open, "亲手开内门，普通绕行仍成立")
	await _capture("ordinary-gate")
	await _walk_route([Vector2(2260, 1150), Vector2(2340, 1120), Vector2(2415, 1060), Vector2(2415, 900), Vector2(2380, 740), Vector2(2260, 650), Vector2(2120, 650), Vector2(1060, 620), Vector2(1060, 1050), Vector2(700, 1050), Vector2(560, 1050)], "普通山路带回原图，不改设备")
	await _interact_at(game.world.ACTIVITIES.briefing)
	_check(game.ending_returned, "普通回程形成首案进展")
	await _capture("reservoir-reason")
	_key(KEY_ESCAPE)
	await _walk_route([Vector2(700, 1000), Vector2(700, 740), Vector2(820, 740)], "把材料亲手交林岚")
	_key(KEY_E)
	await _frames(3)
	await _choose("出示检修")
	_check(game.investigation.facts.has("lan_materials") and not game.player_has_spatial_meter, "当面交图，无工具与全话题门票")
	await _capture("lan-materials")
	_key(KEY_ESCAPE)
	await _walk_route([Vector2(700, 740), Vector2(700, 1000), Vector2(560, 1050)], "回出发位")
	await _base_to_keeper()
	await _choose("交给周弥")
	await _capture("keeper-materials")
	_key(KEY_ESCAPE)
	await _walk_route([Vector2(5000, 1100), Vector2(5000, 620)], "沿东岸普通通道到泵房")
	await _interact_at(game.reservoir.ORIGIN + game.reservoir.POINTS.reservoir_archive, true)
	_check(game.reservoir.archive_found and game.investigation.facts.has("keeper_materials"), "原页和实际收件均由本次游玩取得")
	await _capture("pump-original-page")
	await _close_document()
	await _walk_route([Vector2(4800, 620), Vector2(4800, 210), Vector2(3760, 210), Vector2(3760, 1100)], "按缺页线索普通长堤返程")
	await _interact_at(Vector2(3450, 1200))
	await _walk_route([Vector2(560, 1050)], "避开异常返回线赴站")
	await _interact_at(game.world.ACTIVITIES.expedition)
	_click_button(_activity_button("前往山顶"))
	await _frames(4)
	await _walk_route([Vector2(6650, 250), Vector2(7400, 250), Vector2(7400, 720)], "普通栈道先见沈砚")
	await _interact_at(game.station.ORIGIN + game.station.POINTS.shen)
	_check(game.station.met_shen and not game.station.records_read and not game.investigation.facts.has("shen_handover"), "初见沈砚不自动交权")
	await _capture("shen-before-proof")
	_key(KEY_ESCAPE)
	await _walk_route([Vector2(7640, 800), Vector2(8040, 800)], "去真实原纸工位")
	await _interact_at(game.station.ORIGIN + game.station.POINTS.station_record, true)
	await _capture("station-original-page")
	await _close_document()
	_check(game.station.records_read and not game.investigation.facts.has("shen_handover"), "连续路线实际到交接前，随后复用原发行后半路线")

func _choose(prefix: String) -> void:
	await _capture("before-choice-" + prefix)
	await super._choose(prefix)

func _capture(name: String) -> void:
	capture_index += 1
	var unique: String = "%03d-%s" % [capture_index, name]
	await super._capture(unique)
	var paper: Array[String] = []
	for child: Node in game.activity_content.get_children():
		if child is Label or child is RichTextLabel or child is Button:
			paper.append(child.text)
	var report: FileAccess = FileAccess.open(evidence_path + unique + ".json", FileAccess.WRITE)
	_check(report != null, "记录实际路线节点正文与当前目标")
	if report != null:
		report.store_string(JSON.stringify({"step": unique, "position": player.position, "region": game.region, "hint": game.hint.text, "mainline_hint": game._mainline_hint(), "dialogue_visible": game.dialogue.visible, "available_dialogue_pages": game.dialogue.pages, "activity_visible": game.activity_panel.visible, "available_activity_text": paper, "fact_ids": game.investigation.facts.keys(), "save_hud": game.save_label.text, "notes": "Authored technical input route; available pages are not a claim a first-time player read or understood them. Fixed-fps duration is not player time."}, "\t"))
		report.close()
	if OS.has_feature("qa_profile"):
		print("QA_CAPTURE=" + ProjectSettings.globalize_path(evidence_path + unique + ".png"))
