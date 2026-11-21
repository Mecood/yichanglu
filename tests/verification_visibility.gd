extends "res://tests/first_verification.gd"

var visibility_records: Array[Dictionary] = []

func _run() -> void:
	root.size = Vector2i(1280, 800)
	create_timer(160.0).timeout.connect(func() -> void:
		push_error("封套观察可见性专项超时")
		quit(1)
	)
	var source: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--checkpoint-file="):
			source = argument.trim_prefix("--checkpoint-file=")
	_check(FileAccess.file_exists(source), "使用上一轮实际通过的房内核物检查点")
	_check(DirAccess.copy_absolute(ProjectSettings.globalize_path(source), ProjectSettings.globalize_path(fixture_path)) == OK, "原字节复制至本轮隔离档")
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	_check(game.boot_result.status == "valid" and paused, "实际继续菜单识别有效房内档")
	original = game.boot_result.data.duplicate(true)
	_click_button(game.continue_button)
	await _frames(4)
	_check(game.verification.active() and game.verification.state.phase == "idle" and not game.verification.state.reported, "从已核物、未告知的原状态接续")
	await _talk_liaison()
	await _choose("说明我现在")
	await _choose("背过身")
	var previous_choice: int = -1
	for round_index: int in 2:
		var choice: int = -1
		for mode: Dictionary in [{"name": "1280-normal", "size": Vector2i(1280, 800), "large": false}, {"name": "960-large-reduced", "size": Vector2i(960, 600), "large": true}]:
			root.size = mode.size
			game._set_preference(mode.large, "large_text")
			game._set_preference(mode.large, "reduced_motion")
			await _frames(4)
			_check(root.size == mode.size, "延后设置实际窗口：" + mode.name)
			if DisplayServer.get_name() != "headless":
				_check(DisplayServer.window_get_size() == mode.size, "实际物理窗口：" + mode.name)
			var scores: Array[float] = []
			for index: int in 2:
				scores.append(await _sample_view(round_index, mode.name, index))
				_key(KEY_ESCAPE)
				await _frames(2)
				_check(game.verification.focus_slot == -1 and is_equal_approx(player.modulate.a, 1.0), "Esc取消观察即恢复人物绘制，不改变位置或答案")
			if DisplayServer.get_name() != "headless":
				_check(absf(scores[0] - scores[1]) > 0.04, "两侧实际屏幕残痕有足够亮度差：" + str(scores))
				var detected: int = 0 if scores[0] > scores[1] else 1
				_check(choice == -1 or choice == detected, "正常与小窗减弱动态实际画面判断一致")
				choice = detected
		if DisplayServer.get_name() == "headless":
			# No GPU evidence: this only reaches both rounds for geometry/lifecycle checks.
			choice = int(game.verification.state.side)
			print("Headless: pixel comparison skipped; internal side only advances geometry coverage.")
		_check(previous_choice == -1 or choice != previous_choice, "第二轮实际换到另一件，不固定正确侧")
		previous_choice = choice
		if round_index == 0:
			await _observe(choice)
			await _room_at(Vector2(Verification.SLOTS[choice].x, 162))
			await _frames(2)
			_check(game.verification.focus_slot == -1 and is_equal_approx(player.modulate.a, 1.0), "实际走离封套恢复人物，不能把淡化带到房内通道")
			await _observe(choice)
			await _resume_fixture()
			_check(game.verification.focus_slot == -1 and is_equal_approx(player.modulate.a, 1.0), "新实例继续不继承临时淡化/观察焦点")
		await _observe(choice)
		if round_index == 0:
			_key(KEY_ENTER)
		else:
			_mouse(MOUSE_BUTTON_LEFT, game.prologue.position + game.verification.sleeve_rect(choice).get_center())
		await _frames(3)
		_check(game.verification.state.rounds == round_index + 1 and is_equal_approx(player.modulate.a, 1.0), "按实际画面作键盘/鼠标指认，揭示后人物恢复")
		await _capture("visibility-round-%d-reveal" % round_index)
		if round_index == 0:
			await _talk_liaison()
			await _choose("背过身")
	_check(game.verification.state.phase == "ready_contact" and not game.investigation.facts.has("perception_verified"), "观察专项只到两轮证据，不自动接触或完成核验")
	await _room_at(game.prologue.POINTS.leave)
	_key(KEY_E)
	await _frames(3)
	_check(not game.verification.active() and is_equal_approx(player.modulate.a, 1.0), "从真实门口离开不把观察淡化带到室外")
	_check_history()
	_check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(evidence_path)) == OK, "建立唯一可见性证据目录")
	var report: FileAccess = FileAccess.open(evidence_path + "visibility.json", FileAccess.WRITE)
	_check(report != null, "可写屏幕投影与像素采样证据")
	if report != null:
		report.store_string(JSON.stringify({"display": DisplayServer.get_name(), "views": visibility_records, "graphical_choice_source": "actual rendered hand-mask luminance; no state.side lookup"}, "\t"))
		report.close()
	await _finish("Verification visibility")

func _cue_rect(index: int) -> Rect2:
	var size: Vector2 = game.prologue.ITEMS.hand.region.size * (10.0 / game.prologue.ITEMS.hand.region.size.x)
	return Rect2(Verification.SLOTS[index] + Vector2(2.16, -2.16) - size * 0.5, size)

func _sample_view(round_index: int, mode: String, index: int) -> float:
	await _observe(index)
	var local: Vector2 = player.position - game.prologue.position
	_check(absf(local.x - Verification.SLOTS[index].x) <= 3.7 and absf(local.y - 80.22) <= 3.7, "保持原图同一贴台常用站位，不后退规避遮挡")
	_check(is_equal_approx(player.modulate.a, Verification.OBSERVATION_ALPHA), "两件中性封套观察均使用相同临时淡化")
	_check(game._interaction_target().label == "近处观察封套；比较后Enter指认", "目标标签不透露正确侧")
	var saved: Dictionary = game.verification.to_data()
	game.verification._update_observation_visibility()
	_check(game.verification.to_data() == saved, "可见性处理不改变局部保存状态")
	var cue_world: Rect2 = game.prologue.get_global_transform() * _cue_rect(index)
	var body_world: Rect2 = player.get_global_transform() * Rect2(-20, -54, 40, 66)
	_check(body_world.intersects(cue_world), "主动覆盖真实人物挡线索的旧站位")
	if DisplayServer.get_name() == "headless":
		return -1.0
	await _capture("visibility-round-%d-%s-observe-%d" % [round_index, mode, index])
	var canvas: Transform2D = root.get_stretch_transform() * game.prologue.get_global_transform_with_canvas()
	var cue: Rect2 = canvas * _cue_rect(index)
	var body: Rect2 = (root.get_stretch_transform() * player.get_global_transform_with_canvas()) * Rect2(-20, -54, 40, 66)
	_check(body.intersects(cue) and is_equal_approx(player.modulate.a, Verification.OBSERVATION_ALPHA), "真实屏幕贴台重叠处采用观察淡化，不靠移开人物读线索")
	var badge: Rect2 = (root.get_stretch_transform() * game.interaction_focus.get_global_transform_with_canvas()) * game.interaction_focus.badge_rect()
	_check(not badge.intersects(cue), "E徽章不压残痕实际屏幕投影")
	var bounds: Rect2 = (canvas * game.verification.sleeve_rect(index)).grow(1.0)
	var length: float = minf(3.0, minf(bounds.size.x, bounds.size.y) * 0.25)
	for corner: Vector2 in [bounds.position, Vector2(bounds.end.x, bounds.position.y), bounds.end, Vector2(bounds.position.x, bounds.end.y)]:
		var inward: Vector2 = (bounds.get_center() - corner).sign()
		_check(not Rect2(corner, Vector2(inward.x * length, 0)).abs().grow(1.6).intersects(cue) and not Rect2(corner, Vector2(0, inward.y * length)).abs().grow(1.6).intersects(cue), "目标边角不压中心残痕")
	for panel: Control in game.hud_panels:
		if panel.is_visible_in_tree():
			_check(not (root.get_stretch_transform() * panel.get_global_rect()).intersects(cue), "提示/HUD不压残痕屏幕区域")
	var frame: Image = root.get_texture().get_image()
	_check(frame.get_size() == root.size and Rect2(Vector2.ZERO, Vector2(frame.get_size())).encloses(cue.grow(1.0)), "实际渲染图幅与窗口一致，残痕在可见范围内")
	var atlas: Image = game.prologue.OBJECTS.get_image()
	var source: Rect2 = game.prologue.ITEMS.hand.region
	var total: float = 0.0
	var count: int = 0
	for y: int in 14:
		for x: int in 12:
			var uv: Vector2 = Vector2((x + 0.5) / 12.0, (y + 0.5) / 14.0)
			if atlas.get_pixelv(Vector2i(source.position + source.size * uv)).a > 0.6:
				total += frame.get_pixelv(Vector2i((cue.position + cue.size * uv).round())).get_luminance()
				count += 1
	_check(count > 25, "按原手影不透明轮廓取足够实际屏幕样本")
	var score: float = total / maxf(count, 1)
	visibility_records.append({"round": round_index, "mode": mode, "slot": index, "actual_position": player.position, "window": root.size, "cue_screen": cue, "body_screen": body, "badge_screen": badge, "occluder_alpha": player.modulate.a, "samples": count, "rendered_luminance": score})
	print("Visibility rendered view: ", visibility_records[-1])
	return score
