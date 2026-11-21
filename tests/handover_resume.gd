extends "res://tests/mainline_opening.gd"

func _run() -> void:
	root.size = Vector2i(1280, 800)
	create_timer(30.0).timeout.connect(func() -> void:
		push_error("交接独立进程继续超时")
		quit(1)
	)
	var source := ""
	var checkpoint := ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--checkpoint-file="):
			source = argument.trim_prefix("--checkpoint-file=")
		elif argument.begins_with("--checkpoint-state="):
			checkpoint = argument.trim_prefix("--checkpoint-state=")
	_check(checkpoint in ["before-handover", "handed-not-sent", "sent-awaiting-reply"] and FileAccess.file_exists(source), "独立进程收到真实连续流程另存的检查点")
	_check(DirAccess.copy_absolute(ProjectSettings.globalize_path(source), ProjectSettings.globalize_path(fixture_path)) == OK, "复制检查点到本次隔离存档，保留源样本")
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	_check(game.start_panel.visible and paused and game.boot_result.status == "valid", "新引擎进程读取有效主线存档并显示继续入口")
	var original: Dictionary = game.boot_result.data
	_click_button(game.continue_button)
	await _frames(4)
	_check(not paused and not game.start_panel.visible and not player.movement_locked, "通过实际继续按钮恢复行动")
	# JSON读入数字为float；统一持久化表示后仍比较全部字段、正文和数组顺序。
	var restored_investigation: Dictionary = JSON.parse_string(JSON.stringify(game.investigation.to_data()))
	_check(player.position.distance_to(Vector2(original.player.x, original.player.y)) < 1.0 and restored_investigation == original.investigation, "独立进程恢复实际落点与全部调查正文")
	_check(game.opening_enabled == original.has("opening") and game.station.to_data() == original.station and game.reservoir.to_data() == original.reservoir, "独立进程不改序章身份、人物阅读和地方装置历史")
	_check(game.investigation.facts.has("shen_handover") == (checkpoint != "before-handover") and game.investigation.facts.has("help_dispatched") == (checkpoint == "sent-awaiting-reply"), "独立冷启动精确保留交权与送件阶段 " + checkpoint)
	await _capture("cold-" + checkpoint)
	_key(KEY_E)
	await _frames(3)
	if checkpoint == "before-handover":
		_check(game.document_fact_id == "station_record" and game._can_handover_shen(), "交权前可重读原页，明确交接仍可主动完成")
	elif checkpoint == "handed-not-sent":
		_check(game.dialogue.visible and _activity_button("出示对照").disabled and "已核对并签认" in _dialogue_text(), "持件未送恢复沈砚记忆，不重复签交")
	else:
		_check(game.dialogue.visible and _activity_button("交出署名").disabled and "尚待回信" in _dialogue_text(), "已送恢复周弥记忆，无虚构回信或重送")
	await _capture("cold-interaction-" + checkpoint)
	_key(KEY_ESCAPE)
	_check(game._save_progress() and game.store.load_progress().status == "valid", "独立进程继续后可再次保存")
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	await process_frame
	print("Handover cold start %s: %d checks, %d failures; evidence: %s" % [checkpoint, checks, failures, evidence_path])
	quit(1 if failures > 0 else 0)
