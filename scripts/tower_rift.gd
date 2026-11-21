extends Node2D

# TowerRift: the leaking fissure under the old courtyard water tower. Visible as a
# faint distortion normally and clear under spirit sight; suppressed by a focused
# beam plus an anchored beacon.
const Art := preload("res://scripts/art.gd")
const TEXTURE := preload("res://assets/art/stage1/tower-rift.png")
const TEXTURE_OFF := preload("res://assets/art/stage1/tower-rift-suppressed.png")
const NORMAL_ALPHA := 0.5
const SIGHT_ALPHA := 0.9

var reveal: float = 0.0
var scan_left: float = 0.0
var progress: float = 0.0
var suppressed: bool = false
var phase: float = 0.0

func _ready() -> void:
	add_to_group("occult_reveal")

func set_reveal(intensity: float) -> void:
	reveal = clampf(intensity, 0.0, 1.0)

func scan_reveal(seconds: float) -> void:
	scan_left = maxf(scan_left, seconds)

func _process(delta: float) -> void:
	scan_left = maxf(0.0, scan_left - delta)
	if not Art.reduced_motion:
		phase += delta
	queue_redraw()

func _draw() -> void:
	var rect := Rect2(-48, -20, 96, 40)
	if suppressed:
		draw_texture_rect(TEXTURE_OFF, rect, false)
		return
	var shown := maxf(NORMAL_ALPHA, reveal * SIGHT_ALPHA)
	if scan_left > 0.0:
		shown = maxf(shown, 0.7)
	draw_texture_rect(TEXTURE, rect, false, Color(1.0, 1.0, 1.0, shown))
	var breath: float = 0.2 + 0.1 * sin(phase * 0.8)
	draw_texture_rect(TEXTURE, rect, false, Color(0.55, 0.85, 0.85, breath * shown))
