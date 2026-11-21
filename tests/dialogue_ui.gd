extends "res://tests/slice.gd"

var input_trace: Array[String] = []

func _run() -> void:
	create_timer(240.0).timeout.connect(func() -> void:
		push_error("对话交互回放超时")
		quit(1)
	)
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	for point: Vector2 in [Vector2(700, 1000), Vector2(700, 740), Vector2(820, 740)]:
		_check(await _walk_to(point), "从据点实际接近林岚：" + str(point))
	# 不等下一物理帧，验证按下交谈的同一瞬间就结束行走姿态。
	player.velocity = Vector2.RIGHT * player.speed
	var position_before: Vector2 = player.position
	var actor_position: Vector2 = game.district.resident_body.global_position
	var walk_phase: float = player.walk_phase
	_key(KEY_E)
	_check(game.dialogue.visible and not game.activity_panel.visible and game.dialogue.page_index == 0, "开场E只打开专用对话，不跳过首段")
	_check(player.velocity == Vector2.ZERO and player.facing.y < -0.9 and game.district.resident_body.facing_index == 0, "暂停前立即站定并让双方相向，复用原四向姿态")
	_check(player.position == position_before and game.district.resident_body.global_position == actor_position and player.walk_phase == walk_phase, "交谈不搬动实体或重置行走相位")
	await _frames(4)
	_check(paused and game.district.met_lan and not game.district.shared_evidence and _activity_button("出示").disabled, "初见保持原认识记录与出示门槛")
	_check(root.gui_get_focus_owner() == game.dialogue.next_button, "初始继续按钮有明确键盘焦点")
	_check(game.dialogue.portrait.texture.resource_path == "res://assets/art/dialogue/lan-v1.png", "使用原创正式人物立绘，不放大小头像")
	_check(game.dialogue.paper.get_meta("paper_kind") == "panel" and game.dialogue.speaker.get_theme_color("font_color") == preload("res://scripts/game_ui.gd").INK, "交谈使用统一旧纸面板与深墨字")
	await _capture("lan-opening")
	_key(KEY_E)
	var page: int = game.dialogue.page_index
	for index in 4:
		var echo := InputEventKey.new()
		echo.keycode = KEY_E
		echo.physical_keycode = KEY_E
		echo.pressed = true
		echo.echo = true
		root.push_input(echo, true)
	_check(page == 1 and game.dialogue.page_index == page, "E推进一段，按键连发不重复推进")
	_key(KEY_ENTER)
	_check(game.dialogue.page_index == page + 1, "Enter确认当前继续按钮")
	page = game.dialogue.page_index
	_click_button(game.dialogue.next_button)
	await _frames(2)
	_check(game.dialogue.page_index == (page + 1) % game.dialogue.pages.size(), "鼠标继续推进正文")
	var facts_before: Dictionary = game.investigation.to_data().duplicate(true)
	_mouse(MOUSE_BUTTON_LEFT, player.position + Vector2(45, 0))
	_key(KEY_F)
	_key(KEY_1)
	_key(KEY_M)
	_key(KEY_H)
	_key(KEY_TAB)
	await _frames(3)
	_check(game.dialogue.visible and not game.journal_panel.visible and not game.map_panel.visible and not game.help_panel.visible and game.markers.points.is_empty() and game.investigation.to_data() == facts_before, "交谈吞掉现场点击与工具/页面输入，不穿透或叠开")
	_check(game.dialogue.is_ancestor_of(root.gui_get_focus_owner()), "Tab焦点保持在对话内")
	game.dialogue.next_button.grab_focus()
	_key(KEY_DOWN)
	await _frames(2)
	_check(root.gui_get_focus_owner() == _activity_button("问问"), "方向键可从继续进入第一个话题")
	_key(KEY_ENTER)
	await _frames(3)
	_check("二号监测桩" in _dialogue_text() and game.dialogue.page_index == 0, "键盘话题保留原线索和记录副作用")
	await _capture("lan-factory-topic")
	_key(KEY_ESCAPE)
	await _frames(3)
	_check(not paused and not game.dialogue.visible and not game.pause_panel.visible, "Esc一次返回现场，不打开暂停菜单")
	Input.action_press("move_right")
	await _frames(6)
	Input.action_release("move_right")
	await _frames(2)
	_check(player.position.x > position_before.x and player.facing.x > 0.9, "交谈后原移动与朝向正常恢复")
	await _interact_at(game.district.resident_position())
	_check(game.dialogue.page_index == 0 and "你比我想的来得快" in game.dialogue.body.text, "再次交谈重新显示当前人物首段")
	var marker_count: int = game.markers.points.size()
	_click_button(game.dialogue.close_button)
	await _frames(3)
	_check(not paused and not game.dialogue.visible and game.markers.points.size() == marker_count, "鼠标结束不穿透放置工具")
	# 一次真实道路通行后，话题按钮仍直接沿用出示与保存行为。
	for point: Vector2 in [Vector2(1060, 740), Vector2(1060, 620), Vector2(2120, 620)]:
		_check(await _walk_to(point), "实际前往道路：" + str(point))
	_check(await _walk_to(Vector2(2120, 500), true) and await _arrive_at("B"), "亲历通行，不用问完所有话题")
	for point: Vector2 in [Vector2(820, 1200), Vector2(820, 1000), Vector2(700, 1000), Vector2(700, 740), Vector2(820, 740)]:
		_check(await _walk_to(point), "返程沿据点小路回到林岚：" + str(point))
	await _interact_at(game.district.resident_position())
	_click_button(_activity_button("出示"))
	await _frames(3)
	_check(game.district.shared_evidence and _activity_button("出示").disabled and game.investigation.facts.has("lan_evidence"), "鼠标出示只执行一次并保存原事件")
	await _check_every_page("lan-shared")
	await _failed_quit()
	_check(game._save_progress(), "交谈中沿用原调查保存")
	await _resume_fixture()
	_check(game.district.shared_evidence and not game.dialogue.visible and not paused, "继续保留人物记忆，不恢复过期对话或暂停")
	# 明确的状态版面样本：不把直接布置当作另一次完整剧情。
	game.old_record_found = true
	game.handling_component_location = "installed"
	game.road.set_mode("stabilized")
	await _place_and_open("resident")
	_check("核对水塔" in _dialogue_text() and game.district.resident_position() == Vector2(2180, 1605), "固定后的旧院岗位使用同一对话UI与真实内容")
	await _capture("lan-fixed")
	_key(KEY_ESCAPE)
	game.road.set_mode("sealed")
	await _place_and_open("resident")
	_check("先到据点" in _dialogue_text(), "封闭状态的原人物回应保留")
	await _check_every_page("lan-sealed")
	_key(KEY_ESCAPE)
	game.reservoir.bridge_latched = true
	game.reservoir.silenced = true
	game.reservoir.clear_transient()
	await _place_and_open("keeper")
	_check(game.reservoir.met_keeper and "终于安静" in _dialogue_text() and "机械通路" in _dialogue_text(), "周弥桥固定/消音回应与第三人称状态均保留")
	_click_button(_activity_button("再问桥"))
	await _frames(3)
	_check(game.dialogue.person_name == "周弥" and game.dialogue.page_index == 0, "看守的话题使用同一控件重读当前状态")
	await _capture("keeper-latched")
	await _check_every_page("keeper-latched")
	_key(KEY_ESCAPE)
	game.reservoir.service.latched = true
	game.reservoir.service.cache_taken = true
	await _place_and_open("keeper")
	_check("接收头已经取走" in _dialogue_text(), "检修笼与工具后的回应仍随事实变化")
	await _capture("keeper-service")
	_key(KEY_ESCAPE)
	await _place_and_open("shen")
	_check(game.station.met_shen and "先看桌上的校准纸" in _dialogue_text() and "尚未取得两端" in _dialogue_text(), "沈砚初见不虚构已读纸本或报告对照")
	_click_button(_activity_button("报告去了"))
	await _frames(3)
	_check("发送簿只有本地回执" in game.dialogue.body.text, "沈砚报告话题展示人物本人的说法")
	await _capture("shen-report-topic")
	_key(KEY_ESCAPE)
	game.station.interact("station_record")
	game.reservoir.interact("reservoir_archive")
	game.investigation.add_fact("archive_endpoint", game.world.ARCHIVE_REPORT)
	_check(game.station.choose("published"), "保留原两项条件即可确认方案，不新增对话完成门槛")
	root.size = Vector2i(960, 600)
	game._set_preference(true, "large_text")
	game._set_preference(true, "reduced_motion")
	for id: String in ["shen", "keeper", "resident"]:
		await _place_and_open(id)
		var actor: Node2D = {"resident": game.district.resident_body, "keeper": game.reservoir.resident_body, "shen": game.station.resident_body}[id]
		var idle_phase: float = actor.idle_phase
		await _frames(5)
		_check(actor.idle_phase == idle_phase and player.velocity == Vector2.ZERO, "减少动效与交谈暂停保持站姿：" + id)
		_check(game.dialogue.topics.get_child_count() >= 3, "公开后各人物保留话题与两条便车选择：" + id)
		await _check_every_page(id + "-small")
		await _capture(id + "-small-topics")
		var enabled_topics: Array[Button] = []
		for topic: Node in game.dialogue.topics.get_children():
			if topic is Button and not topic.disabled:
				enabled_topics.append(topic)
		_check(not enabled_topics.is_empty(), "至少保留一个可操作话题：" + id)
		var last: Button = enabled_topics.back()
		game.dialogue.next_button.grab_focus()
		for index in enabled_topics.size() + 1:
			_key(KEY_DOWN)
			await _frames(1)
			if root.gui_get_focus_owner() == last:
				break
		await _frames(3)
		_check(root.gui_get_focus_owner() == last and game.dialogue.topic_scroll.get_global_rect().encloses(last.get_global_rect()) and root.get_visible_rect().encloses(game.dialogue.close_button.get_global_rect()), "方向键滚到最后可操作话题且完整露出，退出始终独立：" + id)
		await _capture(id + "-small-last-topic")
		if id == "resident":
			var target_region: String = "reservoir" if "水库" in last.text else "station"
			_key(KEY_ENTER)
			await _frames(4)
			_check(game.region == target_region and not game.dialogue.visible and not paused, "键盘确认便车仍真实跨区并结束交谈")
		else:
			_key(KEY_ESCAPE)
	await _place_and_open("shen")
	game._set_preference(false, "large_text")
	await _frames(3)
	_check(game.dialogue.body.get_theme_font_size("font_size") == 22 and game.dialogue.visible, "即时切换字号保留当前对话控件与页面")
	_key(KEY_ESCAPE)
	game._open_document("archive_endpoint", "沈砚的实验残页 · 山口样本 04-甲")
	await _frames(3)
	_check(game.activity_panel.visible and not game.dialogue.visible and game.activity_content.get_child(2).text.begins_with(game.world.ARCHIVE_REPORT), "纸本继续使用阅读界面与原正文")
	_key(KEY_ESCAPE)
	_check(game._save_progress(), "所有对话分支后可正常保存")
	game.queue_free()
	await process_frame
	print("DIALOGUE_INPUT_TRACE=" + JSON.stringify(input_trace))
	print("Dialogue UI: %d checks, %d failures; fixture: %s" % [checks, failures, fixture_path])
	quit(1 if failures else 0)

func _place_and_open(id: String) -> void:
	game.region = {"resident": "district", "keeper": "reservoir", "shen": "station"}[id]
	var actor: Node2D = {"resident": game.district.resident_body, "keeper": game.reservoir.resident_body, "shen": game.station.resident_body}[id]
	player.position = actor.global_position + Vector2(0, 40)
	game.road.previous_position = player.position
	game._set_camera_region()
	await _frames(3)
	_key(KEY_E)
	await _frames(3)
	_check(game.activity_id == id and game.dialogue.visible and not game.activity_panel.visible, "状态样本仍实际按E打开同一对话：" + id)
	_check(game.dialogue.topic_scroll.get_global_rect().encloses(game.dialogue.topics.get_child(0).get_global_rect()), "重新交谈首个话题完整可见，不继承上次滚动位置：" + id)
	_check(game.dialogue.portrait.texture.resource_path == "res://assets/art/dialogue/" + {"resident": "lan", "keeper": "keeper", "shen": "shen"}[id] + "-v1.png" and game.dialogue.portrait.size.y == game.dialogue.size.y * 0.5, "当前人物姓名与正式半屏立绘一致：" + id)

func _check_every_page(context: String) -> void:
	var index_before: int = game.dialogue.page_index
	var narration_captured := false
	for index in game.dialogue.pages.size():
		await _frames(2)
		var dialogue: Control = game.dialogue
		var body: Label = dialogue.body
		var page: Dictionary = dialogue.pages[dialogue.page_index]
		_check(body.get_minimum_size().y <= body.size.y + 0.5 and body.get_global_rect().end.y <= dialogue.next_button.get_global_rect().position.y, "当前整段及最后一行不被按钮覆盖：%s/%d" % [context, index])
		_check(root.get_visible_rect().encloses(dialogue.close_button.get_global_rect()), "退出固定可见：%s/%d" % [context, index])
		_check((dialogue.speaker.text == "现场记录") == page.narration, "现场报告与人物发言明确区分：%s/%d" % [context, index])
		_check(dialogue.portrait.visible == not page.narration and dialogue.portrait.get_parent() == dialogue and not dialogue.portrait.get_global_rect().intersects(dialogue.panel.get_global_rect()), "立绘在框外，事实页不冒用人物发言：%s/%d" % [context, index])
		var foot: Vector2 = root.get_canvas_transform() * player.global_position
		_check(foot.y > 70 and foot.y < dialogue.panel.get_global_rect().position.y - 10, "现场人物在对话栏上方可见：%s/%d" % [context, index])
		if page.narration and not narration_captured:
			await _capture(context + "-narration")
			narration_captured = true
		if context.ends_with("-small") and index == dialogue.pages.size() - 1:
			await _capture(context + "-last-page")
		_key(KEY_E)
	_check(game.dialogue.page_index == index_before, "正文逐段可推进并重读，无强制等待：" + context)

func _failed_quit() -> void:
	var blocker_path: String = fixture_path + ".dialogue-blocker"
	var file := FileAccess.open(blocker_path, FileAccess.WRITE)
	file.store_string("file blocks save directory")
	file.close()
	var original_path: String = game.store.path
	game.store.path = blocker_path + "/slot.json"
	root.close_requested.emit()
	await _frames(3)
	_check(game.quit_confirm.visible and game.dialogue.visible and paused, "交谈中退出失败保留当前对话与确认")
	_click_button(game.quit_confirm.get_cancel_button())
	await _frames(3)
	_check(not game.quit_confirm.visible and game.dialogue.visible and paused, "取消失败退出后仍在原对话，不放行现场")
	game.store.path = original_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(blocker_path))

func _key(code: Key) -> void:
	input_trace.append("key:%s actor:%s page:%s" % [OS.get_keycode_string(code), game.activity_id if game != null else "", game.dialogue.page_index if game != null else -1])
	super._key(code)

func _click_button(button: Button) -> void:
	input_trace.append("mouse:%s actor:%s" % [button.text if button != null else "missing", game.activity_id])
	super._click_button(button)

func _capture(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	player.get_node("Camera2D").reset_smoothing()
	await process_frame
	RenderingServer.force_draw(false)
	var folder := OS.get_environment("PASEO_CAPTURE_DIR")
	if folder.is_empty():
		folder = ProjectSettings.globalize_path("res://artifacts/workshop-room-2026-11-14/finalization/source-dialogue/")
	DirAccess.make_dir_recursive_absolute(folder)
	_check(root.get_texture().get_image().save_png(folder.path_join(name + "-stage-portrait.png")) == OK, "实际对话截图：" + name)
