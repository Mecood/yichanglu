extends "res://tests/playthrough.gd"

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	_key(KEY_E)
	await _frames(3)
	_check(game.activity_panel.visible and game.activity_id == "briefing" and game.investigation.facts.has("briefing"), "出生点 E 可自愿阅读交接单，交代调查目的")
	await _capture("briefing-preview")
	_key(KEY_ESCAPE)
	await _frames(3)
	_click_button(game.tool_buttons.marker)
	await _frames(3)
	_check(game.selected_tool == "marker" and game.tool_buttons.marker.button_pressed and game.markers.points.is_empty(), "点击工具栏只选择工具，不穿透放置标记")
	_check(game.tool_buttons.meter.disabled and game.tool_buttons.emitter.disabled, "未解锁的工具不会表现为可选")
	_key(KEY_H)
	await _frames(3)
	_check(game.help_panel.visible and paused, "H 打开手册并暂停现场")
	var before: Vector2 = player.position
	Input.action_press("move_right")
	await _frames(12)
	Input.action_release("move_right")
	_check(player.position == before, "阅读时现场不移动")
	_key(KEY_TAB)
	await _frames(3)
	_check(game.help_panel.visible and not game.journal_panel.visible, "手册里的 Tab 用于焦点，不叠开调查记录")
	_check(game.help_panel.is_ancestor_of(root.gui_get_focus_owner()), "手册焦点不会逃到遮罩后的按钮")
	await _capture("help-preview")
	_key(KEY_ESCAPE)
	await _frames(3)
	_check(not paused and not game.help_panel.visible, "Esc 从世界手册返回现场")
	_key(KEY_ESCAPE)
	await _frames(3)
	var focused: Control = root.gui_get_focus_owner()
	_key(KEY_TAB)
	await _frames(3)
	_check(root.gui_get_focus_owner() != focused, "暂停菜单支持 Tab 切换键盘焦点")
	_key(KEY_H)
	await _frames(3)
	_key(KEY_ESCAPE)
	await _frames(3)
	_check(paused and game.pause_panel.visible and not game.help_panel.visible, "从暂停进入手册，返回后仍停在暂停菜单")
	await _capture("pause-paper-preview")
	_key(KEY_ESCAPE)
	for index in 24:
		game.investigation.add_fact("layout_%d" % index, "长记录检查：现场事实应能滚动阅读，不能因为分辨率变化而遮住返回按钮。".repeat(2))
	root.size = Vector2i(960, 600)
	await _frames(4)
	_key(KEY_TAB)
	await _frames(3)
	_check(game.journal_panel.visible and root.get_visible_rect().encloses(game.journal_close.get_global_rect()), "最低窗口保留调查记录返回按钮")
	_check(game.journal_text.get_v_scroll_bar().max_value > game.journal_text.get_v_scroll_bar().page, "长记录可滚动查看")
	await _capture("paper-journal-small-preview")
	_key(KEY_TAB)
	_key(KEY_H)
	await _frames(3)
	_check(root.get_visible_rect().encloses(game.help_close.get_global_rect()), "最低窗口手册返回按钮可见")
	await _capture("help-small-preview")
	_key(KEY_H)
	await _frames(3)
	for id: String in game.tool_buttons:
		_check(root.get_visible_rect().encloses(game.tool_buttons[id].get_global_rect()), "最低窗口工具栏不溢出：" + id)
	# 明确的回访版面样本；完整 campaign 另验证实际找到沈砚再回据点。
	game._set_preference(true, "large_text")
	await _frames(4)
	_key(KEY_ESCAPE)
	await _frames(3)
	_key(KEY_ESCAPE)
	game.station.met_shen = true
	game._open_activity("briefing")
	await _frames(4)
	var briefing_text := ""
	for child in game.activity_content.get_children():
		if child is Label:
			briefing_text += child.text
	_check("已亲自找到沈砚" in briefing_text and "前任调查员沈砚数周未归" not in briefing_text, "交接单回访承认已找到人，不继续发布过时调查目的")
	# The briefing is now a parchment page: fixed title and footer return button live outside the scrolling column.
	var overlay: Control = game.activity_content.get_meta("overlay")
	var close: Button = overlay.get_meta("document_footer").get_meta("document_close") if overlay.has_meta("document_footer") else null
	var page_title: Control = game.activity_content.get_meta("panel_body").get_meta("document_title")
	_check(close != null and root.get_visible_rect().encloses(close.get_global_rect()) and root.get_visible_rect().encloses(page_title.get_global_rect()), "最低窗口回访交接单从标题开始，返回按钮可见")
	await _capture("briefing-return-small-preview")
	_key(KEY_ESCAPE)
	game.road.cue.stop()
	game.reservoir.cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("UI: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
