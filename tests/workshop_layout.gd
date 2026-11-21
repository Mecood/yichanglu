extends "res://tests/slice.gd"

var pressure_trace: Array[Dictionary] = []
var footprint_overlay: Node2D

func _check(condition: bool, label: String) -> void:
	super._check(condition, label)
	if not condition:
		print("Mechanism draft stopped at "+str(player.position))
		quit(1)

func _capture(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	player.get_node("Camera2D").reset_smoothing()
	player.get_node("Camera2D").force_update_scroll()
	await _frames(3)
	RenderingServer.force_draw(false)
	var path := "res://artifacts/workshop-room-2026-11-14/regression/workshop/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	_check(root.get_texture().get_image().save_png(path + name + ".png") == OK, name)

func _pressure_walk(id: String) -> void:
	var district: Node2D = game.district
	var center: Vector2 = district.POINTS[id]
	var radius: float = player.get_node("CollisionShape2D").shape.radius
	var records: Array[Dictionary] = []
	for direction: Vector2 in [Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.LEFT]:
		for distance: float in [36, 26]:
			_check(await _walk_to(center + direction * distance), "真实步行到四向内/外站位：%s %s %s" % [id, direction, distance])
			await _frames(3)
			var active: bool = district.source_loaded if id == "factory_A" else district.receiver_loaded
			var expected: bool = player.position.distance_to(center) <= district.LOAD_RADIUS
			_check(active == expected and expected == (distance == 26), "实际物理帧足压随中心内外切换")
			var bounds := Rect2(center + district.LOAD_BOUNDS.position, district.LOAD_BOUNDS.size)
			var contact := player.position.distance_to(player.position.clamp(bounds.position, bounds.end)) <= radius
			_check(not active or contact, "承压时真实13半径脚底与可见低床接触")
			var record := {"station": id, "position": player.position, "distance": player.position.distance_to(center), "foot_radius": radius, "active": active, "contact": contact}
			pressure_trace.append(record)
			records.append(record)
	footprint_overlay = Node2D.new()
	footprint_overlay.z_index = 6
	var unlit := CanvasItemMaterial.new()
	unlit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	footprint_overlay.material = unlit
	footprint_overlay.draw.connect(func() -> void:
		footprint_overlay.draw_arc(center, district.LOAD_RADIUS, 0, TAU, 64, Color("71d9e2"), 1, true)
		footprint_overlay.draw_rect(Rect2(center + district.LOAD_BOUNDS.position, district.LOAD_BOUNDS.size), Color("e0d3a1"), false, 1)
		for record: Dictionary in records:
			footprint_overlay.draw_arc(record.position, record.foot_radius, 0, TAU, 32, Color("9debaf") if record.active else Color("e4a983"), 1, true)
			footprint_overlay.draw_circle(record.position, 1.5, Color("9debaf") if record.active else Color("e4a983"))
		var text := "真实回放叠层：青=中心判定30 / 浅黄=低床72x40 / 圆=脚底13 / 绿承压 橙不承压"
		footprint_overlay.draw_string(preload("res://scripts/art.gd").font(), center + Vector2(-170, 105), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("fff1ce"))
	)
	game.world.add_child(footprint_overlay)
	await _capture(id + "-actual-footprints")
	footprint_overlay.queue_free()
	await _frames(2)

func _old_workshop_positions() -> void:
	for point: Vector2 in [Vector2(520, 342), Vector2(850, 342), Vector2(430, 454), Vector2(665, 512), Vector2(340, 460), Vector2(610, 540), game.district.hoist.frame.position]:
		var data: Dictionary = game._snapshot()
		data.player.x = point.x
		data.player.y = point.y
		data.markers = [{"id": 1, "x": point.x - 12, "y": point.y - 4}, {"id": 2, "x": point.x + 12, "y": point.y - 4}, {"id": 3, "x": point.x, "y": point.y + 17}]
		_check(game.store.write_progress(data), "独立旧档实体覆盖样本有效：%s" % point)
		await _resume_fixture()
		_check(game.world.walkable_position(player.position) and player.position.distance_to(point) <= 64, "旧人物在工位旁安全恢复")
		_check(game.investigation.to_data() == data.investigation and game.markers.points.keys() == [1, 2, 3] and game.district.to_data() == data.district, "事实/三个编号/设备状态不丢失")
		var markers: Array = game.markers.points.values()
		for index in markers.size():
			_check(game.world.walkable_position(markers[index]), "旧标记避开真实实体/坑")
			for other in range(index):
				_check(markers[index].distance_to(markers[other]) >= 24, "三个编号不堆叠")
		for target: Vector2 in markers:
			if point == Vector2(665, 512):
				_check(await _walk_to(game.district.POINTS.factory_lamp + Vector2(-45, 55)), "沿壁侧电气柱下方实际绕行，不横穿柱体")
			_check(await _walk_to(target), "工位旁实际走近旧标记")
			var recovered: int = game.markers.nearest_marker()
			_check(recovered > 0, "工位标记在实际回收射线内")
			_key(KEY_E)
			await _frames(3)
			_check(not game.markers.points.has(recovered), "工位E实际回收该编号：%d" % recovered)
			print("WORKSHOP_RECOVERED=", recovered, " position=", player.position, " remaining=", game.markers.points.keys())
		_check(game.markers.points.is_empty(), "旧标记实际收回全部容量")
		await _resume_fixture()
		_check(game.markers.points.is_empty(), "重载不复活已收回编号")

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(5)
	for point: Vector2 in [Vector2(700, 1000), Vector2(700, 670), Vector2(340, 670), Vector2(340, 540), Vector2(430, 495)]:
		_check(await _walk_to(point), "实际由南门进入：" + str(point))
	await _capture("weight-rack")
	_check(await _walk_to(Vector2(580, 430)), "实际走到A台旁")
	await _capture("source-workbay")
	await _pressure_walk("factory_A")
	_check(await _walk_to(Vector2(580, 430)), "压力核对后回同机位")
	_check(await _walk_to(Vector2(430, 490)), "靠近侧置配重槽")
	_check(game._nearby_activity() == "factory_weight", "侧置槽实际E焦点")
	_key(KEY_E)
	await _frames(3)
	_check(game.district.weight_location == "carried", "实际取配重")
	_check(await _walk_to(Vector2(520, 400)), "仍可踩A的原核心点")
	_key(KEY_E)
	await _frames(3)
	_check(game.district.weight_location == "source", "配重可留A载荷床")
	_check(await _walk_to(Vector2(580, 430)), "离床后看真实载荷")
	await _capture("source-loaded")
	_check(await _walk_to(Vector2(610, 575)), "实际走到灯和隔间入口")
	await _capture("lamp-gate")
	_check(await _walk_to(game.district.POINTS.factory_lamp + Vector2(-40, 20)), "靠近获批壁侧开关")
	_check(game._nearby_activity() == "factory_lamp", "壁侧开关实际E焦点")
	await _capture("lamp-installed")
	for point: Vector2 in [Vector2(340, 575), Vector2(340, 670), Vector2(1100, 670), Vector2(1100, 250), Vector2(910, 250), Vector2(850, 450)]:
		_check(await _walk_to(point), "从普通检修口绕进东间：" + str(point))
	await _capture("receiver-hoist")
	await _pressure_walk("factory_B")
	_check(await _walk_to(Vector2(850, 450)), "B压力核对后回检修侧")
	_check(await _walk_to(Vector2(900, 510)), "实际走到绞盘柄旁")
	await _capture("winch-pit")
	_key(KEY_E)
	await _frames(3)
	_check(game.district.hoist.enabled, "实际启动绞盘请求")
	_check(await _walk_to(Vector2(850, 400)), "实际踩B台")
	await _frames(195)
	_check(game.district.hoist.raised, "实际吊起后上锁")
	_check(await _walk_to(Vector2(900, 370)), "走近顶部吊箱")
	await _capture("hoist-raised")
	await _old_workshop_positions()
	_check(await _walk_to(Vector2(900, 370)) and await _walk_to(game.district.hoist.POINTS.factory_recorder), "回收后实际绕过柱体走到顶部箱旁")
	await _frames(3)
	var cargo_bounds: Rect2 = game._activity_bounds("factory_recorder")
	_check(cargo_bounds.size == Vector2(32, 24) and cargo_bounds.get_center() == game.district.hoist.cargo_position(), "交互焦点复用实际32x24吊箱图框")
	_check(game.interaction_focus.target.get("id") == "factory_recorder" and game.interaction_focus.target.bounds == cargo_bounds, "实际E焦点指向当前吊箱，不指向旧48框")
	root.size = Vector2i(960, 600)
	game._set_preference(true, "large_text")
	await _frames(5)
	await _capture("hoist-focus-small")
	_key(KEY_E)
	await _frames(3)
	_check(game.district.hoist.module_taken and game.district.hoist.raised and not game.district.receiver_loaded, "小窗实际取件，离台后顶部仍锁定")
	_key(KEY_E)
	await _frames(3)
	_check("已经取走" in game.hint.text, "空箱可检查而不重复给物品")
	print("WORKSHOP_PRESSURE_TRACE=" + JSON.stringify(pressure_trace))
	game.road.cue.stop()
	game.queue_free()
	await process_frame
	print("Workshop layout: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
