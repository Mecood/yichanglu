extends Control

# Screen-space lead marker on the HUD layer: lighting never tints it and panels draw above it.
# Same value as game_ui.gd AMBER; game_ui preloads this script, so it is not preloaded back.
const AMBER := Color("c49a5d")
const OUTLINE := Color("20352e")
const Art := preload("res://scripts/art.gd")
const NAME_SIZE := 18
const DIAMOND := preload("res://assets/art/ui/icons/a-clue-diamond.png")
const ARROW := preload("res://assets/art/ui/icons/a-direction-arrow.png")

var game: Node
var mode: String = ""
var screen_point := Vector2.ZERO
var arrow_direction := Vector2.RIGHT

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE

func refresh() -> void:
	mode = ""
	var mark: Dictionary = game._lead_field_mark()
	if not mark.is_empty() and game._lead_focus_id(game.interaction_focus.target) != mark.target:
		var point: Vector2 = game.get_viewport().get_canvas_transform() * mark.anchor
		if mark.has("actor") and mark.actor.caption_visible():
			point.y = minf(point.y, caption_baseline(mark.actor) - Art.font().get_ascent(NAME_SIZE))
		var safe := safe_rect()
		if safe.has_point(point) and not _under_hud(point):
			mode = "marker"
			screen_point = point
		else:
			mode = "arrow"
			arrow_direction = safe.get_center().direction_to(point)
			screen_point = _edge_point(safe, point)
	queue_redraw()

func safe_rect() -> Rect2:
	var size := get_viewport_rect().size
	var bottom := size.y
	for panel: Control in game.hud_panels:
		var rect := panel.get_global_rect()
		if panel.visible and rect.position.y > size.y * 0.5:
			bottom = minf(bottom, rect.position.y)
	return Rect2(Vector2(40, 40), Vector2(size.x - 80, maxf(80.0, bottom - 64)))

func _under_hud(point: Vector2) -> bool:
	for panel: Control in game.hud_panels:
		if panel.visible and panel.get_global_rect().grow(6).has_point(point):
			return true
	return false

func _edge_point(safe: Rect2, point: Vector2) -> Vector2:
	var center := safe.get_center()
	var delta := point - center
	var scale := INF
	if absf(delta.x) > 0.001:
		scale = minf(scale, safe.size.x * 0.5 / absf(delta.x))
	if absf(delta.y) > 0.001:
		scale = minf(scale, safe.size.y * 0.5 / absf(delta.y))
	var edge := center + delta * minf(scale, 1.0)
	# Keep the arrow off the HUD corners: slide along the edge past the header and inventory blocks.
	var header: Rect2 = game.hud_panels[0].get_global_rect().grow(14)
	var inventory: Rect2 = game.hud_panels[1].get_global_rect().grow(14)
	for block: Rect2 in [header, inventory]:
		if not block.has_point(edge):
			continue
		if absf(edge.y - safe.position.y) < 1.0:
			edge.x = block.end.x + 6 if block == header else block.position.x - 6
		else:
			edge.y = block.end.y + 6
	return edge.clamp(safe.position, safe.end)

# The diamond's lower tip sits this many screen pixels above the target's top edge.
const MARK_GAP := 4.0

func marker_bottom() -> Vector2:
	return screen_point - Vector2(0, MARK_GAP)

func caption_baseline(actor: Node2D) -> float:
	return (game.get_viewport().get_canvas_transform() * actor.to_global(Vector2(0, -62))).y

# Resident names: same distance condition as before, drawn here above all scene props, untinted by world light.
func _draw_names() -> void:
	var font := Art.font()
	for body: Node in game.get_tree().get_nodes_in_group("resident_bodies"):
		if not body.has_method("caption_visible") or not body.caption_visible():
			continue
		var text: String = body.caption()
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE).x
		var at := Vector2((game.get_viewport().get_canvas_transform() * body.global_position).x - width * 0.5, caption_baseline(body))
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, 4, Color("08100fd0"))
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, Color("e4d3a4") if body.cooperation_available else Color("d9d3c2"))

func _draw() -> void:
	_draw_names()
	# A-family icons: the clue diamond sits with its lower tip on the target edge; the edge arrow turns to the target.
	if mode == "marker":
		var tip := marker_bottom()
		draw_texture_rect(DIAMOND, Rect2(tip - Vector2(11, 22), Vector2(22, 22)), false)
	elif mode == "arrow":
		draw_set_transform(screen_point, arrow_direction.angle() + PI * 0.5, Vector2.ONE)
		draw_texture_rect(ARROW, Rect2(Vector2(-11, -11), Vector2(22, 22)), false)
		draw_set_transform_matrix(Transform2D.IDENTITY)
