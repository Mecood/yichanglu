extends LightOccluder2D

@onready var collision: CollisionShape2D = get_parent()
@onready var body: CollisionObject2D = collision.get_parent()

func _ready() -> void:
	occluder_light_mask = 2
	occluder = OccluderPolygon2D.new()
	var outline := PackedVector2Array()
	if collision.shape is RectangleShape2D:
		var rect := Rect2(-collision.shape.size * 0.5, collision.shape.size)
		outline = PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
	elif collision.shape is CircleShape2D:
		for index in 16:
			outline.append(Vector2.RIGHT.rotated(TAU * index / 16.0) * collision.shape.radius)
	occluder.polygon = outline
	_process(0.0)

func _process(_delta: float) -> void:
	visible = not collision.disabled and (body.collision_layer & 1) != 0
