extends "res://tests/slice.gd"

const EVIDENCE := "res://artifacts/workshop-room-2026-11-14/regression/layout/"
var actions: Array[String] = []

func _check(condition: bool, label: String) -> void:
	super._check(condition, label)
	if not condition:
		print("Layout stopped at %s: %s" % [player.position, label])
		quit(1)

func _capture(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	player.get_node("Camera2D").reset_smoothing()
	player.get_node("Camera2D").force_update_scroll()
	await _frames(3)
	RenderingServer.force_draw(false)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(EVIDENCE))
	var frame := root.get_texture().get_image()
	if name == "lan-small":
		_check(frame.get_size() == Vector2i(960, 600), "实际小窗渲染图为960x600，逻辑UI坐标按原生画布缩放")
	_check(frame.save_png(EVIDENCE + name + ".png") == OK, "实际运行图：" + name)

func _follow_path(points: Array) -> void:
	for finish: Vector2 in points:
		var start := player.position
		var steps := maxi(1, ceili(start.distance_to(finish) / 20.0))
		for step in range(1, steps + 1):
			var point := start.lerp(finish, float(step) / steps)
			_check(game.world.walkable_position(point), "按人物半径可走的实际路径：%s" % point)
			_check(await _walk_to(point), "沿路径实际按键步行：%s" % point)
		actions.append("walk:" + str(finish))

func _run() -> void:
	create_timer(240.0).timeout.connect(func() -> void:
		push_error("场景布局回放超时")
		quit(1)
	)
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(6)
	_check(game.world.y_sort_enabled, "树木与道具同层按地面脚点排序")
	_check(game.road.MOUTHS == {"B": Vector2(700, 1100), "M": Vector2(2120, 510), "O": Vector2(1850, 1450)}, "三个异常端及相对跨线规则不重定位")
	await _capture("opening")
	_key(KEY_E)
	await _frames(3)
	_check(game.activity_id == "briefing" and paused, "开局仍可自愿阅读交接板")
	_key(KEY_ESCAPE)
	await _follow_path(game.world.ROAD.slice(1, 5))
	await _capture("road-on-trail")
	# 与 before 相同的观察位置，另有沿新路径的连续输入证据。
	_check(await _walk_to(Vector2(1060, 900)), "走到对照图同一观察点")
	await _capture("turning-road")
	_check(await _walk_to(game.world.ROAD[4]), "回到实际弯路")
	await _follow_path(game.world.ROAD.slice(5))
	await _set_light(false)
	_check(not game.player_has_spatial_meter and not game.district.met_lan, "无仪器且未交谈即可主动猜测关灯条件")
	_check(await _walk_to(Vector2(2120, 500), true) and await _arrive_at("O"), "沿新山路直达并提前猜对旧院，无任务门票")
	await _follow_path([Vector2(1850, 1605), Vector2(2010, 1605)])
	_key(KEY_E)
	await _frames(3)
	await _close_document()
	_check(game.old_record_found, "无工具取得纸本")
	await _follow_path([Vector2(1850, 1605)])
	_check(await _walk_to(Vector2(1850, 1440), true) and await _arrive_at("M"), "旧院返回口仍可自主返回")
	_check(await _walk_to(Vector2(2120, 620)), "从落点回山路")
	var reverse: Array = game.world.ROAD.duplicate()
	reverse.reverse()
	await _follow_path(reverse.slice(1, 7))
	# 岔口到棚前的搬运通道不穿树、柜子或门体。
	await _follow_path([Vector2(1005, 975), Vector2(1085, 1010), Vector2(1160, 1010), Vector2(1260, 1020)])
	await _capture("shed")
	await _interact_at(game.world.ACTIVITIES.parts)
	_check(game.meter_parts_collected and game.world.parts_taken, "敞开储物侧的同一箱子可实际取件")
	_check(game.world.props.parts.global_position == game.world.ACTIVITIES.parts and game.field_map.landmarks()["设备棚"] == game.world.ACTIVITIES.parts, "图像、碰撞/交互与地图使用同一点位")
	await _follow_path([Vector2(1160, 1010), Vector2(1085, 1010), Vector2(990, 1040)])
	_key(KEY_E)
	await _frames(3)
	_check("岩石东侧" in game.hint.text and "右手支路" in game.hint.text, "路口实物牌保留线索并指向实际弯路/棚口")
	await _follow_path([Vector2(935, 1000), Vector2(790, 1040), Vector2(625, 1050), Vector2(480, 1050)])
	await _interact_at(game.world.ACTIVITIES.workbench)
	_check(game.activity_id == "workbench", "靠墙工作台实际可用")
	_check(game.ending_returned and not game.player_has_spatial_meter, "普通山路返程并回工作台后按原规则完成无工具闭环")
	_click_button(_activity_button("组装"))
	await _frames(3)
	_check(game.player_has_spatial_meter, "同一套零件仍可制作原工具")
	_key(KEY_ESCAPE)
	await _follow_path([Vector2(480, 1050), Vector2(700, 1000), Vector2(720, 950), Vector2(720, 835), Vector2(730, 735), Vector2(820, 740)])
	await _capture("lan-post")
	_key(KEY_E)
	await _frames(3)
	_check(game.dialogue.visible and game.activity_id == "resident" and player.velocity == Vector2.ZERO, "原岗位交谈仍站定相向")
	await _capture("lan-dialogue")
	_key(KEY_ESCAPE)
	await _follow_path([Vector2(700, 740), Vector2(700, 670), Vector2(340, 670), Vector2(340, 610)])
	await _capture("workshop-approach")
	# 旧版合法坐标现被挪来的树/桌覆盖；不把该边界布置称作自然游玩。
	for point: Vector2 in [Vector2(840, 940), Vector2(1137, 770), Vector2(330, 960)]:
		var data: Dictionary = game._snapshot()
		data.player.x = point.x
		data.player.y = point.y
		data.markers = [{"id": 1, "x": point.x - 12, "y": point.y - 4}, {"id": 2, "x": point.x + 12, "y": point.y - 4}, {"id": 3, "x": point.x, "y": point.y + 17}]
		_check(game.store.write_progress(data), "旧空地上的人物/三个编号样本有效：%s" % point)
		await _resume_fixture()
		_check(game.world.walkable_position(player.position) and player.position.distance_to(point) <= 64.0, "人物在原地附近避障，不回到出生点")
		_check(game.investigation.to_data() == data.investigation and game.markers.points.keys() == [1, 2, 3], "保留全部调查事实及三个编号")
		var moved: Array = game.markers.points.values()
		print("LAYOUT_RESTORED=", point, " player=", player.position, " markers=", moved)
		for index in moved.size():
			_check(game.world.walkable_position(moved[index]), "旧标记恢复到实际可走空地")
			for other in range(index):
				_check(moved[index].distance_to(moved[other]) >= 24.0, "恢复不把旧编号叠在一起")
		for target: Vector2 in moved:
			_check(await _walk_to(target), "实际走到恢复的标记旁")
			var recovered: int = game.markers.nearest_marker()
			_check(recovered > 0, "旧标记可见且在真实回收射线内")
			_key(KEY_E)
			await _frames(3)
			_check(not game.markers.points.has(recovered), "E实际回收该编号：%d" % recovered)
			print("LAYOUT_RECOVERED=", recovered, " position=", player.position, " remaining=", game.markers.points.keys())
		_check(game.markers.points.is_empty(), "三个旧标记实际收回，不丢容量")
		await _resume_fixture()
		_check(game.markers.points.is_empty() and game.world.walkable_position(player.position), "再次继续不复活旧编号或卡在实体中")
	for tree: StaticBody2D in get_nodes_in_group("tree_bodies"):
		var radius: float = tree.RADIUS * tree.global_scale.x
		for offset: Vector2 in [Vector2(radius + 12, 0), Vector2(radius + 14, 0)]:
			var point := tree.global_position + offset
			var query := PhysicsShapeQueryParameters2D.new()
			var shape := CircleShape2D.new()
			shape.radius = 13.0
			query.shape = shape
			query.transform = Transform2D(0, point)
			query.collision_mask = 1
			var blocked := false
			for hit: Dictionary in player.get_world_2d().direct_space_state.intersect_shape(query):
				blocked = blocked or hit.collider == tree
			_check(blocked == tree.blocks_point(point), "树的实际缩放碰撞与存档/标记避障一致")
	root.size = Vector2i(960, 600)
	game._set_preference(true, "large_text")
	await _frames(4)
	if paused:
		_key(KEY_ESCAPE)
	if paused:
		_key(KEY_ESCAPE)
	_check(await _walk_to(Vector2(player.position.x, 1050)), "回收后沿工作台西侧真实离开，不横穿桌脚")
	await _follow_path([Vector2(700, 1000), Vector2(720, 950), Vector2(720, 835), Vector2(730, 735), Vector2(820, 740)])
	_key(KEY_E)
	await _frames(3)
	print("LAYOUT_SMALL_DIALOGUE=", {"visible": game.dialogue.visible, "close_rect": game.dialogue.close_button.get_global_rect(), "viewport": root.size, "nearby": game._nearby_activity(), "activity": game.activity_id})
	_check(game.dialogue.visible and game.dialogue.close_button.get_global_rect().end.y <= root.get_visible_rect().end.y, "大字交谈退出按钮在实际视口内")
	await _capture("lan-small")
	_key(KEY_ESCAPE)
	await _frames(3)
	_check(not paused and not game.dialogue.visible and game._save_progress(), "一次Esc回现场并可保存")
	game.road.cue.stop()
	game.queue_free()
	await process_frame
	print("LAYOUT_INPUT_TRACE=" + JSON.stringify(actions))
	print("Scene layout: %d checks, %d failures; fixture: %s" % [checks, failures, fixture_path])
	quit(1 if failures else 0)
