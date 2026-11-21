extends "res://tests/playthrough.gd"

func _place(point: Vector2) -> void:
	super._place(point)
	game._frame_player()
	var camera: Camera2D = player.get_node("Camera2D")
	camera.reset_smoothing()
	camera.force_update_scroll()

func _check_pose(name: String) -> void:
	_check(root.get_visible_rect().grow(-96.0).has_point(player.get_global_transform_with_canvas().origin), "视觉样本位于实际视口内：" + name)

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.save_path = fixture_path
	game.include_prologue = false
	game.force_new_game = true
	root.add_child(game)
	current_scene = game
	player = game.player
	await _frames(4)
	var sheet := preload("res://scripts/art_regions.gd")
	for prefix: String in ["ENVIRONMENT", "INVESTIGATOR", "RESIDENTS", "FACTORY_HOIST", "IRON_WEIGHT", "WEIGHT_RACK", "RECEIVER"]:
		var texture: Texture2D = sheet[prefix]
		for region: Rect2 in sheet[prefix + "_REGIONS"]:
			_check(Rect2(Vector2.ZERO, texture.get_size()).encloses(region) and region.size.x > 10 and region.size.y > 10, "图集有效区域：" + prefix)
	await _capture("art-base-preview")
	var material := preload("res://scripts/art.gd")
	var wall_image: Image = material.WALL_SURFACE.get_image()
	_check(wall_image.get_size() == Vector2i(1254, 1254) and wall_image.has_mipmaps(), "实际墙面纹理尺寸与原生 mipmap 导入有效")
	var layer := CanvasLayer.new()
	layer.layer = 50
	root.add_child(layer)
	var swatch := Node2D.new()
	swatch.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	swatch.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	swatch.draw.connect(func() -> void:
		swatch.draw_polygon(PackedVector2Array([Vector2(448, 120), Vector2(832, 120), Vector2(832, 504), Vector2(448, 504)]), PackedColorArray([Color.WHITE]), PackedVector2Array([Vector2.ZERO, Vector2(3, 0), Vector2(3, 3), Vector2(0, 3)]), material.WALL_SURFACE)
	)
	layer.add_child(swatch)
	await _frames(3)
	await _capture("art-wall-repeat-3x3-preview")
	layer.queue_free()
	await process_frame
	# 以下只为视觉审阅布置取景，规则和实际步行另由流程测试覆盖。
	_place(Vector2(610, 540))
	await _frames(3)
	_check_pose("工厂")
	await _capture("art-factory-preview")
	_place(Vector2(2050, 1590))
	await _frames(3)
	_check_pose("旧院")
	await _capture("art-old-courtyard-walls-preview")
	game.district.archive_found = true
	game._travel_region("reservoir")
	_place(Vector2(4750, 1000))
	await _frames(3)
	_check_pose("水库")
	await _capture("art-reservoir-preview")
	game.reservoir.archive_found = true
	game._travel_region("station")
	_place(Vector2(7800, 900))
	await _frames(3)
	_check_pose("校准站")
	await _capture("art-station-preview")
	game.reservoir.cue.stop()
	game.road.cue.stop()
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print("Art preview: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
