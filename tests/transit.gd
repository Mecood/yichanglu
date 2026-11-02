extends "res://tests/playthrough.gd"

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	_check(not game.transition_overlay.visible, "普通探索不显示通行卡片")
	_check(await _walk_to(Vector2(700, 1200)), "从实际出生点走到据点返回口")
	_check(await _walk_to(Vector2(700, 1090), true), "实际跨线开始通行")
	await _frames(80)
	_check(game.transition_overlay.visible and game.transition_content.modulate.a > 0.99, "遮罩完全盖住场景时显示通行卡片")
	_check("调查据点" in game.transition_condition.text and "开启" in game.transition_condition.text and "自然" in game.transition_condition.text, "卡片显示实际起点与入线快照")
	_check("道路监测点" not in game.transition_condition.text and "隐藏旧建筑" not in game.transition_condition.text, "通行卡片不预告目的地")
	_check(game.transition_progress.value > 20 and game.transition_progress.value < 40, "进度条跟随五秒实际通行计时")
	await _capture("transit-natural-preview")
	_key(KEY_ESCAPE)
	await _frames(2)
	var elapsed: float = game.road.elapsed
	var progress: float = game.transition_progress.value
	await _frames(60)
	_check(paused and game.road.elapsed == elapsed and game.transition_progress.value == progress, "暂停同时冻结通行与进度条")
	_click_button(game.settings_button)
	await _frames(2)
	_click_button(game.preference_toggles.large_text)
	await _frames(4)
	_check(game.settings_panel.visible and game.transition_condition.get_theme_font_size("font_size") > 18, "通行中设置大字后重建卡片")
	_key(KEY_ESCAPE)
	await _frames(3)
	_check(not game.settings_panel.visible and paused, "先返回暂停菜单")
	_key(KEY_ESCAPE)
	await _frames(3)
	_check(not paused and "调查据点" in game.transition_condition.text, "重建后返回现场仍保留同一入线条件")
	for index in 12:
		if game.transition_progress.value > progress:
			break
		await _frames(1)
	_check(game.transition_progress.value > progress, "重建后恢复物理计时与进度条")
	_check(await _arrive_at("M"), "新增卡片不改变据点返回口去向")
	_check(not game.transition_overlay.visible, "到达后遮罩和卡片一起消失")
	await _set_light(false)
	_check(await _walk_to(Vector2(2120, 500), true), "实际关灯跨入监测点")
	await _frames(80)
	_key(KEY_F)
	await _frames(3)
	_check(player.flashlight_on and "关闭" in game.transition_condition.text, "途中切灯不修改入线快照")
	_check("隐藏旧建筑" not in game.transition_condition.text, "首次关灯通行不提前公开未知出口")
	root.size = Vector2i(960, 600)
	await _frames(4)
	_check(root.get_visible_rect().encloses(game.transition_content.get_global_rect()), "最小窗口大字卡片完整可见")
	_check(game.transition_condition.size.y >= game.transition_condition.get_minimum_size().y, "入线条件两行完整排版")
	await _capture("transit-dark-small-preview")
	_check(await _arrive_at("O"), "途中切灯仍按原快照抵达旧建筑")
	_check(await _walk_to(Vector2(1850, 1440), true), "旧建筑返回口仍可使用")
	_check(await _arrive_at("M"), "返回监测点")
	# 独立状态边界：装置获得/安装已由 slice 覆盖，此处只验证稳定入口的展示。
	game.road.set_mode("stabilized")
	await _frames(3)
	_check(await _walk_to(Vector2(2120, 500), true), "稳定入口实际跨线")
	await _frames(80)
	_check("稳定" in game.transition_condition.text and "开启" in game.transition_condition.text, "稳定入口展示实际改造与入线手电，不显示自然条件")
	await _capture("transit-stable-small-preview")
	_check(await _arrive_at("O"), "稳定模式下开灯去向保持不变")
	game.road.cue.stop()
	game.queue_free()
	await process_frame
	print("Transit: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
