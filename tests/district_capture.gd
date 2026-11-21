extends "res://tests/visual_capture.gd"

# District (山口) rest-of-map evidence (not a regression suite). -- [--small] [--tag=before]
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
	await _frames(20)
	_place(Vector2(2120, 660))
	await _snap("dr-monitor-light-on")
	_key(KEY_F)
	await _frames(3)
	await _snap("dr-monitor-light-off")
	_key(KEY_F)
	await _frames(3)
	game.road.set_mode("sealed")
	await _frames(4)
	await _snap("dr-monitor-sealed")
	game.road.set_mode("natural")
	await _frames(4)
	_place(Vector2(2110, 1610))
	await _snap("dr-courtyard-light-on")
	_key(KEY_F)
	await _frames(3)
	await _snap("dr-courtyard-light-off")
	_key(KEY_F)
	await _frames(3)
	_place(Vector2(2280, 1300))
	await _snap("dr-courtyard-gate-tower")
	_place(Vector2(1300, 300))
	await _snap("dr-north-woods")
	_place(Vector2(1780, 900))
	await _snap("dr-east-seam")
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("District capture: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
