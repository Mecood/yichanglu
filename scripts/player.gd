extends CharacterBody2D

const Art := preload("res://scripts/art.gd")

signal flashlight_changed(enabled: bool)

@export var speed: float = 210.0
var flashlight_on: bool = true
var movement_locked: bool = false
# Spirit sight slows the walk (x0.75); 1.0 otherwise.
var speed_multiplier: float = 1.0
var carrying_weight: bool = false
var facing: Vector2 = Vector2.RIGHT
var walk_phase: float = 0.0
var beam_outline := PackedVector2Array()
var beam_light := PointLight2D.new()

func _ready() -> void:
	beam_light.texture = Art.soft_disc(Color.WHITE)
	beam_light.offset = Vector2(72, 0)
	beam_light.texture_scale = 0.9
	beam_light.scale = Vector2(1.05, 0.6)
	beam_light.color = Color(1.0, 0.84, 0.61)
	beam_light.energy = 1.15
	beam_light.shadow_enabled = true
	beam_light.shadow_item_cull_mask = 2
	beam_light.shadow_filter = Light2D.SHADOW_FILTER_PCF5
	add_child(beam_light)

func _physics_process(delta: float) -> void:
	if movement_locked:
		velocity = Vector2.ZERO
		_update_beam()
		queue_redraw()
		return
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * speed * speed_multiplier
	move_and_slide()
	if not direction.is_zero_approx():
		facing = direction
		walk_phase += delta * 12.0
	_update_beam()
	queue_redraw()

func _update_beam() -> void:
	beam_light.enabled = flashlight_on
	beam_light.rotation = facing.angle()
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
	Art.soft_shadow(self, Rect2(-16, 2, 45, 22))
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
