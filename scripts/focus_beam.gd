extends Node2D

# Investigator flashlight focus: with the light on and no tool selected, holding the left button gathers the beam
# into a narrow cone. Heat climbs while focused and cools on release; at 100 the lamp must cool to the release
# level before focusing again. Shades (and later mechanisms) ask beam_hits() whether a point is in the cone.
var game: Node
var player: CharacterBody2D
var heat: float = 0.0
var overheated: bool = false
var focusing: bool = false
var held_override = null

func setup(owner_game: Node) -> void:
	game = owner_game
	player = game.player
	add_to_group("focus_beams")
	z_index = 3

func settings() -> Dictionary:
	return game.party.lead().loadout.focus_settings()

func wants_focus() -> bool:
	if held_override != null:
		return bool(held_override)
	return Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)

func can_focus() -> bool:
	return player.flashlight_on and game.selected_tool == "none" and not game.prologue.active and not game.road.travelling and not game._lead_blocked() and not player.movement_locked and game.party.lead().skills.is_unlocked("focus_beam")

func tick(delta: float) -> void:
	var config := settings()
	focusing = not overheated and can_focus() and wants_focus()
	if focusing:
		heat = minf(100.0, heat + float(config.get("heat_per_second", 35.0)) * delta)
		if heat >= 100.0:
			overheated = true
	else:
		heat = maxf(0.0, heat - float(config.get("cool_per_second", 25.0)) * delta)
		if overheated and heat <= float(config.get("overheat_release", 40.0)):
			overheated = false
	set_meta("stability_drain", float(config.get("stability_drain", 30.0)))
	player.beam_light.energy = 1.9 if focusing else 1.15
	player.beam_light.scale = Vector2(1.35, 0.38) if focusing else Vector2(1.05, 0.6)
	global_position = player.global_position
	queue_redraw()

func _process(delta: float) -> void:
	if is_instance_valid(game) and game.session_ready:
		tick(delta)

func beam_hits(point: Vector2) -> bool:
	if not focusing:
		return false
	var config := settings()
	var offset := point - player.global_position
	if offset.length() > float(config.get("range", 300.0)) or offset.length() < 1.0:
		return false
	return absf(rad_to_deg(player.facing.angle_to(offset))) <= float(config.get("cone_degrees", 28.0)) * 0.5

func _draw() -> void:
	if not focusing:
		return
	var config := settings()
	var reach: float = float(config.get("range", 300.0))
	var half: float = deg_to_rad(float(config.get("cone_degrees", 28.0)) * 0.5)
	var angle: float = player.facing.angle()
	var cone := PackedVector2Array([Vector2.ZERO, Vector2.from_angle(angle - half) * reach, Vector2.from_angle(angle) * reach * 1.02, Vector2.from_angle(angle + half) * reach])
	draw_colored_polygon(cone, Color(1.0, 0.88, 0.62, 0.07))
