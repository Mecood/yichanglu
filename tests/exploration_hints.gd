extends "res://tests/slice.gd"

func _expect_hint(fragment: String) -> void:
	await _frames(250)
	_check(fragment in game.hint.text, "现场提示跟随当前进度：" + fragment)
	_check(root.get_visible_rect().encloses(game.hint.get_global_rect()) and game.hint.get_line_count() * game.hint.get_line_height() <= game.hint.size.y, "现场提示在当前窗口完整可读")

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	_check(await _walk_to(Vector2(1000, 1120)), "新开局实际走到没有交互物件的山路")
	_check(game.world.nearby_sign(player.position) == -1, "测试点不在路牌交互范围")
	await _expect_hint("西北停工车间")
	_check("校准站" not in game.hint.text and "水库" not in game.hint.text, "未取得路线不提前发布其他地区目标")
	# 以下明确布置进度边界；campaign 另从新调查实际取得这些线索。
	game.district.archive_found = true
	await _expect_hint("已有回声水库路线")
	game.reservoir.archive_found = true
	await _expect_hint("已有山顶校准站路线")
	game._travel_region("reservoir")
	_check(await _walk_to(Vector2(3650, 1200)), "实际走到码头外的空地")
	await _expect_hint("已取得校准站路线")
	game.reservoir.archive_found = false
	game.reservoir.bridge_latched = true
	await _expect_hint("桥闸已固定")
	game.reservoir.silenced = true
	await _expect_hint("消音闸已合上")
	_check("敲钟后观察" not in game.hint.text, "消音后不继续提示通过新钟声等候响应")
	game.reservoir.silenced = false
	game.reservoir.bridge_latched = false
	await _expect_hint("敲钟后观察")
	game.reservoir.archive_found = true
	game._travel_region("station")
	_check(await _walk_to(Vector2(6650, 1450)), "实际走到校准站无交互物件的外场")
	await _expect_hint("调查站房")
	_check("见沈砚" not in game.hint.text and "已找到" not in game.hint.text, "尚未见人不把指引写成已确认其所在")
	game.station.met_shen = true
	await _expect_hint("已找到沈砚")
	_check("原始校准纸" in game.hint.text, "见人但未读纸时保留纸本线索")
	game.station.met_shen = false
	game.station.records_read = true
	await _expect_hint("已收录校准纸")
	_check("寻找" in game.hint.text and "已找到" not in game.hint.text, "先读纸不虚构人物确认")
	_check(game._save_progress(), "纸本先行的提示进度可以保存")
	await _resume_fixture()
	await _expect_hint("已收录校准纸")
	game.station.met_shen = true
	await _expect_hint("记录终端")
	for outcome: String in ["published", "research", "sealed"]:
		_check(game.station.choose(outcome), "在已满足原条件的样本中应用方案：" + outcome)
		await _expect_hint(game.station.OUTCOME_NAMES[outcome])
		_check("绕行见沈砚" not in game.hint.text, "方案确定后不继续发布找人步骤")
	root.size = Vector2i(960, 600)
	game._set_preference(true, "large_text")
	await _frames(4)
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	await _expect_hint("封存集中校准器")
	await _capture("exploration-sealed-small-preview")
	_key(KEY_1)
	_mouse(MOUSE_BUTTON_LEFT, Vector2(6690, 1450))
	await _expect_hint("E  回收标记")
	_key(KEY_E)
	await _frames(3)
	_check(game.markers.points.is_empty(), "附近标记仍由 E 实际回收，不被空地进度提示抢占")
	_check(game._save_progress(), "最终方案与小窗口设置正常保存")
	await _resume_fixture()
	await _expect_hint("封存集中校准器")
	await _capture("exploration-restored-small-preview")
	game._travel_region("district")
	_check(await _walk_to(Vector2(1000, 1120)), "方案确定后实际回到山口空地")
	await _expect_hint("封存集中校准器")
	_check("校准站停止" in game.hint.text and "本站停止" not in game.hint.text, "跨地区提示明确封存的是校准站，不误称当地设备停用")
	game._travel_region("reservoir")
	_check(await _walk_to(Vector2(3650, 1200)), "方案确定后实际回到水库码头外")
	game.reservoir.silenced = true
	await _expect_hint("水库消音闸已合上")
	_check("封存集中校准器" in game.hint.text and "敲钟后观察" not in game.hint.text, "终章后水库提示同时保留当前方案与当地消音条件")
	game.road.cue.stop()
	game.reservoir.cue.stop()
	game.queue_free()
	await process_frame
	print("Exploration hints: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
