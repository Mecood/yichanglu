extends "res://tests/visual_capture.gd"

# HUD v2 evidence (not a regression suite): idle, near-prompt, lead change + place title, message + save mark,
# reservoir without floating captions, room framing. Prints idle HUD coverage and room width share.
func _coverage(label: String) -> void:
	var area := 0.0
	var screen: Vector2 = game.get_viewport_rect().size
	var parts: Array[Control] = [game.hud.lead_tag, game.hud.quick_row]
	for id: String in game.hud.slots:
		if game.hud.slots[id].is_visible_in_tree():
			parts.append(game.hud.slots[id])
	for control: Control in parts:
		if control.is_visible_in_tree():
			area += control.get_global_rect().get_area()
	print("COVERAGE %s %.3f%%" % [label + suffix, area / (screen.x * screen.y) * 100.0])

func _room_share(label: String) -> void:
	var picture: Rect2 = game.prologue.get_global_transform_with_canvas() * game.prologue.ART_RECT
	print("ROOM %s width=%.1f share=%.1f%% zoom=%.3f" % [label + suffix, picture.size.x, picture.size.x / game.get_viewport_rect().size.x * 100.0, player.get_node("Camera2D").zoom.x])

func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		small = small or argument == "--small"
	root.size = Vector2i(960, 600) if small else Vector2i(1280, 800)
	suffix = "-960x600-large" if small else "-1280x800"
	create_timer(170.0).timeout.connect(func() -> void: quit(1))
	await _new_game(true)
	await _frames(30)
	_key(KEY_ESCAPE)
	await _frames(3)
	game.prologue.awakened = true
	game.prologue.receipt_taken = true
	player.position = game.prologue.position + game.prologue.POINTS.request + Vector2(30, 0)
	await _frames(10)
	await _shot("hud2-room-operating")
	_room_share("room-operating")
	game.prologue.request_read = true
	game.investigation.add_fact("object_provenance", game.verification.PROVENANCE)
	for key: String in ["arrived", "documents", "reported", "active"]:
		game.verification.state[key] = true
	game.verification.state.phase = "blind"
	game.verification.state.side = 0
	game.verification._sync_actor()
	player.position = game.prologue.position + Vector2(game.verification.SLOTS[1].x, game.prologue.POINTS.plate.y)
	await _shot("hud2-room-verification")
	_room_share("room-verification")
	await _new_game(true)
	_key(KEY_ESCAPE)
	await _frames(3)
	game.prologue.awakened = true
	game.prologue.contact = false
	game.prologue.receipt_taken = true
	game.prologue.request_read = true
	game.prologue.departed = true
	game._depart_opening()
	# Clear of the B seam prompt so the bottom stays empty; B and both stakes remain in frame.
	_place(Vector2(430, 1130))
	await _frames(500)
	await _shot("hud2-yard-idle")
	_coverage("idle")
	_place(Vector2(480, 1050))
	await _shot("hud2-yard-near-briefing")
	game.district.met_lan = true
	game.location_label.text = ""
	await _frames(2)
	_place(Vector2(1060, 900))
	await _frames(20)
	await _shot("hud2-goal-changed-place-title")
	game._show_message("已收入调查记录")
	game._save_progress()
	await _frames(12)
	# _shot() clears messages left by the OS pointer, so this framing is captured directly.
	await _capture("hud2-message-save" + suffix)
	# Capture-only shortcut: having read the old paper opens the reservoir route, as in normal play.
	game.old_record_found = true
	game._travel_region("reservoir")
	await _frames(400)
	await _frames(10)
	_check(game.region == "reservoir", "已实际前往回声水库")
	for point: Vector2 in [Vector2(3840, 1100), Vector2(3840, 210), Vector2(4800, 210), Vector2(4800, 830), Vector2(4840, 1150)]:
		_check(await _walk_to(point), "沿长堤走到东岸：%s" % point)
	await _frames(240)
	await _shot("hud2-reservoir-near-device")
	_place(Vector2(4500, 1000))
	await _frames(240)
	await _shot("hud2-reservoir-idle")
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("HUD capture: %d checks, %d failures" % [checks, failures])
	quit(0)
