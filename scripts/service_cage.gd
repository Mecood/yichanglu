extends Node2D

const Art := preload("res://scripts/art.gd")
const EnvironmentProp := preload("res://scripts/environment_prop.gd")
const DEFAULTS := {"receiver_target": "bridge", "latched": false, "cache_taken": false}
const WALLS: Array[Rect2] = [Rect2(2120, 820, 340, 18), Rect2(2442, 820, 18, 240), Rect2(2120, 1042, 340, 18), Rect2(2120, 820, 18, 80), Rect2(2120, 980, 18, 80)]
const GATE := Rect2(2120, 900, 18, 80)
const RECEIVER := Vector2(2260, 940)
const POINTS := {"reservoir_service_route": Vector2(1880, 1360), "reservoir_service_cache": Vector2(2300, 900), "reservoir_service_latch": Vector2(2380, 1000)}
const NAMES := {"reservoir_service_route": "切换回声分线器", "reservoir_service_cache": "取回备用远距接收头", "reservoir_service_latch": "挂上 / 释放内侧撑杆"}

signal changed(message: String)
signal observed(id: String, text: String)
signal latch_changed

var receiver_target: String = "bridge"
var latched: bool = false
var cache_taken: bool = false
var remaining: float = 0.0
var gate_open: bool = false
var gate_shape: CollisionShape2D
var props: Dictionary = {}

func _ready() -> void:
	for rect in WALLS:
		_add_collision(rect)
	gate_shape = _add_collision(GATE)
	for id: String in POINTS:
		var bounds := Rect2(-20, -30, 40, 60)
		var footprint := Rect2(-14, 12, 28, 16)
		if id == "reservoir_service_latch":
			bounds = Rect2(-23, -23, 46, 46)
			footprint = Rect2(-17, 8, 34, 13)
		elif id == "reservoir_service_cache":
			bounds = Rect2(-28, -20, 56, 40)
			footprint = Rect2(-23, -2, 46, 14)
		props[id] = EnvironmentProp.new(POINTS[id], bounds, footprint, get_parent().player, _draw_prop.bind(id))
		add_child(props[id])
	process_physics_priority = 3

func _add_collision(rect: Rect2) -> CollisionShape2D:
	var body := StaticBody2D.new()
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	collision.shape = shape
	body.position = rect.get_center()
	body.add_child(collision)
	add_child(body)
	return collision

func _physics_process(delta: float) -> void:
	var player: CharacterBody2D = get_parent().player
	remaining = maxf(0.0, remaining - delta)
	var occupied: bool = GATE.grow(16).has_point(to_local(player.global_position))
	var desired: bool = latched or remaining > 0.0 or gate_open and occupied
	if gate_open != desired:
		gate_open = desired
		gate_shape.set_deferred("disabled", gate_open)
	queue_redraw()

func receive_echo() -> void:
	remaining = 6.0
	observed.emit("echo_service", "回声沿发送时分线器的接线抵达检修笼，接收端获得回声窗口；桥闸的响应没有被刷新。")

func nearby_activity(global_point: Vector2) -> String:
	var local := to_local(global_point)
	var nearest := ""
	var distance := INF
	for id: String in POINTS:
		var candidate: float = local.distance_to(POINTS[id])
		if candidate > 70.0 or candidate >= distance:
			continue
		if props[id].can_interact(global_point, 70.0):
			nearest = id
			distance = candidate
	return nearest

func activity_name(id: String) -> String:
	match id:
		"reservoir_service_route":
			return "把回声分线器接向检修笼" if receiver_target == "bridge" else "把回声分线器接回桥闸"
		"reservoir_service_latch":
			return "释放内侧撑杆" if latched else "挂上内侧撑杆"
		"reservoir_service_cache":
			return "检查接收头空箱" if cache_taken else str(NAMES[id])
	return str(NAMES[id])

func interact(id: String) -> void:
	match id:
		"reservoir_service_route":
			receiver_target = "service" if receiver_target == "bridge" else "bridge"
			observed.emit("service_route_" + receiver_target, "回声分线器已接向" + ("检修笼。" if receiver_target == "service" else "桥闸。") + "已发出的信号仍按原目标抵达。")
			changed.emit("分线器接向" + ("检修笼。敲任一岸的钟，观察笼旁收音台。" if receiver_target == "service" else "桥闸。两岸恢复原来的对岸响应。"))
		"reservoir_service_cache":
			if cache_taken:
				changed.emit("备用接收头已取走，不会重复获得。可到据点给测距器加装。")
				return
			cache_taken = true
			observed.emit("service_cache", "已从检修笼取回备用远距接收头。可在据点给测距器加装；没有测距器也可先保留。")
			changed.emit("取得远距接收头。内侧撑杆可保持笼门，避免等下一次回声。")
		"reservoir_service_latch":
			latched = not latched
			latch_changed.emit()
			observed.emit("service_latch_" + str(latched), "检修笼撑杆已" + ("挂上，人员无需等待回声即可出入。" if latched else "释放，笼门重新依赖回声窗口；内侧仍可操作。"))
			changed.emit("撑杆已" + ("挂上。周弥来到笼外检查，笼门保持打开。" if latched else "释放。周弥回到东岸岗位，笼内仍可重新挂上。"))

func clear_transient() -> void:
	remaining = 0.0
	gate_open = latched
	gate_shape.set_deferred("disabled", gate_open)
	queue_redraw()

func walkable_position(local: Vector2) -> bool:
	for rect in WALLS:
		if rect.grow(14).has_point(local):
			return false
	return gate_open or not GATE.grow(14).has_point(local)

func to_data() -> Dictionary:
	return {"receiver_target": receiver_target, "latched": latched, "cache_taken": cache_taken}

func from_data(data: Dictionary) -> void:
	receiver_target = data.receiver_target
	latched = data.latched
	cache_taken = data.cache_taken
	clear_transient()
	latch_changed.emit()

static func valid_data(data: Variant) -> bool:
	return data is Dictionary and data.get("receiver_target") in ["bridge", "service"] and data.get("latched") is bool and data.get("cache_taken") is bool

func _draw() -> void:
	var cable := PackedVector2Array([POINTS.reservoir_service_route, Vector2(2000, 1360), Vector2(2000, 940), RECEIVER])
	draw_polyline(cable, Color("283b36"), 5.0, true)
	draw_polyline(cable, Color("9a956c"), 1.5, true)
	draw_rect(Rect2(2116, 820, 348, 247), Color(0.06, 0.1, 0.08, 0.25))
	Art.surface(self, Rect2(2120, 820, 340, 240), Color("5c6758"), 411)
	for rect in WALLS:
		_draw_fence(rect, Color("8a8e79"))
	Art.sliding_gate(self, GATE, gate_open, Color("c1aa70"))
	draw_rect(Rect2(2107, 917, 6, 42), Color("abc8b2") if gate_open else Color("c5a65f"))
	Art.receiver(self, RECEIVER, remaining, 6.0, 40.0, Color("e0d7a7"))
	var font := Art.font()
	var status := "撑杆固定" if latched else ("响应 %.1f 秒" % remaining if remaining > 0.0 else ("防夹保持" if gate_open else "等待回声"))
	draw_string(font, Vector2(2150, 785), "检修笼 · " + status, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("e0dac4"))
	draw_string(font, Vector2(1780, 1420), "分线器 → " + ("桥闸" if receiver_target == "bridge" else "检修笼"), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("e0dac4"))
	draw_string(font, POINTS.reservoir_service_latch + Vector2(-25, 45), "内侧撑杆", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("e0dac4"))

func _draw_prop(canvas: CanvasItem, id: String) -> void:
	if id == "reservoir_service_route":
		Art.prop(canvas, 10, Rect2(-20, -30, 40, 60))
	elif id == "reservoir_service_latch":
		Art.prop(canvas, 15, Rect2(-23, -23, 46, 46))
	elif not cache_taken:
		Art.prop(canvas, 9, Rect2(-28, -20, 56, 40))
	else:
		canvas.draw_rect(Rect2(-22, -12, 44, 24), Color("746a52"))

func _draw_fence(rect: Rect2, tint: Color) -> void:
	draw_rect(rect, tint.darkened(0.45))
	if rect.size.x > rect.size.y:
		for x in range(int(rect.position.x) + 4, int(rect.end.x), 20):
			draw_line(Vector2(x, rect.position.y + 2), Vector2(x, rect.end.y - 2), tint, 3.0)
		draw_line(rect.position + Vector2(0, 3), Vector2(rect.end.x, rect.position.y + 3), tint.lightened(0.18), 4.0)
	else:
		for y in range(int(rect.position.y) + 4, int(rect.end.y), 20):
			draw_line(Vector2(rect.position.x + 2, y), Vector2(rect.end.x - 2, y), tint, 3.0)
		draw_line(rect.position + Vector2(3, 0), Vector2(rect.position.x + 3, rect.end.y), tint.lightened(0.18), 4.0)
