extends SceneTree

class FrameBoard extends Node2D:
	const Art := preload("res://scripts/art.gd")
	var font := SystemFont.new()
	func _ready() -> void:
		font.font_names = PackedStringArray(["Hiragino Sans GB"])
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 960, 600), Color("344e41"))
		draw_string(font, Vector2(32, 35), "行走图集 · 左侧实际尺寸 / 右侧二倍检视", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("dfd7bf"))
		for row in 4:
			for column in 4:
				var point := Vector2(75 + column * 220, 120 + row * 125)
				var direction: Vector2 = [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP][row]
				draw_line(Vector2(point.x - 35, point.y + 12), Vector2(point.x + 125, point.y + 12), Color("596d56"), 1)
				draw_set_transform(point)
				Art.hero(self, direction, (column + 0.1) / 0.67, true)
				draw_set_transform(point + Vector2(100, -12), 0, Vector2(2, 2))
				Art.hero(self, direction, (column + 0.1) / 0.67, true)
				draw_set_transform(Vector2.ZERO)

func _initialize() -> void:
	root.size = Vector2i(960, 600)
	call_deferred("_run")

func _run() -> void:
	var board := FrameBoard.new()
	root.add_child(board)
	await process_frame
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png("res://artifacts/character-frames-preview.png")
	print("Character contact sheet: ", error_string(result))
	quit(0 if result == OK else 1)
