extends "res://tests/station_handover.gd"

const Verification := preload("res://scripts/first_verification.gd")
const Regions := preload("res://scripts/art_regions.gd")
var original: Dictionary
var art_only: bool = false

func _run() -> void:
	root.size = Vector2i(1280, 800)
	create_timer(200.0).timeout.connect(func() -> void:
		push_error("首次核验连续输入超时")
		quit(1)
	)
	var source := ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--notified-file="):
			source = argument.trim_prefix("--notified-file=")
		art_only = art_only or argument == "--art-only"
	_check(FileAccess.file_exists(source), "从总控已验约见回送样本接续")
	_check(DirAccess.copy_absolute(ProjectSettings.globalize_path(source), ProjectSettings.globalize_path(fixture_path)) == OK, "原字节复制已验收样本至本轮隔离档")
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	_check(game.boot_result.status == "valid" and paused, "旧样本从实际继续菜单启动")
	original = game.boot_result.data.duplicate(true)
	_test_json_roundtrip()
	_click_button(game.continue_button)
	await _frames(4)
	_check(not paused and not game.verification.state.arrived, "旧约见回送不自动补来人、见面或核验")
	_check_saved("旧档继续补局部默认状态")
	_check(root.size == Vector2i(1280, 800), "先验证实际1280×800视口")
	if DisplayServer.get_name() != "headless":
		_check(DisplayServer.window_get_size() == Vector2i(1280, 800), "先验证实际1280物理窗口")
	_test_assets()
	if not art_only:
		_save_checkpoint("before-visitor")
		_test_arrival_gate()
	_key(KEY_E)
	await _frames(3)
	_check(game.activity_id == "keeper" and _activity_button("接应本班") != null, "从周弥现有接应位推进本班人工来访")
	await _choose("接应本班")
	_check(game.verification.state.arrived and game.verification.actor.visible and not game.investigation.facts.has("liaison_met"), "许澄实体出现；到场不等于实际认识")
	_check(game.world.walkable_position(game.verification.actor.global_position + Vector2(0, 40)), "来访位留有实际接近空间")
	await _capture("liaison-arrival-1280")
	var actor_point: Vector2 = game.verification.actor.global_position
	await _walk_route([Vector2(player.position.x, actor_point.y + 64), actor_point + Vector2(0, 64), actor_point + Vector2(0, 40)], "从接应位南侧绕开周弥，亲自走到许澄面前")
	await _frames(3)
	_check(not game.interaction_focus.badge_rect().intersects(Rect2(actor_point - Vector2(18, 54), Vector2(36, 24))), "来访NPC沿用人物徽章避脸距离")
	await _capture("liaison-at-world-scale-1280")
	_key(KEY_E)
	await _frames(3)
	_check(game.dialogue.visible and game.activity_id == "liaison" and game.investigation.facts.has("liaison_met"), "实际E见到独立身份来人")
	_check_saved("实际见人")
	_check("我只读过寄来的材料" in _dialogue_text() and not game.verification.state.documents and not game.verification.state.reported and _activity_button("同去原") == null, "先核身份来路，未出示原页不先知未告知的冷影")
	await _capture("liaison-materials-1280")
	await _choose("出示签认")
	_check(game.verification.state.documents and not game.investigation.facts.has("object_provenance"), "明确出示实际材料；收纸本不代替现场核物")
	await _choose("同去原")
	_check(game.verification.active() and game.prologue.active and not paused and player.position.distance_to(game.prologue.position + game.prologue.START_POSITION) < 1.0, "同程回原清点间，未搬盘去水库")
	_check(game._snapshot().opening == original.opening, "返回清点间未重开或改变原序章历史")
	_check(game.verification.paper_rect().get_center().distance_to(game.prologue.ITEMS.paper.point) < 0.01, "本次核查从原处分离位开始")
	await _room_at(Vector2(140, 80.22))
	_key(KEY_E)
	await _frames(3)
	_check(game.investigation.facts.has("object_provenance") and not game.verification.state.reported, "亲近原盘与留底后才核来源，NPC尚未听过个人感知")
	_check_saved("回房当面核物")
	_check("不是盘上的刻号" in game.investigation.facts.object_provenance and "不能证明后续去向" in game.investigation.facts.object_provenance, "货单编号和缺失保管链边界准确")
	await _capture("source-workband-1280")
	if art_only:
		for view: Dictionary in [{"point": Vector2(250, 154), "facing": 0}, {"point": Vector2(210, 114), "facing": 1}, {"point": Vector2(290, 114), "facing": 2}]:
			await _room_at(view.point)
			await _frames(3)
			_check(game.verification.actor.facing_index == view.facing, "实际近身站位驱动许澄朝向：%d" % view.facing)
			await _capture("liaison-direction-%d" % view.facing)
		await _room_at(Vector2(300, 74))
		_check(await _walk_to(game.prologue.position + Vector2(250, 74)), "沿右侧通道走到本人背后，非穿过实体")
		await _frames(3)
		_check(game.verification.actor.facing_index == 3, "实际背后站位驱动第四方向")
		await _capture("liaison-direction-3")
		await _talk_liaison()
		await _choose("说明我现在")
		await _choose("背过身")
		await _observe(0)
		await _capture("sleeve-fit-left-1280")
		await _observe(1)
		await _capture("sleeve-fit-right-1280")
		root.size = Vector2i(960, 600)
		game._set_preference(true, "large_text")
		await _frames(4)
		await _capture("sleeve-fit-960-large")
		await _finish("First verification art fit")
		return
	_save_checkpoint("room-provenance")
	await _talk_liaison()
	_check(_activity_button("说明我现在") != null and _activity_button("背过身") == null, "主角仍须主动告知；看原物不自动获知能力")
	await _choose("说明我现在")
	_check(game.verification.state.reported and "先不替它下结论" in _dialogue_text(), "只有明确告知后才讨论遮蔽比较，不自动确认能力")
	await _choose("背过身")
	await _round(true, false)
	_check(game.verification.state.rounds == 0 and game.verification.state.phase == "reveal" and not game.investigation.facts.has("perception_verified"), "错判记待核，允许重做且无惩罚")
	await _capture("wrong-identification-reveal")
	await _talk_liaison()
	await _choose("背过身")
	await _round(false, false)
	_check(game.verification.state.rounds == 1 and game.verification.state.phase == "reveal", "第一轮近身比较并实际键盘指认后揭示")
	await _talk_liaison()
	await _choose("背过身")
	_check(game.verification.state.side == 1 - int(game.verification.state.first_side), "第二轮携盘侧实际换位，非固定答案")
	await _observe(0)
	_save_checkpoint("comparison-in-progress")
	var hidden: Dictionary = game._snapshot()
	await _resume_fixture()
	_check(game.verification.state.side == hidden.verification.side and game.verification.state.observed == hidden.verification.observed and game.verification.focus_slot == -1, "隐藏布局与已看记录保存，重载不重抽或自动指认")
	await _room_at(game.prologue.POINTS.leave)
	_key(KEY_E)
	await _frames(3)
	_check(not game.verification.active() and game.verification.state.rounds == 1 and game.verification.state.side == hidden.verification.side, "从门口暂缓保留一轮结果和当前布局，纸盘分离")
	_key(KEY_E)
	await _frames(3)
	await _choose("同去原")
	_check(game.verification.active() and game.verification.state.phase == "blind" and game.verification.state.observed == hidden.verification.observed, "实际再访继续待核，不重开序章或重抽内容")
	root.size = Vector2i(960, 600)
	game._set_preference(true, "large_text")
	game._set_preference(true, "reduced_motion")
	await _frames(4)
	_check(root.size == Vector2i(960, 600) and game.preferences.values.large_text, "第二轮真实960×600大字与减弱动态")
	if DisplayServer.get_name() != "headless":
		_check(DisplayServer.window_get_size() == Vector2i(960, 600), "第二轮960物理窗口前提")
	await _round(false, true)
	_check(game.verification.state.rounds == 2 and game.verification.state.phase == "ready_contact" and not game.investigation.facts.has("perception_verified"), "两轮只支持待核感知，仍须同意及亲手接触分离")
	await _talk_liaison()
	_check(game.dialogue.topic_scroll.get_global_rect().encloses(_activity_button("同意受控").get_global_rect()), "960大字下明确同意入口可见可达")
	await _capture("contact-consent-960-large")
	await _choose("同意受控")
	_key(KEY_ESCAPE)
	await _frames(2)
	_check(game.verification.state.phase == "ready_contact" and not paused, "Esc先安全中止，不把同意当接触完成")
	await _talk_liaison()
	await _choose("同意受控")
	await _room_at(Vector2(176, 80.22))
	_key(KEY_E)
	await _frames(3)
	_check(game.verification.state.phase == "touching" and game.verification.paper_rect().get_center().distance_to(game.prologue.ITEMS.tray.point) < 0.01, "实际E将纸放到原盘，不由对话自动接触")
	_save_checkpoint("contact-interrupted")
	await _capture("controlled-contact-960-large")
	await _resume_fixture()
	_check(game.verification.state.phase == "ready_contact" and "上次接触对照中断" in game.hint.text and not game.investigation.facts.has("perception_verified"), "接触中断恢复先分离并明确待重做，不自动补成完成")
	await _talk_liaison()
	await _choose("同意受控")
	await _room_at(Vector2(176, 80.22))
	_key(KEY_E)
	await _frames(3)
	await _room_at(Vector2(158, 80.22))
	_key(KEY_E)
	await _frames(3)
	_check(game.verification.state.phase == "separated" and not game.investigation.facts.has("perception_verified"), "再次亲手接触并E分离后，仍须当面核对双方观察")
	await _capture("paper-separated-960-large")
	await _talk_liaison()
	await _choose("核对并记录")
	_check(game.investigation.facts.has("perception_verified") and game.verification.state.phase == "complete", "当事人核对后才记录初次证据")
	var verified_text: String = game.investigation.facts.perception_verified
	game._verification_action("record")
	_check(game.investigation.facts.perception_verified == verified_text, "重复完成操作幂等，不覆盖已核正文")
	_check("未声称看见我所见的冷影" in game.investigation.facts.perception_verified and "尚未加入组织" in game.investigation.facts.perception_verified, "她只见纸动，不替主角直接看影或自动入会")
	_key(KEY_ESCAPE)
	await _frames(3)
	_save_checkpoint("verification-complete")
	_check_history()
	_test_storage()
	await _capture("verification-complete-960-large")
	await _room_at(game.prologue.POINTS.leave)
	_key(KEY_E)
	await _frames(4)
	_check(not game.prologue.active and not game.verification.active() and game.region == original.region and player.position.x >= 3000.0, "从真实门口暂返东岸，外部返回坐标未被房内负坐标覆盖")
	_check_history()
	var complete: Dictionary = game._snapshot()
	for disposition: String in ["published", "research", "sealed"]:
		var changed: Dictionary = complete.duplicate(true)
		changed.station.disposition = disposition
		game._apply_state(changed)
		_check(game.investigation.to_data() == complete.investigation and game.verification.state.phase == "complete", "设备安排不撤销核验与历史：" + disposition)
	_check(game.store.write_progress(complete), "替代方案检查后回存完整合法进度")
	# A fresh no-opening process state must never inherit the old script's contact=true draw state.
	var legacy: Dictionary = complete.duplicate(true)
	legacy.erase("opening")
	legacy.verification.active = true
	_check(game.store.write_progress(legacy), "无序章旧身份也可保存本次核验，不补旧觉醒")
	await _resume_fixture()
	_check(not game.opening_enabled and not game._snapshot().has("opening") and game.prologue.contact and game.verification.paper_rect().get_center().distance_to(game.prologue.ITEMS.paper.point) < 0.01, "新实例无序章默认contact不污染新现场分离，不生成过去觉醒史")
	_check_history(false)
	await _finish("First verification journey")

func _choose(prefix: String) -> void:
	var button := _activity_button(prefix)
	_check(button != null and not button.disabled, "实际选择：" + prefix)
	game.dialogue.topic_scroll.ensure_control_visible(button)
	await _frames(2)
	_click_button(button)
	await _frames(20)
	_check(not game.verification_transition, "短转场后实际恢复输入")
	_check_saved(prefix)

func _test_json_roundtrip() -> void:
	var data: Dictionary = original.duplicate(true)
	data.verification = Verification.DEFAULTS.duplicate(true)
	var decoded: Dictionary = JSON.parse_string(JSON.stringify(data))
	_check(decoded.verification.first_side is float and decoded.verification.side is float and decoded.verification.selected is float, "真实JSON读回数字枚举为浮点类型")
	_check(game.store.valid_data(data) and game.store.valid_data(decoded), "未到场默认状态经JSON往返仍合法，不在临时档校验处丢进度")

func _check_saved(label: String) -> void:
	_check(game.session_ready and game.store.error.is_empty() and game.save_label.text == "进度已自动保存", "正常过渡自动保存未报错：" + label)
	var saved: Dictionary = game.store.load_progress()
	var expected: Dictionary = JSON.parse_string(JSON.stringify(game._snapshot()))
	_check(saved.status == "valid" and saved.data.get("verification") == expected.verification and saved.data.investigation == expected.investigation, "自动落盘可读且含本次局部状态与完整正文：" + label)
	_check(game._save_progress(), "正常阶段显式保存返回成功：" + label)
	_check(game.store.load_progress().data == expected, "实际主档完整读回与快照一致：" + label)

func _room_at(point: Vector2) -> void:
	var origin: Vector2 = game.prologue.position
	var local: Vector2 = player.position - origin
	if local.y < Verification.ROOM_ACTOR.y and absf(local.x - Verification.ROOM_ACTOR.x) < 26.0:
		_check(await _walk_to(origin + Vector2(300, local.y)), "从来人背后沿右侧绕出，保留人物实体")
	await _walk_route([Vector2(player.position.x, 162), origin + Vector2(point.x, 162), origin + point], "沿原工作间连续通道近身操作")

func _talk_liaison() -> void:
	await _room_at(Verification.ROOM_ACTOR + Vector2(0, 40))
	_check(game._interaction_target().get("id") == "liaison", "对话确实指向房内本人")
	_key(KEY_E)
	await _frames(3)
	_check(game.dialogue.visible and game.activity_id == "liaison", "近身E打开许澄独立对话")

func _observe(index: int) -> void:
	await _room_at(Vector2(Verification.SLOTS[index].x, 80.22))
	_check(game._interaction_target().get("id") == "sleeve_%d" % index, "目标贴近实际封套而非NPC或地面")
	_key(KEY_E)
	await _frames(3)
	_check(game.verification.focus_slot == index, "E只进入该物观察，不自动指认")
	_check_saved("遮蔽观察%d" % index)

func _round(wrong: bool, mouse: bool) -> void:
	var labels: Array[String] = []
	for index: int in 2:
		await _observe(index)
		labels.append(game._interaction_target().label)
		await _capture(("wrong" if wrong else "round-%d" % game.verification.state.rounds) + "-observe-%d" % index)
	_check(labels[0] == labels[1] and game.verification.state.observed == 3, "两件同外观同提示，只有主动近身观察显示残痕")
	var selected: int = (1 - int(game.verification.state.side)) if wrong else int(game.verification.state.side)
	await _observe(selected)
	if mouse:
		_mouse(MOUSE_BUTTON_LEFT, game.prologue.position + game.verification.sleeve_rect(selected).get_center())
	else:
		_key(KEY_ENTER)
	await _frames(3)
	_check(game.verification.state.selected == selected and game.verification.state.phase != "blind", "物件处确认后才提交并揭示")
	await _capture("reveal-%d-%s" % [game.verification.state.rounds, "mouse" if mouse else "keyboard"])

func _test_assets() -> void:
	_check(Regions.XU_CHENG.get_size() == Vector2(1774, 887) and Verification.SLEEVE.get_size() == Vector2(1254, 1254), "导入真实图幅，不按提示词尺寸裁切")
	for index: int in 4:
		var rect: Rect2 = Regions.XU_CHENG_REGIONS[index]
		_check(Rect2(Vector2.ZERO, Regions.XU_CHENG.get_size()).encloses(rect) and absf(rect.size.y * 66.0 / 770.0 - 66.0) < 0.6, "四向UV与统一可见66比例：%d" % index)
	var sleeve: Rect2 = game.verification.sleeve_rect(0)
	_check(absf(sleeve.size.x - 36.18) < 0.02 and absf(sleeve.size.y - 16.024) < 0.02 and sleeve.get_center().distance_to(Verification.SLOTS[0]) < 0.1, "带透明安全边UV等比绘制，前唇不作脚部实体")
	_check(game.prologue.ITEMS.tray.width == 28.0 and game.prologue.ITEMS.paper.width == 16.0 and game.prologue.ITEMS.hand.width == 10.0 and game.prologue.TABLE.size.is_equal_approx(Vector2(181, 30.12)), "不缩旧盘、不放人物或改家具适配新图")

func _test_arrival_gate() -> void:
	for disposition: String in ["unresolved", "published", "research", "sealed"]:
		var unnotified: Dictionary = original.duplicate(true)
		unnotified.investigation.facts.erase("meeting_notified")
		unnotified.station.disposition = disposition
		game._apply_state(unnotified)
		game.verification.arrive()
		game._receive_liaison()
		_check(not game.verification.state.arrived and not game.verification.actor.visible and not game.investigation.facts.has("liaison_met"), "三方案/提前到岸均不能跳过回送：" + disposition)
	game._apply_state(original)

func _check_history(opening: bool = true) -> void:
	var current: Dictionary = game._snapshot()
	for id: String in original.investigation.facts:
		_check(current.investigation.facts.get(id) == original.investigation.facts[id], "原调查正文不被新结论覆盖：" + id)
	for key: String in ["passages", "condition_counts", "returns_seen", "total_passages"]:
		_check(JSON.parse_string(JSON.stringify(current.investigation[key])) == original.investigation[key], "保留旧调查字段：" + key)
	for key: String in ["district", "reservoir", "station", "entrance_mode", "current_exit", "markers"]:
		_check(JSON.parse_string(JSON.stringify(current[key])) == original[key], "装置与地方承诺保留：" + key)
	if opening:
		_check(current.opening == original.opening, "序章觉醒/凭条/口信/离开历史未重写")

func _test_storage() -> void:
	_check(game._save_progress(), "存储信任边界测试前有效档可写")
	var before: String = FileAccess.get_file_as_string(fixture_path)
	var backup: String = FileAccess.get_file_as_string(fixture_path + ".bak")
	var valid: Dictionary = game._snapshot()
	var invalid_states: Array[Dictionary] = []
	for entry: Array in [["phase", "unknown"], ["phase", "blind"], ["rounds", 0.5], ["rounds", INF], ["observed", 8], ["reported", "true"], ["documents", false], ["selected", -1], ["first_side", 0.5], ["side", 0.5], ["selected", 0.5], ["first_side", -2], ["side", 2], ["selected", "1"], ["side", int(valid.verification.first_side)], ["player", {"x": NAN, "y": 200}], ["player", {"x": -1200, "y": 200}]]:
		var invalid: Dictionary = valid.duplicate(true)
		invalid.verification[entry[0]] = entry[1]
		invalid_states.append(invalid)
	for fact: String in ["object_provenance", "perception_verified", "liaison_met", "meeting_notified"]:
		var invalid: Dictionary = valid.duplicate(true)
		invalid.investigation.facts.erase(fact)
		invalid_states.append(invalid)
	var missing: Dictionary = valid.duplicate(true)
	missing.erase("verification")
	invalid_states.append(missing)
	var empty: Dictionary = valid.duplicate(true)
	empty.investigation.facts.perception_verified = " "
	invalid_states.append(empty)
	var wrong_region: Dictionary = valid.duplicate(true)
	wrong_region.region = "district"
	wrong_region.player = {"x": 480, "y": 1050, "flashlight": true}
	invalid_states.append(wrong_region)
	var abandoned_contact: Dictionary = valid.duplicate(true)
	abandoned_contact.verification.active = false
	abandoned_contact.verification.phase = "touching"
	abandoned_contact.investigation.facts.erase("perception_verified")
	invalid_states.append(abandoned_contact)
	for invalid: Dictionary in invalid_states:
		_check(not game.store.write_progress(invalid), "拒绝矛盾核验/孤立完成/坏类型/非有限坐标覆盖")
	_check(FileAccess.get_file_as_string(fixture_path) == before and FileAccess.get_file_as_string(fixture_path + ".bak") == backup, "所有非法尝试均未覆盖有效主档与备份")
	var full: Dictionary = valid.duplicate(true)
	var ordinary := 0
	for id: String in full.investigation.facts:
		ordinary += int(id not in game.InvestigationLog.MAINLINE_FACTS + game.InvestigationLog.MATERIAL_FACTS + [game.InvestigationLog.COURTYARD_GATE_FACT])
	for index in range(ordinary, 128):
		full.investigation.facts["qa_old_body_%d" % index] = "既有调查正文%d" % index
	_check(game.store.valid_data(full), "新永久事实留独立容量，128条普通正文不挤占")
	full.investigation.facts.qa_overflow = "超过原容量"
	_check(not game.store.valid_data(full), "普通调查仍保持128条边界")
	_check(game._save_progress(), "边界拒绝后仍能正常保存有效进度")

func _finish(label: String) -> void:
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	await process_frame
	print("%s: %d checks, %d failures; evidence: %s" % [label, checks, failures, evidence_path])
	quit(1 if failures > 0 else 0)
