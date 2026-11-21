extends "res://tests/visual_capture.gd"

# Station art evidence (not a regression suite). godot --path . --script res://tests/station_capture.gd -- [--small] [--tag=before]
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
	# Capture-only shortcut: the pump-house record opens the station route, as in normal play.
	game.old_record_found = true
	game.reservoir.archive_found = true
	game._travel_region("station")
	await _frames(400)
	_check(game.region == "station", "已实际前往山顶校准站")
	var o: Vector2 = game.station.ORIGIN
	_place(o + Vector2(860, 1065))
	await _snap("st-pad-static")
	# One pulse with the flashlight on and one with it off, so both receivers answer and the barrier opens.
	game.markers.preview_enabled = false
	game.station.emit_pulse()
	_key(KEY_F)
	# The source has a 0.6 s cooldown between pulses.
	await _frames(42)
	game.station.emit_pulse()
	_key(KEY_F)
	await _frames(70)
	game.markers.preview_enabled = false
	game.markers.queue_redraw()
	await _frames(2)
	_check(game.station.gate_open, "上下台同时响应后屏障闸打开")
	await _capture(tag + "st-pad-pulse-gate" + suffix)
	_key(KEY_F)
	await _frames(3)
	await _snap("st-pad-light-off")
	_key(KEY_F)
	await _frames(3)
	_place(o + Vector2(1740, 790))
	await _frames(20)
	await _snap("st-east-building-shen")
	_place(o + Vector2(2040, 730))
	await _snap("st-east-record-desk")
	_place(o + Vector2(1800, 1050))
	await _snap("st-east-terminal")
	_place(o + Vector2(560, 1150))
	await _snap("st-west-departure")
	_place(o + Vector2(1000, 260))
	await _snap("st-north-walkway")
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Station capture: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
