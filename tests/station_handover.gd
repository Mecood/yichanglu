extends "res://tests/mainline_opening.gd"

func _walk_route(points: Array[Vector2], label: String) -> void:
	for point: Vector2 in points:
		_check(await _walk_to(point), label + " " + str(point))

func _save_checkpoint(label: String) -> Dictionary:
	_check(game._save_progress(), "保存主线检查点：" + label)
	var target: String = fixture_path.get_basename() + "-" + label + ".json"
	_check(DirAccess.copy_absolute(ProjectSettings.globalize_path(fixture_path), ProjectSettings.globalize_path(target)) == OK, "另存独立冷启动样本：" + label)
	return game._snapshot()

func _continue_mainline() -> bool:
	root.size = Vector2i(1280, 800)
	game._set_preference(false, "large_text")
	await _frames(4)
	_check(root.size == Vector2i(1280, 800), "新节点实际窗口1280×800")
	if DisplayServer.get_name() != "headless":
		_check(DisplayServer.window_get_size() == Vector2i(1280, 800), "新节点物理窗口1280×800")
	_check(game.region == "reservoir" and game.reservoir.archive_found and game.investigation.facts.has("keeper_materials"), "承接真实序章与车间替代路线、泵房原页和周弥当面收件")
	_check(not game.player_has_spatial_meter and not game.old_record_found and not game.district.met_lan, "少对白与无工具路线无需补旧院或林岚话题")
	_check("去校准站" in game._exploration_hint() and "找回水塔图纸" not in game._mainline_hint(), "车间替代材料与水库原页推进目标，不要求补旧院返程")
	var local_states: Dictionary = {"reservoir": game.reservoir.to_data(), "district": game.district.to_data(), "road": game.road.entrance_mode}
	await _walk_route([Vector2(4800, 1100), Vector2(4800, 210), Vector2(3760, 210), Vector2(3760, 1100)], "带原页从长堤返程")
	await _interact_at(Vector2(3450, 1200))
	await _interact_at(game.world.ACTIVITIES.expedition)
	_click_button(_activity_button("前往山顶"))
	await _frames(4)
	_check(game.region == "station" and not game.station.gate_open, "真实输入赴站，不必开启实验闸")
	await _walk_route([Vector2(6650, 250), Vector2(7400, 250), Vector2(7400, 720)], "普通栈道找到沈砚")
	await _capture("ordinary-walkway")
	await _interact_at(game.station.ORIGIN + game.station.POINTS.shen)
	_check(game.station.met_shen and not game.station.records_read, "可先见人，未读纸不补阅读历史")
	_check("自己留下" in _dialogue_text() and "一直能走" in _dialogue_text() and "怕反例" not in _dialogue_text(), "初见先交代普通退路与留守，不替玩家质询")
	_click_button(_activity_button("为什么拖着"))
	await _frames(3)
	_check("怕反例" in _dialogue_text() and "我拖着没交" in _dialogue_text(), "实际质询后沈砚承认拖交责任，不写成被困或洗白")
	_check("你当面出示的对照" not in _dialogue_text() and not game.investigation.facts.has("shen_handover"), "初见不虚构沈砚已收到玩家未出示的材料")
	_check(_activity_button("出示对照").disabled, "见人不能代替读原页与明确交接")
	game._handover_shen()
	_check(not game.investigation.facts.has("shen_handover"), "直接调用不能绕过原页条件")
	await _capture("shen-before-proof")
	_key(KEY_ESCAPE)
	await _walk_route([Vector2(7640, 800), Vector2(8040, 800)], "离开人物碰撞到纸本工作位")
	await _interact_at(game.station.ORIGIN + game.station.POINTS.station_record, true)
	_check(game.station.records_read and "本地回执" in game.activity_content.get_child(2).text and not game.investigation.facts.has("shen_handover"), "先读原始校准纸，旧发送回执不成为新交权或送件")
	await _capture("station-original-page")
	await _close_document()
	var before: Dictionary = _save_checkpoint("before-handover")
	await _resume_fixture()
	_check(game.station.met_shen and game.station.records_read and not game.investigation.facts.has("shen_handover") and not game.investigation.facts.has("help_dispatched"), "交权前场景重建不自动补造新事实")
	await _walk_route([Vector2(8040, 800), Vector2(7680, 800)], "拿原页回沈砚处")
	await _interact_at(game.station.ORIGIN + game.station.POINTS.shen)
	_check(not _activity_button("出示对照").disabled, "材料齐备可直接明确交接，不要求全话题或方案")
	_click_button(_activity_button("出示对照"))
	await _frames(3)
	_check(game.activity_id == "document" and game.document_fact_id == "shen_handover", "真实交接按钮取得并展开署名完整附件")
	var annex: String = game.investigation.facts.get("shen_handover", "")
	_check("周弥可据原页否决" in annex and "沈砚签认" in annex and "同批拆改" in annex and "不能证明所有异常同源" in annex, "交出地方决定依据与有限的清退04证据")
	_check("库区收件联系人周弥" in annex and "不走撤销" in annex and not game.investigation.facts.has("help_dispatched"), "署名副本写清有效人际渠道，取得副本尚未送出")
	_check(game.station.disposition == "unresolved" and game.store.error.is_empty(), "交权可先于三方案，保存立即有效")
	await _capture("signed-annex")
	await _close_document()
	var handed: Dictionary = _save_checkpoint("handed-not-sent")
	await _resume_fixture()
	_check(game.investigation.facts.get("shen_handover") == annex and not game.investigation.facts.has("help_dispatched"), "持件未送场景重建保持原文与未送状态")
	game._dispatch_help()
	_check(not game.investigation.facts.has("help_dispatched"), "在校准站不能远程送件")
	_key(KEY_E)
	await _frames(3)
	_check(game.dialogue.visible and _activity_button("出示对照").disabled and "已核对并签认" in _dialogue_text(), "重访沈砚承认实际交接，重复按钮不可重交")
	game._handover_shen()
	_check(game.investigation.facts.shen_handover == annex, "重复交权保持永久正文幂等")
	await _capture("handed-continue")
	_key(KEY_ESCAPE)
	await _walk_route([Vector2(7400, 800), Vector2(7400, 250), Vector2(6650, 250), Vector2(6550, 1100)], "携署名副本走普通栈道下山")
	await _interact_at(Vector2(6550, 1200))
	await _interact_at(game.world.ACTIVITIES.expedition)
	_click_button(_activity_button("前往回声"))
	await _frames(4)
	await _walk_route([Vector2(3760, 1100), Vector2(3760, 210), Vector2(4790, 210), Vector2(4800, 1100), Vector2(4970, 1150)], "沿既有长堤把副本送回东岸")
	await _interact_at(game.reservoir.ORIGIN + game.reservoir.keeper_position())
	_check(not game.investigation.facts.has("help_dispatched") and "还没交给我" in _dialogue_text(), "拿着副本再见周弥不自动送出；本人说明在用人工收件职责")
	await _capture("keeper-before-dispatch")
	_click_button(_activity_button("交出署名"))
	await _frames(3)
	_check(game.document_fact_id == "help_dispatched" and game.activity_id == "document", "玩家当面交出副本后，周弥核件签转交收条")
	var receipt: String = game.investigation.facts.get("help_dispatched", "")
	_check("已送出、尚待回信" in receipt and "副本由我接下" in receipt and "随检修袋转交" in receipt and "完整维护附件" in receipt and "玩家已亲自" not in receipt and "不能冒充" not in receipt, "周弥自然签收，收条可追溯材料、转交人和目的地，未伪造机构收讫或能力确认")
	_check(game.station.disposition == "unresolved" and game.reservoir.to_data() == local_states.reservoir and game.district.to_data() == local_states.district and game.road.entrance_mode == local_states.road, "整条交接与送件不要求设备方案，也不改变地方装置安排")
	await _capture("dispatch-receipt")
	root.size = Vector2i(960, 600)
	game._set_preference(true, "large_text")
	await _frames(4)
	_check(root.size == Vector2i(960, 600), "转交收条实际960×600窗口")
	if DisplayServer.get_name() != "headless":
		_check(DisplayServer.window_get_size() == Vector2i(960, 600), "转交收条物理960×600窗口")
	_check(root.get_visible_rect().encloses(_activity_button("返回现场").get_global_rect()), "小窗大字可读收条且返回按钮可达")
	await _capture("dispatch-receipt-960-large")
	await _close_document()
	var sent: Dictionary = _save_checkpoint("sent-awaiting-reply")
	await _resume_fixture()
	_check(game.investigation.facts.get("help_dispatched") == receipt, "已送场景重建逐字保留真实收条")
	_check(not game.investigation.facts.has("help_courier") and not game.investigation.facts.has("contact_reply") and "尚待回信" in game._exploration_hint(), "已送场景重建目标停在待回信，不补班次或远程领信；实际提示：" + game._exploration_hint())
	await _capture("sent-continue-960-large")
	_key(KEY_E)
	await _frames(3)
	_check(_activity_button("交出署名").disabled and "尚待回信" in _dialogue_text(), "再次见周弥显示转交结果而非重送")
	game._dispatch_help()
	_check(game.investigation.facts.help_dispatched == receipt, "重复送件幂等")
	await _capture("keeper-sent-960-large")
	_key(KEY_ESCAPE)
	_key(KEY_TAB)
	await _frames(3)
	_check("署名维护附件" in game.journal_text.text and "求助转交收条" in game.journal_text.text, "原页和收条可从既有调查记录重读")
	_key(KEY_TAB)
	_check(await _handover_boundaries(before, handed, sent), "因果、旧档和方案独立边界完整完成")
	print("Station handover: %d checks, %d failures; evidence: %s" % [checks, failures, evidence_path])
	return true

func _handover_boundaries(before: Dictionary, handed: Dictionary, sent: Dictionary) -> bool:
	# These isolated save fixtures are separate from the real walk/input journey above.
	for missing: String in ["keeper_materials", "archive_found", "met_shen", "records_read"]:
		var invalid: Dictionary = handed.duplicate(true)
		match missing:
			"keeper_materials": invalid.investigation.facts.erase(missing)
			"archive_found": invalid.reservoir.archive_found = false
			_: invalid.station[missing] = false
		_check(not game.store.valid_data(invalid), "拒绝缺少实际材料或当面阅读条件的交权 " + missing)
	var unsourced: Dictionary = before.duplicate(true)
	unsourced.investigation.facts.help_dispatched = game.reservoir.HELP_DISPATCH_TEXT
	var protected_text := FileAccess.get_file_as_string(fixture_path)
	_check(not game.store.write_progress(unsourced) and protected_text == FileAccess.get_file_as_string(fixture_path), "矛盾送件无署名附件，拒绝覆盖有效主档")
	for fact: String in game.InvestigationLog.MAINLINE_FACTS:
		for value: Variant in [false, {}, "", " ", "字".repeat(2049)]:
			var invalid: Dictionary = sent.duplicate(true)
			invalid.investigation.facts[fact] = value
			_check(not game.store.valid_data(invalid), "拒绝永久交接事实的非法类型、空文或超长正文 " + fact)
	var full: Dictionary = sent.duplicate(true)
	full.investigation.facts = {"keeper_materials": "已实际收取对照", "shen_handover": game.station.HANDOVER_TEXT, "help_dispatched": game.reservoir.HELP_DISPATCH_TEXT}
	for index: int in 128:
		full.investigation.facts["retained_%d" % index] = "旧正文保留"
	_check(game.store.valid_data(full), "新交权与送件预留独立容量，保留128条旧正文")
	full.investigation.facts.ordinary_overflow = "超限"
	_check(not game.store.valid_data(full), "永久事实预留位不放宽普通事实边界")
	for outcome: String in ["published", "research", "sealed"]:
		var legacy: Dictionary = before.duplicate(true)
		legacy.erase("opening")
		legacy.station.disposition = outcome
		legacy.player.x = 7680.0
		legacy.player.y = 760.0
		_check(game.store.write_progress(legacy), "旧档见人读纸及方案可继续 " + outcome)
		await _resume_fixture()
		_check(not game.opening_enabled and not game.investigation.facts.has("shen_handover") and not game.investigation.facts.has("help_dispatched"), "旧三方案不补造新交接、求助或觉醒 " + outcome)
		_key(KEY_E)
		await _frames(3)
		_check(game.dialogue.visible and not _activity_button("出示对照").disabled, "旧档能主动补做明确交接，不必重玩序章 " + outcome)
		if outcome == "sealed":
			await _capture("legacy-sealed-before-handover")
		_click_button(_activity_button("出示对照"))
		await _frames(3)
		_check(game.investigation.facts.has("shen_handover") and not game._snapshot().has("opening") and not game.investigation.facts.has("help_dispatched"), "旧档实际交接不创造觉醒或自动发送 " + outcome)
		await _close_document()
	var early: Dictionary = before.duplicate(true)
	early.station.met_shen = false
	early.investigation.facts.erase("shen_met")
	early.investigation.facts.erase("keeper_materials")
	early.player.x = 7680.0
	early.player.y = 760.0
	_check(game.store.write_progress(early), "提前到站、原页先读但未交周弥的旧进度合法")
	await _resume_fixture()
	_key(KEY_E)
	await _frames(3)
	_check(game.station.met_shen and game.station.records_read and _activity_button("出示对照").disabled and not game.investigation.facts.has("keeper_materials"), "原页先读与提前见人不跳过周弥实际收件")
	var missing_guidance: String = ""
	for page_index: int in game.dialogue.pages.size():
		_check(game.dialogue.body.is_visible_in_tree() and game.dialogue.page_index == page_index and game.dialogue.body.text == game.dialogue.pages[page_index].text, "正常继续按钮实际显示缺项说明页 " + str(page_index))
		missing_guidance += game.dialogue.body.text
		if "水库东岸" in game.dialogue.body.text:
			await _capture("missing-keeper-guidance-960-large")
		_click_button(game.dialogue.next_button)
		await _frames(2)
	_check("检修对照交给水库东岸的周弥" in missing_guidance and "等他确认收件" in missing_guidance and "再来找我交完整附件" in missing_guidance, "玩家可翻到具体补件地点、交付行动与回来交接的条件")
	game._handover_shen()
	game._dispatch_help()
	_check(not game.investigation.facts.has("shen_handover") and not game.investigation.facts.has("help_dispatched"), "提前到站不能直接交权或原地送件")
	_check(game.station.choose("published"), "缺新交接的旧进度仍可选公开设备方案")
	game._refresh_dialogue()
	await _frames(3)
	_check(root.size == Vector2i(960, 600) and game.preferences.values.large_text and root.get_visible_rect().encloses(game.dialogue.topic_scroll.get_global_rect()), "便车可见性检查使用实际960窗口、大字和完整话题区")
	_check(game.dialogue.topic_scroll.get_global_rect().encloses(_activity_button("协作便车：山口据点").get_global_rect()), "缺材料时山口便车也完整可见")
	_check(game.dialogue.topic_scroll.get_global_rect().encloses(_activity_button("协作便车：回声水库").get_global_rect()), "缺材料的交接提示不挤掉旧公开方案的常用便车选项")
	await _capture("legacy-missing-materials-rides-960-large")
	var report: Button = _activity_button("报告去了哪里")
	_check(report != null and report.is_visible_in_tree() and not report.disabled, "完整报告话题仍存在且可操作")
	for index in game.dialogue.topics.get_child_count() + 2:
		if root.gui_get_focus_owner() == report:
			break
		_key(KEY_DOWN)
		await _frames(1)
	await _frames(3)
	_check(root.gui_get_focus_owner() == report and game.dialogue.topic_scroll.get_global_rect().encloses(report.get_global_rect()), "常用便车优先后，键盘仍可滚到完整报告话题")
	_key(KEY_ENTER)
	await _frames(3)
	_check(game.dialogue.visible and "发送簿只有本地回执" in _dialogue_text(), "键盘确认仍可实际重读沈砚的报告说法")
	_click_button(_activity_button("协作便车：回声水库"))
	await _frames(4)
	_check(game.region == "reservoir" and not game.dialogue.visible and not paused and not game.investigation.facts.has("keeper_materials"), "可见便车可用鼠标实际返回水库补件，不捏造收件")
	early.erase("opening")
	early.region = "reservoir"
	early.player.x = 5010.0
	early.player.y = 1190.0
	_check(game.store.write_progress(early), "无序章旧档可回水库补实际材料交付")
	await _resume_fixture()
	_key(KEY_E)
	await _frames(3)
	_check(game.dialogue.visible and not _activity_button("交给周弥").disabled, "旧档缺新收件事实时仍有实际交件入口")
	_click_button(_activity_button("交给周弥"))
	await _frames(3)
	_check(game.investigation.facts.has("keeper_materials") and not game._snapshot().has("opening") and not game.investigation.facts.has("shen_handover"), "旧档实际补交不制造觉醒、交权或发送")
	_key(KEY_ESCAPE)
	# Completed history survives every device choice and unrelated local settings.
	_check(game.store.write_progress(sent), "恢复已送出真实连续流程")
	await _resume_fixture()
	var permanent: Dictionary = game.investigation.to_data()
	for outcome: String in ["research", "published", "sealed"]:
		_check(game.station.choose(outcome), "交接后可重选设备方案 " + outcome)
		_check(game.investigation.facts.shen_handover == permanent.facts.shen_handover and game.investigation.facts.help_dispatched == permanent.facts.help_dispatched, "重选不撤销永久交权与求助 " + outcome)
		_check(game.reservoir.to_data() == sent.reservoir and game.district.to_data() == sent.district and game.road.entrance_mode == sent.entrance_mode, "重选不重置桥声笼道路与车间 " + outcome)
		_check("尚待回信" in game.aftermath.summary() and "尚待回信" in game._exploration_hint(), "三方案不掩盖后续主线目标 " + outcome)
	_check(game.store.write_progress(sent), "边界检查后还原原始未选设备、已送求助状态")
	await _resume_fixture()
	return true
