extends StaticBody2D

const Art := preload("res://scripts/art.gd")
const RADIUS: float = 12.0
signal relocated
var display_name: String = ""
var portrait_index: int = 0
var cooperation_available: bool = false
var facing_index := 0
var idle_phase := 0.0
@onready var player: CharacterBody2D = get_parent().get_parent().get_node("Player")

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	collision_layer = 1
	collision_mask = 0
	var collision := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = RADIUS
	collision.shape = circle
	add_child(collision)
	add_to_group("resident_bodies")

func relocate(point: Vector2) -> void:
	if position == point:
		return
	position = point
	# 先保护新占地，再由上层事件记录观察并自动保存。
	relocated.emit()

func _process(delta: float) -> void:
	face_player()
	if not Art.reduced_motion:
		idle_phase = fmod(idle_phase + delta * 1.8, TAU)
	z_index = 3 if global_position.y > player.global_position.y else 1
	queue_redraw()

func face_player() -> void:
	if can_interact(player.global_position, 96.0):
		var offset := player.global_position - global_position
		var horizontal := 1 if offset.x < 0.0 else 2
		var vertical := 3 if offset.y < 0.0 else 0
		if facing_index not in [horizontal, vertical]:
			facing_index = horizontal if absf(offset.x) > absf(offset.y) else vertical
		elif absf(offset.x) > absf(offset.y) * 1.15:
			facing_index = horizontal
		elif absf(offset.y) > absf(offset.x) * 1.15:
			facing_index = vertical
	queue_redraw()

func _draw() -> void:
	Art.resident(self, portrait_index, Vector2.ZERO, facing_index, idle_phase)

# The name caption is drawn on the screen layer (lead_marker.gd) so props never cover it and lighting never tints it.
var targeted: bool = false

func caption_visible() -> bool:
	return targeted and is_visible_in_tree() and global_position.distance_to(player.global_position) <= 150.0

func caption() -> String:
	return display_name + (" · 同行" if cooperation_available else "")

# Local y of the head top (66 tall, feet at +12); the screen-layer caption above it is handled by lead_marker.gd.
func mark_top() -> float:
	return -54.0

func can_interact(point: Vector2, reach: float = 68.0) -> bool:
	if point.distance_to(global_position) > reach:
		return false
	var ray := PhysicsRayQueryParameters2D.create(point, global_position, 1)
	ray.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()

func blocks_point(point: Vector2) -> bool:
	return point.distance_to(global_position) < RADIUS + 13.0
