extends Node2D

# World-space ripples for the anomaly scanner (one expanding ring per sweep).
const PULSE := preload("res://assets/art/stage1/scanner-pulse.png")
var perception: Node

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(perception):
		return
	for sweep: Dictionary in perception.scans:
		var progress: float = clampf(sweep.age / 0.9, 0.0, 1.0)
		var radius: float = sweep.radius * progress
		# 1A scanner pulse decal (ring ~55 world radius at native size) grown to the sweep radius and faded out.
		var size: float = maxf(8.0, radius * 2.0 * (128.0 / 110.0))
		draw_texture_rect(PULSE, Rect2(sweep.origin - Vector2.ONE * size * 0.5, Vector2.ONE * size), false, Color(1, 1, 1, 0.85 * (1.0 - progress)))
