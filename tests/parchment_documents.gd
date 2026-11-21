extends "res://tests/mainline_opening.gd"

const UiStyle := preload("res://scripts/game_ui.gd")

func _run() -> void:
	create_timer(120.0).timeout.connect(func() -> void: quit(1))
	root.size = Vector2i(1280, 800)
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(5)
	_key(KEY_ESCAPE)
	await _frames(3)
	await _opening_interact("request")
	await _paper("01-lan-message-1280", game.prologue.REQUEST)
	_check(not (game.activity_content.get_meta("scroll") as ScrollContainer).get_v_scroll_bar().visible, "短口信不显示滚动条")
	var location := player.position
	Input.action_press("move_left")
	await _frames(12)
	Input.action_release("move_left")
	_check(player.position == location and paused, "口信阅读暂停，移动不穿透")
	_click_button(_activity_button("返回现场"))
	await _frames(3)
	_check(not paused and not game.activity_panel.visible, "卷外文字返回支持引擎鼠标点击")
	_check(game.hud_panels.all(func(hud: Control) -> bool: return hud.visible), "鼠标关闭普通文书恢复HUD")
	_check(game._save_progress(), "真实已读口信状态可保存")
	var saved: Dictionary = game._snapshot()
	await _resume_fixture()
	_check(game.prologue.request_read == saved.opening.request_read and game.investigation.to_data() == saved.investigation, "继续保留口信已读事实与全部旧记录")
	root.size = Vector2i(960, 600)
	game._set_preference(true, "large_text")
	game._set_preference(true, "reduced_motion")
	await _frames(4)
	await _opening_interact("request")
	await _paper("02-lan-message-960-large", game.prologue.REQUEST)
	await _close_document()
	# A genuine accepted 0.54.0 completion save supplies old document text.
	var legacy := OS.get_environment("PASEO_PARCHMENT_LEGACY_FILE")
	_check(FileAccess.file_exists(legacy), "旧版完成档来源存在，不制造已知组织事实")
	var original := FileAccess.get_file_as_bytes(legacy)
	_check(DirAccess.copy_absolute(legacy, ProjectSettings.globalize_path(fixture_path)) == OK, "旧档仅复制到隔离fixture")
	await _resume_fixture()
	var facts: Dictionary = game.investigation.to_data().duplicate(true)
	game._set_preference(true, "large_text")
	await _frames(3)
	for id: String in ["document_2", "shen_handover", "contact_reply"]:
		var present: bool = game.investigation.facts.has(id) and game.investigation.facts[id] is String and not str(game.investigation.facts[id]).is_empty()
		_check(present, "真实旧档已收录待重读文书：" + id)
		if not present:
			return
	game._open_document("document_2", "沈砚留存纸本")
	await _paper("03-legacy-paper-960-large", str(game.investigation.facts.document_2))
	await _close_document()
	game._open_document("shen_handover", "沈砚署名维护附件 · 求助副本")
	await _paper("06-real-long-paper-top", str(game.investigation.facts.shen_handover))
	var scroll: ScrollContainer = game.activity_content.get_parent()
	var bar := scroll.get_v_scroll_bar()
	_check(bar.max_value > bar.page, "真实署名维护附件在960大字下需要滚动")
	_check(bar.visible and bar.custom_minimum_size.x <= 6.0, "长文只显示细棕色文书滚动条")
	var title_rect: Rect2 = game.activity_content.get_meta("panel_body").get_meta("document_title").get_global_rect()
	var return_rect := _activity_button("返回现场").get_global_rect()
	await _scroll_paper(scroll, MOUSE_BUTTON_WHEEL_DOWN)
	_check(scroll.scroll_vertical > 0 and scroll.scroll_vertical >= bar.max_value - bar.page - 1, "真实鼠标滚轮抵达原文末尾")
	_check(_activity_button("返回现场").has_focus(), "长文滚动后卷外返回仍持有键盘焦点")
	await _paper("07-real-long-paper-bottom", str(game.investigation.facts.shen_handover))
	_check(game.activity_content.get_meta("panel_body").get_meta("document_title").get_global_rect() == title_rect and _activity_button("返回现场").get_global_rect() == return_rect, "长文顶底滚动不移动标题和卷外返回")
	_check(absf(game.activity_content.get_child(2).get_global_rect().end.y - scroll.get_global_rect().end.y) <= 1, "滚到末尾原文最后一行完整进入正文视口")
	await _scroll_paper(scroll, MOUSE_BUTTON_WHEEL_UP)
	var document_body := game.activity_content.get_meta("panel_body") as Control
	var close := _activity_button("返回现场")
	var fixed_title := document_body.get_meta("document_title") as Control
	_check(scroll.scroll_vertical == 0 and document_body.get_global_rect().encloses(close.get_global_rect()) and not scroll.get_global_rect().intersects(close.get_global_rect()), "滚回顶部，纸面页脚返回入口固定可见、不在滚动正文内")
	_check(fixed_title.visible and document_body.get_global_rect().encloses(fixed_title.get_global_rect()) and not scroll.get_global_rect().encloses(fixed_title.get_global_rect()), "标题固定在正文滚动区之外")
	_key(KEY_ENTER)
	await _frames(3)
	_check(not paused and not game.activity_panel.visible, "真实长文滚动后Enter从卷外返回现场")
	_check(game.hud_panels.all(func(hud: Control) -> bool: return hud.visible), "Enter关闭普通文书恢复HUD")
	game._open_document("contact_reply", "协作处回信")
	await _frames(4)
	var shell := game.activity_content.get_meta("panel") as PanelContainer
	var org_body := game.activity_content.get_meta("panel_body") as Control
	_check(org_body.get_meta("paper_kind") == "parchment" and org_body.has_meta("document_strip") and org_body.has_meta("document_stamp") and shell.get_theme_color("font_color", "Label") == UiStyle.INK, "组织来函用同一羊皮纸加抬头条与印章，深墨字")
	_check(game.activity_content.get_meta("overlay").has_meta("document_footer") and _activity_button("返回现场") != null and game.activity_content.get_child(2) is Label, "组织来函使用文书页固定页脚返回")
	_check(shell.get_theme_stylebox("grabber", "VScrollBar").bg_color == UiStyle.EDGE, "组织来函使用统一滚动条")
	_check(game.activity_content.get_child(2).text == str(game.investigation.facts.contact_reply) + "\n\n已收进调查记录，离开后可按 Tab 重读。阅读时现场暂停。", "C组织文书保留原正文及阅读提示")
	await _capture("04-organization-unchanged")
	await _close_document()
	_check(game.investigation.to_data() == facts and FileAccess.get_file_as_bytes(legacy) == original, "旧档重读正文与来源字节不变")
	_key(KEY_TAB)
	await _frames(3)
	_check(game.journal_panel.visible and game.journal_text.get_theme_color("default_color") == UiStyle.INK, "调查册仍保持原纸册深墨字")
	_check(game.journal_text.get_theme_stylebox("grabber", "VScrollBar").bg_color == UiStyle.EDGE, "调查册使用统一滚动条")
	await _capture("05-journal-unchanged")
	_key(KEY_TAB)
	game._open_document("shen_handover", "沈砚署名维护附件 · 求助副本")
	await _frames(4)
	_check(game.activity_content.get_meta("scroll").scroll_vertical == 0 and game.activity_content.get_meta("overlay").get_meta("document_footer").get_child_count() == 1 and game.activity_content.get_meta("overlay").get_meta("document_footer").get_child(0).get_child_count() == 2, "A/C切换后重读从顶部开始，footer不重复")
	game._set_preference(false, "large_text")
	await _frames(4)
	_check(root.get_visible_rect().encloses(_activity_button("返回现场").get_global_rect()) and _activity_button("返回现场").has_focus(), "阅读中切换字级保留可见返回和焦点")
	await _close_document()
	_check(game.hud_panels.all(func(hud: Control) -> bool: return hud.visible), "Esc关闭普通文书恢复HUD")
	game._open_document("shen_handover", "沈砚署名维护附件 · 求助副本")
	game._open_document("contact_reply", "协作处回信")
	await _frames(4)
	var switched_footer: Control = game.activity_content.get_meta("overlay").get_meta("document_footer")
	_check(game.hud_panels.all(func(hud: Control) -> bool: return hud.visible) and switched_footer.get_child(0).get_child_count() == 2 and game.activity_content.get_meta("panel_body").has_meta("document_strip"), "普通文书直接切组织来函：恢复HUD，换成来函页脚与抬头，不重复")
	_check(game.activity_content.get_meta("scroll").get_v_scroll_bar().custom_minimum_size.x <= 6, "同帧切组织来函沿用同一细滚动条")
	game._open_document("shen_handover", "沈砚署名维护附件 · 求助副本")
	await _frames(4)
	game._open_activity("expedition")
	await _frames(4)
	_check(not game.activity_content.get_meta("overlay").has_meta("document_footer") and not game.activity_content.get_meta("panel_body").has_meta("document_title") and not game.activity_content.get_meta("panel").get_meta("document_sheet", true) and game.activity_content.get_meta("panel").anchor_bottom == 1.0 and game.activity_content.get_meta("scroll").get_theme_constant("scrollbar_h_separation") == 0, "退出普通文书后活动菜单清除局部布局")
	_check(game.hud_panels.all(func(hud: Control) -> bool: return hud.visible), "普通文书直接切其他活动恢复HUD")
	_key(KEY_ESCAPE)
	game.queue_free()
	await process_frame
	print("Parchment documents: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func _scroll_paper(scroll: ScrollContainer, direction: MouseButton) -> void:
	for index in 80:
		var event := InputEventMouseButton.new()
		event.position = scroll.get_global_rect().get_center()
		event.global_position = event.position
		event.button_index = direction
		event.pressed = true
		root.push_input(event, true)
		await _frames(2)
		var bottom: float = scroll.get_v_scroll_bar().max_value - scroll.get_v_scroll_bar().page
		if (direction == MOUSE_BUTTON_WHEEL_DOWN and scroll.scroll_vertical >= bottom - 1) or (direction == MOUSE_BUTTON_WHEEL_UP and scroll.scroll_vertical == 0):
			return

func _paper(label: String, original: String) -> void:
	await _frames(4)
	_check(paused and game.activity_panel.visible and game.activity_id == "document", label + "实际文书暂停打开")
	_check(game.activity_content.get_child(2).text.begins_with(original), label + "正文原样保留")
	var shell := game.activity_content.get_meta("panel") as PanelContainer
	var body := game.activity_content.get_meta("panel_body") as Control
	var overlay := game.activity_content.get_meta("overlay") as Control
	var footer := overlay.get_meta("document_footer") as HBoxContainer
	var tile := (body.get_meta("paper_clip") as Control).get_child(0) as TextureRect
	_check(body.get_meta("paper_kind") == "parchment" and tile.texture == UiStyle.PARCH_TILE and tile.stretch_mode == TextureRect.STRETCH_TILE, label + "羊皮纸两层：独立平铺纸纹")
	_check((body.get_meta("paper_frame") as Panel).get_theme_stylebox("panel").texture == UiStyle.PARCH_FRAME, label + "毛边九宫格框在纸纹之上")
	_check(game.hud_panels.all(func(hud: Control) -> bool: return not hud.visible), label + "普通文书隐藏原HUD，footer无幽影叠字")
	var shell_rect := shell.get_global_rect()
	var text_rect: Rect2 = game.activity_content.get_child(2).get_global_rect()
	var scroll := game.activity_content.get_meta("scroll") as ScrollContainer
	var visible_text := text_rect.intersection(scroll.get_global_rect())
	_check(not visible_text.has_area() or (visible_text.position.x >= shell_rect.position.x + 60 and visible_text.position.y >= shell_rect.position.y + 150), label + "可见正文内缩避开毛边与标题")
	var close := _activity_button("返回现场")
	_check(root.get_visible_rect().encloses(close.get_global_rect()) and close.has_focus(), label + "键盘焦点及返回完整可见")
	var document_hint := footer.get_meta("document_hint") as Label
	_check(is_instance_valid(document_hint) and "Tab 重读" in document_hint.text and "阅读时暂停" in document_hint.text, label + "保留Tab重读与暂停提示且不挤入正文")
	var close_rect := close.get_global_rect()
	_check(shell_rect.encloses(close_rect) and shell_rect.encloses(document_hint.get_global_rect()) and not close_rect.intersects(document_hint.get_global_rect()) and close_rect.position.y >= scroll.get_global_rect().end.y, label + "页脚在纸面内、正文视口之下且不重叠")
	_check(close_rect.size.y >= 42 and close.get_theme_stylebox("focus") != null and close.get_theme_stylebox("hover") != null, label + "返回按钮高度与焦点/悬停状态")
	var quill := overlay.get_meta("document_quill") as Control
	_check(is_instance_valid(quill) and quill.get_global_rect().position.x >= scroll.get_global_rect().end.x + 8 and root.get_visible_rect().end.x - quill.get_global_rect().end.x >= 28 and quill.mouse_filter == Control.MOUSE_FILTER_IGNORE, label + "羽毛笔在正文与滚动条右侧、距屏幕右边至少28且不挡点击")
	var bar := scroll.get_v_scroll_bar()
	if bar.visible:
		_check(bar.get_global_rect().end.x <= quill.get_global_rect().position.x - 8 and bar.get_theme_stylebox("grabber").bg_color == UiStyle.EDGE, label + "滚动条在羽毛笔左侧并用统一抓手色")
	print("Layout %s: screen=%s paper=%s close=%s hint=%s text=%s scrollbar=%s" % [label, root.get_visible_rect(), shell_rect, close_rect, document_hint.get_global_rect(), text_rect, bar.get_global_rect()])
	await _capture(label)
	if DisplayServer.get_name() != "headless":
		var frame := root.get_texture().get_image()
		var image_scale: Vector2 = Vector2(frame.get_size()) / root.get_visible_rect().size
		_check((root.get_visible_rect().end.y - close_rect.end.y) * image_scale.y >= 20, label + "960及1280实际截图底部安全距至少20像素")
		var paper_bottom := -1.0
		for y in range(mini(frame.get_height() - 1, floori(shell_rect.end.y * image_scale.y)), floori((shell_rect.end.y - 80) * image_scale.y), -1):
			for x in range(ceili(shell_rect.position.x * image_scale.x), floori(shell_rect.end.x * image_scale.x), 4):
				var pixel := frame.get_pixel(x, y)
				if pixel.r > 0.4 and pixel.g > 0.3 and pixel.b > 0.18:
					paper_bottom = (y + 1) / image_scale.y
					break
			if paper_bottom >= 0:
				break
		_check(paper_bottom > 0 and paper_bottom - close_rect.end.y >= 12, label + "实际截图返回按钮在纸面内、距纸纹底部至少12逻辑像素")
		print("Visible paper %s: bottom=%s return_gap=%s" % [label, paper_bottom, close_rect.position.y - paper_bottom])
