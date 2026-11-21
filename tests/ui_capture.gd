extends "res://tests/slice.gd"

# Graphical evidence tool for the A-family UI (not a regression suite).
# godot --path . --script res://tests/ui_capture.gd -- --source=<save json> [--small]
var small: bool = false

func _place(point: Vector2) -> void:
	super._place(point)
	player.position = game.world.separate_from_blocker(player.position)
	game._frame_player()
	player.get_node("Camera2D").reset_smoothing()

func _shot(name: String) -> void:
	game.markers.preview_enabled = false
	game.markers.queue_redraw()
	await _frames(12)
	await _capture(name + ("-960x600-large" if small else "-1280x800"))

func _open(path: String) -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = path
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	if small:
		game._set_preference(true, "large_text")
		await _frames(2)

func _run() -> void:
	var source := ""
	for argument: String in OS.get_cmdline_user_args():
		small = small or argument == "--small"
		if argument.begins_with("--source="):
			source = argument.trim_prefix("--source=")
	root.size = Vector2i(960, 600) if small else Vector2i(1280, 800)
	create_timer(170.0).timeout.connect(func() -> void: quit(1))
	DirAccess.copy_absolute(source, ProjectSettings.globalize_path(fixture_path))
	await _open(fixture_path)
	await _shot("01-start-menu")
	_click_button(game.continue_button)
	await _frames(6)
	if game.region != "reservoir":
		game._travel_region("reservoir")
	_place(game.reservoir.resident_body.global_position + Vector2(40, 70))
	await _shot("04-hud-reservoir-late")
	game._open_activity("keeper")
	await _shot("05-dialogue-topics")
	_key(KEY_ESCAPE)
	await _frames(3)
	_key(KEY_TAB)
	await _shot("06-journal-lead-carried")
	_key(KEY_TAB)
	await _frames(2)
	_key(KEY_M)
	await _shot("07-map")
	_key(KEY_M)
	await _frames(2)
	_key(KEY_ESCAPE)
	await _shot("08-pause")
	game._request_restart()
	await _shot("09-confirm-restart")
	game.restart_confirm.get_cancel_button().pressed.emit()
	await _frames(3)
	game._open_settings()
	await _frames(3)
	game.preference_toggles.lead_guide.grab_focus()
	await _shot("10-settings-focus")
	game._close_settings()
	await _frames(2)
	game._toggle_help()
	await _shot("11-help")
	game._toggle_help()
	await _frames(2)
	game.quit_confirm.dialog_text = "无法替换存档，已保留旧文件。\n仍然退出将丢失尚未保存的进度。"
	game.quit_confirm.popup_centered()
	await _shot("12-confirm-quit")
	game.quit_confirm.get_cancel_button().pressed.emit()
	await _frames(2)
	_key(KEY_ESCAPE)
	await _frames(3)
	game._open_document("reservoir_archive", "泵房原始记录")
	await _shot("13-document")
	_key(KEY_ESCAPE)
	await _frames(2)
	game._open_document("shen_handover", "沈砚署名维护附件 · 求助副本")
	await _frames(4)
	var scroll := game.activity_content.get_meta("scroll") as ScrollContainer
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value * 0.4)
	await _shot("14-document-long-scrolled")
	_key(KEY_ESCAPE)
	await _frames(2)
	game._open_document("contact_reply", "协作处人工回信 · 约见准备")
	await _shot("15-organization-letter")
	_key(KEY_ESCAPE)
	await _frames(2)
	game._travel_region("district")
	_place(Vector2(480, 1050))
	await _shot("03-hud-district")
	game._open_activity("briefing")
	await _shot("16-briefing")
	_key(KEY_ESCAPE)
	await _frames(2)
	game.queue_free()
	await process_frame
	await _open("user://tests/ui_capture_new_%d.json" % OS.get_process_id())
	game.force_new_game = true
	game.queue_free()
	await process_frame
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = "user://tests/ui_capture_new_%d.json" % OS.get_process_id()
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(30)
	await _shot("02-room-first-screen")
	_key(KEY_ESCAPE)
	await _frames(3)
	for key: String in ["awakened", "receipt_taken", "request_read"]:
		game.prologue.set(key, true)
	game.prologue.contact = false
	game.investigation.add_fact("object_provenance", game.verification.PROVENANCE)
	for key: String in ["arrived", "documents", "reported", "active"]:
		game.verification.state[key] = true
	game.verification.state.phase = "blind"
	game.verification.state.side = 0
	game.verification._sync_actor()
	player.position = game.prologue.position + Vector2(game.verification.SLOTS[1].x, game.prologue.POINTS.plate.y)
	await _shot("17-first-verification")
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("UI capture: %d checks, %d failures" % [checks, failures])
	quit(0)
