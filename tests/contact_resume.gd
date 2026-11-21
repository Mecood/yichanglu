extends "res://tests/mainline_opening.gd"

func _run() -> void:
	root.size = Vector2i(960, 600)
	create_timer(30.0).timeout.connect(func() -> void:
		push_error("人工回信独立进程继续超时")
		quit(1)
	)
	var source := ""
	var checkpoint := ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--checkpoint-file="):
			source = argument.trim_prefix("--checkpoint-file=")
		elif argument.begins_with("--checkpoint-state="):
			checkpoint = argument.trim_prefix("--checkpoint-state=")
	_check(checkpoint in ["legacy-sent", "reply-collected", "meeting-prepared", "meeting-notified"] and FileAccess.file_exists(source), "独立进程收到真实流程检查点或已验收旧送件样本")
	_check(DirAccess.copy_absolute(ProjectSettings.globalize_path(source), ProjectSettings.globalize_path(fixture_path)) == OK, "原样复制到本次隔离档，不改源样本")
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	_check(game.start_panel.visible and paused and game.boot_result.status == "valid", "新引擎从有效存档显示继续入口")
	var original: Dictionary = game.boot_result.data
	_click_button(game.continue_button)
	await _frames(4)
	game._set_preference(true, "large_text")
	await _frames(4)
	_check(not paused and not game.start_panel.visible and not player.movement_locked, "通过真实继续按钮恢复行动")
	_check(player.position.distance_to(Vector2(original.player.x, original.player.y)) < 1.0 and JSON.parse_string(JSON.stringify(game.investigation.to_data())) == original.investigation, "冷启动保留实际落点与全部调查字段、正文和次序")
	_check(game.opening_enabled == original.has("opening") and game.station.to_data() == original.station and game.reservoir.to_data() == original.reservoir and game.district.to_data() == original.district and game.road.entrance_mode == original.entrance_mode, "身份、设备方案和各地装置历史完整保留")
	_check(root.size == Vector2i(960, 600) and game.preferences.values.large_text, "冷继续的实际窗口960×600并启用大字")
	if DisplayServer.get_name() != "headless":
		_check(DisplayServer.window_get_size() == Vector2i(960, 600), "冷继续的物理窗口960×600")
	await _capture("cold-" + checkpoint)
	_key(KEY_E)
	await _frames(3)
	if checkpoint == "legacy-sent":
		_check(game.dialogue.visible and not game.investigation.facts.has("contact_reply") and not _activity_button("随下一班").disabled and _activity_button("领取协作处") == null, "旧送件档可主动接班次，不自动补回信或改旧收条")
	elif checkpoint == "reply-collected":
		_check(game.dialogue.visible and _activity_button("领取协作处").disabled and not game.investigation.facts.has("meeting_prepared") and "原信已经亲手交给你" in _dialogue_text(), "已领信冷继续保持周弥记忆，不重复领取或自动签认")
	elif checkpoint == "meeting-prepared":
		_check(game.dialogue.visible and _activity_button("出示回信").disabled and not game.investigation.facts.has("meeting_notified") and "你当面带来的回信" in _dialogue_text(), "签认未回送冷继续停在沈砚，不能冒充周弥已收回单")
	else:
		_check(game.dialogue.visible and _activity_button("交回约见").disabled and "联络员还没到" in _dialogue_text() and "现场核验尚未开始" in game._mainline_hint(), "回送后冷继续保留待到场边界，不生成核验或入会")
	await _capture("cold-interaction-" + checkpoint)
	_key(KEY_ESCAPE)
	_check(game._save_progress() and game.store.load_progress().status == "valid" and game.store.load_progress().data.investigation == original.investigation, "继续后可保存，原调查全文与阶段不变")
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	await process_frame
	print("Contact cold start %s: %d checks, %d failures; evidence: %s" % [checkpoint, checks, failures, evidence_path])
	quit(1 if failures > 0 else 0)
