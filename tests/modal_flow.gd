extends "res://tests/playthrough.gd"

func _run() -> void:
	create_timer(120.0).timeout.connect(func() -> void:
		push_error("菜单返回流程超时")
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
	game.investigation.add_fact("menu_probe", "独立菜单恢复样本")
	game._save_progress()
	_key(KEY_ESCAPE)
	await _frames(2)
	_click_button(game.restart_button)
	await _frames(2)
	_check(game.restart_confirm.visible and paused, "实际按钮打开重开确认，现场暂停")
	var previous_id := game.get_instance_id()
	_dialog_key(game.restart_confirm, KEY_ENTER)
	await _frames(4)
	game = current_scene
	player = game.player
	_check(game.get_instance_id() == previous_id and game.investigation.facts.has("menu_probe"), "取消按钮获得初始焦点时 Enter 取消重开，保留调查")
	_check(not game.restart_confirm.visible and paused and game.pause_panel.visible, "键盘取消重开回到暂停菜单")
	_click_button(game.settings_button)
	await _frames(2)
	var settings_id: int = game.settings_panel.get_instance_id()
	var toggle: CheckButton = game.preference_toggles.large_text
	var feedback: String = game.hint.text
	_click_button(game.preference_toggles.large_text)
	_check(game.settings_panel.get_instance_id() == settings_id and is_instance_valid(toggle), "字号更新保留当前设置控件，不销毁正在操作的按钮")
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	await _frames(5)
	_check(not paused and not game.settings_panel.visible and not game.pause_panel.visible, "改字号后立即返回现场，不被延迟重建重新打开设置")
	_check(game.preferences.values.large_text and game.help_close.get_theme_font_size("font_size") > 18, "立即返回后新阅读字号仍已应用")
	_check(game.hint.text == feedback and game.hint.get_theme_font_size("font_size") == 18, "字号更新保留现场反馈和紧凑 HUD 字号")
	await _capture("modal-fast-return-preview")
	_key(KEY_ESCAPE)
	await _frames(2)
	_click_button(game.settings_button)
	await _frames(2)
	root.size = Vector2i(960, 600)
	await _frames(3)
	_click_button(toggle)
	await _frames(3)
	_check(game.settings_panel.visible and paused and root.gui_get_focus_owner() == toggle, "缩回正常字号仍保持设置与键盘焦点")
	_check(game.preference_labels.master.get_theme_font_size("font_size") == 22, "阅读标签使用原始字号，反复切换不累乘")
	_click_button(toggle)
	await _frames(3)
	_check(game.preference_labels.master.get_theme_font_size("font_size") == 28 and root.get_visible_rect().encloses(game.settings_close.get_global_rect()), "小窗口大字设置保留返回按钮")
	var focus_style: StyleBox = toggle.get_theme_stylebox("focus")
	_check(focus_style.get_script() == preload("res://scripts/focus_box.gd") and focus_style._get_draw_rect(Rect2(0, 0, 100, 40)).size.x > 100, "字号选项获得焦点后有可见的键盘焦点外框")
	await _capture("modal-settings-focus-preview")
	await _failed_save_returns(toggle)
	game.road.cue.stop()
	game.reservoir.cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Modal flow: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func _failed_save_returns(toggle: CheckButton) -> void:
	var blocker_path: String = fixture_path + ".menu-blocker"
	var blocker := FileAccess.open(blocker_path, FileAccess.WRITE)
	blocker.store_string("file blocks directory")
	blocker.close()
	var preferences_path: String = game.preferences.path
	game.preferences.path = blocker_path + "/prefs.cfg"
	_click_button(toggle)
	await _frames(3)
	_check(game.settings_panel.visible and paused and game.preference_skip.visible and "暂未保存" in game.preference_status.text, "字号即时保存失败保持设置和明确返回选项")
	await _capture("modal-settings-save-failed-preview")
	_click_button(game.preference_skip)
	await _frames(3)
	_check(not game.settings_panel.visible and game.pause_panel.visible and paused, "设置失败仍可回到原暂停菜单")
	game.preferences.path = preferences_path
	_key(KEY_M)
	await _frames(3)
	_check(game.map_panel.visible and game.map_return_to_pause and paused, "从暂停打开地区图作为退出失败的返回上下文")
	var store_path: String = game.store.path
	game.store.path = blocker_path + "/slot.json"
	root.close_requested.emit()
	await _frames(3)
	_check(game.quit_confirm.visible and game.map_panel.visible and paused, "退出保存失败保留原地区图和确认框")
	_dialog_key(game.quit_confirm, KEY_ESCAPE)
	await _frames(3)
	_check(not game.quit_confirm.visible and game.map_panel.visible and paused, "Esc 取消失败退出后仍在地区图")
	_key(KEY_ESCAPE)
	await _frames(3)
	_check(not game.map_panel.visible and game.pause_panel.visible and paused, "地区图返回原暂停菜单，不意外放行现场")
	_key(KEY_ESCAPE)
	await _frames(3)
	game.store.path = store_path
	_check(not paused and game._save_progress() and game.investigation.facts.has("menu_probe"), "恢复路径后可继续保存，原调查事实保留")
	_check(game.preferences.save(), "测试恢复独立设置路径后保存成功")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(blocker_path))

func _dialog_key(dialog: Control, code: Key) -> void:
	var viewport: Viewport = root
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		viewport.push_input(event, true)
