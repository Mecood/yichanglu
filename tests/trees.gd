extends "res://tests/slice.gd"

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(5)
	_check(get_nodes_in_group("tree_bodies").size() == game.world.TREE_POSITIONS.size(), "所有布景树各有独立树干")
	for tree: StaticBody2D in get_nodes_in_group("tree_bodies"):
		_check(not game.world.walkable_position(tree.global_position) and game.world.walkable_position(game.world.separate_from_blocker(tree.global_position)), "每棵树干都阻挡并有就近安全空地：%s" % tree.global_position)
	for point: Vector2 in [Vector2(700, 1200), Vector2(700, 1610), Vector2(460, 1600)]:
		_check(await _walk_to(point), "从新调查实际走到林缘：%s" % point)
	Input.action_press("move_up")
	await _frames(35)
	Input.action_release("move_up")
	_check(player.position.y >= 1566.5 and player.position.y < 1570.0, "树干实际挡住北行，树冠不作为整块墙")
	_check(player.beam_outline.size() == 18 and player.beam_outline[9].length() < 20.0, "树干截断朝前的手电中心射线")
	var tree: StaticBody2D = null
	for body: StaticBody2D in get_nodes_in_group("tree_bodies"):
		if body.global_position == Vector2(460, 1540):
			tree = body
	_check(tree != null and tree.z_index < player.z_index and tree.canopy_alpha == 1.0, "人物在树南侧，完整树冠画在人物身后")
	await _capture("tree-south-preview")
	for point: Vector2 in [Vector2(540, 1575), Vector2(540, 1480), Vector2(460, 1480)]:
		_check(await _walk_to(point), "可从侧面绕到树后：%s" % point)
	await _frames(3)
	_check(tree != null and tree.z_index > player.z_index and tree.canopy_alpha < 1.0, "树北侧正确遮挡并减淡树冠，人物仍可见")
	await _capture("tree-north-preview")
	_mouse(MOUSE_BUTTON_LEFT, Vector2(460, 1540))
	await _frames(3)
	_check(game.markers.points.is_empty(), "不能向树干内放置标记")
	# 明确的旧档坐标样本，不冒称自然游玩曾站进新树干。
	var data: Dictionary = game._snapshot()
	data.player.x = 460
	data.player.y = 1540
	data.markers = [{"id": 1, "x": 460, "y": 1540}, {"id": 2, "x": 460, "y": 1580}]
	_check(game.store.write_progress(data), "合法旧档可包含本版新增树干位置")
	await _resume_fixture()
	_check(player.position == Vector2(460, 1580) and game.world.walkable_position(player.position), "旧位置只挪到树旁，不送回据点")
	_check(game.markers.points.get(1) == Vector2(420, 1540) and game.markers.points.get(2) == Vector2(460, 1580), "树内旧标记避开已占用空地并保留编号，既有标记固定不动")
	_check(game.investigation.to_data() == data.investigation and get_nodes_in_group("tree_bodies").size() == game.world.TREE_POSITIONS.size(), "旧调查记录保留，重载不重复树干")
	await _capture("tree-restored-marker-preview")
	_check(await _walk_to(Vector2(420, 1560)), "实际绕到移出树干的旧标记旁")
	_key(KEY_E)
	await _frames(3)
	_check(not game.markers.points.has(1) and game.markers.points.has(2), "移出的旧标记可实际回收，不丢失工具容量")
	await _resume_fixture()
	_check(not game.markers.points.has(1) and game.markers.points.get(2) == Vector2(460, 1580), "再次继续不复活已回收标记")
	# 旧版空地可放下的三角形，现恰被新树干覆盖；三个编号都必须可找回。
	data = game._snapshot()
	data.player.x = 460
	data.player.y = 1620
	data.markers = [{"id": 1, "x": 460, "y": 1525}, {"id": 2, "x": 447, "y": 1548}, {"id": 3, "x": 473, "y": 1548}]
	_check(game.store.write_progress(data), "写入三个合法旧标记都在新树干内的样本")
	await _resume_fixture()
	_check(game.markers.points.size() == 3, "三个旧编号均保留")
	var moved: Array = game.markers.points.values()
	for index in moved.size():
		_check(game.world.walkable_position(moved[index]), "移出后的旧标记处于可走空地")
		for other in range(index):
			_check(moved[index].distance_to(moved[other]) >= 24.0, "多个移出标记之间不叠放")
	for point: Vector2 in moved:
		_check(await _walk_to(Vector2(player.position.x, 1620)) and await _walk_to(Vector2(point.x, 1620)) and await _walk_to(point), "沿林缘空地绕开树干，实际接近各个旧标记")
		_key(KEY_E)
		await _frames(3)
	_check(game.markers.points.is_empty(), "三个旧标记都能实际收回，工具容量完整")
	game.road.cue.stop()
	game.queue_free()
	await process_frame
	_check(get_nodes_in_group("tree_bodies").is_empty(), "退出不遗留树干节点")
	OS.delay_msec(100)
	print("Trees: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
