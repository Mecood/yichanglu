extends "res://tests/mainline_opening.gd"

func _initialize() -> void:
	super._initialize()
	evidence_path = "res://artifacts/mainline-opening-2026-11-15/integrated-workband-01/art-%d-%d/" % [OS.get_process_id(), Time.get_ticks_usec()]

func _walk_local(point: Vector2) -> void:
	_check(await _walk_to(game.prologue.position + point), "实走清点间 " + str(point))

func _wall_save(action: String, frames: int, label: String) -> void:
	Input.action_press(action)
	await _frames(frames)
	Input.action_release(action)
	await _frames(2)
	var point := player.position
	_check(game.prologue.walkable(game.prologue.to_local(point)), label + "实际接触点可恢复")
	_check(game._save_progress(), label + "可保存")
	await _resume_fixture()
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)
	await _frames(2)
	_check(player.position.distance_to(point) < 2.0, label + "继续保持接触点")

func _focus_check(label: String, window_size: Vector2i = Vector2i(1280, 800)) -> void:
	await _frames(3)
	var focus: Node2D = game.interaction_focus
	_check(focus.visible and focus.target == game._interaction_target(), label + "提示与实际E目标一致")
	var canvas := root.get_stretch_transform() * focus.get_global_transform_with_canvas()
	var world_badge: Rect2 = focus.badge_rect()
	_check(world_badge.position.is_finite() and world_badge.size.is_finite() and world_badge.has_area(), label + "E徽章坐标有限且尺寸为正")
	var badge: Rect2 = canvas * world_badge
	var expected := Vector2(18, 20) * (1.25 if game.preferences.values.large_text else 1.0)
	_check(badge.size.distance_to(expected) < 0.01, label + "E徽章按屏幕像素及大字设置适配")
	var face := Rect2(player.global_position + Vector2(-18, -54), Vector2(36, 24))
	print("Opening focus projection: ", {"case": label, "display": DisplayServer.get_name(), "expected_window": window_size, "actual_window": root.size, "viewport": root.get_visible_rect(), "stretch": root.get_stretch_transform(), "badge_anchor": focus.target.badge_point, "badge_world": world_badge, "badge_screen": badge, "face_world": face, "canvas": canvas})
	var anchor: Vector2 = game.prologue.to_local(focus.target.badge_point)
	_check(absf(anchor.y - (230 if focus.target.id == "leave" else -18)) < 0.01, label + "E徽章位于墙面或门外留白")
	_check(root.size == window_size, label + "屏幕避让检查前实际窗口匹配目标尺寸")
	_check(not world_badge.intersects(face), label + "E徽章不压人物脸")
	for id: String in game.prologue.ITEMS:
		var item: Rect2 = game.prologue.item_rect(id)
		item.position = game.prologue.to_global(item.position)
		_check(not world_badge.intersects(item), label + "E徽章不压真实小物 " + id)
	var door := Rect2(game.prologue.to_global(Vector2(278.1, 189)), Vector2(48.6, 27))
	_check(not world_badge.intersects(door), label + "E徽章不压门洞")
	_check(Rect2(Vector2.ZERO, Vector2(root.size)).encloses(badge), label + "E徽章在目标窗口范围内")

func _frame_check(label: String) -> void:
	game._frame_player()
	player.get_node("Camera2D").reset_smoothing()
	await _frames(3)
	var picture: Rect2 = game.prologue.get_global_transform_with_canvas() * game.prologue.ART_RECT
	var viewport: Rect2 = game.get_viewport_rect()
	_check(viewport.grow(-10).encloses(picture), label + "完整原画在视口内")
	for panel: Control in game.hud_panels:
		_check(not panel.get_global_rect().intersects(picture), label + "原画不被HUD盖住")
	var scale: Vector2 = picture.size / Vector2(1536, 1024)
	_check(is_equal_approx(scale.x, scale.y), label + "整图等比")
	_check(player.get_node("Camera2D").zoom.x <= 2.2 * minf(viewport.size.x / 1280.0, viewport.size.y / 800.0) + 0.0001, label + "镜头不因房间缩小而额外放大人物")

func _sample(point: Vector2) -> Color:
	RenderingServer.force_draw(false)
	var pixel: Vector2 = game.prologue.get_global_transform_with_canvas() * point
	return root.get_texture().get_image().get_pixelv(Vector2i(pixel.round()))

func _run() -> void:
	# _initialize runs before the display server finishes creating the root window.
	root.size = Vector2i(1280, 800)
	create_timer(180.0).timeout.connect(func() -> void:
		push_error("序章美术专项超时")
		quit(1)
	)
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(5)
	_key(KEY_ESCAPE)
	await _frames(2)
	_check(game.prologue.ROOM.get_size() == Vector2(1536, 1024) and game.prologue.OBJECTS.get_size() == Vector2(1536, 1024), "加载交付原图真实尺寸")
	_check(game.prologue.WORKBAND.get_size() == Vector2(1774, 887), "整体设施使用真实1774×887交付原图")
	_check(game.prologue.fixtures.size() == 1 and game.prologue.fixtures.has("workband") and game.prologue.collision_shapes.size() == 6, "单一整体工作带实体与原墙门就位，不伪造三家具")
	_check(player.scale == Vector2.ONE and game.prologue.scale == Vector2.ONE and player.get_node("CollisionShape2D").shape.radius == 13.0, "人物和房间节点不缩放，人物保留原13半径")
	var band: Dictionary = game.prologue.FURNITURE.workband
	var visible_width: float = 1738.0 * band.scale
	var front_height: float = 309.0 * band.scale
	_check(visible_width >= 170 and visible_width <= 190 and front_height >= 28 and front_height <= 34, "依据可见主体宽与柜体正面校准约184宽33高，不照提示词硬放224")
	_check(game.prologue.ITEMS.tray.width == 28 and game.prologue.ITEMS.paper.width == 16 and game.prologue.ITEMS.hand.width == 10, "盘纸手影采用手持尺度")
	# The raised tray rim projects above its flat underside; only the underside rests on the top.
	var tray_base: Rect2 = game.prologue.item_rect("tray")
	tray_base.position += Vector2(1, 2.3)
	tray_base.size -= Vector2(2, 4)
	_check(game.prologue.TABLETOP.encloses(tray_base) and game.prologue.TABLETOP.encloses(game.prologue.item_rect("receipt")), "盘的承托底面与凭条均落连续台面，盘沿允许有真实高度")
	_check(game.prologue.lamp.position.distance_to(game.prologue.ITEMS.tray.point) < 1.0, "暖灯落在主操作面旧盘处")
	var painted_back_y: float = band.point.y + (319.0 - band.anchor.y) * band.scale
	var collision_back_y: float = game.prologue.TABLE.position.y
	print("Opening workband wall seam: ", {"painted_y": painted_back_y, "collision_y": collision_back_y, "painted_delta": painted_back_y - 35.1, "collision_delta": collision_back_y - 35.1, "painted_aligned": absf(painted_back_y - 35.1) < 0.01, "collision_aligned": absf(collision_back_y - 35.1) < 0.01})
	_check(absf(painted_back_y - 35.1) < 0.01 and absf(collision_back_y - 35.1) < 0.01, "整体后沿与实体均贴北墙地交界")
	_check(Rect2(46.228, 16.656, 36.04, 19.398).encloses(game.prologue.item_rect("request")), "动态口信落在原画左侧板内，不漂在柜前地面")
	for id: String in game.prologue.FURNITURE:
		var item: Dictionary = game.prologue.FURNITURE[id]
		_check(item.foot.size.y >= 8.0 and absf(item.point.y - item.foot.end.y - 25.0) < 0.01, "家具保留正深度实体并对齐13半径+12可见脚底 " + id)
	for point: Vector2 in game.prologue.POINTS.values():
		_check(game.prologue.walkable(point), "交互前缘是可走地面 " + str(point))
	_check(game.prologue.item_rect("tray").encloses(game.prologue.item_rect("paper")), "接触态湿纸位于盘内")
	await _frame_check("1280正常字")
	await _capture("contact-1280")
	var empty_paper_pixel := Color.BLACK
	var receipt_pixel := Color.BLACK
	if DisplayServer.get_name() != "headless":
		empty_paper_pixel = _sample(game.prologue.ITEMS.paper.point)
		receipt_pixel = _sample(game.prologue.ITEMS.receipt.point)

	await _walk_local(Vector2(300, 189))
	await _wall_save("move_up", 100, "北墙")
	_check(game.prologue.to_local(player.position).y >= 47 and game.prologue.to_local(player.position).y < 51, "北墙下沿35.1与人物半径匹配")
	await _walk_local(Vector2(300, 162))
	await _walk_local(Vector2(116, 162))
	await _wall_save("move_left", 100, "左墙")
	_check(game.prologue.to_local(player.position).x >= 18 and game.prologue.to_local(player.position).x < 22, "左墙实体对应等比原画内沿6.48")
	await _wall_save("move_right", 230, "右墙")
	_check(game.prologue.to_local(player.position).x > 366 and game.prologue.to_local(player.position).x <= 370, "右墙实体对应等比原画内沿382.32")
	await _walk_local(Vector2(116, 162))
	await _wall_save("move_down", 70, "门外南槛")
	_check(game.prologue.to_local(player.position).y > 188 and game.prologue.to_local(player.position).y <= 192, "门洞外不能跨过南槛204.12")
	await _walk_local(Vector2(116, 162))
	await _walk_local(Vector2(302.4, 162))
	await _wall_save("move_down", 70, "门洞底")
	_check(game.prologue.to_local(player.position).y > 200 and game.prologue.to_local(player.position).y <= 204, "门洞可比南槛多走11.88但不能离开画面")
	_check(game._interaction_target().get("id") == "leave", "真实门洞提供离开交互")
	await _focus_check("1280门口")
	await _capture("doorway")

	await _opening_interact("paper")
	_check(game.prologue.awakened and not game.prologue.contact, "实走并分开纸盘")
	_check(not game.prologue.item_rect("tray").intersects(game.prologue.item_rect("paper")), "分开态纸盘在台面上互不重叠")
	_check(game.prologue.TABLETOP.encloses(game.prologue.item_rect("paper")), "分开的湿纸仍在同一清点台真实表面内")
	_check(game._interaction_target().bounds == Rect2(game.prologue.to_global(game.prologue.item_rect("paper").position), game.prologue.item_rect("paper").size), "交互框指向真实纸张UV位置")
	await _capture("separated-1280")
	if DisplayServer.get_name() != "headless":
		_check(_sample(game.prologue.ITEMS.paper.point).get_luminance() > empty_paper_pixel.get_luminance() + 0.1, "实际画面分开后桌上出现湿纸")
	await _opening_interact("receipt")
	await _close_document()
	await _capture("receipt-taken")
	if DisplayServer.get_name() != "headless":
		_check(_sample(game.prologue.ITEMS.receipt.point).get_luminance() < receipt_pixel.get_luminance() - 0.1, "实际画面领取后清点台不再绘制凭条")
	var before: Dictionary = game._snapshot()
	var progress: Dictionary = game.prologue.to_data()
	var blocked_points: Array[Vector2] = [Vector2(220, 20), Vector2(220, 450), Vector2(15, 300), Vector2(700, 100), Vector2(66, 64.4) / game.prologue.ROOM_SCALE]
	for furniture: Dictionary in game.prologue.FURNITURE.values():
		blocked_points.append(furniture.foot.get_center() / game.prologue.ROOM_SCALE)
	for old_point: Vector2 in blocked_points:
		var legacy: Dictionary = before.duplicate(true)
		legacy.opening.player = {"x": old_point.x, "y": old_point.y}
		_check(game.store.write_progress(legacy), "旧范围合法位置仍接受 " + str(old_point))
		await _resume_fixture()
		_check(player.position == game.prologue.position + game.prologue.START_POSITION, "旧档落入新墙或家具后安全恢复 " + str(old_point))
		_check(game.prologue.to_data() == progress, "恢复位置不改变觉醒/纸盘/凭条/口信历史")
		_check(game._save_progress(), "恢复后可再次保存")
	for old_point: Vector2 in [Vector2(198.45, 108.8), Vector2(323.8, 108.8), Vector2(68.04, 94.4), Vector2(180, 90)]:
		var cleared: Dictionary = before.duplicate(true)
		var design: Vector2 = old_point / game.prologue.ROOM_SCALE
		cleared.opening.player = {"x": design.x, "y": design.y}
		_check(game.store.write_progress(cleared), "旧散点家具前落点有效")
		await _resume_fixture()
		_check(game.prologue.to_local(player.position).distance_to(old_point) < 0.01 and game.prologue.to_data() == progress, "新布局空地原位继续，不改清点历史")

	var legacy: Dictionary = before.duplicate(true)
	legacy.opening.player = {"x": 220.0, "y": 300.0}
	_check(game.store.write_progress(legacy), "原版安全坐标写入旧格式")
	await _resume_fixture()
	_check(game.prologue.to_local(player.position).distance_to(Vector2(118.8, 162)) < 0.01, "旧720设计坐标只映射一次到新房间")
	var roundtrip: Dictionary = game._snapshot()
	_check(Vector2(roundtrip.opening.player.x, roundtrip.opening.player.y).distance_to(Vector2(220, 300)) < 0.01, "新快照仍写回旧设计坐标，不混用世界位置")
	_check(game._save_progress(), "映射后可保存")
	await _resume_fixture()
	_check(game.prologue.to_local(player.position).distance_to(Vector2(118.8, 162)) < 0.01 and game.prologue.to_data() == progress, "再次继续不重复缩放且保留调查状态")
	await _walk_local(Vector2(140, 162))
	await _walk_local(game.prologue.POINTS.plate)
	await _wall_save("move_up", 12, "桌前真实接触")
	_check(absf(game.prologue.to_local(player.position).y + 12.0 - game.prologue.FURNITURE.workband.point.y) < 2.0, "人物可见脚底贴桌腿落地线，不留25像素空隙")
	await _frames(3)
	_check(game.prologue.fixtures.workband.z_index < player.z_index and game.prologue.fixtures.workband.modulate.a == 1.0, "靠墙清点台前人物与台面物正确排序")
	_check(game._interaction_target().get("id") == "plate", "工作带左部可单独选择旧盘")
	await _focus_check("1280桌边")
	await _capture("table-front")
	var working_y: float = player.position.y
	await _walk_local(game.prologue.POINTS.paper)
	_check(game._interaction_target().get("id") == "paper" and absf(player.position.y - working_y) < 1.0, "同一操作面横移即可单独选择湿纸")
	await _capture("paper-station")
	await _walk_local(game.prologue.POINTS.receipt)
	_check(game._interaction_target().get("id") == "receipt" and absf(player.position.y - working_y) < 1.0, "继续沿台横移即可选择凭条，不必绕远柜")
	await _focus_check("1280凭条位")
	await _capture("receipt-station")
	_key(KEY_E)
	await _frames(3)
	_check(paused and game.prologue.receipt_taken, "已取凭条仍可在原登记端重读")
	await _close_document()
	await _walk_local(Vector2(205, 110))
	await _walk_local(Vector2(232, 110))
	await _walk_local(Vector2(232, 52))
	await _frames(3)
	_check(game.prologue.fixtures.workband.z_index > player.z_index and game.prologue.fixtures.workband.modulate.a < 1.0, "整体设施右端背侧接近时仍正确遮挡并减淡")
	await _capture("workband-side")
	await _walk_local(Vector2(232, 110))
	await _walk_local(Vector2(205, 110))
	await _wall_save("move_up", 12, "整体右段真实接触")
	_check(absf(game.prologue.to_local(player.position).y + 12.0 - game.prologue.FURNITURE.workband.point.y) < 2.0 and game.prologue.fixtures.workband.z_index < player.z_index, "右内置收纳段沿统一脚线贴边且人物在前")
	_check(game._interaction_target().get("id") == "receipt", "整体右端仍属于同一清点凭条操作面")
	await _capture("storage-front")
	for x: float in [64.354, 140, 205]:
		_check(not game.prologue.walkable(Vector2(x, 48.1)), "一体设施贴墙，不留伪背后通道 " + str(x))
	await _walk_local(game.prologue.POINTS.request)
	_check(game._interaction_target().get("id") == "request" and absf(player.position.y - working_y) < 1.0, "统一前缘直接横移即可读左墙登记板口信")
	_key(KEY_E)
	await _frames(3)
	_check(paused and game.prologue.request_read, "整体登记板保留林岚口信机制")
	await _close_document()
	await _wall_save("move_up", 12, "整体登记段真实接触")
	_check(absf(game.prologue.to_local(player.position).y + 12.0 - game.prologue.FURNITURE.workband.point.y) < 2.0 and game.prologue.fixtures.workband.z_index < player.z_index, "登记段与中央段使用同一绘制脚线与实体")
	await _focus_check("1280登记板")
	await _capture("notice-front")
	var all_read: Dictionary = game._snapshot()
	var all_progress: Dictionary = game.prologue.to_data()
	all_read.opening.player = {"x": 66.0 / game.prologue.ROOM_SCALE, "y": 64.4 / game.prologue.ROOM_SCALE}
	_check(game.store.write_progress(all_read), "全历史旧登记位快照有效")
	await _resume_fixture()
	_check(player.position == game.prologue.position + game.prologue.START_POSITION and game.prologue.to_data() == all_progress, "旧登记位进入新整体实体后仅恢复位置，纸盘觉醒凭条口信全保留")
	await _capture("legacy-workband-recovery")
	await _opening_interact("paper")
	_check(game.prologue.contact, "正式道具可再次放回对照")
	root.size = Vector2i(960, 600)
	game._set_preference(true, "large_text")
	await _frames(4)
	await _frame_check("960大字接触态")
	await _wall_save("move_up", 12, "960桌前真实接触")
	await _focus_check("960大字桌边", Vector2i(960, 600))
	await _capture("contact-960-large")
	await _opening_interact("paper")
	await _focus_check("960大字分开态", Vector2i(960, 600))
	await _capture("separated-960-large")
	await _walk_local(Vector2(player.position.x - game.prologue.position.x, 162))
	await _walk_local(Vector2(302.4, 162))
	await _wall_save("move_down", 70, "960门洞底")
	await _focus_check("960大字门口", Vector2i(960, 600))
	await _capture("doorway-960-large")
	await _opening_interact("leave")
	_check(not game.prologue.active and game.prologue.departed, "全部真实交互后正常离开序章")
	await _frames(3)
	for prop: StaticBody2D in game.prologue.fixtures.values():
		_check(not prop.present and prop.collision_layer == 0, "离开后序章家具不干扰山口实体")
	_check(player.get_node("Camera2D").limit_left == 0 and player.get_node("Camera2D").limit_bottom == 1800, "离开房间后恢复山口镜头边界")
	game.interaction_focus.set_target({"kind": "activity", "id": "workbench", "bounds": Rect2(0, 0, 30, 30)})
	_check(game.interaction_focus.badge_rect().size == Vector2(24, 22), "户外通用徽章仍用原24×22世界像素")
	game.interaction_focus.set_target(game._interaction_target())
	game.get_node("World/RoadAnomaly").cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	await process_frame
	print("Opening art: %d checks, %d failures; evidence: %s; fixture: %s" % [checks, failures, evidence_path, fixture_path])
	quit(1 if failures > 0 else 0)
