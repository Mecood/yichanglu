extends "res://tests/mainline_opening.gd"

var small: bool = false

func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		small = small or argument == "--small"
	root.size = Vector2i(960, 600) if small else Vector2i(1280, 800)
	evidence_path = OS.get_environment("PASEO_CAPTURE_DIR")
	if evidence_path.is_empty():
		evidence_path = "res://artifacts/opening-guidance-2026-11-17/implementation-01/captures/%d-%d/" % [OS.get_process_id(), Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(evidence_path))
	create_timer(180).timeout.connect(func() -> void: quit(1))
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	root.add_child(game)
	current_scene = game
	player = game.player
	game._set_preference(small, "large_text")
	await create_timer(0.8).timeout
	await _frames(3)
	_check(game.boot_result.status == "missing" and paused and game.opening_intro, "空档在实际清点间进入短开场")
	_check(game.dialogue.visible and game.dialogue.portrait.texture == null and not game.dialogue.portrait.visible, "主人公自语不冒用其他人物立绘")
	_check("我" in game.dialogue.speaker.text and "临时" in game.dialogue.body.text, "第一屏明确普通人的临时清点差事")
	var fresh: Dictionary = game.prologue.to_data()
	_check(game.store.load_progress().status == "valid" and game.store.error.is_empty(), "开场已有真实有效自动存档")
	await _capture("01-civilian-arrival")
	_key(KEY_TAB)
	await _frames(2)
	_check(game.dialogue.close_button.has_focus() and not game.journal_panel.visible, "Tab在开场内转焦点，不打开文书抢走演出")
	_key(KEY_UP)
	await _frames(2)
	_check(game.dialogue.next_button.has_focus(), "键盘可返回推进按钮")
	_key(KEY_E)
	await _frames(2)
	_check("墙上口信" in game.dialogue.speaker.text and "南墙外" in game.dialogue.body.text, "林岚来源明确为书面口信，未伪造在场")
	await _capture("02-written-message")
	_key(KEY_ENTER)
	await _frames(2)
	_check("湿纸" in game.dialogue.body.text and "开始清点" in game.dialogue.next_button.text, "末屏给可执行动作")
	await _capture("03-first-job")
	_key(KEY_E)
	await _frames(3)
	_check(not paused and not game.opening_intro and not game.dialogue.visible, "逐页推进后释放控制，同次E不穿透场景")
	_check(game.prologue.to_data() == fresh and game.investigation.facts.is_empty(), "看完开场不补造觉醒材料或口信已读事实")
	await _goal("湿纸", "04-first-objective")
	_check("WASD" in game.hint.text and "E" in game.hint.text, "落地即有持久移动交互操作")
	# Existing-save menu -> actual new-game confirmation -> skip with Esc.
	await _resume_fixture()
	_check(not game.opening_intro and not paused, "未操作的继续档不强制重播")
	game.queue_free()
	await process_frame
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(3)
	_check(game.start_panel.visible and paused, "已有隔离档进入真实继续/新游戏菜单")
	_click_button(game.new_game_button)
	await _frames(2)
	_check(game.restart_confirm.visible, "真实新游戏按钮要求确认")
	_click_button(game.restart_confirm.get_ok_button())
	await _frames(5)
	game = current_scene
	player = game.player
	_check(game.opening_intro and paused, "确认重开呈现入场")
	_key(KEY_ESCAPE)
	await _frames(3)
	_check(not paused and not game.opening_intro and game.prologue.to_data() == fresh and game.investigation.facts.is_empty(), "跳过可行动且不补造任何剧情事实")
	# Choose receipt first: tutorial cannot impose paper-first or all-page gates.
	await _opening_interact("receipt")
	_check(game.activity_panel.visible and game.prologue.receipt_taken and not game.prologue.awakened, "首次E可先收凭条，保持自由顺序")
	await _close_document()
	await _goal("湿纸", "05-receipt-first")
	await _opening_interact("paper")
	_check(game.prologue.awakened and not game.prologue.contact, "真实E分离后才觉醒")
	await _goal("急信", "06-separated-with-receipt")
	var after_separation: Dictionary = game.prologue.to_data()
	await _resume_fixture()
	_check(not game.opening_intro and game.prologue.to_data() == after_separation and game.store.error.is_empty(), "室内旧进度继续不重播、不丢纸盘/凭条历史")
	await _goal("急信", "07-continue-action")
	await _opening_interact("paper")
	await _goal("与旧铜盘分开", "08-contact-retry")
	await _opening_interact("paper")
	await _opening_interact("request")
	_check(game.prologue.request_read and game.activity_panel.visible, "实际读口信后才标记已读")
	await _close_document()
	await _goal("右侧门", "09-ready-to-leave")
	await _opening_interact("leave")
	_check(not game.prologue.active and not game.district.met_lan, "亲手出门，不自动会见林岚")
	await _goal("南墙外", "10-find-lan")
	for point: Vector2 in [Vector2(700, 1000), Vector2(700, 740), Vector2(820, 740)]:
		_check(await _walk_to(point), "普通路线按目标走到林岚 " + str(point))
	_check(game._interaction_target().get("id") == "resident", "目标地点确实可E见到林岚")
	_key(KEY_E)
	await _frames(3)
	_check(game.dialogue.visible and not game.dialogue.introduction and game.dialogue.portrait.texture != null and game.district.met_lan, "正常人物对白与立绘不受无立绘开场影响")
	await _capture("11-lan-handoff")
	_key(KEY_ESCAPE)
	await _frames(3)
	_check(game.opening_goal.visible and "南墙外" not in game.opening_goal.text and "监测点" in game.opening_goal.text, "实际见到林岚后线索接续到下一步，不再停在找林岚")
	# A separate fresh route covers the paper-first goal and real persisted anomaly response.
	game._set_preference(true, "reduced_motion")
	_key(KEY_ESCAPE)
	await _frames(2)
	_click_button(game.restart_button)
	await _frames(2)
	_click_button(game.restart_confirm.get_ok_button())
	await _frames(5)
	game = current_scene
	player = game.player
	_check(game.opening_fade == null and game.dialogue.visible, "减弱动态直接呈现可推进开场")
	_click_button(game.dialogue.next_button)
	await _frames(2)
	_check(game.dialogue.page_index == 1 and not game.prologue.awakened, "鼠标同样可以推进演出，不穿透场景")
	_click_button(game.dialogue.close_button)
	await _frames(2)
	_check(not game.opening_intro and not paused and not game.prologue.awakened, "鼠标跳过同样只结束演出")
	await _opening_interact("paper")
	await _goal("残单", "12-anomaly-response")
	_check("冷影" in game.opening_goal.text, "异常回应持续存在于当前目标，不只靠短时toast")
	_check(game._save_progress() and game.store.load_progress().data.opening.awakened, "实际自动存档读回分离与觉醒")
	await _resume_fixture()
	await _goal("残单", "13-paper-first-continue")
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Opening intro: %d checks, %d failures; captures=%s; isolated_save=%s" % [checks, failures, evidence_path, fixture_path])
	quit(1 if failures else 0)

func _goal(fragment: String, label: String) -> void:
	await _frames(3)
	_check(game.opening_goal.visible and fragment in game.opening_goal.text, label + "持续目标与实际状态一致")
	_check(game._save_progress() and game.store.load_progress().status == "valid" and game.store.error.is_empty(), label + "保存/读取有效")
	var viewport: Rect2 = game.get_viewport_rect()
	_check(viewport.encloses(game.opening_goal.get_global_rect()) and viewport.encloses(game.hint.get_global_rect()), label + "目标及操作提示未出屏")
	_check(game.opening_goal.size.y + 1 >= game.opening_goal.get_minimum_size().y and game.hint.size.y + 1 >= game.hint.get_minimum_size().y, label + "大字内容未裁切")
	var picture: Rect2 = game.prologue.get_global_transform_with_canvas() * game.prologue.ART_RECT
	if game.prologue.active:
		_check(not game.opening_goal.get_global_rect().intersects(picture), label + "目标不遮工作带")
	await _capture(label)
	var file := FileAccess.open(evidence_path + label + ".json", FileAccess.WRITE)
	_check(file != null, label + "写入独立目标旁录")
	if file == null:
		return
	file.store_string(JSON.stringify({"window": root.size, "goal": game.opening_goal.text, "hint": game.hint.text, "opening": game.prologue.to_data(), "fact_ids": game.investigation.facts.keys(), "position": player.position, "save_hud": game.save_label.text}, "\t"))
	file.close()
