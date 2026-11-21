extends "res://tests/slice.gd"

# Graphical evidence only (not a regression suite): fixed framings for the yard map trial and the room camera.
# godot --path . --script res://tests/visual_capture.gd -- --set=yard|room [--small] [--extra]
var shot_set: String = "yard"
var small: bool = false
var extra: bool = false
var suffix: String = ""

func _place(point: Vector2) -> void:
	super._place(point)
	player.position = game.world.separate_from_blocker(player.position)
	player.velocity = Vector2.ZERO
	game._frame_player()
	var camera: Camera2D = player.get_node("Camera2D")
	camera.reset_smoothing()
	camera.force_update_scroll()

func _shot(name: String) -> void:
	# The OS pointer over the window must not add a marker preview ring or placement message to the framing.
	game.markers.preview_enabled = false
	game.markers.pending_placement = false
	game.markers.queue_redraw()
	game.message_remaining = 0.0
	await _frames(20)
	var camera: Camera2D = player.get_node("Camera2D")
	camera.reset_smoothing()
	await _frames(4)
	print("SHOT %s player=%s zoom=%s" % [name + suffix, player.position, camera.zoom])
	await _capture(name + suffix)

func _new_game(prologue: bool) -> void:
	if is_instance_valid(game):
		game.road.cue.stop()
		game.reservoir.cue.stop()
		game.queue_free()
		await process_frame
		OS.delay_msec(100)
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = prologue
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	if small:
		game._set_preference(true, "large_text")
		await _frames(2)

func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--set="):
			shot_set = argument.trim_prefix("--set=")
		small = small or argument == "--small"
		extra = extra or argument == "--extra"
	root.size = Vector2i(960, 600) if small else Vector2i(1280, 800)
	suffix = "-960x600-large" if small else "-1280x800"
	create_timer(120.0).timeout.connect(func() -> void:
		push_error("截图超时")
		quit(1)
	)
	if shot_set == "yard":
		await _yard()
	elif shot_set == "yard2":
		await _yard2()
	else:
		await _room()
	game.road.cue.stop()
	game.reservoir.cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Visual capture %s: %d checks, %d failures" % [shot_set, checks, failures])
	quit(1 if failures else 0)

func _yard() -> void:
	await _new_game(true)
	_key(KEY_ESCAPE)
	await _frames(3)
	game.prologue.awakened = true
	game.prologue.contact = false
	game.prologue.receipt_taken = true
	game.prologue.request_read = true
	game.prologue.departed = true
	game._depart_opening()
	for light: bool in ([true, false] if extra else [true]):
		if player.flashlight_on != light:
			_key(KEY_F)
			await _frames(3)
		_check(player.flashlight_on == light, "手电状态 %s" % light)
		var tag := "" if light else "-light-off"
		_place(Vector2(480, 1050))
		await _shot("yard-briefing" + tag)
		_place(Vector2(1060, 900))
		await _shot("yard-sign" + tag)
	if extra:
		if not player.flashlight_on:
			_key(KEY_F)
			await _frames(3)
		_place(Vector2(1135, 1010))
		await _shot("yard-edge-east")
		_place(Vector2(560, 1335))
		await _shot("yard-edge-south")

func _room() -> void:
	await _new_game(true)
	await _frames(30)
	await _shot("room-opening-first")
	_key(KEY_ESCAPE)
	await _frames(3)
	game.prologue.awakened = true
	game.prologue.contact = false
	game.prologue.receipt_taken = true
	player.position = game.prologue.position + game.prologue.POINTS.request + Vector2(30, 0)
	await _shot("room-before-message")
	game.prologue.request_read = true
	game.investigation.add_fact("object_provenance", game.verification.PROVENANCE)
	game.verification.state.arrived = true
	game.verification.state.documents = true
	game.verification.state.reported = true
	game.verification.state.active = true
	game.verification.state.phase = "blind"
	game.verification.state.side = 0
	game.verification._sync_actor()
	player.position = game.prologue.position + Vector2(game.verification.SLOTS[1].x, game.prologue.POINTS.plate.y)
	await _frames(4)
	_check(game._interaction_target().get("id") == "sleeve_1", "站在第二件封套前")
	await _shot("room-verification-blind")

# Round-2 yard: same two framings with the flashlight on and off, the surveyed B crossing and the plate edges.
func _yard2() -> void:
	await _new_game(true)
	_key(KEY_ESCAPE)
	await _frames(3)
	game.prologue.awakened = true
	game.prologue.contact = false
	game.prologue.receipt_taken = true
	game.prologue.request_read = true
	game.prologue.departed = true
	game._depart_opening()
	for light: bool in [true, false]:
		if player.flashlight_on != light:
			_key(KEY_F)
			await _frames(3)
		_check(player.flashlight_on == light, "手电状态 %s" % light)
		var tag := "-light-on" if light else "-light-off"
		_place(Vector2(480, 1050))
		await _shot("yard2-briefing" + tag)
		_place(Vector2(1060, 900))
		await _shot("yard2-sign" + tag)
	_key(KEY_F)
	await _frames(3)
	_place(Vector2(700, 1175))
	await _shot("yard2-b-crossing")
	_place(Vector2(1790, 1000))
	await _shot("yard2-edge-east")
	_place(Vector2(1300, 470))
	await _shot("yard2-edge-north")
	_place(Vector2(700, 1770))
	await _shot("yard2-edge-south-map-bottom")
