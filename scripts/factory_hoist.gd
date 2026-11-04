extends Node2D

const Art := preload("res://scripts/art.gd")
const EnvironmentProp := preload("res://scripts/environment_prop.gd")
const FRAME := preload("res://assets/art/factory-hoist-v1.png")
const PIT := Rect2(940, 440, 60, 100)
const POINTS := {"factory_winch": Vector2(900, 550), "factory_recorder": Vector2(970, 410)}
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

func _ready() -> void:
	var body := StaticBody2D.new()
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = PIT.size
	collision.shape = shape
	body.position = PIT.get_center()
	body.add_child(collision)
	add_child(body)
	winch = EnvironmentProp.new(POINTS.factory_winch, Rect2(-20, -26, 40, 44), Rect2(-15, 4, 30, 12), get_parent().player, _draw_winch)
	add_child(winch)

func drive(delta: float, receiver_loaded: bool) -> void:
	loaded = receiver_loaded
	if not raised:
		progress = clampf(progress + delta / 3.0 if enabled and loaded else progress - delta / 2.5, 0.0, 1.0)
		if progress >= 1.0:
			raised = true
			raised_changed.emit()
			observed.emit("factory_hoisted", "B 台的持续负载让检修绞盘把旧记录器吊到顶部，保险扣已经固定；离开承重台不会让已固定的箱子回落。")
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

func _draw() -> void:
	draw_rect(PIT.grow(5), Color("9a9879"))
	draw_rect(PIT, Color("243a36"))
	for y in range(447, 540, 18):
		draw_line(Vector2(945, y), Vector2(995, y + 10), Color("364c43"), 2.0)
	var cargo := cargo_position()
	draw_texture_rect(FRAME, Rect2(895, 285, 100, 150), false)
	draw_line(Vector2(984, 330), cargo - Vector2(0, 18), Color("b8ac82") if loaded and enabled else Color("6e7d6c"), 2.0)
	Art.prop(self, 9, Rect2(cargo - Vector2(24, 18), Vector2(48, 36)), Color("9aa59c") if module_taken else Color.WHITE)
	if module_taken:
		draw_line(cargo + Vector2(-14, -3), cargo + Vector2(14, -3), Color("35483e"), 4.0)
	draw_rect(Rect2(930, 570, 70, 5), Color("293e35"))
	draw_rect(Rect2(930, 570, 70 * progress, 5), Color("c7b47b"))
	var status := "保险扣固定" if raised else ("提升 %d%%" % roundi(progress * 100) if enabled and loaded else ("等待 B 台负载" if enabled else "电机停止"))
	draw_string(Art.font(), Vector2(800, 595), "绞盘 · " + status, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("e0dac4"))

func _draw_winch(canvas: CanvasItem) -> void:
	Art.prop(canvas, 15, Rect2(-20, -26, 40, 44))
	canvas.draw_circle(Vector2(23, -22), 4, Color("b6d5b4") if enabled else Color("6b7660"))
