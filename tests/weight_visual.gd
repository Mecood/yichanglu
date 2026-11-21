extends "res://tests/slice.gd"

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	_check(not player.carrying_weight, "新调查不显示随身配重")
	for point: Vector2 in [Vector2(700, 1000), Vector2(700, 670), Vector2(340, 670), Vector2(340, 540), game.district.POINTS.factory_weight]:
		_check(await _walk_to(point), "实际走到原配重架：%s" % point)
	_check(await _walk_to(game.district.POINTS.factory_weight + Vector2(-40, 0)), "站在架旁，留出完整物件轮廓")
	await _capture("weight-rack-preview")
	_key(KEY_E)
	await _frames(3)
	_check(player.carrying_weight and game.district.weight_location == "carried", "实际拿起唯一配重后显示携带贴图")
	_check(await _walk_to(Vector2(390, 515)), "带配重走到搬运空地，再核对四向移动")
	for action: String in ["move_right", "move_up", "move_left", "move_down"]:
		Input.action_press(action)
		await _frames(12)
		_check(player.velocity.length() > 100.0 and player.carrying_weight, "携带时原移动仍有效：" + action)
		await _capture("weight-" + action + "-preview")
		Input.action_release(action)
		await _frames(3)
	_check(player.get_node("CollisionShape2D").shape.radius == 13.0, "携带只改变表现，不改变脚底碰撞")
	await _interact_at(game.district.POINTS.factory_A)
	_check(not player.carrying_weight and game.district.weight_location == "source", "放到 A 后移除随身表现，物件留在台面")
	_check(await _walk_to(Vector2(600, 400)), "放下后移开人物，检查 A 台上的物件")
	await _capture("weight-on-a-preview")
	await _interact_at(game.district.POINTS.factory_A)
	_check(player.carrying_weight and game._save_progress(), "取回后可正常保存携带状态")
	await _resume_fixture()
	_check(player.carrying_weight and game.district.weight_location == "carried", "继续旧结构状态后恢复携带表现")
	for point: Vector2 in [Vector2(340, 540), Vector2(340, 670), Vector2(700, 670), Vector2(700, 740), Vector2(1100, 740), Vector2(1100, 250), Vector2(960, 275)]:
		_check(await _walk_to(point), "携带时仍能走普通检修绕行：%s" % point)
	await _interact_at(game.district.POINTS.factory_B)
	_check(not player.carrying_weight and game.district.weight_location == "receiver" and game.district.gate_open, "放到 B 后恢复地面表现及原实体负载")
	_check(await _walk_to(Vector2(900, 400)), "离开 B 台后配重仍独立维持负载")
	await _capture("weight-on-b-preview")
	await _interact_at(game.district.POINTS.factory_B)
	_check(player.carrying_weight, "再次取回 B 的同一配重")
	_check(await _walk_to(Vector2(875, 550)), "携带时可离开承重台")
	root.size = Vector2i(960, 600)
	await _frames(4)
	await _capture("weight-carried-small-preview")
	game._restart_round()
	await process_frame
	await process_frame
	await _frames(4)
	game = current_scene
	player = game.player
	_check(not player.carrying_weight and game.district.weight_location == "rack", "重开不残留随身贴图或复制配重")
	game.queue_free()
	await process_frame
	print("Weight visuals: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
