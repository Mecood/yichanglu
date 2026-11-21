extends "res://tests/playthrough.gd"

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	await _frames(4)
	var before: String = FileAccess.get_file_as_string(fixture_path)
	game.queue_free()
	await process_frame
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	root.add_child(game)
	current_scene = game
	await process_frame
	_check(game.start_panel.visible and not game.session_ready, "有进度时停在继续入口，尚未开始调查")
	var preferences_path: String = fixture_path.get_basename() + ".prefs.cfg"
	_check(not FileAccess.file_exists(preferences_path), "测试前未创建设置文件")
	root.close_requested.emit()
	_check(FileAccess.get_file_as_string(fixture_path) == before, "启动页退出不写调查存档")
	_check(not FileAccess.file_exists(preferences_path), "启动页退出不新建未修改的设置文件")
	print("Start-menu quit: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
