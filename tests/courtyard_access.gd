extends "res://tests/slice.gd"

const OUTPUT := "res://artifacts/courtyard-access-2026-11-15/"
const GATE_FACT := "courtyard_gate_opened"
var phase := "source_%d" % OS.get_process_id()

func _initialize() -> void:
	var arguments := OS.get_cmdline_user_args()
	if not arguments.is_empty():
		phase = arguments[0].validate_filename()
	if not OS.has_feature("qa_profile"):
		fixture_path = OUTPUT + "qa-saves/%s_%d_%d.json" % [phase, OS.get_process_id(), Time.get_ticks_usec()]
	super._initialize()

func _check(condition: bool, label: String) -> void:
	super._check(condition, label)
	if not condition:
		print("Courtyard stopped: %s; at %s" % [label, player.position if player != null else Vector2.ZERO])
		quit(1)

func _capture(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	game._frame_player()
	player.get_node("Camera2D").reset_smoothing()
	await process_frame
	RenderingServer.force_draw(false)
	var folder := OUTPUT + phase + "/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	_check(root.get_texture().get_image().save_png(folder + name + ".png") == OK, "实际运行图：" + name)

func _ordinary_route(points: Array[Vector2]) -> void:
	var history: Dictionary = game.investigation.to_data()
	var passages: int = game.road.completed_passages
	for point: Vector2 in points:
		_check(await _walk_to(point), "真实普通步行：%s" % point)
	for key: String in ["total_passages", "passages", "condition_counts", "returns_seen"]:
		_check(game.investigation.to_data()[key] == history[key], "普通步行不伪造异常记录：" + key)
	_check(game.road.completed_passages == passages, "普通步行未调用异常转场")

func _outside_to_gate() -> void:
	await _ordinary_route([Vector2(2120, 650), Vector2(2260, 650), Vector2(2380, 740), Vector2(2415, 900), Vector2(2415, 1060), Vector2(2340, 1120), Vector2(2260, 1150)])

func _gate_to_monitor() -> void:
	await _ordinary_route([Vector2(2260, 1150), Vector2(2340, 1120), Vector2(2415, 1060), Vector2(2415, 900), Vector2(2380, 740), Vector2(2260, 650), Vector2(2120, 650)])

func _inside_to_paper() -> void:
	await _ordinary_route([Vector2(2260, 1260), Vector2(2290, 1280), Vector2(2290, 1370), Vector2(2335, 1400), Vector2(2335, 1540), Vector2(2340, 1620), Vector2(2010, 1605)])

func _paper_to_gate() -> void:
	await _ordinary_route([Vector2(2340, 1620), Vector2(2335, 1540), Vector2(2335, 1400), Vector2(2290, 1370), Vector2(2290, 1280), Vector2(2260, 1260)])

func _run() -> void:
	create_timer(340.0).timeout.connect(func() -> void:
		push_error("旧院检修门回放超时")
		quit(1)
	)
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(5)
	_check(not game.world.courtyard_gate_open and not game.investigation.facts.has(GATE_FACT), "新调查内门未开，无补造行动")
	_check(not game.field_map.landmarks().has("旧建筑") and game.field_map.gates().size() == 1, "未亲历O时地图不命名旧院或检修门")
	_check(not game.player_has_spatial_meter and not game.meter_parts_collected, "首轮路线完全无工具")
	var atlas: Image = game.world.COURTYARD_GATE_TEXTURE.get_image()
	_check(atlas.get_size() == Vector2i(1536, 1024), "正式门使用实际导入图尺寸")
	for y: int in [450, 500, 550, 600, 650]:
		_check(atlas.get_pixel(1137, y).a == 0.0 and atlas.get_pixel(395, y).a > 0.9, "两态相同中轴：闭合木门、开放透明通路 %d" % y)

	for point: Vector2 in [Vector2(1060, 1050), Vector2(1060, 620), Vector2(2120, 620)]:
		_check(await _walk_to(point), "从据点沿原主路到M：%s" % point)
	await _outside_to_gate()
	game.message_remaining = 0.0
	await _frames(3)
	_check(game._interaction_target().id == "courtyard_gate" and "从里面插住" in game.hint.text, "院外诚实提示内插销")
	_key(KEY_E)
	await _frames(3)
	_check(not game.world.courtyard_gate_open and not game.investigation.facts.has("visited_O"), "外侧E不能隔墙开门或揭示旧院")
	Input.action_press("move_down")
	await _frames(35)
	Input.action_release("move_down")
	_check(player.position.y <= 1177.5 and not game.world.walkable_position(game.world.COURTYARD_GATE.get_center()), "闭门与原墙同样真实挡住院外步行")
	await _capture("outside-closed")
	await _gate_to_monitor()
	_check(await _walk_to(Vector2(2120, 620)), "返到M南侧")
	await _set_light(false)
	_check(await _walk_to(Vector2(2120, 500), true) and await _arrive_at("O"), "首次正确关灯即异常抵达O，无工具或文字门槛")
	var closed_o: Dictionary = game._snapshot()
	for point: Vector2 in [Vector2(1850, 1620), Vector2(2340, 1620), Vector2(2335, 1540), Vector2(2335, 1400), Vector2(2290, 1370), Vector2(2290, 1280), Vector2(2260, 1260)]:
		_check(await _walk_to(point), "从异常落点沿院内真实通道到门：%s" % point)
	game.message_remaining = 0.0
	await _frames(3)
	_check(game._interaction_target().label == "拉开内插销并固定门扇", "院内E明确是一次永久开启")
	await _set_light(true)
	await _frames(3)
	_check(game.world.props.courtyard_gate.find_children("*", "LightOccluder2D", true, false)[0].visible, "闭门保留真实手电遮挡")
	await _capture("inside-closed")
	var counts: Dictionary = game.investigation.condition_counts.duplicate()
	_key(KEY_E)
	await _frames(4)
	_check(game.world.courtyard_gate_open and game.investigation.facts.has(GATE_FACT), "无材料等待或钥匙，实际内侧E固定开门")
	_check(not game.old_record_found and not game.ending_returned and not game.district.shared_evidence, "先开门不补纸本、返程或交流")
	_check(game.district.resident_body.position == Vector2(820, 700), "未分享记录不强制换岗")
	_check(game.world.walkable_position(game.world.COURTYARD_GATE.get_center()) and game.world.props.courtyard_gate.collision_layer == 0, "真实墙隙与脚部碰撞同步开放")
	var occluder: Node = game.world.props.courtyard_gate.find_children("*", "LightOccluder2D", true, false)[0]
	_check(not occluder.visible, "开门取消门体手电遮挡，原侧墙仍遮挡")
	var facts_before: Dictionary = game.investigation.facts.duplicate()
	_key(KEY_E)
	await _frames(3)
	_check(game.investigation.facts == facts_before and game.investigation.condition_counts == counts, "重复检查不重复奖励或伪造异常对照")
	await _capture("inside-open")
	root.size = Vector2i(960, 600)
	game._set_preference(true, "large_text")
	await _frames(4)
	game.message_remaining = 0.0
	await _frames(3)
	_check("已固定开启" in game.hint.text, "小窗大字仍明确当前门态")
	await _capture("inside-open-small-large")
	await _resume_fixture()
	_check(game.world.courtyard_gate_open and game.world.props.courtyard_gate.collision_layer == 0, "保存继续保留开门实体")
	await _inside_to_paper()
	_key(KEY_E)
	await _frames(3)
	_check(game.old_record_found and not game.ending_returned, "先开门后取得纸本可继续")
	await _close_document()
	# Three real marks are left at the future post before sharing evidence.
	await _ordinary_route([Vector2(2180, 1565)])
	for point: Vector2 in [Vector2(2180, 1605), Vector2(2180, 1645), Vector2(2220, 1605)]:
		_mouse(MOUSE_BUTTON_LEFT, point)
		await _frames(3)
	_check(game.markers.points.size() == 3, "实际放下三个编号，包含林岚未来岗位")
	await _paper_to_gate()
	await _gate_to_monitor()
	await _ordinary_route([Vector2(1060, 620), Vector2(1060, 1050), Vector2(700, 1050), Vector2(560, 1050)])
	_check(game.ending_returned and game.investigation.facts.has("local_conclusion"), "普通带纸本回据点立即认领返程，不要求再碰工作台")
	await _interact_at(Vector2(525, 1030))
	_check(game.activity_id == "briefing" and game.world.courtyard_gate_open and "旧院内门已开" in game.activity_content.get_child(2).text and "普通检修路可往返" in game.activity_content.get_child(2).text and "尚未向林岚出示" in game.activity_content.get_child(2).text, "交接板如实承认普通路及未交流状态")
	await _capture("returned-briefing-small-large")
	_key(KEY_ESCAPE)
	await _interact_at(game.world.ACTIVITIES.workbench)
	_click_button(_activity_button("领取"))
	await _frames(3)
	_check(game.handling_component_location == "inventory", "实际领取原免费组件，不新增资源")
	_key(KEY_ESCAPE)
	await _ordinary_route([Vector2(700, 1000), Vector2(700, 740), Vector2(820, 740)])
	_key(KEY_E)
	await _frames(3)
	_click_button(_activity_button("出示亲历"))
	await _frames(3)
	_check(game.district.shared_evidence and game.district.resident_body.position == Vector2(2180, 1605), "出示记录后林岚实体沿已开放普通路线换到旧院岗位")
	_check("林间路" in _dialogue_text() and "沈砚留下" not in _dialogue_text(), "对白承认新通路，不补造未见人物")
	for id: int in game.markers.points:
		_check(game.world.walkable_position(game.markers.points[id]), "先保护换岗占地，再保存标记%d" % id)
	_check(game.markers.points.has(1) and game.markers.points.has(2) and game.markers.points.has(3), "三编号完整保留")
	_key(KEY_ESCAPE)
	await _ordinary_route([Vector2(700, 1000), Vector2(1060, 1050), Vector2(1060, 620), Vector2(2120, 650)])
	await _interact_at(game.world.ACTIVITIES.control)
	_click_button(_activity_button("安装封闭"))
	await _frames(3)
	_key(KEY_ESCAPE)
	_check(game.road.entrance_mode == "sealed" and game.district.resident_body.position == Vector2(2180, 1605), "实际封闭M后普通门保留，林岚留在可达旧院")
	await _capture("monitor-sealed-small-large")
	await _outside_to_gate()
	await _capture("outside-open-small-large")
	await _inside_to_paper()
	_check(game.road.entrance_mode == "sealed" and player.position.y > 1214, "封闭M后仍可真实普通步行重返旧院")
	await _ordinary_route([Vector2(2250, 1620)])
	for id: int in [1, 2, 3]:
		var point: Vector2 = game.markers.points[id]
		_check(await _walk_to(point), "实际走到保护后的旧标记%d" % id)
		_key(KEY_E)
		await _frames(3)
		_check(not game.markers.points.has(id), "换岗/旧档保护后的标记%d可真实回收" % id)
	await _resume_fixture()
	_check(game.world.courtyard_gate_open and game.district.resident_body.position == Vector2(2180, 1605), "开门/封闭/人物岗位跨继续一致")
	_key(KEY_M)
	await _frames(3)
	_check(game.field_map.landmarks().has("旧院检修门 · 已开") and not game.field_map.gates().has(game.world.COURTYARD_GATE), "已知地图标普通通路，不把开门画成关闭障碍")
	await _capture("map-open-small-large")
	_key(KEY_M)
	var current: Dictionary = game._snapshot()
	await _closed_routes(closed_o)
	await _save_boundaries(current)
	game.road.cue.stop()
	game.queue_free()
	await process_frame
	print("Courtyard access: %d checks, %d failures; fixture: %s" % [checks, failures, fixture_path])
	quit(1 if failures > 0 else 0)

func _closed_routes(data: Dictionary) -> void:
	# Continue the actual first O arrival, branching before the optional action.
	game._apply_state(data)
	await _frames(3)
	_check(not game.world.courtyard_gate_open, "尚未行动的O旧档默认门关闭")
	await _ordinary_route([Vector2(1850, 1605), Vector2(2010, 1605)])
	_key(KEY_E)
	await _frames(3)
	_check(game.old_record_found, "先拿纸本且不开门仍允许")
	await _close_document()
	await _ordinary_route([Vector2(1850, 1620)])
	_check(await _walk_to(Vector2(1850, 1440), true) and await _arrive_at("M"), "不开门仍可原异常返回")
	_check(not game.world.courtyard_gate_open, "拿纸本与返回不补造开门行动")
	await _set_light(true)
	_check(await _walk_to(Vector2(2120, 500), true) and await _arrive_at("B"), "不开门拿纸本也可原异常带回据点")
	await _ordinary_route([Vector2(820, 1200), Vector2(820, 1000), Vector2(700, 1000), Vector2(700, 740), Vector2(820, 740)])
	_key(KEY_E)
	await _frames(3)
	_click_button(_activity_button("出示亲历"))
	await _frames(3)
	_check(game.district.shared_evidence and not game.world.courtyard_gate_open and game.district.resident_body.position == Vector2(820, 700), "先分享且未开门时，自然状态林岚真实留原岗位")
	_key(KEY_ESCAPE)
	await _ordinary_route([Vector2(700, 740), Vector2(700, 1000), Vector2(1060, 1050), Vector2(1060, 620), Vector2(2120, 620)])
	await _set_light(false)
	_check(await _walk_to(Vector2(2120, 500), true) and await _arrive_at("O"), "纸本之后仍能异常再入O")
	await _ordinary_route([Vector2(1850, 1620), Vector2(2340, 1620), Vector2(2335, 1540), Vector2(2335, 1400), Vector2(2290, 1370), Vector2(2290, 1280), Vector2(2260, 1260)])
	_key(KEY_E)
	await _frames(3)
	_check(game.world.courtyard_gate_open and game.old_record_found, "先纸本后拉门同样有效")
	_check(game.district.resident_body.position == Vector2(2180, 1605), "先分享后开门立即真实换岗，不要求稳定异常")

func _save_boundaries(current: Dictionary) -> void:
	# Explicit save/mode boundary fixtures; these are not claimed as another journey.
	for mode: String in ["natural", "stabilized", "sealed"]:
		var data := current.duplicate(true)
		data.entrance_mode = mode
		data.handling_component_location = "inventory" if mode == "natural" else "installed"
		_check(game.store.valid_data(data), "三模式与永久门态保存有效：" + mode)
		game._apply_state(data)
		_check(game.district.resident_body.position == Vector2(2180, 1605) and game.world.courtyard_gate_open, "三模式开门岗位一致：" + mode)
	for shared: bool in [false, true]:
		for mode: String in ["natural", "stabilized", "sealed"]:
			var data := current.duplicate(true)
			data.investigation.facts.erase(GATE_FACT)
			data.district.shared_evidence = shared
			data.entrance_mode = mode
			data.handling_component_location = "inventory" if mode == "natural" else "installed"
			game._apply_state(data)
			var post: Vector2 = {"natural": Vector2(820, 700), "stabilized": Vector2(2180, 1605), "sealed": Vector2(745, 1000)}[mode] if shared else Vector2(820, 700)
			_check(game.district.resident_body.position == post and not game.world.courtyard_gate_open, "未开新门的原岗位逻辑保持：%s/%s" % [shared, mode])
	var late := current.duplicate(true)
	late.investigation.facts.erase(GATE_FACT)
	late.station = {"records_read": true, "met_shen": true, "disposition": "published"}
	late.player.x = 2260
	late.player.y = 1260
	game._apply_state(late)
	await _frames(3)
	_key(KEY_E)
	await _frames(3)
	_check(game.world.courtyard_gate_open and game.station.met_shen and game.station.disposition == "published", "终章后旧档仍能实际拉门，保留终章事实与方案")
	var legacy := current.duplicate(true)
	legacy.investigation.facts.erase(GATE_FACT)
	legacy.player.x = 2260
	legacy.player.y = 1202
	legacy.markers = [{"id": 1, "x": 2260, "y": 1202}, {"id": 2, "x": 2236, "y": 1202}, {"id": 3, "x": 2284, "y": 1202}]
	_check(game.store.write_progress(legacy), "独立旧三标记/门位重叠样本保存有效")
	await _resume_fixture()
	_check(not game.world.courtyard_gate_open and game.world.props.courtyard_gate.collision_layer == 1, "没有新行动ID的旧档恢复真实闭门")
	_check(game.world.walkable_position(player.position) and player.position.y > 1214, "旧档恢复留在院内安全地面")
	for id: int in [1, 2, 3]:
		_check(game.markers.points.has(id) and game.world.walkable_position(game.markers.points[id]), "旧门位置标记%d保号并恢复可达" % id)
		_check(await _walk_to(game.markers.points[id]), "实走恢复的旧标记%d" % id)
		_key(KEY_E)
		await _frames(3)
		_check(not game.markers.points.has(id), "继续旧档后真实回收标记%d" % id)
	await _tree_restore(current)
	var bad: Dictionary = game._snapshot()
	bad.investigation.facts[GATE_FACT] = "文案任意，ID才是永久事件"
	bad.investigation.facts.erase("visited_O")
	_check(not game.store.valid_data(bad), "缺亲历O事实的开门状态被保存校验拒绝")
	bad.investigation.facts["visited_O"] = "旧院亲历"
	_check(game.store.valid_data(bad), "正文不参与门态控制")
	game._apply_state(bad)
	_check(game.world.courtyard_gate_open, "门态派生不按文案猜测")
	var full := current.duplicate(true)
	full.investigation.facts.clear()
	full.investigation.facts["visited_O"] = "亲历O"
	for index in 127:
		full.investigation.facts["existing_%d" % index] = "既有事实原文"
	_check(game.store.valid_data(full), "128个既有普通事实保持有效")
	full.investigation.facts[GATE_FACT] = "已行动"
	_check(game.store.valid_data(full), "永久门行动独占保留容量，不挤掉128条旧事实")
	full.investigation.facts["overflow"] = "越界"
	_check(not game.store.valid_data(full), "普通事实超过128仍拒绝，不放宽全部保存容量")
	game._apply_state(current)
	_check(not game.station.met_shen, "新内容不补造已见沈砚")
	# Reopening uses the same scene path as the real restart menu.
	_key(KEY_ESCAPE)
	game._request_restart()
	await _frames(2)
	game.restart_confirm.confirmed.emit()
	await _frames(6)
	game = current_scene
	player = game.player
	_check(not game.world.courtyard_gate_open and not game.investigation.facts.has(GATE_FACT), "重开清除永久事件，门真实重新关闭")
	_check(game.world.props.courtyard_gate.collision_layer == 1 and not game.world.walkable_position(game.world.COURTYARD_GATE.get_center()), "重开恢复闭门碰撞，未只改提示")

func _tree_restore(current: Dictionary) -> void:
	var tree: StaticBody2D = null
	for body: StaticBody2D in get_nodes_in_group("tree_bodies"):
		if body.global_position == Vector2(2495, 1245):
			tree = body
	_check(tree != null and not game.world.TREE_POSITIONS.has(Vector2(2320, 1305)), "门前旧树只迁到院外东林缘")
	_check(get_nodes_in_group("tree_bodies").size() == game.world.TREE_POSITIONS.size() and tree.RADIUS == 14.0 and tree.collision_layer == 1, "树数量/脚底碰撞/遮挡保留")
	_check(not game.world.walkable_position(tree.position) and tree.find_children("*", "LightOccluder2D", true, false)[0].visible, "迁位树干仍真实阻挡并投手电阴影")
	var region: Rect2 = preload("res://scripts/art_regions.gd").ENVIRONMENT_REGIONS[5]
	var canopy_width := region.size.x * 192.0 / region.size.y
	var open_right: float = game.world.COURTYARD_GATE.get_center().x + (game.world.COURTYARD_GATE_REGIONS[1].end.x - game.world.COURTYARD_GATE_ANCHORS[1].x) * game.world.COURTYARD_GATE_SCALE
	_check(tree.position.x - canopy_width * 0.5 > open_right, "迁位后树冠实际画框在开门最大宽度之外")
	# Explicit old-save overlap at the newly occupied tree foot, not another journey.
	var legacy := current.duplicate(true)
	legacy.player.x = 2495
	legacy.player.y = 1245
	legacy.markers = [{"id": 1, "x": 2495, "y": 1230}, {"id": 2, "x": 2482, "y": 1253}, {"id": 3, "x": 2508, "y": 1253}]
	_check(game.store.write_progress(legacy), "新树脚覆盖人物/三旧标记样本保存有效")
	await _resume_fixture()
	_check(game.world.walkable_position(player.position) and player.position.distance_to(Vector2(2495, 1245)) <= 64.0 and player.position.x > 2400, "人物在院外新树旁安全恢复，不越墙或送回据点")
	_check(game.investigation.to_data() == legacy.investigation and game.markers.points.size() == 3, "新树恢复保留全部历史事实和三编号")
	for id: int in [1, 2, 3]:
		var point: Vector2 = game.markers.points.get(id, Vector2.INF)
		_check(game.world.walkable_position(point) and point.distance_to(Vector2(legacy.markers[id - 1].x, legacy.markers[id - 1].y)) <= 64.0, "新树恢复标记%d仍在院外附近可走地面" % id)
		for other: int in game.markers.points:
			if other != id:
				_check(point.distance_to(game.markers.points[other]) >= 24.0, "新树恢复标记%d与%d不叠放" % [id, other])
		_check(await _walk_to(Vector2(player.position.x, 1295)) and await _walk_to(Vector2(point.x, 1295)) and await _walk_to(point), "沿两树之间空地真实接近旧标记%d" % id)
		_key(KEY_E)
		await _frames(3)
		_check(not game.markers.points.has(id), "新树脚旧标记%d可真实E回收" % id)
	_check(game.investigation.to_data() == legacy.investigation, "新树恢复/回收不伪造异常通行或其他行动")
	await _resume_fixture()
	_check(game.markers.points.is_empty() and game.world.courtyard_gate_open, "再次继续不复活已回收三标记，门行动保留")
