extends Node2D

const Art := preload("res://scripts/art.gd")
const EnvironmentProp := preload("res://scripts/environment_prop.gd")
const ResidentBody := preload("res://scripts/resident_body.gd")
const FactoryHoist := preload("res://scripts/factory_hoist.gd")

signal changed(message: String)
signal observed(id: String, text: String)

const WALLS: Array[Rect2] = [
	Rect2(140, 100, 900, 20), Rect2(140, 100, 20, 520),
	Rect2(140, 600, 140, 20), Rect2(400, 600, 640, 20),
	Rect2(1020, 100, 20, 100), Rect2(1020, 300, 20, 320),
	Rect2(700, 100, 24, 240), Rect2(700, 450, 24, 170)
]
const GATE := Rect2(700, 340, 24, 110)
const POINTS := {"factory_weight": Vector2(340, 460), "factory_A": Vector2(520, 400), "factory_B": Vector2(850, 400), "factory_lamp": Vector2(610, 540), "factory_archive": Vector2(910, 245)}
const NAMES := {"factory_weight": "搬运配重", "factory_A": "承重台 A · 放下 / 取回配重", "factory_B": "承重台 B · 放下 / 取回配重", "factory_lamp": "切换车间照明", "factory_archive": "查看事故档案", "resident": "与林岚交谈"}
const WEIGHT_SPOTS := {"factory_weight": "rack", "factory_A": "source", "factory_B": "receiver"}
const DEFAULTS := {"lamp_on": true, "weight_location": "rack", "archive_found": false, "met_lan": false, "shared_evidence": false, "hoist": FactoryHoist.DEFAULTS}

@onready var player: CharacterBody2D = get_parent().get_node("Player")
@onready var road: Node2D = get_parent().get_node("RoadAnomaly")
var lamp_on: bool = true
var weight_location: String = "rack"
var archive_found: bool = false
var met_lan: bool = false
var shared_evidence: bool = false
var gate_open: bool = false
var safety_hold: bool = false
var receiver_loaded: bool = false
var source_loaded: bool = false
var gate_shape: CollisionShape2D
var font: Font
var resident_body := ResidentBody.new()
var hoist := FactoryHoist.new()
var source_flash: float = 0.0
var receiver_flash: float = 0.0
var props: Dictionary = {}

func _ready() -> void:
	font = Art.font()
	var terrain := Node2D.new()
	terrain.name = "Terrain"
	terrain.show_behind_parent = true
	terrain.draw.connect(_draw_ground.bind(terrain))
	add_child(terrain)
	for rect in WALLS:
		_add_collision(rect)
	gate_shape = _add_collision(GATE)
	props.factory_lamp = EnvironmentProp.new(POINTS.factory_lamp, Rect2(-22, -32, 44, 48), Rect2(-16, 4, 32, 10), player, _draw_prop.bind("factory_lamp"))
	props.factory_archive = EnvironmentProp.new(POINTS.factory_archive, Rect2(-35, -60, 70, 40), Rect2(-26, -34, 52, 12), player, _draw_prop.bind("factory_archive"))
	for prop: StaticBody2D in props.values():
		add_child(prop)
	add_child(hoist)
	hoist.changed.connect(changed.emit)
	hoist.observed.connect(observed.emit)
	hoist.raised_changed.connect(_sync_resident)
	resident_body.display_name = "林岚"
	add_child(resident_body)
	_sync_resident()
	road.mode_changed.connect(_sync_resident)
	process_physics_priority = 2

func _sync_resident(_mode: String = "") -> void:
	resident_body.position = resident_position()
	queue_redraw()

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
	var previous_source := source_loaded
	var previous_receiver := receiver_loaded
	source_loaded = weight_location == "source" or player.position.distance_to(POINTS.factory_A) <= 30.0
	var standing_b: bool = player.position.distance_to(POINTS.factory_B) <= 30.0
	receiver_loaded = weight_location == "receiver" or standing_b or (not lamp_on and source_loaded)
	source_flash = 0.35 if previous_source != source_loaded else maxf(0.0, source_flash - delta)
	receiver_flash = 0.35 if previous_receiver != receiver_loaded else maxf(0.0, receiver_flash - delta)
	hoist.drive(delta, receiver_loaded)
	# 防夹只延迟关门；离开门洞后恢复承重规则。
	safety_hold = gate_open and not receiver_loaded and GATE.grow(16).has_point(player.position)
	var desired_open: bool = receiver_loaded or safety_hold
	if gate_open != desired_open:
		gate_open = desired_open
		gate_shape.set_deferred("disabled", gate_open)
	if player.position.distance_to(POINTS.factory_A) <= 30.0 and weight_location != "receiver":
		observed.emit("factory_foot_lit" if lamp_on else "factory_foot_dark", "站在 A 台，车间灯亮时 B 指示灯不响应。" if lamp_on else "站在 A 台，车间灯灭时 B 指示灯与闸门同时响应。")
	if standing_b:
		observed.emit("factory_foot_b", "直接站上 B 台时，B 指示灯亮起，闸门打开。")
	queue_redraw()

func resident_position() -> Vector2:
	if shared_evidence and road.entrance_mode == "stabilized":
		return Vector2(2180, 1605)
	if shared_evidence and road.entrance_mode == "sealed":
		return Vector2(745, 1000)
	if hoist.raised:
		return Vector2(820, 525)
	return Vector2(820, 700)

func nearby_activity(point: Vector2) -> String:
	var nearest := ""
	var distance := INF
	if resident_body.can_interact(point):
		nearest = "resident"
		distance = point.distance_to(resident_body.global_position)
	var hoist_activity: String = hoist.nearby_activity(point)
	if not hoist_activity.is_empty():
		var candidate: float = point.distance_to(hoist.POINTS[hoist_activity])
		if candidate < distance:
			nearest = hoist_activity
			distance = candidate
	for id: String in POINTS:
		var candidate: float = point.distance_to(POINTS[id])
		if candidate <= 65.0 and candidate < distance and (not props.has(id) or props[id].can_interact(point, 65.0)):
			nearest = id
			distance = candidate
	return nearest

func activity_name(id: String) -> String:
	if id == "factory_lamp":
		return "关闭车间照明" if lamp_on else "开启车间照明"
	if WEIGHT_SPOTS.has(id):
		var spot: String = {"factory_weight": "配重架", "factory_A": "A 台", "factory_B": "B 台"}[id]
		if weight_location == WEIGHT_SPOTS[id]:
			return "拿起%s上的铁配重" % spot
		if weight_location == "carried":
			return "把铁配重放回配重架" if id == "factory_weight" else "把铁配重放到" + spot
		return "检查%s（无铁配重）" % spot
	return str(NAMES[id])

func interact(id: String) -> void:
	if hoist.NAMES.has(id):
		hoist.interact(id)
	elif id == "factory_lamp":
		lamp_on = not lamp_on
		observed.emit("factory_switch", "车间照明由墙上开关控制；手电与车间灯是两个独立条件。")
		changed.emit("车间灯已" + ("开启。观察承重台和闸门的变化。" if lamp_on else "关闭。承重台之间出现细线。"))
	elif id in ["factory_weight", "factory_A", "factory_B"]:
		var destination: String = WEIGHT_SPOTS[id]
		if weight_location == destination:
			weight_location = "carried"
			changed.emit("拿起唯一的铁配重。靠近任一承重台按 E 放下，也可放回原架。")
		elif weight_location == "carried":
			weight_location = destination
			if destination != "rack":
				observed.emit("factory_weight_" + destination, "已把铁配重放在 " + ("A" if destination == "source" else "B") + " 台，可离开台面观察闸门。")
			changed.emit("配重已放下。可以切换车间照明，再比较 B 台和闸门。")
		else:
			changed.emit("这里没有配重。原架和两个承重台共用同一个铁配重。")
	elif id == "factory_archive":
		archive_found = true
		observed.emit("factory_archive", "停工事故档案：试验电路并未失效，而是负载出现在另一台秤上。前任调查员沈砚随后前往北侧的回声水库，寻找第三处同频响应。")
		changed.emit("档案已收录：沈砚去了回声水库。可走闸门返回，也可沿东侧检修口离开。")

func meet() -> void:
	met_lan = true
	observed.emit("lan_met", "林岚看护停工车间。她希望检查旧建筑的水塔，但不愿在目的地不确定的道路上冒险。")

func share_evidence() -> void:
	shared_evidence = true
	_sync_resident()
	observed.emit("lan_evidence", "已向林岚出示亲历的通行记录。她会依据入口的实际状态安排去向：固定通路时去检查水塔，封闭时到据点整理，原状时留在车间。")
	changed.emit("林岚收下了通行记录，接下来会按道路的实际状态行动。")

func resident_text() -> String:
	if hoist.raised and (not shared_evidence or road.entrance_mode == "natural"):
		return "林岚：吊箱上来了，保险扣也锁住了，我能检查东间的轮组。你用身体还是铁配重压台，都确实让 B 台受力。\n" + ("记录器拿回据点，可以接成监测台。它只听已经接通的现场，不能替你认出未知的路。" if hoist.module_taken else "吊箱里的旧记录器可以拿走，回据点接成监测台。") + "\n旧建筑的水塔我还记着。等你有亲历记录，再决定要不要固定那条路。"
	if shared_evidence:
		match road.entrance_mode:
			"stabilized": return "林岚：入口已经固定，我来核对水塔和旧图纸。沈砚留下的刻线也在这里。他追的不是一条路，是几个地方相同的响应。\n她已从车间来到旧建筑。"
			"sealed": return "林岚：既然封了路，我先到据点整理纸本。普通山路还在，车间也随时能去。等你拆掉围挡，我再回去看护设备。\n她已从车间来到据点。"
		return "林岚：记录比猜测可靠。通路还会变化，我先留在车间；等入口固定，再去检查水塔。\n她已看过你的亲历记录。"
	return "林岚：我以前在这里修电机，现在只看着这些设备。旧建筑的水塔该查了，可我不想每次出门都赌目的地。\n如果你亲自走过那条路，可以给我看记录；不必先替我解决什么。\n东间的检修绞盘靠 B 台负载带动，吊箱里还有旧记录器。我想检查一下轮组，等箱子上来就能过去。"

func to_data() -> Dictionary:
	return {"lamp_on": lamp_on, "weight_location": weight_location, "archive_found": archive_found, "met_lan": met_lan, "shared_evidence": shared_evidence, "hoist": hoist.to_data()}

func from_data(data: Dictionary) -> void:
	lamp_on = data.lamp_on
	weight_location = data.weight_location
	archive_found = data.archive_found
	met_lan = data.met_lan
	shared_evidence = data.shared_evidence
	hoist.from_data(data.get("hoist", FactoryHoist.DEFAULTS))
	source_loaded = weight_location == "source"
	receiver_loaded = weight_location == "receiver" or (not lamp_on and source_loaded)
	gate_open = receiver_loaded
	safety_hold = false
	gate_shape.set_deferred("disabled", gate_open)
	source_flash = 0.0
	receiver_flash = 0.0
	_sync_resident()
	queue_redraw()

static func valid_data(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	for key in ["lamp_on", "archive_found", "met_lan", "shared_evidence"]:
		if not data.get(key) is bool:
			return false
	return data.get("weight_location") in ["rack", "source", "receiver", "carried"] and (not data.shared_evidence or data.met_lan) and (not data.has("hoist") or FactoryHoist.valid_data(data.hoist))

func walkable_position(point: Vector2) -> bool:
	if not hoist.walkable_position(point):
		return false
	for rect in WALLS:
		if rect.grow(14).has_point(point):
			return false
	return gate_open or not GATE.grow(14).has_point(point)

func measurement(target: Vector2, reach: float = 95.0) -> Dictionary:
	if player.position.distance_to(target) > reach:
		return {}
	if target.distance_to(POINTS.factory_A) <= 55.0:
		return {"id": "A", "reading": "A 台负载：" + ("有" if source_loaded else "无") + "；车间灯" + ("亮" if lamp_on else "灭")}
	if target.distance_to(POINTS.factory_B) <= 55.0:
		return {"id": "B", "reading": "B 台响应：" + ("有" if receiver_loaded else "无") + "；闸门" + ("打开" if gate_open else "关闭")}
	return {}

func _draw_ground(canvas: CanvasItem) -> void:
	Art.surface(canvas, Rect2(140, 100, 900, 520), Color("384844"), 331)
	Art.surface(canvas, Rect2(164, 124, 532, 472), Color("545f53"), 332)
	Art.surface(canvas, Rect2(728, 124, 288, 472), Color("3e5350"), 332)
	Art.walls(canvas, WALLS)

func _draw() -> void:
	var cable := PackedVector2Array([POINTS.factory_A, Vector2(520, 520), Vector2(850, 520), POINTS.factory_B])
	draw_polyline(cable, Color("536e71") if lamp_on else Color("88d0ce"), 3, true)
	for id: String in ["factory_A", "factory_B"]:
		var point: Vector2 = POINTS[id]
		var active: bool = source_loaded if id == "factory_A" else receiver_loaded
		Art.prop(self, 13, Rect2(point - Vector2(35, 35), Vector2(70, 70)), Color.WHITE if active else Color("949d94"))
		_text(point + Vector2(-7, 8), "A" if id == "factory_A" else "B", 24)
		draw_circle(point + Vector2(0, -46), 6, Color("98e6c1") if active else Color("3f5049"))
		var flash: float = source_flash if id == "factory_A" else receiver_flash
		if flash > 0.0 and not Art.reduced_motion:
			draw_arc(point, 40 + (0.35 - flash) * 24, 0, TAU, 32, Color(0.65, 0.85, 0.72, flash / 0.35), 2.0, true)
	Art.sliding_gate(self, GATE, gate_open, Color("a59c75"))
	_text(Vector2(740, 575), "防夹保持" if safety_hold else ("闸门：开" if gate_open else "闸门：关"), 18)
	Art.weight_rack(self, POINTS.factory_weight)
	if weight_location != "carried":
		var weight_point: Vector2 = {"rack": POINTS.factory_weight, "source": POINTS.factory_A, "receiver": POINTS.factory_B}[weight_location]
		Art.iron_weight(self, weight_point)
	_text(Vector2(450, 175), "车间灯：" + ("亮" if lamp_on else "灭"), 22)
	_text(Vector2(230, 555), "入口 / 配重架", 18)
	_text(Vector2(350, 700), "05  停工车间 · 异位承重", 22)
	_text(Vector2(1055, 250), "← 检修口", 20)
	_text(Vector2(475, 310), "A", 20)
	_text(Vector2(820, 295), "B → 闸 / 绞盘", 20)
	_text(Vector2(825, 165), "事故档案", 20)

func _draw_prop(canvas: CanvasItem, id: String) -> void:
	if id == "factory_lamp":
		Art.prop(canvas, 12, Rect2(-22, -32, 44, 48))
		canvas.draw_circle(Vector2.ZERO, 7, Color("ffe0a0") if lamp_on else Color("4a6265"))
	else:
		Art.prop(canvas, 14, Rect2(-35, -60, 70, 40))

func _text(point: Vector2, text: String, size: int) -> void:
	draw_string(font, point, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("e0dac4"))
