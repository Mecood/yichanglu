extends Node2D

const Art := preload("res://scripts/art.gd")

signal changed(remaining: int)
signal feedback(message: String)

const CAPACITY: int = 3
const REACH: float = 95.0
const RECOVER_REACH: float = 52.0

@onready var player: CharacterBody2D = $"../Player"
var points: Dictionary = {}
# Beacon count comes from the lead member's loadout (data/items.json anchor_beacon.capacity).
var capacity: int = CAPACITY
# Each placed beacon holds a phase-anchor ring: mechanisms read it, shades will not step inside.
const ANCHOR_RADIUS: float = 85.0
var preview_enabled: bool = true
var pending_placement: bool = false
var pending_point: Vector2
var font: Font

func _ready() -> void:
	add_to_group("anchor_fields")
	var unlit := CanvasItemMaterial.new()
	unlit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unlit
	font = Art.font()

func _physics_process(_delta: float) -> void:
	if pending_placement:
		pending_placement = false
		try_place(pending_point)
	queue_redraw()

func placement_error(point: Vector2) -> String:
	if points.size() >= capacity:
		return "三个标记都已放出。靠近旧标记，按 E 回收。"
	if player.position.distance_to(point) > REACH:
		return "太远了，请走近一些再放置标记。"
	if player.position.distance_to(point) < 20.0:
		return "请把标记放在身旁的地面上。"
	if not get_parent().walkable_position(point):
		return "这里不是可行走的空地，请换个位置放置标记。"
	var space := get_world_2d().direct_space_state
	var shape := CircleShape2D.new()
	shape.radius = 9.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, point)
	query.collision_mask = 1
	if not space.intersect_shape(query, 1).is_empty():
		return "这里有障碍物，请选择空地。"
	var ray := PhysicsRayQueryParameters2D.create(player.position, point, 1)
	if not space.intersect_ray(ray).is_empty():
		return "无法隔着障碍物放置标记。"
	for existing: Vector2 in points.values():
		if existing.distance_to(point) < 24.0:
			return "这里已经有标记了，请留开一点距离。"
	return ""

func try_place(point: Vector2) -> bool:
	if get_tree().paused or player.movement_locked or not preview_enabled:
		return false
	var error := placement_error(point)
	if not error.is_empty():
		feedback.emit(error)
		return false
	for marker_id in range(1, capacity + 1):
		if not points.has(marker_id):
			points[marker_id] = point
			changed.emit(capacity - points.size())
			feedback.emit("已放置标记 %d；它会留在这块地面上。" % marker_id)
			queue_redraw()
			return true
	return false

func nearest_marker() -> int:
	var nearest: int = -1
	var distance: float = RECOVER_REACH
	for marker_id: int in points:
		var candidate: float = player.position.distance_to(points[marker_id])
		if candidate <= distance:
			var ray := PhysicsRayQueryParameters2D.create(player.position, points[marker_id], 1)
			if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
				continue
			nearest = marker_id
			distance = candidate
	return nearest

func recover_nearby() -> bool:
	if get_tree().paused or player.movement_locked:
		return false
	var marker_id := nearest_marker()
	if marker_id < 0:
		return false
	points.erase(marker_id)
	changed.emit(capacity - points.size())
	feedback.emit("已回收标记 %d，可以再次使用。" % marker_id)
	queue_redraw()
	return true

func anchors(point: Vector2) -> bool:
	for marker_id: int in points:
		if points[marker_id].distance_to(point) < ANCHOR_RADIUS:
			return true
	return false

const BEACON_OFF := preload("res://assets/art/stage1/anchor-beacon-off.png")
const BEACON_ON := preload("res://assets/art/stage1/anchor-beacon-on.png")
const RING := preload("res://assets/art/stage1/anchor-ring.png")
var lights: Dictionary = {}

# Small warm core light per placed beacon (1A: core at foot (0,-30), tiny radius).
func _sync_lights() -> void:
	for marker_id: int in lights.keys():
		if not points.has(marker_id):
			lights[marker_id].queue_free()
			lights.erase(marker_id)
	for marker_id: int in points:
		if not lights.has(marker_id):
			var light := PointLight2D.new()
			light.texture = Art.soft_disc(Color.WHITE)
			light.color = Color("d7aa67")
			light.energy = 0.9
			light.texture_scale = 0.13
			add_child(light)
			lights[marker_id] = light
		lights[marker_id].position = points[marker_id] + Vector2(0, -30)

func _draw() -> void:
	_sync_lights()
	for marker_id: int in points:
		var point: Vector2 = points[marker_id]
		# 1A ring decal (ring art ~55 world radius at native scale) stretched to the 85-unit anchor radius.
		var ring_size: float = ANCHOR_RADIUS * 2.0 * (128.0 / 110.0)
		draw_texture_rect(RING, Rect2(point - Vector2.ONE * ring_size * 0.5, Vector2.ONE * ring_size), false, Color(1, 1, 1, 0.8))
		draw_texture_rect(BEACON_ON, Rect2(point - Vector2(16, 40), Vector2(32, 44)), false)
		draw_string(font, point + Vector2(10, -34), str(marker_id), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("fff1c6"))
