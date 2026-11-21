extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var game: Node = load("res://scenes/main.tscn").instantiate()
	game.save_path = "user://tests/shutdown_%d.json" % OS.get_process_id()
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	for index in 4:
		await physics_frame
	game.get_node("World/Soundscape").feedback()
	game.road.cue.stream = game.road.light_cue
	game.road.cue.play()
	game.reservoir.cue.play()
	print("Shutdown: active ambience and three SFX players; exit without test-side cleanup delays.")
	quit(0)
