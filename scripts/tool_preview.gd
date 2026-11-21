extends Node2D

@onready var game: Node2D = get_parent().get_parent()
@onready var player: CharacterBody2D = get_parent().get_node("Player")
var pointer_position := Vector2(-1, -1)
var active := false
var valid := false
var target := Vector2.ZERO
var reach := 0.0
var error := ""

func _ready() -> void:
	var unlit := CanvasItemMaterial.new()
	unlit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unlit
	process_physics_priority = 3

func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		pointer_position = event.position

func _physics_process(_delta: float) -> void:
	active = false
	valid = false
	error = ""
	queue_redraw()
	if game.prologue.active or get_tree().paused or player.movement_locked or game.selected_tool not in ["marker", "meter"]:
		return
	if not get_viewport_rect().has_point(pointer_position):
		return
	for panel: Control in game.hud_panels:
		if panel.is_visible_in_tree() and panel.get_global_rect().has_point(pointer_position):
			return
	active = true
	target = get_canvas_transform().affine_inverse() * pointer_position
	if game.selected_tool == "marker":
		reach = game.markers.REACH
		error = game.markers.placement_error(target)
	else:
		reach = game._meter_range()
		error = game._meter_reading(target).get("error", "")
	valid = error.is_empty()

func _draw() -> void:
	if not active:
		return
	draw_arc(player.position, reach, 0.0, TAU, 64, Color(0.62, 0.72, 0.68, 0.38), 1.0, true)
	if valid:
		draw_arc(target, 12.0, 0.0, TAU, 32, Color("c9d6ae"), 2.0, true)
	else:
		draw_line(target - Vector2(8, 8), target + Vector2(8, 8), Color("da9a87"), 2.0, true)
		draw_line(target - Vector2(8, -8), target + Vector2(8, -8), Color("da9a87"), 2.0, true)
