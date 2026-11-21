extends Node2D

# Decorative yard dressing (plants, stones, small props): depth-sorted like trees, no collision, never a blocker.
const Art := preload("res://scripts/art.gd")

var texture: Texture2D
var pivot: Vector2
var player: Node2D
var lift: float = 0.0

# pivot: foot point in image pixels (images are 2 px per world px). sort_y >= 0 sorts the piece on that depth line
# instead of its own foot, for things hung on a wall.
func _init(point: Vector2, image: Texture2D, foot_pivot: Vector2, actor: Node2D, sort_y: float = -1.0) -> void:
	position = point if sort_y < 0.0 else Vector2(point.x, sort_y)
	lift = 0.0 if sort_y < 0.0 else point.y - sort_y
	texture = image
	pivot = foot_pivot
	player = actor

func _ready() -> void:
	add_to_group("ground_cover")
	_process(0.0)

func _process(_delta: float) -> void:
	z_index = 3 if to_local(player.global_position).y < 0.0 else 1

func _draw() -> void:
	var size := texture.get_size() * 0.5
	if is_zero_approx(lift):
		Art.soft_shadow(self, Rect2(-size.x * 0.35, -4, size.x * 0.7, 8))
	draw_texture_rect(texture, Rect2(Vector2(0, lift) - pivot * 0.5, size), false)
