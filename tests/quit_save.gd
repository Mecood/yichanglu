extends "res://tests/playthrough.gd"

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.get_node("World/Player")
	await _frames(4)
	Input.action_press("move_right")
	await _frames(20)
	Input.action_release("move_right")
	await _frames(2)
	var expected := player.position
	root.close_requested.emit()
	var result: Dictionary = game.store.load_progress()
	_check(result.status == "valid", "关闭窗口前写入有效存档")
	_check(Vector2(result.data.player.x, result.data.player.y).distance_to(expected) < 1.0, "正常退出保存最后步行位置")
	print("Quit-save: %d checks, %d failures; fixture: %s" % [checks, failures, fixture_path])
	quit(1 if failures > 0 else 0)
