extends "res://tests/visual_capture.gd"

# Reservoir art evidence (not a regression suite): fixed framings of the bridge, east bank, pump house / levee
# and west dock. godot --path . --script res://tests/reservoir_capture.gd -- [--small] [--tag=before]
var tag: String = ""

func _snap(name: String) -> void:
	await _shot(tag + name)

func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		small = small or argument == "--small"
		if argument.begins_with("--tag="):
			tag = argument.trim_prefix("--tag=") + "-"
	root.size = Vector2i(960, 600) if small else Vector2i(1280, 800)
	suffix = "-960x600-large" if small else "-1280x800"
	create_timer(170.0).timeout.connect(func() -> void: quit(1))
	await _new_game(false)
	# Capture-only shortcut: the old paper opens the reservoir route, as in normal play.
	game.old_record_found = true
	game._travel_region("reservoir")
	await _frames(400)
	_check(game.region == "reservoir", "已实际前往回声水库")
	var o: Vector2 = game.reservoir.ORIGIN
	_place(o + Vector2(1450, 930))
	await _snap("res-bridge-east-bell-light-on")
	_key(KEY_F)
	await _frames(3)
	await _snap("res-bridge-east-bell-light-off")
	_key(KEY_F)
	await _frames(3)
	game.reservoir.gate_open = true
	game.reservoir.echo_remaining = 5.0
	game.reservoir.queue_redraw()
	_place(o + Vector2(1150, 930))
	await _snap("res-bridge-gate-open")
	game.reservoir.gate_open = false
	game.reservoir.echo_remaining = 0.0
	game.reservoir.queue_redraw()
	_place(o + Vector2(1840, 1195))
	await _frames(30)
	await _snap("res-east-muffle-keeper-cage")
	_place(o + Vector2(2100, 680))
	await _snap("res-pump-door")
	_place(o + Vector2(1050, 210))
	await _snap("res-north-levee")
	_place(o + Vector2(560, 1150))
	await _snap("res-west-dock-bell")
	# The two framings the target images were calibrated on (sources/camera-calibration.json).
	_place(o + Vector2(1501.333, 978))
	await _snap("res-target-framing-bridge")
	_place(o + Vector2(1841.333, 1107.333))
	await _snap("res-target-framing-eastbank")
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Reservoir capture: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
