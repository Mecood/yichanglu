extends "res://tests/slice.gd"

const CLOSING := "，。！？：；、）】》」』〕"

func _label_lines(label: Label) -> Array[String]:
	var rows: Dictionary = {}
	for index in label.text.length():
		if label.text[index] == "\n":
			continue
		var bounds: Rect2 = label.get_character_bounds(index)
		if bounds.size.is_zero_approx():
			continue
		var y: int = roundi(bounds.position.y)
		rows[y] = str(rows.get(y, "")) + label.text[index]
	var result: Array[String] = []
	for row: String in rows.values():
		if not row.strip_edges().is_empty():
			result.append(row.strip_edges())
	return result

func _check_lines(lines: Array[String], context: String) -> void:
	var bad: Array[String] = []
	for line: String in lines:
		if not line.is_empty() and line[0] in CLOSING:
			bad.append(line)
	_check(lines.size() > 2 and bad.is_empty(), "实际断行不以闭合标点开头：%s %s" % [context, bad])

func _check_reference(label: Label, context: String) -> void:
	var start: int = label.text.find("山口样本 04-甲")
	_check(start >= 0, "实际正文保留完整样本编号：" + context)
	if start >= 0:
		var first: Rect2 = label.get_character_bounds(start)
		var last: Rect2 = label.get_character_bounds(start + "山口样本 04-甲".length() - 1)
		_check(is_equal_approx(first.position.y, last.position.y), "有足够宽度时样本编号同一行：" + context)

func _run() -> void:
	create_timer(180.0).timeout.connect(func() -> void:
		push_error("中文排版验证超时")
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
	var server := TextServerManager.get_primary_interface()
	print("TEXT_LAYOUT_BACKEND=%s; CJK_SUPPORT_REQUIRED=%s; PACKED_DATA=%s" % [server.get_name(), server.is_locale_using_support_data("zh_CN"), FileAccess.file_exists("res://" + server.get_support_data_filename())])
	# 明确的排版样本：不把直接布置的正文和对话当作走完剧情。
	game.investigation.add_fact("archive_endpoint", game.world.ARCHIVE_REPORT)
	game.station.interact("station_record")
	game.station.meet()
	var original: Dictionary = game.investigation.to_data()
	for dimensions: Vector2i in [Vector2i(1280, 800), Vector2i(960, 600)]:
		root.size = dimensions
		for large: bool in [false, true]:
			if game.preferences.values.large_text != large:
				game._set_preference(large, "large_text")
				await _frames(4)
				_key(KEY_ESCAPE)
				await _frames(3)
				_key(KEY_ESCAPE)
			await _frames(4)
			var context := "%dx%d-%s" % [dimensions.x, dimensions.y, "large" if large else "normal"]
			game._open_document("archive_endpoint", "沈砚的实验残页 · 山口样本 04-甲")
			await _frames(4)
			var paper: Label = game.activity_content.get_child(2)
			_check(paper.text.begins_with(game.world.ARCHIVE_REPORT), "纸本只调整排版，正文逐字保留：" + context)
			_check_lines(_label_lines(paper), "纸本 " + context)
			_check_reference(paper, context)
			_check(root.get_visible_rect().encloses(_activity_button("返回现场").get_global_rect()), "排版后返回按钮可见：" + context)
			await _capture("typography-paper-" + context + "-preview")
			await _close_document()
			if large:
				game._open_activity("shen")
				await _frames(4)
				var dialogue_lines := _label_lines(game.dialogue.body)
				_check(not dialogue_lines.is_empty() and dialogue_lines.all(func(line: String) -> bool: return line[0] not in CLOSING), "对话短段按中文标点换行：" + context)
				_check(root.get_visible_rect().encloses(game.dialogue.speaker.get_global_rect()), "对话说话者可见：" + context)
				await _capture("typography-dialogue-" + context + "-preview")
				_key(KEY_ESCAPE)
				await _frames(3)
				game._open_activity("station_terminal")
				await _frames(4)
				_check_lines(_label_lines(game.activity_content.get_child(1)), "终端 " + context)
				var last_choice := _activity_button("封存集中校准器")
				last_choice.grab_focus()
				await _frames(4)
				_check(root.get_visible_rect().encloses(last_choice.get_global_rect()) and game.activity_content.get_parent().get_global_rect().encloses(last_choice.get_global_rect()), "大字终端可滚动聚焦到最后方案：" + context)
				await _capture("typography-terminal-" + context + "-preview")
				_key(KEY_ESCAPE)
				await _frames(3)
			_key(KEY_TAB)
			await _frames(4)
			var rows: Array[String] = []
			for index in game.journal_text.get_line_count():
				var span: Vector2i = game.journal_text.get_line_range(index)
				# Line ranges index the displayed (parsed) text; the source now carries [font] tags for copied papers.
				var line: String = game.journal_text.get_parsed_text().substr(span.x, span.y - span.x).strip_edges()
				if not line.is_empty(): rows.append(line)
			_check_lines(rows, "记录页 " + context)
			_check(game.journal_text.get_parsed_text() == game.investigation.render(), "记录页不插入软换行或不可见字符：" + context)
			await _capture("typography-journal-" + context + "-preview")
			_key(KEY_ESCAPE)
			await _frames(3)
	_check(game.investigation.to_data() == original, "各字号/窗口/面板的排版不改变调查事实或保存正文")
	game.road.cue.stop()
	game.reservoir.cue.stop()
	game.queue_free()
	await process_frame
	print("Typography: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
