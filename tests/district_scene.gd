extends "res://tests/slice.gd"

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(5)
	await _capture("district-scene-base-preview")
	for point: Vector2 in [Vector2(700, 1050), Vector2(700, 670), Vector2(340, 670), Vector2(340, 640)]:
		_check(await _walk_to(point), "从据点前院实际走向车间南门：%s" % point)
	await _capture("district-scene-factory-approach-preview")
	for point: Vector2 in [Vector2(700, 670), Vector2(700, 1050), Vector2(1060, 1050), Vector2(1260, 1020)]:
		_check(await _walk_to(point), "沿前院和设备棚支路实际步行：%s" % point)
	await _capture("district-scene-shed-preview")
	for point: Vector2 in [Vector2(1060, 1020), Vector2(1060, 620), Vector2(2120, 620), Vector2(2260, 620), Vector2(2260, 590)]:
		_check(await _walk_to(point), "沿普通山路走到监测点和控制箱：%s" % point)
	await _capture("district-scene-monitor-approach-preview")
	_check(await _walk_to(Vector2(2120, 620)), "沿监测点支路回到接缝前")
	await _set_light(false)
	await _capture("district-scene-dark-seam-preview")
	_check(await _walk_to(Vector2(2120, 500), true) and await _arrive_at("O"), "无需仪器实际关灯跨线抵达旧院")
	for point: Vector2 in [Vector2(1850, 1590), Vector2(2050, 1590)]:
		_check(await _walk_to(point), "从旧院落点沿院内小路走向记录桌：%s" % point)
	await _capture("district-scene-old-courtyard-preview")
	_key(KEY_E)
	await _frames(3)
	await _close_document()
	_check(game.old_record_found and not game.player_has_spatial_meter, "场地衔接后仍可直接取得记录，不增加工具门票")
	_check(await _walk_to(Vector2(2300, 1590)), "沿旧院小路走到旧接收箱")
	await _capture("district-scene-old-mailbox-preview")
	_check(await _walk_to(Vector2(1850, 1590)), "从旧接收箱沿院内路回返程处")
	_check(await _walk_to(Vector2(1850, 1440), true) and await _arrive_at("M"), "旧院返回口仍可实际使用")
	await _set_light(true)
	_check(await _walk_to(Vector2(2120, 500), true) and await _arrive_at("B"), "监测点开灯仍回到原据点")
	_check(await _walk_to(Vector2(480, 1200)) and await _walk_to(Vector2(480, 1050)), "从实际落点走回前院")
	for point: Vector2 in [Vector2(1060, 1050), Vector2(700, 1050), Vector2(480, 1050)]:
		_check(await _walk_to(point), "沿主路返回据点：%s" % point)
	root.size = Vector2i(960, 600)
	game._set_preference(true, "large_text")
	await _frames(5)
	_key(KEY_ESCAPE)
	await _frames(3)
	_key(KEY_ESCAPE)
	await _frames(4)
	await _capture("district-scene-small-preview")
	_check(game._save_progress(), "实际走过前院和支路后保存有效")
	await _resume_fixture()
	_check(player.position.distance_to(Vector2(480, 1050)) < 15.0 and game.region == "district", "场景调整后继续恢复刚才步行位置")
	game.road.cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("District scene: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
