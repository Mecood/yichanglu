extends "res://tests/workshop_plate.gd"

func _run() -> void:
	create_timer(180.0).timeout.connect(func() -> void: quit(1))
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	await _old_positions()
	game.road.cue.stop()
	game.queue_free()
	await process_frame
	print("Workshop plate saves: %d checks, %d failures; fixture %s" % [checks, failures, fixture_path])
	quit(1 if failures else 0)
