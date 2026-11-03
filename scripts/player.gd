extends CharacterBody2D

const Art := preload("res://scripts/art.gd")

signal flashlight_changed(enabled: bool)

@export var speed: float = 210.0
var flashlight_on: bool = true
var movement_locked: bool = false
var carrying_weight: bool = false
var facing: Vector2 = Vector2.RIGHT
var walk_phase: float = 0.0
var beam_outline := PackedVector2Array()

func _physics_process(delta: float) -> void:
	if movement_locked:
		velocity = Vector2.ZERO
		_update_beam()
		queue_redraw()
		return
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * speed
	move_and_slide()
	if not direction.is_zero_approx():
		facing = direction
		walk_phase += delta * 12.0
	_update_beam()
	queue_redraw()

func _update_beam() -> void:
	beam_outline = PackedVector2Array([Vector2.ZERO])
	if not flashlight_on:
		return
	var space := get_world_2d().direct_space_state
	for index in 17:
		var direction := facing.rotated(lerpf(-0.34, 0.34, index / 16.0))
		var target := position + direction * 205.0
		var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(position, target, 1))
		beam_outline.append((hit.position if not hit.is_empty() else target) - position)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("flashlight") and not event.is_echo():
		flashlight_on = not flashlight_on
		flashlight_changed.emit(flashlight_on)
		queue_redraw()
		get_viewport().set_input_as_handled()

func _draw() -> void:
	if flashlight_on and beam_outline.size() >= 3:
		draw_colored_polygon(beam_outline, Color(0.94, 0.79, 0.43, 0.15))
	draw_set_transform(Vector2(0, 5), 0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 20, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	var behind: bool = absf(facing.y) >= absf(facing.x) and facing.y < 0.0
	if carrying_weight and behind:
		_draw_carried_weight()
	Art.hero(self, facing, walk_phase, velocity.length() > 1.0)
	if carrying_weight and not behind:
		_draw_carried_weight()

func _draw_carried_weight() -> void:
	var offset := Vector2(-18, -4) if facing.x < 0 else Vector2(18, -4)
	if absf(facing.y) >= absf(facing.x):
		offset = Vector2(16, -13) if facing.y < 0 else Vector2(15, -4)
	Art.iron_weight(self, offset, 28.0, false)
