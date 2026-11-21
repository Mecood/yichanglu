extends Node2D

const Art := preload("res://scripts/art.gd")
const EnvironmentProp := preload("res://scripts/environment_prop.gd")
const PIT := Rect2(940, 440, 60, 100)
const CARGO_SIZE := Vector2(32, 24)
const POINTS := {"factory_winch": Vector2(907, 525), "factory_recorder": Vector2(970, 410)}
const NAMES := {"factory_winch": "启动 / 停止检修绞盘", "factory_recorder": "取回旧载荷记录器"}
const DEFAULTS := {"enabled": false, "raised": false, "module_taken": false}

signal changed(message: String)
signal observed(id: String, text: String)
signal raised_changed

var enabled: bool = false
var raised: bool = false
var module_taken: bool = false
var progress: float = 0.0
var loaded: bool = false
var winch: StaticBody2D
var frame: StaticBody2D

func _ready() -> void:
	var body := StaticBody2D.new()
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = PIT.size
	collision.shape = shape
	body.position = PIT.get_center()
	body.add_child(collision)
	add_child(body)
	var frame_region: Rect2 = Art.Sheet.WORKSHOP_HOIST_REGIONS[0]
	var scale_factor := 200.0 / frame_region.size.y
	var pixel_foot := Vector2(201, 1447)
	var foot := Vector2(984, 330) - (Vector2(866, 397) - pixel_foot) * scale_factor
	var bounds := Rect2((frame_region.position - pixel_foot) * scale_factor, frame_region.size * scale_factor)
	frame = EnvironmentProp.new(foot, bounds, Rect2(-14, -6, 28, 12), get_parent().player, _draw_frame)
	add_child(frame)
	var control_size: Vector2 = Art.Sheet.WORKSHOP_CONTROLS_REGIONS[1].size * (48.0 / Art.Sheet.WORKSHOP_CONTROLS_REGIONS[1].size.y)
	winch = EnvironmentProp.new(POINTS.factory_winch, Rect2(Vector2(-control_size.x * 0.5, 6.0 - control_size.y), control_size), Rect2(-12, 0, 24, 8), get_parent().player, _draw_winch)
	add_child(winch)

# hoist_ok：启动且 B 台有实际负载且 B 台处于暗态；否则缓慢回落。
func drive(delta: float, receiver_loaded: bool, hoist_ok: bool) -> void:
	loaded = receiver_loaded
	if not raised:
		progress = clampf(progress + delta / 3.0 if hoist_ok else progress - delta / 2.5, 0.0, 1.0)
		if progress >= 1.0:
			raised = true
			raised_changed.emit()
			observed.emit("factory_hoisted", "B 台在暗处的持续负载让检修绞盘把旧记录器吊到顶部，保险扣已经固定；离开承重台不会让已固定的箱子回落。")
			changed.emit("记录器已吊起，顶部保险扣锁住。可走到吊箱旁取回，林岚会检查东间。")
	queue_redraw()

func nearby_activity(point: Vector2) -> String:
	for id: String in POINTS:
		if id == "factory_recorder" and not raised:
			continue
		if point.distance_to(POINTS[id]) > 60.0:
			continue
		var ray := PhysicsRayQueryParameters2D.create(point, POINTS[id], 1)
		if id == "factory_winch":
			ray.exclude = [winch.get_rid()]
		if get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
			return id
	return ""

func activity_name(id: String) -> String:
	if id == "factory_winch":
		if raised:
			return "检查顶部保险扣（已固定）"
		return "停止检修绞盘" if enabled else "启动检修绞盘"
	return "检查记录器空箱" if module_taken else str(NAMES[id])

func interact(id: String) -> void:
	if id == "factory_winch":
		if raised:
			changed.emit("顶部保险扣已固定。记录器可直接取回，不需要继续维持负载。")
			return
		enabled = not enabled
		observed.emit("factory_winch", "绞盘控制柄只请求提升；B 台有实际负载时才提升，无负载或停止电机时会缓慢回落。顶部保险扣可把吊箱固定。")
		changed.emit("绞盘已" + ("启动。观察 B 台指示灯与钢索；没有负载时不会提升。" if enabled else "停止。未扣住的吊箱会缓慢回落。"))
	elif id == "factory_recorder" and raised:
		if module_taken:
			changed.emit("载荷记录器已经取走，可在据点安装现场监测台。")
			return
		module_taken = true
		observed.emit("factory_recorder", "取回旧载荷记录器，可在据点接成现场监测台，读取已到访地区的维护信号。它不会替代实际通行或告诉你未亲历的道路出口。")
		changed.emit("取得载荷记录器。到据点工作台安装监测台，可以从据点比较已到访现场的状态。")

func walkable_position(point: Vector2) -> bool:
	return not PIT.grow(14).has_point(point)

func to_data() -> Dictionary:
	return {"enabled": enabled, "raised": raised, "module_taken": module_taken}

func from_data(data: Dictionary) -> void:
	enabled = data.enabled
	raised = data.raised
	module_taken = data.module_taken
	progress = 1.0 if raised else 0.0
	loaded = false
	queue_redraw()

static func valid_data(data: Variant) -> bool:
	return data is Dictionary and data.get("enabled") is bool and data.get("raised") is bool and data.get("module_taken") is bool and (not data.module_taken or data.raised)

func cargo_position() -> Vector2:
	return Vector2(984, lerpf(500, 365, smoothstep(0.0, 1.0, progress)))

func cable_origin() -> Vector2:
	var region: Rect2 = Art.Sheet.WORKSHOP_HOIST_REGIONS[0]
	return frame.position + frame.bounds.position + (Vector2(866, 397) - region.position) * frame.bounds.size / region.size

func _draw() -> void:
	# B 的本地驱动沿检修工作面接入绞盘，跨间异常负载没有普通接线。
	draw_polyline(PackedVector2Array([get_parent().POINTS.factory_B + Vector2(35, 0), Vector2(921, get_parent().POINTS.factory_B.y), Vector2(921, POINTS.factory_winch.y), POINTS.factory_winch]), Color("344b48"), 4, true)
	# 脚座、低传动护罩和控制柱共用安装线；护罩低于脚踝，可跨过。
	draw_line(frame.position, POINTS.factory_winch, Color("253c39"), 17, true)
	draw_line(frame.position + Vector2(-3, 0), POINTS.factory_winch + Vector2(-3, 0), Color("65766d"), 11, true)
	draw_line(frame.position + Vector2(-6, 0), POINTS.factory_winch + Vector2(-6, 0), Color("91a093"), 1.5, true)
	draw_rect(Rect2(frame.position - Vector2(22, 10), Vector2(44, 20)), Color("415950"))
	draw_rect(Rect2(POINTS.factory_winch - Vector2(20, 6), Vector2(40, 18)), Color("415950"))
	for anchor: Vector2 in [frame.position, POINTS.factory_winch]:
		for x: float in [-17, 17]:
			draw_circle(anchor + Vector2(x, 5), 1.8, Color("a8a588"))
	# 厚口沿包住原PIT实体；内壁向下收，不把开口画成可踩平台。
	draw_rect(PIT.grow(6), Color("293d39"))
	draw_rect(PIT.grow(4), Color("737f71"))
	draw_rect(PIT, Color("102424"))
	draw_colored_polygon(PackedVector2Array([PIT.position, Vector2(949, 449), Vector2(949, 532), Vector2(940, 540)]), Color("3a514c"))
	draw_colored_polygon(PackedVector2Array([Vector2(1000, 440), Vector2(990, 450), Vector2(990, 532), Vector2(1000, 540)]), Color("243c39"))
	draw_colored_polygon(PackedVector2Array([Vector2(940, 540), Vector2(949, 532), Vector2(990, 532), Vector2(1000, 540)]), Color("4a6056"))
	draw_line(Vector2(936, 436), Vector2(1004, 436), Color("a1a48c"), 2, true)
	for x: float in [936, 1004]:
		for y: float in [436, 544]:
			draw_circle(Vector2(x, y), 1.6, Color("b1ab88"))
	for y in [460, 481, 502]:
		draw_line(Vector2(943, y), Vector2(949, y + 3), Color("728073"), 2, true)
	var cargo := cargo_position()
	var outlet := cable_origin()
	var hook := cargo - Vector2(0, 18)
	var taut := raised or (loaded and enabled)
	draw_polyline(PackedVector2Array([outlet, outlet.lerp(hook, 0.5) + Vector2(0 if taut else 3, 0), hook]), Color("b8ac82") if taut else Color("6e7d6c"), 2.0, true)
	draw_polyline(PackedVector2Array([cargo + Vector2(-13, -8), hook, cargo + Vector2(13, -8)]), Color("a8a68c"), 1.8, true)
	Art.prop(self, 9, Rect2(cargo - CARGO_SIZE * 0.5, CARGO_SIZE), Color("9aa59c") if module_taken else Color.WHITE)
	if module_taken:
		draw_line(cargo + Vector2(-9, -2), cargo + Vector2(9, -2), Color("35483e"), 3.0)
	for y in [446, 530]:
		draw_line(Vector2(1006, y), Vector2(1013, y), Color("a6a182"), 3, true)

func _draw_frame(canvas: CanvasItem) -> void:
	canvas.draw_texture_rect_region(Art.Sheet.WORKSHOP_HOIST, frame.bounds, Art.Sheet.WORKSHOP_HOIST_REGIONS[0])
	if raised:
		var latch: Rect2 = Art.Sheet.WORKSHOP_CONTROLS_REGIONS[2]
		var size := latch.size * (15.0 / latch.size.x)
		var point := cable_origin() - frame.position + Vector2(0, 8)
		Art.workshop_control(canvas, 2, Rect2(point - size * 0.5, size))
		canvas.draw_line(point + Vector2(-4, 0), point + Vector2(3, 3), Color("d6b87f"), 2, true)
		canvas.draw_line(point + Vector2(0, 3), cargo_position() - frame.position - Vector2(0, 18), Color("c6b58a"), 3, true)

func _draw_winch(canvas: CanvasItem) -> void:
	Art.workshop_control(canvas, 1, winch.bounds)
	canvas.draw_circle(Vector2(-3, -23), 2.5, Color("98e6c1") if raised else (Color("c7b47b") if enabled and loaded else Color("465b51")))
