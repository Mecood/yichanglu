extends StaticBody2D

const Art := preload("res://scripts/art.gd")
const Sheet := preload("res://scripts/art_regions.gd")
const RADIUS: float = 14.0
var canopy_alpha: float = 1.0
@onready var player: CharacterBody2D = get_parent().get_node("Player")

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var collision := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = RADIUS
	collision.shape = circle
	add_child(collision)
	add_to_group("tree_bodies")
	_process(0.0)

func _process(_delta: float) -> void:
	var local := to_local(player.global_position)
	var depth := 3 if local.y < 0.0 else 1
	var alpha: float = 0.55 if local.y < 0.0 and Rect2(-80, -144, 160, 152).has_point(local) else 1.0
	if z_index != depth or canopy_alpha != alpha:
		z_index = depth
		canopy_alpha = alpha
		queue_redraw()

func _draw() -> void:
	draw_ellipse(Vector2(6, 7), 40.0, 14.0, Color(0.05, 0.12, 0.08, 0.2))
	draw_circle(Vector2.ZERO, 7.0, Color("61513b"))
	var index: int = 4 if int(position.x) % 3 == 0 else 5
	var region: Rect2 = Sheet.ENVIRONMENT_REGIONS[index]
	var size := region.size * (140.0 / region.size.y)
	Art.prop(self, index, Rect2(Vector2(-size.x * 0.5, 8.0 - size.y), size), Color(1, 1, 1, canopy_alpha))

func blocks_point(point: Vector2) -> bool:
	return point.distance_to(global_position) < RADIUS + 13.0
