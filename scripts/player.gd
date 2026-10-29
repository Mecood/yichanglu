extends CharacterBody2D

signal flashlight_changed(enabled: bool)

@export var speed: float = 210.0
var flashlight_on: bool = true
var movement_locked: bool = false
var facing: Vector2 = Vector2.RIGHT
var walk_phase: float = 0.0

func _physics_process(delta: float) -> void:
	if movement_locked:
		velocity = Vector2.ZERO
		queue_redraw()
		return
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * speed
	move_and_slide()
	if not direction.is_zero_approx():
		facing = direction
		walk_phase += delta * 12.0
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("flashlight") and not event.is_echo():
		flashlight_on = not flashlight_on
		flashlight_changed.emit(flashlight_on)
		queue_redraw()
		get_viewport().set_input_as_handled()

func _draw() -> void:
	if flashlight_on:
		var beam := PackedVector2Array([Vector2.ZERO, facing.rotated(-0.34) * 180.0, facing * 205.0, facing.rotated(0.34) * 180.0])
		draw_colored_polygon(beam, Color(0.94, 0.79, 0.43, 0.15))
	draw_set_transform(Vector2(0, 5), 0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 20, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	var stride := sin(walk_phase) * 3.0 if velocity.length() > 1.0 else 0.0
	draw_circle(Vector2(-7, 10 + stride), 5, Color("222f2c"))
	draw_circle(Vector2(7, 10 - stride), 5, Color("222f2c"))
	draw_circle(Vector2.ZERO, 14, Color("c4c8ac"))
	draw_circle(-facing * 8.0, 9, Color("687c6d"))
	draw_circle(facing * 5.0 + Vector2(0, -4), 8, Color("dfcaaa"))
	draw_line(facing * 13.0, facing * 23.0, Color("e3c279"), 5, true)
