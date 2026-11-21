extends "res://tests/verification_visibility.gd"

func _initialize() -> void:
	super._initialize()
	fixture_path = "user://tests/mainline_release_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]

func _journey_timeout() -> float:
	return 600.0

func _run() -> void:
	root.size = Vector2i(1280, 800)
	create_timer(_journey_timeout()).timeout.connect(func() -> void:
		push_error("0.52主线代表回放超时")
		quit(1)
	)
	var resume: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--resume-file="):
			resume = argument.trim_prefix("--resume-file=")
	if not resume.is_empty():
		_check(resume.begins_with("user://tests/mainline_release_") and resume.ends_with(".json") and not ".." in resume, "完成继续只读明确QA副本，拒绝玩家主档")
		await _load_qa(resume)
		await _resume_complete()
		return
	await _begin_journey()
	await _handover_and_reply()
	original = game.store.load_progress().data.duplicate(true)
	_key(KEY_E)
	await _frames(3)
	await _choose("接应本班")
	var arrival: Vector2 = game.verification.actor.global_position
	_check(game.verification.actor.visible and not game.investigation.facts.has("liaison_met"), "许澄实际到场但未提前认识")
	await _capture("release-liaison-arrival")
	await _walk_route([Vector2(player.position.x, arrival.y + 64), arrival + Vector2(0, 64), arrival + Vector2(0, 40)], "到来人面前核身份")
	_key(KEY_E)
	await _frames(3)
	await _choose("出示签认")
	await _choose("同去原")
	await _room_at(Vector2(140, 80.22))
	_key(KEY_E)
	await _frames(3)
	_check(game.investigation.facts.has("object_provenance") and not game.verification.state.reported, "原处核物不替代主角主动告知")
	await _capture("release-source-workband")
	await _talk_liaison()
	await _choose("说明我现在")
	await _choose("背过身")
	var previous: int = -1
	for round_index: int in 2:
		var selected: int = -1
		for mode: Dictionary in [{"name": "1280-normal", "size": Vector2i(1280, 800), "large": false}, {"name": "960-large-reduced", "size": Vector2i(960, 600), "large": true}]:
			root.size = mode.size
			game._set_preference(mode.large, "large_text")
			game._set_preference(mode.large, "reduced_motion")
			await _frames(4)
			_check(root.size == mode.size, "发行观察窗口匹配实际尺寸")
			if DisplayServer.get_name() != "headless":
				_check(DisplayServer.window_get_size() == mode.size, "发行实际物理窗口匹配")
			var scores: Array[float] = []
			for index: int in 2:
				scores.append(await _sample_view(round_index, mode.name, index))
				_key(KEY_ESCAPE)
				await _frames(2)
			if DisplayServer.get_name() != "headless":
				_check(absf(scores[0] - scores[1]) > 0.04, "发行两侧真实渲染仍能辨残痕")
				var detected: int = 0 if scores[0] > scores[1] else 1
				_check(selected < 0 or selected == detected, "发行普通与小窗画面判断一致")
				selected = detected
		if DisplayServer.get_name() == "headless":
			selected = int(game.verification.state.side)
			print("Headless: internal side only advances lifecycle; no pixel visibility claim.")
		_check(previous < 0 or selected != previous, "发行第二轮实际换侧")
		previous = selected
		await _observe(selected)
		if round_index == 0:
			_key(KEY_ENTER)
		else:
			_mouse(MOUSE_BUTTON_LEFT, game.prologue.position + game.verification.sleeve_rect(selected).get_center())
		await _frames(3)
		_check(game.verification.state.rounds == round_index + 1 and is_equal_approx(player.modulate.a, 1.0), "发行指认揭示后人物恢复")
		await _capture("release-round-%d-reveal" % round_index)
		if round_index == 0:
			await _talk_liaison()
			await _choose("背过身")
	await _talk_liaison()
	await _choose("同意受控")
	await _room_at(Vector2(176, 80.22))
	_key(KEY_E)
	await _frames(3)
	_check(game.verification.state.phase == "touching", "发行亲手接触后纸才活动")
	await _capture("release-controlled-contact")
	await _room_at(Vector2(158, 80.22))
	_key(KEY_E)
	await _frames(3)
	_check(game.verification.state.phase == "separated", "发行亲手分开纸盘")
	await _capture("release-paper-separated")
	await _talk_liaison()
	await _choose("核对并记录")
	_key(KEY_ESCAPE)
	await _frames(3)
	_check(game.verification.state.phase == "complete" and game.investigation.facts.has("perception_verified"), "发行本人确认初步证据，不自动入会")
	_check_history()
	_save_checkpoint("verification-complete")
	print("QA_CHECKPOINT=" + ProjectSettings.globalize_path(fixture_path.get_basename() + "-verification-complete.json"))
	print("QA_VISIBILITY=" + JSON.stringify(visibility_records))
	await _capture("release-verification-complete")
	await _finish("Mainline release")

func _handover_and_reply() -> void:
	await _walk_route([Vector2(8040, 800), Vector2(7680, 800)], "从原纸夹走回沈砚")
	await _interact_at(game.station.ORIGIN + game.station.POINTS.shen)
	await _choose("出示对照")
	_check(game.document_fact_id == "shen_handover" and not game.investigation.facts.has("help_dispatched"), "当面交权取得署名附件，尚未送件")
	await _capture("release-signed-annex")
	await _close_document()
	await _station_to_base()
	await _base_to_keeper()
	await _choose("交出署名")
	_check(game.document_fact_id == "help_dispatched" and not game.investigation.facts.has("contact_reply"), "亲手交周弥人工转交，未凭空收信")
	await _capture("release-dispatch-receipt")
	await _close_document()
	_key(KEY_E)
	await _frames(3)
	await _choose("随下一班")
	_check(game.region == "district" and game.investigation.facts.has("help_courier"), "真实随检修班次返回据点")
	await _base_to_keeper()
	await _choose("领取协作处")
	_check(game.document_fact_id == "contact_reply", "亲手领取人工回信")
	await _capture("release-contact-reply")
	await _close_document()
	await _walk_route([Vector2(4800, 1100), Vector2(4800, 210), Vector2(3760, 210), Vector2(3760, 1100)], "带回信沿长堤返程")
	await _interact_at(Vector2(3450, 1200))
	await _walk_route([Vector2(560, 1050)], "从西侧通道到出发位")
	await _interact_at(game.world.ACTIVITIES.expedition)
	_click_button(_activity_button("前往山顶"))
	await _frames(4)
	await _walk_route([Vector2(6650, 250), Vector2(7400, 250), Vector2(7400, 800), Vector2(8040, 800)], "普通栈道到原始纸夹")
	await _interact_at(game.station.ORIGIN + game.station.POINTS.station_record, true)
	_check(game.document_fact_id == "clearance_register", "原工位翻核搬运原簿")
	await _capture("release-clearance-register")
	await _close_document()
	await _walk_route([Vector2(8040, 800), Vector2(7680, 800)], "带原簿回本人面前")
	await _interact_at(game.station.ORIGIN + game.station.POINTS.shen)
	await _choose("出示回信")
	_check(game.document_fact_id == "meeting_prepared" and not game.investigation.facts.has("meeting_notified"), "明确出示后签认，未远程回送")
	await _capture("release-signed-meeting")
	await _close_document()
	await _station_to_base()
	await _base_to_keeper()
	await _choose("交回约见")
	_check(game.document_fact_id == "meeting_notified" and not game.verification.state.arrived, "回送真实回单后仍待本人到场")
	await _capture("release-meeting-notified")
	await _close_document()

func _begin_journey() -> void:
	await _load_qa("res://tests/fixtures/mainline-v052-before-handover.json")
	_check(game.region == "station" and game.station.records_read and not game.investigation.facts.has("shen_handover"), "QA起点是原页已读、尚未署名交接，不冒充从新游戏连续游玩")

func _load_qa(source: String) -> void:
	_check(FileAccess.file_exists(source), "发行使用明确QA检查点")
	_check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(fixture_path.get_base_dir())) == OK, "新回放身份先建立隔离QA目录")
	_check(DirAccess.copy_absolute(ProjectSettings.globalize_path(source), ProjectSettings.globalize_path(fixture_path)) == OK, "原字节复制到唯一QA档")
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	_check(paused and game.boot_result.status == "valid", "发行实际继续菜单识别QA档")
	original = game.boot_result.data.duplicate(true)
	_click_button(game.continue_button)
	await _frames(4)
	_check(not paused and not player.movement_locked, "发行继续后可实际操作")
	_check_saved("发行继续")

func _station_to_base() -> void:
	await _walk_route([Vector2(7400, 800), Vector2(7400, 250), Vector2(6650, 250), Vector2(6550, 1100)], "带材料走普通栈道下山")
	await _interact_at(Vector2(6550, 1200))

func _base_to_keeper() -> void:
	await _walk_route([Vector2(560, 1050)], "绕开返回线到出发位")
	await _interact_at(game.world.ACTIVITIES.expedition)
	_click_button(_activity_button("前往回声"))
	await _frames(4)
	await _walk_route([Vector2(3760, 1100), Vector2(3760, 210), Vector2(4790, 210), Vector2(4800, 1100), Vector2(4970, 1150)], "沿普通长堤亲自到周弥面前")
	await _interact_at(game.reservoir.ORIGIN + game.reservoir.keeper_position())

func _resume_complete() -> void:
	root.size = Vector2i(960, 600)
	game._set_preference(true, "large_text")
	await _frames(4)
	_check(root.size == Vector2i(960, 600), "完成继续实际960窗口")
	if DisplayServer.get_name() != "headless":
		_check(DisplayServer.window_get_size() == Vector2i(960, 600), "完成继续物理960窗口")
	_check(game.verification.state.phase == "complete" and JSON.parse_string(JSON.stringify(game.verification.state)) == original.verification and game.verification.focus_slot == -1 and is_equal_approx(player.modulate.a, 1.0), "完成局部历史完整恢复，瞬时观察不遗留")
	_check(JSON.parse_string(JSON.stringify(game.investigation.to_data())) == original.investigation, "完成继续全部调查正文与计数未丢")
	_check_history()
	await _talk_liaison()
	_check("下一步查清退04余货" in _dialogue_text() and _activity_button("核对并记录") == null, "完成后目标停在余货待查，不自动邀请或重记")
	await _capture("release-complete-continue-960-large")
	_key(KEY_ESCAPE)
	await _frames(2)
	_check_saved("完成独立继续后操作")
	await _finish("Mainline release cold")
