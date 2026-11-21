extends "res://tests/slice.gd"

var phase: String = "工厂"

func _check_receiver(area: Node2D, point: Vector2, active: bool, label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await process_frame
	RenderingServer.force_draw(false)
	var pixel := area.get_global_transform_with_canvas() * point
	var frame := root.get_texture().get_image()
	var visible: bool = Rect2(Vector2.ZERO, frame.get_size()).has_point(pixel)
	_check(visible, "接收芯在实际视口内：" + label)
	if visible:
		var value: float = frame.get_pixelv(Vector2i(pixel)).v
		_check(value > 0.7 if active else value < 0.55, "实际像素的亮/暗接收芯与响应一致：" + label)

func _check_gate(area: Node2D, opened: bool) -> void:
	await _frames(3)
	_check(area.gate_open == opened and area.gate_shape.disabled == opened, "门态与实际碰撞一致：" + area.name)
	var panels: Array[Rect2] = load("res://scripts/art.gd").gate_panels(area.GATE, opened)
	var correct: bool = true
	for y in range(int(area.GATE.position.y), int(area.GATE.end.y), 4):
		var covered: bool = false
		for panel: Rect2 in panels:
			covered = covered or panel.has_point(Vector2(area.GATE.get_center().x, y + 0.5))
		correct = correct and covered != opened
	_check(correct, "关闭门体覆盖闸口，打开门体收离闸口：" + area.name)

func _run() -> void:
	create_timer(500.0).timeout.connect(func() -> void:
		push_error("闸门画面流程超时：%s，位置 %s" % [phase, player.position])
		quit(1)
	)
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	for point: Vector2 in [Vector2(700, 1000), Vector2(700, 670), Vector2(340, 670), Vector2(340, 540), Vector2(610, 395)]:
		_check(await _walk_to(point), "实际走到工厂闸口西侧：%s" % point)
	await _check_gate(game.district, false)
	await _capture("gate-factory-closed-preview")
	await _interact_at(game.district.POINTS.factory_weight)
	await _interact_at(game.district.POINTS.factory_A)
	await _interact_at(game.district.POINTS.factory_lamp)
	_check(await _walk_to(Vector2(610, 395)), "负载响应后回到同一观察点")
	await _check_gate(game.district, true)
	await _capture("gate-factory-open-preview")
	_check(await _walk_to(Vector2(850, 395)), "收拢的工厂门片不阻挡实际穿行")
	await _interact_at(game.district.POINTS.factory_archive + Vector2(0, 35))
	for point: Vector2 in [Vector2(1100, 250), Vector2(1100, 1200), game.world.ROAD[0] + Vector2(0, 150), game.world.ROAD[0], game.world.ACTIVITIES.expedition + Vector2(0, 35)]:
		_check(await _walk_to(point), "取得档案后回出发牌：%s" % point)
	_key(KEY_E)
	await _frames(3)
	_click_button(_activity_button("前往回声"))
	await _frames(4)
	phase = "水库桥闸"
	_check(game.region == "reservoir", "实际出发进入第二地区")
	_check(await _walk_to(Vector2(3840, 960)), "走到西钟的桥面高度")
	_check(await _walk_to(Vector2(4050, 920)), "贴地西收音盘保持可走过，不新增障碍")
	_check(await _walk_to(Vector2(4190, 960)), "接近关闭桥闸")
	await _check_gate(game.reservoir, false)
	await _check_receiver(game.reservoir, Vector2(1050, 920), false, "西岸未响应")
	await _check_receiver(game.reservoir, Vector2(1460, 920), false, "东岸未响应")
	await _capture("gate-bridge-closed-preview")
	await _interact_at(Vector2(3840, 960))
	_check(await _walk_to(Vector2(4190, 960)), "实际钟声延迟后回到桥闸观察点")
	await _check_gate(game.reservoir, true)
	await _check_receiver(game.reservoir, Vector2(1050, 920), false, "实际敲西钟后西台保持暗")
	await _check_receiver(game.reservoir, Vector2(1460, 920), true, "实际敲西钟后东台亮")
	await _capture("gate-bridge-echo-open-preview")
	_check(await _walk_to(Vector2(4750, 960)), "六秒窗口内实际跨桥")
	await _frames(400)
	_check(await _walk_to(Vector2(4350, 960)), "从东侧接近过期桥闸")
	await _check_gate(game.reservoir, false)
	await _check_receiver(game.reservoir, Vector2(1460, 920), false, "东岸响应过期")
	await _capture("gate-bridge-expired-preview")
	await _interact_at(Vector2(4750, 1000))
	_check(await _walk_to(Vector2(4750, 960)), "敲东钟后先回桥面，避开桥下水域")
	_check(await _walk_to(Vector2(4350, 960)), "实际敲东钟后观察西岸接收台")
	await _check_receiver(game.reservoir, Vector2(1050, 920), true, "实际敲东钟后西台亮")
	await _check_receiver(game.reservoir, Vector2(1460, 920), false, "实际敲东钟后东台保持暗")
	await _capture("receiver-west-active-preview")
	await _frames(400)
	await _interact_at(Vector2(4700, 830))
	_check(await _walk_to(Vector2(4700, 960)), "固定后回到桥面高度")
	_check(await _walk_to(Vector2(4140, 960)), "固定桥闸后无需回声仍可穿越")
	await _check_gate(game.reservoir, true)
	await _check_receiver(game.reservoir, Vector2(1050, 920), false, "桥已固定而西台响应已结束")
	await _capture("gate-bridge-latched-preview")
	phase = "水库检修笼"
	_check(await _walk_to(Vector2(5050, 940)), "走到关闭笼门外")
	await _check_gate(game.reservoir.service, false)
	await _check_receiver(game.reservoir.service, game.reservoir.service.RECEIVER, false, "检修笼未响应")
	await _capture("gate-service-closed-preview")
	await _interact_at(Vector2(4880, 1360))
	await _interact_at(Vector2(4750, 1000))
	_check(await _walk_to(Vector2(5050, 940)), "回声改接后接近笼门")
	await _check_gate(game.reservoir.service, true)
	await _check_receiver(game.reservoir.service, game.reservoir.service.RECEIVER, true, "改接后笼内收音盘亮")
	await _capture("gate-service-echo-open-preview")
	_check(await _walk_to(Vector2(5130, 940)), "停在实际笼门洞内")
	await _frames(400)
	await _check_gate(game.reservoir.service, true)
	_check(game.reservoir.service.remaining == 0.0, "窗口结束但人物占门洞，形状仍保持打开")
	await _check_receiver(game.reservoir.service, game.reservoir.service.RECEIVER, false, "防夹保持打开但响应芯已暗")
	await _capture("gate-service-safety-preview")
	_check(await _walk_to(Vector2(5180, 940)), "离开门洞进入笼内")
	await _check_gate(game.reservoir.service, false)
	await _capture("gate-service-expired-preview")
	await _interact_at(Vector2(5380, 1000))
	_check(await _walk_to(Vector2(5180, 940)), "挂上撑杆后回到门旁")
	await _check_gate(game.reservoir.service, true)
	await _check_receiver(game.reservoir.service, game.reservoir.service.RECEIVER, false, "撑杆固定打开但无响应")
	await _capture("gate-service-latched-preview")
	_check(await _walk_to(Vector2(5050, 940)), "撑杆保持时实际走出笼门")
	await _interact_at(Vector2(5100, 620))
	for point: Vector2 in [Vector2(4800, 620), Vector2(4800, 960), Vector2(3840, 960), Vector2(3450, 1100)]:
		_check(await _walk_to(point), "沿固定桥正常返程：%s" % point)
	await _interact_at(Vector2(3450, 1200))
	await _interact_at(game.world.ACTIVITIES.expedition)
	_click_button(_activity_button("前往山顶"))
	await _frames(4)
	phase = "山顶屏障闸"
	_check(game.region == "station", "实际出发进入第三地区")
	_check(await _walk_to(Vector2(7160, 1000)), "从西侧接近屏障闸")
	await _check_gate(game.station, false)
	await _check_receiver(game.station, Vector2(1100, 800), false, "上校准台未响应")
	await _check_receiver(game.station, Vector2(1100, 1200), false, "下校准台未响应")
	await _capture("gate-station-closed-preview")
	await _set_light(true)
	await _interact_at(Vector2(6900, 1000))
	await _frames(35)
	await _set_light(false)
	_key(KEY_E)
	await _frames(55)
	_check(await _walk_to(Vector2(7160, 1000)), "双条件响应后回到闸旁")
	await _check_gate(game.station, true)
	await _check_receiver(game.station, Vector2(1100, 800), true, "实际开灯脉冲到达上台")
	await _check_receiver(game.station, Vector2(1100, 1200), true, "实际关灯脉冲到达下台")
	await _capture("gate-station-open-preview")
	_check(await _walk_to(Vector2(7400, 1000)), "实际穿过收拢后的屏障闸")
	await _frames(500)
	await _check_gate(game.station, false)
	await _check_receiver(game.station, Vector2(1100, 800), false, "上台窗口结束")
	await _check_receiver(game.station, Vector2(1100, 1200), false, "下台窗口结束")
	await _capture("gate-station-expired-preview")
	root.size = Vector2i(960, 600)
	await _frames(4)
	await _capture("gate-station-small-preview")
	game.road.cue.stop()
	game.reservoir.cue.stop()
	game.queue_free()
	await process_frame
	print("Gate visuals: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
