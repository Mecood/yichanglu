extends Node2D

const Art := preload("res://scripts/art.gd")
const GameUI := preload("res://scripts/game_ui.gd")
var target: Dictionary = {}
const TAG := preload("res://assets/art/ui/hud2-interaction-tag-9slice.png")
const KEYCAP := preload("res://assets/art/ui/hud2-keycap-9slice.png")
const INK := Color("211e1b")
const PALE := Color("eae3d5")
var tag_style := _nine(TAG)
var key_style := _nine(KEYCAP)

static func _nine(texture: Texture2D) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = texture
	for side: int in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_texture_margin(side, 12)
	return style

func _ready() -> void:
	var unlit := CanvasItemMaterial.new()
	unlit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unlit

func set_target(value: Dictionary) -> void:
	if target == value:
		if target.get("kind") == "prologue":
			queue_redraw()
		return
	target = value
	visible = not target.is_empty()
	queue_redraw()

func badge_rect() -> Rect2:
	if target.kind == "prologue":
		var pixel := 1.0 / (get_viewport().get_stretch_transform() * get_global_transform_with_canvas()).get_scale().x
		var size := Vector2(18, 20) * (1.25 if target.large_text else 1.0) * pixel
		return Rect2(target.badge_point - size * 0.5, size)
	var rect: Rect2 = target.bounds.grow(4.0)
	var gap := 50.0 if target.kind == "activity" and target.id in ["resident", "keeper", "shen", "liaison"] else 26.0
	return Rect2(Vector2(rect.get_center().x - 12, rect.position.y - gap), Vector2(24, 22))

func _draw() -> void:
	if target.is_empty():
		return
	if target.kind == "prologue":
		_draw_opening()
		return
	var rect: Rect2 = target.bounds.grow(4.0)
	for corner: Vector2 in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
		var inward: Vector2 = (rect.get_center() - corner).sign()
		for width: float in [5.0, 2.0]:
			var tint := INK if width == 5.0 else PALE
			draw_line(corner, corner + Vector2(inward.x * 9.0, 0), tint, width, true)
			draw_line(corner, corner + Vector2(0, inward.y * 9.0), tint, width, true)
	_draw_tag(badge_rect())

func _draw_opening() -> void:
	var pixel := 1.0 / (get_viewport().get_stretch_transform() * get_global_transform_with_canvas()).get_scale().x
	var rect: Rect2 = target.bounds.grow(pixel)
	var length := minf(3.0 * pixel, minf(rect.size.x, rect.size.y) * 0.25)
	for corner: Vector2 in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
		var inward: Vector2 = (rect.get_center() - corner).sign()
		for width: float in [3.0, 1.2]:
			var tint := INK if width == 3.0 else PALE
			draw_line(corner, corner + Vector2(inward.x * length, 0), tint, width * pixel, true)
			draw_line(corner, corner + Vector2(0, inward.y * length), tint, width * pixel, true)
	_draw_tag(badge_rect())

# HUD v2 interaction tag drawn in screen pixels at the badge corner: dark E key cap plus the action words.
func _draw_tag(world_badge: Rect2) -> void:
	var font := Art.font()
	var words: String = str(target.get("label", ""))
	var width: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var tag := Rect2(Vector2.ZERO, Vector2(width + 64.0 if not words.is_empty() else 42.0, 42))
	# Laid out in HUD (logical screen) pixels and kept inside the window when the target sits near an edge.
	var canvas := get_global_transform_with_canvas()
	var view := get_viewport_rect().size
	var origin: Vector2 = canvas * world_badge.position - Vector2(6, 8)
	origin = Vector2(clampf(origin.x, 8.0, view.x - tag.size.x - 8.0), clampf(origin.y, 8.0, view.y - tag.size.y - 8.0)).round()
	draw_set_transform_matrix(canvas.affine_inverse() * Transform2D(0.0, origin))
	draw_style_box(tag_style, tag)
	var key := Rect2(Vector2(8, 8), Vector2(26, 26))
	draw_style_box(key_style, key)
	var e_width := font.get_string_size("E", HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	draw_string(font, Vector2(key.get_center().x - e_width * 0.5, key.get_center().y + (font.get_ascent(16) - font.get_descent(16)) * 0.5), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, PALE)
	if not words.is_empty():
		draw_string(font, Vector2(42, 21 + (font.get_ascent(18) - font.get_descent(18)) * 0.5), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, INK)
	draw_set_transform_matrix(Transform2D.IDENTITY)
