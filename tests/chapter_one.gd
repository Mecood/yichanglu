extends "res://tests/experience_polish.gd"

const Chapter := preload("res://scripts/chapter_one.gd")
var chapter_start: Dictionary
var _stopping: bool = false
var _tracking_escort: bool = false
var _escort_samples: int = 0
var _escort_min_distance: float = INF

func _check(condition: bool, label: String) -> void:
	if _stopping:
		return
	if condition:
		super._check(condition, label)
		return
	checks += 1
	failures += 1
	_stopping = true
	print("Chapter stopped: " + label + "; player=" + str(player.position if player != null else Vector2.ZERO))
	push_error(label)
	call_deferred("_quit_failed")

func _quit_failed() -> void:
	for action: String in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(action)
	quit(1)

func _frames(count: int) -> void:
	for index in count:
		if _stopping:
			await process_frame
			return
		await physics_frame
		if _tracking_escort:
			var point: Vector2 = game.reservoir.resident_body.global_position
			_escort_samples += 1
			_escort_min_distance = minf(_escort_min_distance, point.distance_to(player.position))
			if not game.reservoir.walkable_position(point) or game.world.prop_blocks_position(point) or point.distance_to(game.verification.actor.global_position) < 24.0 or _escort_min_distance < 24.9:
				_check(false, "实际接应逐帧不能穿墙、物件或人物；keeper=" + str(point) + "; player=" + str(player.position))
				return

func _key(code: Key) -> void:
	if not _stopping:
		super._key(code)

func _click_button(button: Button) -> void:
	if not _stopping:
		super._click_button(button)

func _walk_route(points: Array[Vector2], label: String) -> void:
	for point: Vector2 in points:
		if _stopping or not _require(await _walk_to(point), label + " " + str(point)):
			return

func _journey_timeout() -> float:
	return 900.0

func _capture(name: String) -> void:
	if _stopping:
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(evidence_path))
	await super._capture(name)

func _run() -> void:
	var source: String = ""
	var quiet: bool = false
	var escort: bool = false
	var cage: bool = false
	var workroom: bool = false
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--checkpoint-file="):
			source = argument.trim_prefix("--checkpoint-file=")
		quiet = quiet or argument == "--quiet-check"
		escort = escort or argument == "--escort-check"
		cage = cage or argument == "--cage-check"
		workroom = workroom or argument == "--workroom-check"
	if source.is_empty():
		await super._run()
		return
	root.size = Vector2i(1280, 800)
	create_timer(420.0).timeout.connect(func() -> void:
		push_error("第一章定向接续超时")
		quit(1)
	)
	await _load_qa(source)
	if workroom:
		if not _require(game.chapter.has_fact("custody_local") and not game.chapter.has_fact("custody_origin") and not game.verification.active(), "原字节实际检查点在地方保管后、同行进房前"):
			return
		chapter_start = JSON.parse_string(JSON.stringify(game._snapshot()))
		await _custody_and_close()
	elif cage:
		await _cage_route()
	elif escort:
		await _escort_route()
	elif quiet:
		await _quiet_route()
	else:
		await _chapter_journey()
	if _stopping:
		return
	await super._finish("Chapter one directed")

func _finish(label: String) -> void:
	if _stopping:
		return
	if label == "Mainline release":
		await _chapter_journey()
		await super._finish("Chapter one full newgame")
	else:
		await super._finish(label)

func _chapter_choose(prefix: String) -> void:
	if _stopping:
		return
	var button: Button = _activity_button(prefix)
	if not _require(button != null and not button.disabled, "真实可用的新主线行动：" + prefix):
		return
	var scroll: Node = button.get_parent()
	while scroll != null and not scroll is ScrollContainer:
		scroll = scroll.get_parent()
	if scroll is ScrollContainer:
		scroll.ensure_control_visible(button)
	await _frames(3)
	var visible: bool = root.get_visible_rect().grow(1.0).encloses(button.get_global_rect())
	if scroll is ScrollContainer:
		visible = visible and scroll.get_global_rect().grow(1.0).encloses(button.get_global_rect())
	if not _require(visible, "行动在当前实际窗口与滚动区内完整可见：" + prefix):
		return
	await _capture("before-closure-" + prefix)
	_click_button(button)
	await _frames(4)
	# The real menu's fade runs on a timer, not a fixed number of physics frames.
	for index: int in 120:
		if not game.verification_transition or _stopping:
			break
		await _frames(1)
	if not _require(not game.verification_transition and not player.movement_locked, "实际菜单转场结束后才继续输入：" + prefix):
		return
	_check_saved(prefix)

func _room_at(point: Vector2) -> void:
	if not _require(game.verification.active() and game.prologue.active and not game.verification_transition and not player.movement_locked and game.prologue.walkable(player.position - game.prologue.position), "房内路线只接受已完成转场的实际室内坐标；player=" + str(player.position)):
		return
	await super._room_at(point)

func _require(condition: bool, label: String) -> bool:
	_check(condition, label)
	return condition

func _chapter_talk(role: String) -> void:
	var actor: Node2D = {"keeper": game.reservoir.resident_body, "liaison": game.verification.actor, "shen": game.station.resident_body}[role]
	var point: Vector2 = actor.global_position + Vector2(0, 40)
	if game._interaction_target().get("id") != role:
		if player.position.y < actor.global_position.y and absf(player.position.x - actor.global_position.x) < 30.0:
			if not _require(await _walk_to(Vector2(actor.global_position.x + 110, player.position.y)), "从本人身侧绕行：" + role):
				return
		await _walk_route([Vector2(player.position.x, maxf(player.position.y, actor.global_position.y + 110)), actor.global_position + Vector2(0, 110), point], "沿人物南侧连续通道接近：" + role)
	if not _require(game._interaction_target().get("id") == role, "E目标是实际人物：" + role):
		return
	_key(KEY_E)
	await _frames(3)
	_check(game.dialogue.visible and game.activity_id == role, "本人对话实际打开：" + role)

func _chapter_prop(id: String) -> void:
	await _interact_at(game.reservoir.ORIGIN + (game.reservoir.service.POINTS[id] if id == "reservoir_service_route" else game.reservoir.POINTS[id]), true)
	_check(game.activity_panel.visible and game.activity_id == ("chapter_splitter" if id == "reservoir_service_route" else "chapter_pump"), "原设施E打开对应核件页")

func _chapter_journey() -> void:
	if not _require(game.verification.state.phase == "complete" and not game.chapter.started(), "从真实首次核验完成接续，不补新事实"):
		return
	chapter_start = JSON.parse_string(JSON.stringify(game._snapshot()))
	_test_early_gates()
	if game.verification.active():
		await _talk_liaison()
	else:
		await _chapter_talk("liaison")
	await _chapter_choose("出示首次核验")
	_check(game.document_fact_id == "remainder_trace" and not game.chapter.has_fact("remainder_tags"), "独立留底只给核件去向，不遥读束签")
	await _capture("independent-custody-stub")
	await _close_document()
	if game.verification.active():
		await _room_at(game.prologue.POINTS.leave)
		_key(KEY_E)
		await _frames(3)
	# The existing east-bank lane goes around the cage, not through an experimental gate.
	await _walk_route([Vector2(5075, 1240), Vector2(5000, 1240), Vector2(5000, 1360)], "沿柜外路到分线器")
	await _chapter_prop("reservoir_service_route")
	var route: String = game.reservoir.service.receiver_target
	await _chapter_choose("核对柜内")
	_check(game.chapter.has_fact("remainder_tags") and game.reservoir.service.receiver_target == route and not game.chapter.has_fact("release_instruction"), "实际核束签不自动切接线或读取别处放行件")
	await _capture("installed-parts-tags")
	await _close_document()
	# Keep west of Zhou's existing post; x=5000 crosses his body at (5010,1150).
	await _walk_route([Vector2(5000, 1360), Vector2(4950, 1360), Vector2(4950, 620), Vector2(5000, 620)], "柜外普通通道到泵房原纸夹")
	await _chapter_prop("reservoir_archive")
	await _chapter_choose("核本班放行")
	_check(game.document_fact_id == "release_instruction" and not game.chapter.has_fact("release_testimony"), "原收件先于放行，尚须本人核原签")
	await _capture("release-order-and-receipt")
	await _close_document()
	await _walk_route([Vector2(4800, 620), Vector2(4800, 210), Vector2(3760, 210), Vector2(3760, 1100)], "带双重依据沿长堤返程")
	await _interact_at(Vector2(3450, 1200))
	await _walk_route([Vector2(560, 1050)], "普通通道到出发牌")
	await _interact_at(game.world.ACTIVITIES.expedition)
	_click_button(_activity_button("前往山顶"))
	await _frames(4)
	await _walk_route([Vector2(6650, 250), Vector2(7400, 250), Vector2(7400, 800), Vector2(7680, 800)], "普通栈道找沈砚核原签")
	await _chapter_talk("shen")
	await _chapter_choose("出示柜内束签")
	_check(game.document_fact_id == "release_testimony" and not game.chapter.has_fact("local_stop"), "沈砚签自己漏项，不替地方同意或拒拆")
	await _capture("shen-original-receipt")
	await _close_document()
	await _station_to_base()
	await _base_to_keeper()
	await _chapter_choose("出示双重原签")
	_check(game.chapter.has_fact("local_stop") and not game.chapter.has_fact("joint_review"), "地方先作自己的拒拆决定，许澄尚未知新原签")
	await _close_document()
	await _chapter_talk("liaison")
	await _chapter_choose("出示原签回执")
	_check(game.document_fact_id == "joint_review" and not game.chapter.has_fact("site_mandate"), "实际呈件后组织才承认漏查，不直接改设备或发邀请")
	await _capture("organization-review-failure")
	await _close_document()
	_save_checkpoint("before-plan")
	await _chapter_talk("keeper")
	await _chapter_choose("先消音等旧")
	var signed_plan: String = game.investigation.facts.site_mandate
	await _close_document()
	await _chapter_talk("keeper")
	await _chapter_choose("改走外侧路")
	_check(game.chapter.state.plan == "bank" and game.investigation.facts.site_mandate == signed_plan, "可改变当前行动，不篡改先前签认正文")
	_key(KEY_ESCAPE)
	await _frames(3)
	await _walk_route([Vector2(5000, 1240), Vector2(5000, 1360)], "按外侧方案到原柜亲手停拆")
	await _chapter_prop("reservoir_service_route")
	await _chapter_choose("逐项核件")
	_check(game.chapter.has_fact("transfer_stopped") and not game.chapter.has_fact("people_safe") and int(game.chapter.state.escort_step) == 0, "停拆不自动撤人")
	var before: Vector2 = game.reservoir.resident_body.global_position
	await _frames(30)
	_check(game.reservoir.resident_body.global_position.distance_to(before) < 0.1, "纸本阅读暂停时当事人不私下移动")
	await _capture("dispatch-stopped-person-still-present")
	await _close_document()
	_save_checkpoint("before-escort")
	if not _require(await _lead_keeper(), "接应完整执行后才请求南侧确认"):
		return
	await _chapter_talk("keeper")
	await _chapter_choose("在南侧当面")
	_check(game.chapter.has_fact("people_safe") and not game.chapter.has_fact("custody_local"), "真实带人走完并当面确认，尚未代签后续保管")
	await _close_document()
	await _chapter_talk("keeper")
	await _chapter_choose("确认余件原位")
	await _capture("local-custody-and-veto")
	await _close_document()
	await _walk_route([Vector2(5000, 1490), Vector2(5000, 1240)], "带地方安排回许澄本人处")
	await _custody_and_close()

func _custody_and_close() -> void:
	await _chapter_talk("liaison")
	_save_checkpoint("custody-local")
	var departure: Vector2 = player.position
	await _chapter_choose("同去原清点")
	if not _require(game.verification.active() and game.prologue.active and not paused and player.position.distance_to(game.prologue.position + game.prologue.START_POSITION) < 1.0 and game.verification.actor.global_position.distance_to(game.prologue.position + Verification.ROOM_ACTOR) < 1.0, "真实同行菜单把双方带回原清点间入口，非水库坐标继续寻路"):
		return
	var entered: Dictionary = game.store.load_progress().data
	_check(game.region == "reservoir" and Vector2(entered.player.x, entered.player.y).distance_to(departure) < 1.0 and (game.prologue.position + Vector2(entered.verification.player.x, entered.verification.player.y) * game.prologue.ROOM_SCALE).distance_to(player.position) < 0.01, "室外返回点与房内局部存档坐标分离，真实落盘可还原所在位置")
	print("WORKROOM_ENTER player=%s origin=%s return=%s saved_local=%s" % [player.position, game.prologue.position, departure, entered.verification.player])
	_check(not game.chapter.has_fact("custody_origin"), "同行到场不代替原台核物")
	await _capture("workroom-return-arrived")
	await _room_at(Vector2(140, 80.22))
	if not _require(game._interaction_target().get("id") == "plate", "保管核对仍在原台边原盘目标"):
		return
	_key(KEY_E)
	await _frames(3)
	_check(game.document_fact_id == "custody_origin" and game.verification.state.phase == "complete" and not game.chapter.has_fact("responsibility_received"), "亲近原物核分离保管，不搬原盘、不远程替周弥收件")
	_check_saved("原台边两地保管核对")
	_save_checkpoint("custody-origin")
	await _capture("original-workband-custody")
	await _close_document()
	await _room_at(game.prologue.POINTS.leave)
	_key(KEY_E)
	await _frames(3)
	if not _require(not game.verification.active() and not game.prologue.active and game.region == "reservoir" and player.position.distance_to(game.reservoir.resident_body.global_position) < 150.0 and game.verification.actor.global_position.distance_to(game.reservoir.resident_body.global_position) < 100.0, "同程回南侧当面交接，不多跑一次无新信息的往返"):
		return
	_check_saved("实际离开原台返回南侧")
	print("WORKROOM_LEAVE player=%s keeper=%s liaison=%s" % [player.position, game.reservoir.resident_body.global_position, game.verification.actor.global_position])
	await _chapter_talk("keeper")
	await _chapter_choose("交回原清点间")
	_check(game.chapter.has_fact("responsibility_received") and not game.chapter.has_fact("cooperation_offer"), "人工接收责任安排不自动邀请")
	await _close_document()
	await _chapter_talk("liaison")
	await _chapter_choose("出示两地责任")
	_check(not game.chapter.has_fact("chapter_one_closed"), "出示邀请仍可暂缓，不自动加入")
	await _capture("limited-cooperation-offer")
	await _close_document()
	_save_checkpoint("offer-unanswered")
	await _chapter_talk("liaison")
	root.size = Vector2i(960, 600)
	game._set_preference(true, "large_text")
	await _frames(4)
	await _chapter_choose("接受有中止权")
	_check(game.document_fact_id == "chapter_one_closed" and int(game.chapter.state.escort_step) == 4, "玩家明确接受有限合作，第一章才收束")
	await _capture("chapter-one-closed-960-large")
	await _close_document()
	_check_chapter_history()
	_test_chapter_storage()
	_check_saved("第一章完成")
	_save_checkpoint("chapter-one-closed")
	print("CHAPTER_CHECKPOINT=" + ProjectSettings.globalize_path(fixture_path.get_basename() + "-chapter-one-closed.json"))

func _lead_keeper() -> bool:
	if not _require(game.chapter.has_fact("transfer_stopped") and not game.chapter.has_fact("people_safe") and not paused, "停拆后在现场实际接应，不代写安全事实"):
		return false
	_tracking_escort = true
	_escort_samples = 0
	_escort_min_distance = INF
	# Lead by a body length; standing on the waypoint would obstruct the person following.
	if int(game.chapter.state.escort_step) == 0:
		var person: Vector2 = game.reservoir.resident_body.global_position
		await _walk_route([Vector2(person.x + 110, player.position.y), person + Vector2(110, 110)], "先从在场周弥身侧接应，兼容原检修笼岗位")
	for index: int in range(int(game.chapter.state.escort_step), Chapter.ESCORT.size()):
		var point: Vector2 = game.reservoir.ORIGIN + Chapter.ESCORT[index]
		var lead_x: float = -42.0 if index == 0 and game.chapter.state.escort_start == "cage" else 28.0
		var lead: Vector2 = point + Vector2(lead_x, 60)
		# Go south before crossing the follower's path; the cage post approaches from the east.
		var route: Array[Vector2] = [Vector2(player.position.x, point.y + 60)]
		if index < 2:
			route.append(Vector2(5150, point.y + 60))
		route.append(lead)
		await _walk_route(route, "沿东岸外侧接应第%d段" % index)
		if _stopping:
			return false
		for frame: int in 360:
			if int(game.chapter.state.escort_step) > index:
				break
			await _frames(1)
		if not _require(int(game.chapter.state.escort_step) == index + 1 and game.reservoir.resident_body.global_position.distance_to(point) < 65.0, "人实际经过安全转折点：%d" % index):
			return false
		print("ESCORT_REACHED step=%d player=%s keeper=%s target=%s" % [index + 1, player.position, game.reservoir.resident_body.global_position, point])
		_check(not game.chapter.has_fact("people_safe"), "走路不替代最后当面确认")
		if index == 1:
			_save_checkpoint("escort-midway")
			await _capture("escort-person-on-outer-lane")
			await _walk_route([Vector2(5290, point.y + 60)], "可离开接应范围暂缓")
			var waiting: Vector2 = game.reservoir.resident_body.global_position
			await _frames(30)
			_check(game.reservoir.resident_body.global_position.distance_to(waiting) < 0.1, "离远当事人在已到转折点等，不遥移至终点")
	await _capture("escort-south-stop")
	_tracking_escort = false
	print("ESCORT_TRACE frames=%d min_player_distance=%.3f" % [_escort_samples, _escort_min_distance])
	return _require(int(game.chapter.state.escort_step) == 4 and game.reservoir.resident_body.global_position.distance_to(game.reservoir.ORIGIN + Chapter.ESCORT.back()) <= 3.1, "本人实际到南侧终点，才返回交互流程")

func _escort_route() -> void:
	if not _require(await _lead_keeper(), "独立接应输入完整执行"):
		return
	await _chapter_talk("keeper")
	_check(game.reservoir.resident_body.can_interact(player.position, 70.0) and game.activity_id == "keeper" and game.dialogue.visible, "南侧本人在实际范围内且E打开本人")
	await _chapter_choose("在南侧当面")
	_check(game.chapter.has_fact("people_safe") and not game.chapter.has_fact("custody_local"), "独立实际接应并当面确认，不补后续交接")
	await _close_document()
	_check_saved("独立接应后实际保存读回")

func _cage_route() -> void:
	if not _require(game.chapter.has_fact("joint_review") and not game.chapter.has_fact("site_mandate") and not game.reservoir.service.latched, "检修笼专项从真实方案前样本接续"):
		return
	await _chapter_prop("reservoir_service_route")
	if game.reservoir.service.receiver_target == "bridge":
		await _chapter_choose("仍按原规则")
	else:
		_key(KEY_ESCAPE)
	if game.reservoir.silenced:
		await _interact_at(game.reservoir.ORIGIN + game.reservoir.POINTS.reservoir_muffle)
	await _walk_route([Vector2(4950, 1360), Vector2(4950, 1240), Vector2(4750, 1240)], "沿柜外路到原东岸钟")
	await _interact_at(game.reservoir.ORIGIN + game.reservoir.POINTS.reservoir_east)
	await _walk_route([Vector2(4750, 940), Vector2(5300, 940)], "沿原回声窗口实际进入检修笼")
	await _interact_at(game.reservoir.ORIGIN + game.reservoir.service.POINTS.reservoir_service_latch)
	_check(game.reservoir.service.latched and game.reservoir.resident_body.global_position.distance_to(game.reservoir.ORIGIN + Chapter.POSTS.cage) < 1.0, "亲手挂撑杆后周弥实际在检修笼外岗位")
	await _walk_route([Vector2(5200, 940), Vector2(5050, 940), Vector2(5050, 1260)], "从原笼门退出到南侧普通通道")
	await _chapter_talk("keeper")
	await _chapter_choose("保留当前声路")
	await _close_document()
	await _walk_route([Vector2(player.position.x, 1260), Vector2(5000, 1260), Vector2(5000, 1360)], "保留撑杆与接线，回原柜实际停拆")
	await _chapter_prop("reservoir_service_route")
	await _chapter_choose("逐项核件")
	await _close_document()
	_check(game.chapter.state.escort_start == "cage", "真实岗位写入撤离起点，不注入事实或落点")
	_save_checkpoint("cage-before-escort")
	await _escort_route()
	_check(game.reservoir.service.latched and game.reservoir.service.receiver_target == "service", "实际撤离保留自由操作的撑杆与接线状态")

func _quiet_route() -> void:
	if not _require(game.chapter.has_fact("joint_review") and not game.chapter.has_fact("site_mandate"), "安静路线从真实联合复核后检查点继续"):
		return
	await _chapter_talk("keeper")
	await _chapter_choose("先消音等旧")
	await _close_document()
	if game.reservoir.silenced:
		await _interact_at(game.reservoir.ORIGIN + game.reservoir.POINTS.reservoir_muffle)
	await _interact_at(game.reservoir.ORIGIN + game.reservoir.POINTS.reservoir_east)
	await _interact_at(game.reservoir.ORIGIN + game.reservoir.POINTS.reservoir_muffle)
	_check(game.reservoir.silenced, "亲手消音，不用事实标记代替实际闸态")
	await _walk_route([Vector2(4950, 1150), Vector2(4950, 1360)], "等待旧响应的同时到原柜")
	await _chapter_prop("reservoir_service_route")
	_check(game.reservoir.echo_remaining > 0.0 or game.reservoir.service.remaining > 0.0 or not game.reservoir.pulses.is_empty(), "实际制造的旧响应仍在传播或接收")
	_check(_activity_button("逐项核件") == null and not game.chapter.can_act("transfer_stopped"), "安静方案不把消音冒充追回旧信号")
	_key(KEY_ESCAPE)
	await _frames(460)
	_check(not game.chapter.has_fact("transfer_stopped"), "旧响应结束不会自动完成现场动作")
	await _chapter_prop("reservoir_service_route")
	await _chapter_choose("逐项核件")
	_check(game.chapter.has_fact("transfer_stopped") and not game.chapter.has_fact("people_safe"), "亲手现场停拆，仍须后续真实撤人")

func _test_early_gates() -> void:
	var before: Dictionary = game._snapshot()
	for id: String in Chapter.PRE:
		_check(game.chapter.act(id).is_empty(), "没有对应真实菜单/材料，直接调用不得推进：" + id)
	_check(game._snapshot().investigation == before.investigation and not game.chapter.started(), "拒绝入口绕过不添调查事实")
	_check(game.chapter.process_mode == Node.PROCESS_MODE_INHERIT and game.chapter.get_parent().process_mode == Node.PROCESS_MODE_PAUSABLE, "新现场行动继承世界暂停模式")

func _check_chapter_history() -> void:
	var current: Dictionary = JSON.parse_string(JSON.stringify(game._snapshot()))
	for id: String in chapter_start.investigation.facts:
		_check(current.investigation.facts.get(id) == chapter_start.investigation.facts[id], "原始正文精确保留：" + id)
	for key: String in ["district", "reservoir", "station", "entrance_mode", "current_exit", "markers"]:
		_check(current[key] == chapter_start[key], "原位方案不重置地区与工具：" + key)
	for key: String in chapter_start.verification:
		if key not in ["active", "player"]:
			_check(current.verification[key] == chapter_start.verification[key], "首次核验永久过程保留：" + key)
	_check(current.has("opening") == chapter_start.has("opening"), "无序章身份不补造旧觉醒")
	if chapter_start.has("opening"):
		_check(current.opening == chapter_start.opening, "原序章凭条/口信/觉醒历史不变")
	else:
		_check("更早的觉醒经过尚无亲历记录" in current.investigation.facts.chapter_one_closed, "旧身份结章只引用这次实际核验，不补觉醒来源")
	_check(game.player_has_spatial_meter == chapter_start.player_has_spatial_meter and game.district.archive_found == chapter_start.district.archive_found, "不强制制作工具或前往工厂")

func _test_chapter_storage() -> void:
	var data: Dictionary = game._snapshot()
	var decoded: Dictionary = JSON.parse_string(JSON.stringify(data))
	_check(game.store.valid_data(data) and game.store.valid_data(decoded), "章末真实JSON数字往返合法")
	var before: String = FileAccess.get_file_as_string(fixture_path)
	var backup: String = FileAccess.get_file_as_string(fixture_path + ".bak")
	var invalid: Array[Dictionary] = []
	for entry: Array in [["plan", ""], ["plan", "remote"], ["escort_start", ""], ["escort_start", "remote"], ["escort_step", -1], ["escort_step", 4.5], ["escort_step", 5], ["escort_step", INF], ["escort_step", 0], ["extra", "ignored"]]:
		var candidate: Dictionary = data.duplicate(true)
		candidate.chapter_one[entry[0]] = entry[1]
		invalid.append(candidate)
	for id: String in Chapter.PRE:
		for required: String in Chapter.PRE[id]:
			var candidate: Dictionary = data.duplicate(true)
			candidate.investigation.facts.erase(required)
			invalid.append(candidate)
	for candidate: Dictionary in invalid:
		_check(not game.store.write_progress(candidate), "矛盾新事实/撤人状态拒绝写入")
		_check(FileAccess.get_file_as_string(fixture_path) == before and FileAccess.get_file_as_string(fixture_path + ".bak") == backup, "拒绝矛盾状态保留有效主档与备份原字节")
	var full: Dictionary = data.duplicate(true)
	var reserved: int = int(full.investigation.facts.has(game.InvestigationLog.COURTYARD_GATE_FACT))
	for id: String in game.InvestigationLog.MATERIAL_FACTS + game.InvestigationLog.MAINLINE_FACTS + Chapter.PRE.keys():
		reserved += int(full.investigation.facts.has(id))
	var normal: int = full.investigation.facts.size() - reserved
	for index: int in range(normal, 128):
		full.investigation.facts["chapter_qa_%d" % index] = "隔离容量检查"
	_check(game.store.valid_data(full), "永久新事实不挤旧正文128条容量")
	full.investigation.facts.chapter_qa_overflow = "超额"
	_check(not game.store.valid_data(full), "普通事实容量仍严格128")
	_check(game._save_progress(), "拒绝坏档后仍可写有效章末档")
	_check_saved("拒绝损坏档后正常恢复写入")
