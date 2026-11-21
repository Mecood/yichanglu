extends "res://tests/chapter_one.gd"

var _restore_seen: bool = false
var _watch_restore: bool = false
var _restore_frames: int = 0
var _restore_point: Vector2
var _previous_keeper: Vector2
var _restored_step: int = 0

func _click_button(button: Button) -> void:
	var continuing: bool = is_instance_valid(game) and button == game.continue_button
	super._click_button(button)
	if not continuing or _stopping or not game.boot_result.data.investigation.facts.has("transfer_stopped"):
		return
	var saved: Dictionary = game.boot_result.data
	_restore_frames = 0
	_restored_step = int(saved.chapter_one.escort_step)
	_restore_point = game.reservoir.ORIGIN + (Chapter.POSTS[saved.chapter_one.escort_start] if _restored_step == 0 else Chapter.ESCORT[_restored_step - 1])
	_previous_keeper = game.reservoir.resident_body.global_position
	print("COLD_ESCORT_RESTORE saved=%s origin=%s expected=%s actual=%s player=%s paused=%s" % [saved.chapter_one, game.reservoir.ORIGIN, _restore_point, _previous_keeper, player.position, paused])
	# The real continue click applies the save synchronously; deferred unpause has not run.
	if not _require(paused and not game.session_ready and _previous_keeper.distance_to(_restore_point) < 0.01 and JSON.parse_string(JSON.stringify(game.chapter.to_data())) == saved.chapter_one, "继续按钮实际恢复已存安全折点和阶段，首个运行物理帧之前不越级遥送"):
		return
	_restore_seen = true
	_watch_restore = true

func _frames(count: int) -> void:
	for index: int in count:
		await super._frames(1)
		if _stopping:
			return
		if not _watch_restore:
			continue
		var point: Vector2 = game.reservoir.resident_body.global_position
		var target: Vector2 = _restore_point if _restored_step == Chapter.ESCORT.size() else game.reservoir.ORIGIN + Chapter.ESCORT[_restored_step]
		var max_move: float = minf(180.0, player.speed) / Engine.physics_ticks_per_second + 0.02
		_restore_frames += 1
		if not _require(point.distance_to(_previous_keeper) <= max_move and point.distance_to(Geometry2D.get_closest_point_to_segment(point, _restore_point, target)) < 0.02 and game.reservoir.walkable_position(point), "继续后逐物理帧只能沿当前撤离段按速度移动，不瞬移或偏离合法通道；previous=%s actual=%s target=%s" % [_previous_keeper, point, target]):
			return
		_previous_keeper = point

func _run() -> void:
	root.size = Vector2i(960, 600)
	var source: String = ""
	var expected: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--checkpoint-file="):
			source = argument.trim_prefix("--checkpoint-file=")
		if argument.begins_with("--checkpoint-state="):
			expected = argument.trim_prefix("--checkpoint-state=")
	if not _require(expected in ["before-plan", "before-escort", "start-post-boundary", "escort-midway", "custody-local", "custody-origin", "offer-unanswered", "chapter-one-closed", "prior-complete"], "独立继续使用明确阶段"):
		return
	create_timer(160.0).timeout.connect(func() -> void:
		push_error("第一章独立继续超时")
		quit(1)
	)
	await _load_qa(source)
	game._set_preference(true, "large_text")
	await _frames(3)
	_watch_restore = false
	_check(JSON.parse_string(JSON.stringify(game.investigation.to_data())) == original.investigation, "独立进程恢复全部正文/实验/通行历史")
	_check(game._snapshot().has("opening") == original.has("opening"), "独立继续不补旧序章身份")
	if expected == "prior-complete":
		_check(not game.chapter.started() and game.chapter.to_data() == Chapter.DEFAULTS and game.verification.state.phase == "complete", "0.52.1完成档不补余货/停拆/邀请")
		if game.verification.active():
			await _talk_liaison()
		else:
			await _chapter_talk("liaison")
		_check(_activity_button("出示首次核验") != null and _activity_button("接受有中止权") == null, "旧档从真实首个出示行动继续，不提前入会")
	else:
		_check(JSON.parse_string(JSON.stringify(game.chapter.to_data())) == original.chapter_one, "小状态与永久新事实同步恢复")
		var step: int = int(game.chapter.state.escort_step)
		if game.chapter.has_fact("transfer_stopped"):
			if not _require(_restore_seen and _restore_frames > 0 and step == _restored_step, "精确折点恢复已在继续时核实，随后正常运行帧不跳过已存撤离阶段"):
				return
			print("COLD_ESCORT_RESUMED frames=%d step=%d keeper=%s moved=%.3f player=%s" % [_restore_frames, step, game.reservoir.resident_body.global_position, game.reservoir.resident_body.global_position.distance_to(_restore_point), player.position])
			_check(not game.reservoir.resident_body.blocks_point(player.position), "冷启动保护人物与当事人实体不重叠")
		match expected:
			"custody-local":
				_check(game.chapter.has_fact("custody_local") and not game.chapter.has_fact("custody_origin") and not game.verification.active(), "地方保管后继续仍在东岸，不代替同行或原台核物")
				await _chapter_talk("liaison")
				_check(_activity_button("同去原清点") != null, "本人面前仍可实际同行回清点间")
			"custody-origin":
				_check(game.chapter.has_fact("custody_origin") and not game.chapter.has_fact("responsibility_received") and game.verification.active() and game.prologue.active, "原台已核后继续仍在房内，不代替周弥收件")
				var local: Vector2 = Vector2(original.verification.player.x, original.verification.player.y) * game.prologue.ROOM_SCALE
				_check(player.position.distance_to(game.prologue.position + local) < 0.01, "房内局部坐标只映射一次，室外安全点不混入室内")
				await _room_at(game.prologue.POINTS.leave)
				_key(KEY_E)
				await _frames(3)
				_check(not game.verification.active() and not game.prologue.active and player.position.distance_to(game.reservoir.resident_body.global_position) < 150.0 and not game.chapter.has_fact("responsibility_received"), "独立继续仍经实际门口E返回南侧，未自动交件")
			"before-plan":
				_check(game.chapter.has_fact("joint_review") and not game.chapter.has_fact("site_mandate"), "共同查验不代选现场方案")
				await _chapter_talk("keeper")
				_check(_activity_button("保留当前声路") != null and _activity_button("先消音等旧") != null, "两个实际行动选择仍可用")
			"before-escort":
				_check(step == 0 and not game.chapter.has_fact("people_safe"), "停拆读档不能代替撤人")
			"start-post-boundary":
				if not _require(step == 0 and not game.chapter.has_fact("people_safe"), "岗位边界从实际停拆后、撤离前进度开始"):
					return
				# Synthetic storage boundary only; never injected into the continuous input route.
				var candidate: Dictionary = game._snapshot().duplicate(true)
				candidate.reservoir.service.latched = not candidate.reservoir.service.latched
				game._apply_state(candidate)
				_check(game._save_progress(), "合成隔离边界：改变旧装置状态仍可保存")
				await _resume_fixture()
				_check(game.reservoir.service.latched != original.reservoir.service.latched and game.chapter.state.escort_start == original.chapter_one.escort_start, "旧装置自由重选不改已记录的撤离起始岗位")
				_check(game.reservoir.resident_body.global_position.distance_to(game.reservoir.ORIGIN + Chapter.POSTS[original.chapter_one.escort_start]) < 1.0 and game.investigation.to_data().facts == original.investigation.facts, "真实落盘冷恢复仍在原起点，全部旧正文和停拆事实不重写")
			"escort-midway":
				if not _require(step == 2 and not game.chapter.has_fact("people_safe"), "中途恢复仍只走完两段"):
					return
				if not _require(await _lead_keeper(), "中途实际接应输入完整执行"):
					return
				await _chapter_talk("keeper")
				await _chapter_choose("在南侧当面")
				_check(game.chapter.has_fact("people_safe") and not game.chapter.has_fact("custody_local"), "真实从中途接着走完并确认，不补后续保管")
			"offer-unanswered":
				_check(game.chapter.has_fact("cooperation_offer") and not game.chapter.has_fact("chapter_one_closed"), "暂缓邀请冷恢复仍未加入")
				await _chapter_talk("liaison")
				_check(_activity_button("接受有中止权") != null, "暂缓后本人面前仍可自主接受")
			"chapter-one-closed":
				_check(game.chapter.has_fact("chapter_one_closed") and step == 4, "完成继续恢复已接受合作和真实撤人历史")
				await _chapter_talk("liaison")
				_check(_activity_button("接受有中止权") == null and _activity_button("出示首次核验") == null and "地方意见" in _dialogue_text(), "已完成不重复邀请/核验，仍有地方决定权回应")
				var before: Dictionary = game.investigation.facts.duplicate()
				for id: String in Chapter.PRE:
					_check(game.chapter.act(id).is_empty(), "所有永久交接重复调用幂等：" + id)
				_check(game.investigation.facts == before, "幂等调用不重写旧正文")
	await _capture("chapter-cold-" + expected + "-960-large")
	if paused:
		_key(KEY_ESCAPE)
		await _frames(3)
	_check_saved("独立继续后实际操作")
	await super._finish("Chapter one cold " + expected)
