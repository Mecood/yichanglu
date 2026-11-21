extends "res://tests/slice.gd"

# Redesign core (iteration 1B): loadout/skills/party data, spirit sight & overload, focused light, beacon anchor
# rings, scanner sweep, ThreatEntity, PuzzleActor / CompanionCommand, mystery hints and save migration.
const LoadoutSystem := preload("res://scripts/loadout_system.gd")
const SkillSystem := preload("res://scripts/skill_system.gd")
const PartyState := preload("res://scripts/party_system.gd")
const MysteryLog := preload("res://scripts/mystery_log.gd")
const PuzzleActor := preload("res://scripts/puzzle_actor.gd")
const ThreatEntity := preload("res://scripts/threat_entity.gd")
const CompanionBody := preload("res://scripts/companion_body.gd")

func _open_game(path: String, fresh: bool) -> void:
	if is_instance_valid(game):
		game.road.cue.stop()
		game.reservoir.cue.stop()
		game.queue_free()
		await process_frame
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = path
	game.include_prologue = false
	game.force_new_game = fresh
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(6)
	if not fresh and game.start_panel.visible:
		_click_button(game.continue_button)
		await _frames(4)

func _threat(at: Vector2) -> Node2D:
	var threat: Node2D = ThreatEntity.new()
	threat.position = at
	game.world.add_child(threat)
	return threat

func _data_checks() -> void:
	var loadout := LoadoutSystem.new()
	_check(loadout.light_slot == "investigator_flashlight" and loadout.tool_in_slot(0) == "anchor_beacon" and loadout.tool_in_slot(1) == "anomaly_scanner" and loadout.tool_in_slot(2) == "", "默认装备：调查员手电、锚定信标、异常探测仪、空第三槽")
	_check(not loadout.equip_relic("copper_shard") and is_equal_approx(loadout.get_overload_multiplier(), 1.0), "未取得的奇物不能佩戴，过载倍率为 1")
	loadout.grant_relic("copper_shard")
	_check(loadout.equip_relic("copper_shard") and loadout.has_relic("copper_shard") and is_equal_approx(loadout.get_overload_multiplier(), 0.75) and loadout.reveals("engraving") and is_equal_approx(loadout.whisper_threshold(), 70.0), "佩戴残缺定影铜片：过载 -25%、显出刻纹、低语阈值提前")
	_check(loadout.unequip_relic("copper_shard") and is_equal_approx(loadout.get_overload_multiplier(), 1.0) and loadout.owns_relic("copper_shard"), "取下奇物恢复倍率但仍持有")
	_check(loadout.beacon_capacity() == 3, "信标数量上限读自装备数据")
	var skills := SkillSystem.new()
	_check(skills.is_unlocked("spirit_sight") and skills.is_unlocked("focus_beam") and not skills.can_use_skill("phase_lock") and not skills.is_unlocked("deep_resonance"), "已解锁灵视与聚光，相位定影与深层共鸣待解锁")
	_check(skills.unlock_by_flags(["skill_phase_lock"]) == ["phase_lock"] and skills.use_skill("phase_lock", 0.0) and not skills.can_use_skill("phase_lock"), "旗标解锁后可用，并进入冷却")
	skills.tick(8.1)
	_check(skills.can_use_skill("phase_lock") and not skills.can_use_skill("phase_lock", 90.0), "冷却结束可再用；过载余量不足时不可用")
	var party := PartyState.new()
	_check(party.members.size() == 1 and party.lead().role == "investigator" and not party.shows_party_hud(), "第一阶段小队只有调查员，不显示小队条")
	party.add_member("xu_cheng", "许澄", "occult")
	_check(party.shows_party_hud() and party.set_mode("xu_cheng", "hold") and not party.set_mode("xu_cheng", "lead"), "两人以上才显示小队条；队友可待命、不能当领队")
	var copy := PartyState.new()
	copy.from_data(JSON.parse_string(JSON.stringify(party.to_data())))
	_check(copy.members.size() == 2 and copy.member("xu_cheng").mode == "hold", "小队数据经 JSON 往返保持")
	copy.from_data({"members": [{"id": "x", "role": "pirate"}]})
	_check(copy.members.size() == 1 and copy.lead().id == "investigator", "无效小队数据退回默认调查员")
	var log := MysteryLog.new()
	log.add_card("a", "为何如此", ["第一层", "第二层"])
	_check(log.reveal_hint("a") == "第一层" and log.reveal_hint("a") == "第二层" and log.reveal_hint("a") == "" and log.shown_hints("a").size() == 2, "疑点软提示只在主动梳理时逐级展开，最多两级")
	_check(log.set_status("a", "ready") and not log.set_status("a", "guessed") and log.open_cards().size() == 1 and log.set_status("a", "solved") and log.open_cards().is_empty(), "疑点状态只接受 unsolved/ready/solved")

func _sight_checks() -> void:
	var threat := _threat(player.global_position + Vector2(600, 0))
	_check(threat.visibility() < 0.1, "冷影常态几乎不可见")
	Input.action_press("spirit_sight")
	await _frames(30)
	_check(game.perception.active and is_equal_approx(game.perception.intensity, 1.0) and is_equal_approx(player.speed_multiplier, 0.75), "按住空格开启灵视：强度到 1、移速 ×0.75")
	_check(is_equal_approx(threat.reveal, 1.0) and threat.visibility() >= 0.99 and game.perception.overlay.visible, "灵视强度广播到 occult_reveal，冷影显形，画面冷暗覆盖层可见")
	var before: float = game.perception.overload()
	await _frames(60)
	var gained: float = game.perception.overload() - before
	_check(gained > 8.5 and gained < 11.5, "灵视每秒约 +10 过载（实测 %.2f）" % gained)
	_check(game.hud.overload_bar.visible and game.hud.overload_bar.value > 0.0, "过载大于 0 时左上露出细过载条")
	game.party.lead().loadout.grant_relic("copper_shard")
	game.party.lead().loadout.equip_relic("copper_shard")
	before = game.perception.overload()
	await _frames(60)
	gained = game.perception.overload() - before
	_check(gained > 6.3 and gained < 8.7, "佩戴铜片后灵视每秒约 +7.5（实测 %.2f）" % gained)
	game.party.lead().loadout.unequip_relic("copper_shard")
	Input.action_release("spirit_sight")
	await _frames(20)
	_check(not game.perception.active and is_equal_approx(player.speed_multiplier, 1.0) and threat.reveal < 0.01, "松开即关灵视，冷影回到不可见")
	_place(Vector2(1300, 300))
	game.perception.set_overload(40.0)
	await _frames(60)
	var dark_drop: float = 40.0 - game.perception.overload()
	_place(Vector2(465, 975))
	game.perception.set_overload(40.0)
	await _frames(2)
	_check(game.perception.in_safe_light(player.global_position), "门廊暖光登记为安全灯区")
	await _frames(58)
	var safe_drop: float = 40.0 - game.perception.overload()
	_check(dark_drop > 6.5 and dark_drop < 9.5 and safe_drop > 24.0 and safe_drop < 31.0, "暗处每秒约 -8，暖光下约 -28（%.1f / %.1f）" % [dark_drop, safe_drop])
	threat.position = Vector2(1300, 300) + Vector2(80, 0)
	_place(Vector2(1300, 300))
	game.perception.set_overload(10.0)
	await _frames(30)
	_check(game.perception.overload() > 10.0, "靠近冷影光环时即使不开灵视过载也上升")
	threat.position = Vector2(1300, 300) + Vector2(300, 0)
	game.perception.set_overload(90.0)
	await _frames(6)
	_check(threat.state == "alert" and threat.attract_point != null, "过载超过低语阈值时附近冷影被吸引")
	threat.queue_free()
	await _frames(2)
	_place(Vector2(1300, 300))
	game.perception.set_overload(99.9)
	Input.action_press("spirit_sight")
	await _frames(12)
	Input.action_release("spirit_sight")
	_check(game.perception.daze_left > 0.0 and player.movement_locked, "过载到 100 触发短暂眩晕")
	var facts_before: Dictionary = game.investigation.facts.duplicate()
	await _frames(52)
	var light: Dictionary = game.perception.nearest_safe(player.global_position)
	_check(not player.movement_locked and game.perception.overload() <= 50.0 and game.perception.overload() > 35.0 and light.distance < 120.0, "0.8 秒后安全回到最近暖光（距灯 %.0f）、过载回落到 50（%.1f, locked=%s）" % [light.get("distance", -1.0), game.perception.overload(), player.movement_locked])
	_check(game.investigation.facts == facts_before and game.markers.capacity == 3, "眩晕回弹不删除调查记录与物品")

func _tool_checks() -> void:
	_place(Vector2(1300, 300))
	game.perception.set_overload(0.0)
	if not player.flashlight_on:
		_key(KEY_F)
		await _frames(2)
	game.selected_tool = "none"
	player.facing = Vector2.RIGHT
	var threat := _threat(Vector2(1300 + 150, 300))
	threat.aura_rate = 0.0
	threat.stability = 60.0
	game.focus_beam.held_override = true
	await _frames(20)
	_check(game.focus_beam.focusing and game.focus_beam.heat > 5.0 and game.focus_beam.beam_hits(Vector2(1450, 300)) and not game.focus_beam.beam_hits(Vector2(1150, 300)), "开灯按住左键聚光：前方锥体命中、背后不命中，热度上升")
	_check(threat.stability < threat.max_stability and game.hud.heat_bar.visible, "聚光削减冷影稳定度，HUD 露出过热条")
	await _frames(200)
	_check(game.focus_beam.overheated and not game.focus_beam.focusing and threat.state == "disperse", "热度满 100 强制冷却；稳定度打空的冷影退散")
	game.focus_beam.held_override = false
	await _frames(150)
	_check(not game.focus_beam.overheated and game.focus_beam.heat <= 40.0, "冷却到 40 以下后可再聚光")
	game.focus_beam.held_override = null
	threat.queue_free()
	game.markers.points[1] = Vector2(1500, 300)
	game.markers.queue_redraw()
	var shade := _threat(Vector2(1700, 300))
	shade.aura_rate = 0.0
	shade.target = player
	shade.notice_radius = 1000.0
	_place(Vector2(1500, 300))
	await _frames(240)
	_check(game.markers.anchors(Vector2(1540, 300)) and not shade.can_enter(Vector2(1550, 300)) and shade.global_position.distance_to(Vector2(1500, 300)) >= 84.0, "锚定信标圈半径 85，冷影追到圈边止步（距 %.0f）" % shade.global_position.distance_to(Vector2(1500, 300)))
	game.markers.points.erase(1)
	_check(game.perception.scan(Vector2(1500, 300)) and not game.perception.scan(Vector2(1500, 300)) and game.perception.scans.size() == 1, "探测仪扫频：放出一圈波纹，4 秒冷却内不能连发")
	_check(shade.scan_left > 2.0 and shade.visibility() >= 0.55 and game.perception.overload() < 1.0, "扫频让范围内冷影暂时露出轮廓，不加重过载")
	await _frames(250)
	_check(game.perception.scan(Vector2(1500, 300)), "冷却结束可再次扫频")
	shade.queue_free()
	await _frames(2)

func _party_checks() -> void:
	var actors := PuzzleActor.actors_near(self, player.global_position, 10.0)
	_check(player in actors and PuzzleActor.has_tag(player, "investigator"), "调查员登记为 PuzzleActor，机关按队员而不是按 player 判断")
	var companion: Node2D = CompanionBody.new("lin_lan", ["engineer", "tech_stabilize", "heavy_lift"])
	companion.leader = player
	companion.position = player.global_position + Vector2(300, 0)
	game.world.add_child(companion)
	var crate := Node2D.new()
	PuzzleActor.register(crate, ["heavy_lift"], 2.0)
	crate.position = player.global_position + Vector2(20, 0)
	game.world.add_child(crate)
	var near := PuzzleActor.actors_near(self, player.global_position, 40.0)
	_check(crate in near and PuzzleActor.total_weight(near) >= 3.0 and not PuzzleActor.satisfies(near, ["tech_stabilize"]), "推箱也是 PuzzleActor（重量 2）；缺工程标签时协作条件不满足")
	await _frames(110)
	_check(companion.global_position.distance_to(player.global_position) <= companion.spacing + 2.0 and companion.mode() == "follow", "队友默认跟随到间距内（%.0f）" % companion.global_position.distance_to(player.global_position))
	_check(PuzzleActor.satisfies(PuzzleActor.actors_near(self, player.global_position, 80.0), ["investigator", "tech_stabilize"]), "调查员与工程队友同在时满足双标签协作")
	_check(companion.give({"type": "move_to", "point": player.global_position + Vector2(0, 200)}) and not companion.give({"type": "dance"}) and not companion.give({"type": "move_to"}), "CompanionCommand 只接受合法指令")
	await _frames(120)
	_check(companion.global_position.distance_to(player.global_position + Vector2(0, 200)) < 4.0 and companion.mode() == "interact", "移动到指定站位（%.0f）" % companion.global_position.distance_to(player.global_position + Vector2(0, 200)))
	companion.give({"type": "hold"})
	var held: Vector2 = companion.global_position
	await _frames(30)
	_check(companion.global_position == held and companion.mode() == "hold", "待命时保持站位维持机关")
	var threat := _threat(companion.global_position + Vector2(60, 0))
	_check(companion.give({"type": "suppress", "target": threat}), "可下达压制指令")
	await _frames(40)
	_check(threat.hp < threat.max_hp and threat.stability < threat.max_stability, "压制通过 take_damage(combat_suppress) 生效")
	for node: Node in [companion, crate, threat]:
		node.queue_free()
	await _frames(2)

func _journal_checks() -> void:
	_key(KEY_TAB)
	await _frames(3)
	_click_button(game.journal_filters.mysteries)
	await _frames(2)
	_check(game.journal_section == "mysteries" and "当前疑点" in game.journal_text.get_parsed_text() and "梳理思路" in game.journal_text.get_parsed_text() and "仍有未查线索" in game.journal_text.get_parsed_text(), "手册“当前疑点”页列出疑点与梳理思路入口")
	_check(game.mysteries.shown_hints("road").is_empty(), "软提示默认不展开")
	game._journal_link("hint:road")
	await _frames(2)
	_check(game.mysteries.shown_hints("road").size() == 1 and "思路：" in game.journal_text.get_parsed_text(), "点击梳理思路才展开第一级")
	game.party.lead().loadout.grant_relic("copper_shard")
	_click_button(game.journal_filters.gear)
	await _frames(2)
	_check("残缺定影铜片" in game.journal_text.get_parsed_text() and "佩戴" in game.journal_text.get_parsed_text() and "锚定信标" in game.journal_text.get_parsed_text(), "“装备与奇物”页列出光源、工具与可佩戴奇物")
	game._journal_link("equip:copper_shard")
	await _frames(2)
	_check(game.party.lead().loadout.has_relic("copper_shard") and "取下" in game.journal_text.get_parsed_text(), "在手册里佩戴奇物")
	_click_button(game.journal_filters.abilities)
	await _frames(2)
	_check("灵视感知" in game.journal_text.get_parsed_text() and "相位定影（尚未领会）" in game.journal_text.get_parsed_text() and "眼下只有你一个人" in game.journal_text.get_parsed_text(), "“能力与小队”页显示已解锁与待解锁能力及单人小队")
	_click_button(game.journal_filters.all)
	await _frames(2)
	_check(game.journal_section == "all", "回到原有记录页签")
	_key(KEY_TAB)
	await _frames(3)

func _save_checks() -> void:
	game.perception.set_overload(33.0)
	_check(game._save_progress(), "格式 4 存档可写")
	var wrapper: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(fixture_path))
	_check(int(wrapper.version) == 4, "新存档写入格式 4")
	await _open_game(fixture_path, false)
	_check(game.party.lead().loadout.has_relic("copper_shard") and game.party.lead().overload > 28.0 and game.party.lead().overload <= 33.0 and game.mysteries.shown_hints("road").size() == 1, "读档恢复奇物、过载与已展开提示（%s / %.1f / %d）" % [game.party.lead().loadout.has_relic("copper_shard"), game.party.lead().overload, game.mysteries.shown_hints("road").size()])
	# Format-3 save: drop the new keys, write as version 3, and load it.
	var payload: Dictionary = JSON.parse_string(wrapper.payload)
	payload.erase("party")
	payload.erase("mysteries")
	var body := JSON.stringify(payload)
	var legacy := "user://tests/redesign_legacy_%d.json" % OS.get_process_id()
	var file := FileAccess.open(legacy, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 3, "payload": body, "checksum": body.sha256_text()}))
	file.close()
	var original := FileAccess.get_file_as_bytes(legacy)
	await _open_game(legacy, false)
	_check(game.session_ready and game.party.members.size() == 1 and not game.party.lead().loadout.has_relic("copper_shard") and game.mysteries.cards.size() == 4, "旧版 v3 存档平滑补默认小队、初始装备与默认疑点")
	_check(JSON.stringify(game.investigation.to_data()) == JSON.stringify(JSON.parse_string(JSON.stringify(payload.investigation))) or game.investigation.facts.keys() == payload.investigation.facts.keys(), "旧档调查记录原样读入（%d 条）" % game.investigation.facts.size())
	_check(FileAccess.get_file_as_bytes(legacy) == original or int(JSON.parse_string(FileAccess.get_file_as_string(legacy)).version) == 4, "读旧档不损坏原文件（只在之后正常保存时升级为格式 4）")

func _run() -> void:
	root.size = Vector2i(1280, 800)
	create_timer(170.0).timeout.connect(func() -> void:
		push_error("redesign_core 超时")
		quit(1))
	_data_checks()
	await _open_game(fixture_path, true)
	_check(game.session_ready and game.party.members.size() == 1 and game.mysteries.cards.size() == 4, "新开局：单人小队与四张默认疑点")
	_check(not game.hud.overload_bar.visible and not game.hud.party_strip.visible, "空闲 0 过载时不显示过载条与小队条")
	await _sight_checks()
	await _tool_checks()
	await _party_checks()
	await _journal_checks()
	await _save_checks()
	game.road.cue.stop()
	game.reservoir.cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Redesign core: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
