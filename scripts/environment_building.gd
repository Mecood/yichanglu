extends Node2D

const Sheet := preload("res://scripts/art_regions.gd")
var footprint := Rect2()
var art_index: int = 0
var player: CharacterBody2D
var roof: Sprite2D
var facade: Sprite2D

func _ready() -> void:
	position = Vector2(footprint.get_center().x, footprint.end.y)
	var source: Rect2 = Sheet.ENVIRONMENT_REGIONS[art_index]
	var split := roundf(source.size.y * 2.0 / 3.0)
	var factor := footprint.size.x / source.size.x
	roof = _part(Rect2(source.position, Vector2(source.size.x, split)), Vector2(-footprint.size.x * 0.5, -source.size.y * factor), factor)
	facade = _part(Rect2(source.position + Vector2(0, split), Vector2(source.size.x, source.size.y - split)), Vector2(-footprint.size.x * 0.5, -(source.size.y - split) * factor), factor)
	add_to_group("environment_buildings")
	_process(0.0)

func _part(region: Rect2, point: Vector2, factor: float) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = Sheet.ENVIRONMENT
	sprite.region_enabled = true
	sprite.region_rect = region
	sprite.region_filter_clip_enabled = true
	sprite.centered = false
	sprite.position = point
	sprite.scale = Vector2.ONE * factor
	add_child(sprite)
	return sprite

func _process(_delta: float) -> void:
	var local := to_local(player.global_position)
	var depth := 3 if local.y < 0.0 else 1
	if roof.z_index != depth:
		roof.z_index = depth
		facade.z_index = depth
	var actor := Rect2(local - Vector2(20, 44), Vector2(40, 56))
	var roof_rect := Rect2(roof.position, roof.region_rect.size * roof.scale)
	var alpha: float = 0.55 if local.y < 0.0 and roof_rect.intersects(actor) else 1.0
	if roof.modulate.a != alpha:
		roof.modulate.a = alpha

func _draw() -> void:
	preload("res://scripts/art.gd").soft_shadow(self, Rect2(Vector2(-footprint.size.x * 0.48 + 14, -footprint.size.y * 0.20), Vector2(footprint.size.x * 1.1, footprint.size.y * 0.48)))
