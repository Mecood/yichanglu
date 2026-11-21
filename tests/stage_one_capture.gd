extends "res://tests/slice.gd"

# 图形证据采集：以真实场景状态摆拍第一阶段各现场，供美术与可读性复核。

func _capture_to(name: String) -> void:
	var dir := OS.get_environment("PASEO_CAPTURE_DIR")
	if dir.is_empty():
		dir = ProjectSettings.globalize_path("res://artifacts/stage1-slice-2026-11-21/engine/")
	DirAccess.make_dir_recursive_absolute(dir)
	var suffix := "-960x600-large" if OS.get_environment("PASEO_CAPTURE_LARGE") == "1" else "-1280x800"
	player.get_node("Camera2D").reset_smoothing()
	await process_frame
	RenderingServer.force_draw(false)
	_check(root.get_texture().get_image().save_png(dir.path_join(name + suffix + ".png")) == OK, "截图：" + name)

func _spawn() -> void:
	if is_instance_valid(game):
		game.get_node("World/RoadAnomaly").cue.stop()
		game.queue_free()
		await process_frame
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(6)
	if game.start_panel.visible:
		_key(KEY_ESCAPE)
		await _frames(2)
	if paused:
		_key(KEY_ESCAPE)
		await _frames(2)

func _sight_on() -> void:
	Input.action_press("spirit_sight")
	await _frames(35)

func _run() -> void:
	var large := OS.get_environment("PASEO_CAPTURE_LARGE") == "1"
	root.size = Vector2i(960, 600) if large else Vector2i(1280, 800)
	create_timer(200.0).timeout.connect(func() -> void:
		push_error("切片摆拍超时")
		quit(1)
	)
	await _spawn()
	if large:
		game._set_preference(true, "large_text")

	# M 口灵视相位脉络（关灯→指向旧院）。
	player.position = Vector2(2120, 560)
	player.flashlight_on = false
	await _sight_on()
	await _capture_to("m-mouth-veins-dark")
	Input.action_release("spirit_sight")
	await _frames(5)

	# 车间：熄灯 + 灵视暗线 + 实体铁箱。
	player.position = Vector2(560, 470)
	game.district.lamp_on = false
	await _sight_on()
	await _capture_to("workshop-crates-dark-wires")
	Input.action_release("spirit_sight")
	await _frames(5)

	# 旧院：冷影巡逻 + 裂隙 + 信标锚圈。
	game.world.set_courtyard_gate_open(true)
	game.markers.points[1] = Vector2(2250, 1560)
	game.markers.queue_redraw()
	# 摆拍：冷影实际巡逻带贴着水塔北侧，常规机位只露半身；这里挪进画面两翼供可读性复核。
	if game.world.courtyard_shades.size() >= 2:
		var s0: Node2D = game.world.courtyard_shades[0]
		s0.position = Vector2(2140, 1620)
		var p0: Array[Vector2] = [Vector2(2140, 1620), Vector2(2170, 1600), Vector2(2125, 1650)]
		s0.patrol_points = p0
		var s1: Node2D = game.world.courtyard_shades[1]
		s1.position = Vector2(2350, 1620)
		var p1: Array[Vector2] = [Vector2(2350, 1620), Vector2(2325, 1645), Vector2(2360, 1600)]
		s1.patrol_points = p1
	player.position = Vector2(2240, 1590)
	await _sight_on()
	await _capture_to("courtyard-shades-rift-beacon")
	Input.action_release("spirit_sight")
	await _frames(5)

	# 压制后的裂隙与定影铜片。
	game.world.suppress_rift()
	await _frames(10)
	await _capture_to("rift-suppressed-copper-shard")

	# 林岚阶段 C 对白。
	game.district.met_lan = true
	game.district.shared_evidence = true
	game.district.watch_returned = true
	game.investigation.add_fact("watch_picked", "拾得怀表")
	game.investigation.add_fact("rift_suppressed", "压制裂隙")
	game.district.resident_body.relocate(Vector2(2180, 1605))
	player.position = Vector2(2180, 1645)
	await _frames(4)
	_check(game._interaction_target().get("id") == "resident", "林岚在交互范围内")
	_key(KEY_E)
	await _frames(6)
	_check(game.dialogue.visible, "林岚对话实际打开")
	await _capture_to("lan-stage-c-dialogue")
	_key(KEY_ESCAPE)
	await _frames(3)

	# 手册三页签。
	game.party.lead().loadout.grant_relic("copper_shard")
	game.party.lead().loadout.equip_relic("copper_shard")
	game._refresh_inventory()
	_key(KEY_TAB)
	await _frames(4)
	_click_button(game.journal_filters.mysteries)
	await _frames(3)
	await _capture_to("handbook-mysteries")
	_click_button(game.journal_filters.gear)
	await _frames(3)
	await _capture_to("handbook-gear")
	_click_button(game.journal_filters.abilities)
	await _frames(3)
	await _capture_to("handbook-abilities")
	_key(KEY_TAB)
	await _frames(3)

	game.get_node("World/RoadAnomaly").cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Stage1 capture: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
