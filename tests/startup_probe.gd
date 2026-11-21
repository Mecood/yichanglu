extends SceneTree

# Measurement tool (not a regression suite): engine start to an operable start menu with a valid save.
# godot --path . --script res://tests/startup_probe.gd -- --source=<valid save json>
var game: Node

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var source := ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--source="):
			source = argument.trim_prefix("--source=")
	var target := "user://tests/startup_probe_%d.json" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	DirAccess.copy_absolute(source, ProjectSettings.globalize_path(target))
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = target
	root.add_child(game)
	current_scene = game
	while not (game.start_panel.visible and game.continue_button.has_focus()):
		await process_frame
	await process_frame
	print("STARTUP_MS=%d" % Time.get_ticks_msec())
	game.road.cue.stop()
	game.reservoir.cue.stop()
	game.queue_free()
	await process_frame
	quit(0)
