extends CharacterBody2D

# PushCrate: a solid iron crate the player can push by walking into it. Counts as a
# heavy puzzle actor so a crate left on a workshop scale keeps it loaded.
const PuzzleActor := preload("res://scripts/puzzle_actor.gd")
const TEXTURE := preload("res://assets/art/stage1/push-crate.png")
# Corner contact reaches ~31px centre distance; 30.0 deadlocks diagonal pushes.
const PUSH_RANGE := 34.0
const PUSH_ANGLE := deg_to_rad(60.0)
const PUSH_FACTOR := 0.9
const PULL_STEP := 22.0
const LOAD_RADIUS := 30.0

var home: Vector2
var player: CharacterBody2D

func _init(point: Vector2 = Vector2.ZERO, actor: CharacterBody2D = null) -> void:
	position = point
	home = point
	player = actor

func _ready() -> void:
	collision_layer = 1
	collision_mask = 1
	add_to_group("push_crates")
	var shape := RectangleShape2D.new()
	shape.size = Vector2(30, 18)
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = Vector2(0, -9)
	add_child(collision)
	PuzzleActor.register(self, ["heavy_lift"], 1.0)
	if player == null:
		player = get_tree().get_first_node_in_group("players")

func _physics_process(_delta: float) -> void:
	velocity = _pushed_velocity()
	move_and_slide()

func _pushed_velocity() -> Vector2:
	if not is_instance_valid(player) or player.velocity.length() <= 1.0:
		return Vector2.ZERO
	var toward: Vector2 = global_position - player.global_position
	if toward.length() >= PUSH_RANGE:
		return Vector2.ZERO
	if player.velocity.normalized().angle_to(toward) > PUSH_ANGLE:
		return Vector2.ZERO
	return player.velocity * PUSH_FACTOR

# E-grab alternative: drag the crate a short step toward point if the way is clear.
func pull_toward(point: Vector2) -> void:
	var step := point - global_position
	if step.length() > PULL_STEP:
		step = step.normalized() * PULL_STEP
	move_and_collide(step)

func reset() -> void:
	global_position = home
	velocity = Vector2.ZERO

func _draw() -> void:
	# push-crate.png is authored at 2 px per world unit; pivot is the foot centre.
	var size := Vector2(TEXTURE.get_size()) / 2.0
	draw_texture_rect(TEXTURE, Rect2(-size.x / 2.0, -size.y, size.x, size.y), false)
