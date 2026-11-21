extends StaticBody2D

const Art := preload("res://scripts/art.gd")
const Sheet := preload("res://scripts/art_regions.gd")
const RADIUS: float = 14.0
var canopy_alpha: float = 1.0
# Optional whole-tree image (2 px per world px, foot at override_pivot) drawn at its authored size;
# the foot, depth sorting and canopy fading stay as for atlas trees.
var texture_override: Texture2D
var override_pivot := Vector2.ZERO
var radius: float = RADIUS
@onready var player: CharacterBody2D = get_parent().get_node("Player")

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var collision := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	collision.shape = circle
	add_child(collision)
	add_to_group("tree_bodies")
	_process(0.0)

func _process(_delta: float) -> void:
	var local := to_local(player.global_position)
	var depth := 3 if local.y < 0.0 else 1
	var alpha: float = 0.55 if local.y < 0.0 and Rect2(-110, -208, 220, 216).has_point(local) else 1.0
	if z_index != depth or canopy_alpha != alpha:
		z_index = depth
		canopy_alpha = alpha
		queue_redraw()

func _draw() -> void:
	Art.soft_shadow(self, Rect2(-22, -2, 125, 44))
	draw_circle(Vector2.ZERO, 7.0, Color("61513b"))
	if texture_override != null:
		# Undo the node scale so the image keeps its manifest world size; the trunk collision keeps the old scale.
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE / scale)
		draw_texture_rect(texture_override, Rect2(-override_pivot * 0.5, texture_override.get_size() * 0.5), false, Color(1, 1, 1, canopy_alpha))
		draw_set_transform(Vector2.ZERO)
		return
	var index: int = 4 if int(position.x) % 3 == 0 else 5
	var region: Rect2 = Sheet.ENVIRONMENT_REGIONS[index]
	var size := region.size * (192.0 / region.size.y)
	Art.prop(self, index, Rect2(Vector2(-size.x * 0.5, 8.0 - size.y), size), Color(1, 1, 1, canopy_alpha))

func blocks_point(point: Vector2) -> bool:
	return point.distance_to(global_position) < radius * global_scale.x + 13.0
