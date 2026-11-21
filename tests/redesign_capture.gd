extends "res://tests/visual_capture.gd"

# Iteration 1B evidence (not a regression suite): spirit sight, overload bar, focused light + beacon ring,
# and the three new journal tabs. A placeholder shade is spawned for the sight framing only.
func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		small = small or argument == "--small"
	root.size = Vector2i(960, 600) if small else Vector2i(1280, 800)
	suffix = "-960x600-large" if small else "-1280x800"
	create_timer(170.0).timeout.connect(func() -> void: quit(1))
	await _new_game(false)
	await _frames(20)
	_place(Vector2(1300, 1150))
	var shade: Node2D = preload("res://scripts/threat_entity.gd").new()
	shade.position = Vector2(1420, 1120)
	shade.aura_rate = 0.0
	game.world.add_child(shade)
	Input.action_press("spirit_sight")
	await _frames(40)
	await _capture("r1b-sight-on" + suffix)
	await _frames(150)
	Input.action_release("spirit_sight")
	await _frames(30)
	await _capture("r1b-overload-bar" + suffix)
	shade.queue_free()
	game.perception.set_overload(0.0)
	_place(Vector2(1300, 1150))
	if not player.flashlight_on:
		_key(KEY_F)
	game.selected_tool = "none"
	player.facing = Vector2.RIGHT
	game.markers.points[1] = Vector2(1210, 1180)
	game.markers.queue_redraw()
	game.focus_beam.held_override = true
	await _frames(40)
	await _capture("r1b-focus-beam-beacon" + suffix)
	game.focus_beam.held_override = null
	await _frames(10)
	_key(KEY_TAB)
	await _frames(4)
	_click_button(game.journal_filters.mysteries)
	game._journal_link("hint:road_loop")
	await _frames(6)
	await _capture("r1b-journal-mysteries" + suffix)
	game.party.lead().loadout.grant_relic("copper_shard")
	game.party.lead().loadout.equip_relic("copper_shard")
	_click_button(game.journal_filters.gear)
	await _frames(6)
	await _capture("r1b-journal-gear" + suffix)
	_click_button(game.journal_filters.abilities)
	await _frames(6)
	await _capture("r1b-journal-abilities" + suffix)
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Redesign capture: %d checks, %d failures" % [checks, failures])
	quit(0)
