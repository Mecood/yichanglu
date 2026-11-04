extends Node2D

const Art := preload("res://scripts/art.gd")
const GameUI := preload("res://scripts/game_ui.gd")
var target: Dictionary = {}
var badge_style := GameUI.box(Color("e0d9c0"), Color("20352e"), 3)

func set_target(value: Dictionary) -> void:
	if target == value:
		return
	target = value
	visible = not target.is_empty()
	queue_redraw()

func badge_rect() -> Rect2:
	var rect: Rect2 = target.bounds.grow(4.0)
	var gap := 50.0 if target.kind == "activity" and target.id in ["resident", "keeper", "shen"] else 26.0
	return Rect2(Vector2(rect.get_center().x - 12, rect.position.y - gap), Vector2(24, 22))

func _draw() -> void:
	if target.is_empty():
		return
	var rect: Rect2 = target.bounds.grow(4.0)
	for corner: Vector2 in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
		var inward: Vector2 = (rect.get_center() - corner).sign()
		for width: float in [5.0, 2.0]:
			var tint := Color("20352e") if width == 5.0 else Color("eee3b8")
			draw_line(corner, corner + Vector2(inward.x * 9.0, 0), tint, width, true)
			draw_line(corner, corner + Vector2(0, inward.y * 9.0), tint, width, true)
	var badge := badge_rect()
	draw_style_box(badge_style, badge)
	draw_string(Art.font(), badge.position + Vector2(6, 17), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("20352e"))
