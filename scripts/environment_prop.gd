extends StaticBody2D

var bounds: Rect2
var footprint: Rect2
var player: CharacterBody2D
var painter: Callable
var present := true

func _init(point: Vector2, image_bounds: Rect2, base: Rect2, actor: CharacterBody2D, drawing: Callable) -> void:
	position = point
	bounds = image_bounds
	footprint = base
	player = actor
	painter = drawing

func _ready() -> void:
	collision_layer = 1 if present else 0
	collision_mask = 0
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = footprint.size
	collision.shape = shape
	collision.position = footprint.get_center()
	add_child(collision)
	add_to_group("prop_bodies")
	_process(0.0)

func set_present(value: bool) -> void:
	if present == value:
		return
	present = value
	visible = value
	set_deferred("collision_layer", 1 if value else 0)
	if value and is_inside_tree():
		_process(0.0)

func _process(_delta: float) -> void:
	if not present:
		return
	var local := to_local(player.global_position)
	z_index = 3 if local.y < bounds.end.y else 1
	modulate.a = 0.6 if z_index == 3 and bounds.intersects(Rect2(local - Vector2(20, 44), Vector2(40, 56))) else 1.0
	queue_redraw()

func _draw() -> void:
	draw_ellipse(Vector2(footprint.get_center().x + 2, footprint.end.y + 3), footprint.size.x * 0.6, 4.0, Color(0.03, 0.07, 0.05, 0.25))
	painter.call(self)

func blocks_point(point: Vector2) -> bool:
	var local := to_local(point)
	return present and local.distance_to(local.clamp(footprint.position, footprint.end)) < 13.0

func can_interact(point: Vector2, reach: float) -> bool:
	if not present or point.distance_to(global_position) > reach:
		return false
	var ray := PhysicsRayQueryParameters2D.create(point, global_position, 1)
	ray.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()
