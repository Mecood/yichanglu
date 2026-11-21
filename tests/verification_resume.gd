extends "res://tests/first_verification.gd"

func _run() -> void:
	root.size = Vector2i(960, 600)
	create_timer(50.0).timeout.connect(func() -> void:
		push_error("首次核验独立继续超时")
		quit(1)
	)
	var source := ""
	var checkpoint := ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--checkpoint-file="):
			source = argument.trim_prefix("--checkpoint-file=")
		elif argument.begins_with("--checkpoint-state="):
			checkpoint = argument.trim_prefix("--checkpoint-state=")
	_check(checkpoint in ["before-visitor", "room-provenance", "comparison-in-progress", "contact-interrupted", "verification-complete"] and FileAccess.file_exists(source), "独立进程接收真实五边界样本之一")
	_check(DirAccess.copy_absolute(ProjectSettings.globalize_path(source), ProjectSettings.globalize_path(fixture_path)) == OK, "样本原字节复制至本轮隔离档")
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	_check(game.start_panel.visible and paused and game.boot_result.status == "valid", "全新引擎实际从继续菜单启动")
	original = game.boot_result.data.duplicate(true)
	_click_button(game.continue_button)
	await _frames(4)
	game._set_preference(true, "large_text")
	await _frames(4)
	_check(not paused and not player.movement_locked and not game.start_panel.visible, "真实继续按钮恢复可行动状态")
	_check(root.size == Vector2i(960, 600), "延后_run内设置实际960×600视口")
	if DisplayServer.get_name() != "headless":
		_check(DisplayServer.window_get_size() == Vector2i(960, 600), "实际960物理窗口成立")
	var expected: Dictionary = original.get("verification", Verification.DEFAULTS).duplicate(true)
	if expected.phase in ["contact", "touching"]:
		expected.phase = "ready_contact"
	_check(JSON.parse_string(JSON.stringify(game.verification.state)) == expected and game.verification.focus_slot == -1, "完整局部状态恢复；仅接触中断安全分离、瞬时焦点取消")
	var landing := Vector2(original.player.x, original.player.y)
	if expected.active:
		landing = game.prologue.position + Vector2(expected.player.x, expected.player.y) * game.prologue.ROOM_SCALE
	_check(player.position.distance_to(landing) < 1.0 and game.safe_position.distance_to(Vector2(original.player.x, original.player.y)) < 1.0, "房内坐标与合法外部返回落点分别原样恢复")
	_check(JSON.parse_string(JSON.stringify(game.investigation.to_data())) == original.investigation, "全部旧新正文、数组、计数与次序完整保留")
	for key: String in ["district", "reservoir", "station", "entrance_mode", "current_exit", "markers"]:
		_check(JSON.parse_string(JSON.stringify(game._snapshot()[key])) == original[key], "冷继续地方状态未重置：" + key)
	_check(game.opening_enabled == original.has("opening") and (not game.opening_enabled or game._snapshot().opening == original.opening), "序章历史和旧身份不补写")
	await _capture("cold-" + checkpoint)
	if checkpoint == "before-visitor":
		_key(KEY_E)
		await _frames(3)
		_check(game.activity_id == "keeper" and _activity_button("接应本班") != null and not game.verification.actor.visible, "待到场冷继续仍可接班，不自动认识")
	elif checkpoint == "comparison-in-progress":
		_key(KEY_E)
		await _frames(3)
		_check(game.verification.state.phase == "blind" and game.verification.focus_slot >= 0 and game.verification.state.side == original.verification.side and not game.investigation.facts.has("perception_verified"), "中途回到实际封套可继续观察，布局不重抽、不自动答对")
	else:
		await _talk_liaison()
		if checkpoint == "room-provenance":
			_check(_activity_button("说明我现在") != null and _activity_button("背过身") == null and not game.verification.state.reported, "已核物未告知的冷继续，保留NPC知情边界")
		elif checkpoint == "contact-interrupted":
			_check(_activity_button("同意受控") != null and _activity_button("核对并记录") == null and game.verification.paper_rect().get_center().distance_to(game.prologue.ITEMS.paper.point) < 0.01, "接触中断冷继续先分离待重做，不伪造完成")
		else:
			_check(_activity_button("核对并记录") == null and "下一步查清退04余货" in _dialogue_text() and game.investigation.facts.has("perception_verified"), "完成冷继续幂等，停在共同追查而非自动入会")
	await _capture("cold-action-" + checkpoint)
	if game.dialogue.visible:
		_key(KEY_ESCAPE)
		await _frames(2)
	_check(game._save_progress() and game.store.load_progress().status == "valid" and game.store.load_progress().data.investigation == original.investigation, "继续操作后仍能有效保存，完整正文不变")
	await _finish("Verification cold " + checkpoint)
