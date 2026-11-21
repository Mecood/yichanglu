extends Node2D

const Art := preload("res://scripts/art.gd")
const EnvironmentProp := preload("res://scripts/environment_prop.gd")
const ResidentBody := preload("res://scripts/resident_body.gd")
const FactoryHoist := preload("res://scripts/factory_hoist.gd")
const PushCrate := preload("res://scripts/push_crate.gd")

signal changed(message: String)
signal observed(id: String, text: String)
signal backlash

const WALLS: Array[Rect2] = [
	Rect2(140, 72, 572, 216), Rect2(736, 72, 304, 98),
	Rect2(140, 100, 20, 520), Rect2(140, 600, 143, 24), Rect2(400, 600, 640, 24),
	Rect2(1020, 100, 20, 128), Rect2(1020, 330, 20, 294),
	Rect2(712, 72, 24, 252), Rect2(712, 432, 24, 192)
]
const GATE := Rect2(712, 324, 24, 108)
const LOAD_RADIUS := 30.0
const LOAD_BOUNDS := Rect2(-36, -20, 72, 40)
const POINTS := {"factory_weight": Vector2(430, 425), "factory_A": Vector2(530, 390), "factory_B": Vector2(845, 390), "factory_lamp": Vector2(700, 475), "factory_archive": Vector2(868, 177), "crate_reset": Vector2(300, 590)}
const NAMES := {"factory_weight": "搬运配重", "factory_A": "承重台 A · 放下 / 取回配重", "factory_B": "承重台 B · 放下 / 取回配重", "factory_lamp": "切换车间照明", "factory_archive": "翻看停工车间旧值班簿", "crate_reset": "复位铁箱（拉回门口）", "resident": "与林岚交谈"}
const WEIGHT_SPOTS := {"factory_weight": "rack", "factory_A": "source", "factory_B": "receiver"}
const CRATE_HOMES: Array[Vector2] = [Vector2(430, 470), Vector2(390, 460)]
const DEFAULTS := {"lamp_on": true, "weight_location": "rack", "archive_found": false, "met_lan": false, "shared_evidence": false, "watch_returned": false, "crates": [[430.0, 470.0], [390.0, 460.0]], "light_locks": {}, "hoist": FactoryHoist.DEFAULTS}

@onready var player: CharacterBody2D = get_parent().get_node("Player")
@onready var road: Node2D = get_parent().get_node("RoadAnomaly")
var lamp_on: bool = true
var weight_location: String = "rack"
var archive_found: bool = false
var met_lan: bool = false
var shared_evidence: bool = false
var courtyard_access_open: bool = false
var gate_open: bool = false
var safety_hold: bool = false
var receiver_loaded: bool = false
var source_loaded: bool = false
var remote_link: bool = false
# light_locks: "A"/"B" -> 信标放置时刻锁住的暗态；watch_returned：怀表已交还林岚。
var light_locks: Dictionary = {}
var watch_returned: bool = false
var reveal: float = 0.0
var scan_left: float = 0.0
var backlash_left: float = 0.0
var investigation: RefCounted
var gate_shape: CollisionShape2D
var font: Font
var resident_body := ResidentBody.new()
var hoist := FactoryHoist.new()
var source_flash: float = 0.0
var receiver_flash: float = 0.0
var props: Dictionary = {}
var crates: Array[CharacterBody2D] = []
var room := preload("res://scripts/workshop_room.gd").new()

func _ready() -> void:
	font = Art.font()
	add_child(room)
	var terrain := Node2D.new()
	terrain.name = "Terrain"
	terrain.show_behind_parent = true
	terrain.draw.connect(_draw_ground.bind(terrain))
	add_child(terrain)
	for rect in WALLS:
		_add_collision(rect)
	gate_shape = _add_collision(GATE)
	var lamp_size: Vector2 = Art.Sheet.WORKSHOP_CONTROLS_REGIONS[0].size * (64.0 / Art.Sheet.WORKSHOP_CONTROLS_REGIONS[0].size.y)
	props.factory_lamp = EnvironmentProp.new(POINTS.factory_lamp, Rect2(Vector2(-lamp_size.x * 0.5, -lamp_size.y), lamp_size), Rect2(-12, -1, 24, 7), player, _draw_prop.bind("factory_lamp"))
	props.factory_weight = EnvironmentProp.new(POINTS.factory_weight, Rect2(-23, -34, 46, 44), Rect2(-18, 0, 36, 9), player, _draw_prop.bind("factory_weight"))
	var machine_size: Vector2 = Art.Sheet.WORKSHOP_CALIBRATION_REGIONS[0].size * (82.0 / Art.Sheet.WORKSHOP_CALIBRATION_REGIONS[0].size.x)
	for id: String in ["source_machine", "receiver_machine"]:
		var point: Vector2 = POINTS.factory_A if id == "source_machine" else POINTS.factory_B
		props[id] = EnvironmentProp.new(point - Vector2(0, 58), Rect2(Vector2(-machine_size.x * 0.5, -machine_size.y), machine_size), Rect2(-34, -10, 68, 12), player, _draw_prop.bind(id))
	props.factory_archive = EnvironmentProp.new(POINTS.factory_archive, Rect2(-12, -6, 24, 12), Rect2(-102, -7, 238, 56), player, _draw_prop.bind("factory_archive"))
	props.factory_archive.baked_shadow = true
	props.crate_reset = EnvironmentProp.new(POINTS.crate_reset, Rect2(-12, -26, 24, 26), Rect2(-9, -3, 18, 8), player, _draw_prop.bind("crate_reset"))
	for prop: StaticBody2D in props.values():
		add_child(prop)
	for home: Vector2 in CRATE_HOMES:
		var crate := PushCrate.new(home, player)
		crates.append(crate)
		add_child(crate)
	add_to_group("occult_reveal")
	add_child(hoist)
	hoist.changed.connect(changed.emit)
	hoist.observed.connect(observed.emit)
	hoist.raised_changed.connect(_sync_resident)
	resident_body.display_name = "林岚"
	add_child(resident_body)
	_sync_resident()
	road.mode_changed.connect(_sync_resident)
	room.install_lights()
	process_physics_priority = 2

func _sync_resident(_mode: String = "") -> void:
	resident_body.relocate(resident_position())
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
	source_loaded = weight_location == "source" or player.position.distance_to(POINTS.factory_A) <= LOAD_RADIUS or crate_on(POINTS.factory_A)
	var standing_b: bool = player.position.distance_to(POINTS.factory_B) <= LOAD_RADIUS
	remote_link = source_loaded and dark_of("A") and dark_of("B")
	receiver_loaded = weight_location == "receiver" or standing_b or crate_on(POINTS.factory_B) or remote_link
	source_flash = 0.35 if previous_source != source_loaded else maxf(0.0, source_flash - delta)
	receiver_flash = 0.35 if previous_receiver != receiver_loaded else maxf(0.0, receiver_flash - delta)
	backlash_left = maxf(0.0, backlash_left - delta)
	scan_left = maxf(0.0, scan_left - delta)
	hoist.drive(delta, receiver_loaded, hoist.enabled and receiver_loaded and dark_of("B"))
	# 防夹只延迟关门；离开门洞后恢复承重规则。
	safety_hold = gate_open and not receiver_loaded and GATE.grow(16).has_point(player.position)
	var desired_open: bool = receiver_loaded or safety_hold
	if gate_open != desired_open:
		gate_open = desired_open
		gate_shape.set_deferred("disabled", gate_open)
	if player.position.distance_to(POINTS.factory_A) <= LOAD_RADIUS and weight_location != "receiver":
		observed.emit("factory_foot_lit" if lamp_on else "factory_foot_dark", "站在 A 台，车间灯亮时 B 指示灯不响应。" if lamp_on else "站在 A 台，车间灯灭时 B 指示灯与闸门同时响应。")
	if standing_b:
		observed.emit("factory_foot_b", "直接站上 B 台时，B 指示灯亮起，闸门打开。")
	queue_redraw()

func crate_on(point: Vector2) -> bool:
	for crate: CharacterBody2D in crates:
		if crate.global_position.distance_to(point) <= LOAD_RADIUS:
			return true
	return false

func set_reveal(intensity: float) -> void:
	reveal = clampf(intensity, 0.0, 1.0)
	queue_redraw()

func scan_reveal(seconds: float) -> void:
	scan_left = maxf(scan_left, seconds)
	queue_redraw()

func occult_anchor_points() -> Array[Vector2]:
	return [POINTS.factory_A, POINTS.factory_B, POINTS.factory_lamp, hoist.winch.global_position]

# 承台的局部明暗：信标落进 85px 锚圈时，把该台在放置时刻的明暗锁死；信标移走即解锁。
func dark_of(scale: String) -> bool:
	if light_locks.has(scale):
		return bool(light_locks[scale])
	return _natural_dark(scale)

func _natural_dark(scale: String) -> bool:
	if _beam_lit(scale):
		return false
	return not lamp_on

func _beam_lit(scale: String) -> bool:
	if not is_inside_tree():
		return false
	var point: Vector2 = POINTS["factory_" + scale]
	for beam: Node in get_tree().get_nodes_in_group("focus_beams"):
		if beam.has_method("beam_hits") and beam.beam_hits(point):
			return true
	return false

func refresh_light_locks(marker_node: Node2D) -> void:
	for scale: String in ["A", "B"]:
		var point: Vector2 = POINTS["factory_" + scale]
		var anchored := false
		for marker_id: int in marker_node.points:
			if (marker_node.points[marker_id] as Vector2).distance_to(point) <= 85.0:
				anchored = true
		if anchored:
			if not light_locks.has(scale):
				light_locks[scale] = _natural_dark(scale)
		else:
			light_locks.erase(scale)
	queue_redraw()

func resident_position() -> Vector2:
	if shared_evidence and (courtyard_access_open or road.entrance_mode == "stabilized"):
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
		var reach := 80.0 if id == "factory_archive" else 65.0
		if candidate <= reach and candidate < distance and (not props.has(id) or props[id].can_interact(point, reach)):
			nearest = id
			distance = candidate
	return nearest

func activity_name(id: String) -> String:
	if id == "factory_archive" and archive_found:
		return "重读车间旧值班簿"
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
		# 负载落在亮着的 B 台上时强行启动绞盘会被机构弹开（反噬波由 main 表现）。
		if id == "factory_winch" and receiver_loaded and not dark_of("B") and backlash_left <= 0.0:
			backlash_left = 4.0
			backlash.emit()
		hoist.interact(id)
	elif id == "crate_reset":
		for crate: CharacterBody2D in crates:
			crate.reset()
		changed.emit("两只铁箱已拖回配重架旁的空地。")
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
		observed.emit("factory_archive", "停工车间 · 最后三夜值班簿残页\n\n九月廿二 · 夜班\n西头 A 台和东头 B 台的地下传动连杆上个月就彻底截断了，按理说两边早就互不相干。可今晚拉闸关灯后，守夜的老赵一脚踩在 A 台踏板上，东头空无一物的 B 台表针居然猛地摆到了底，内侧检修闸门自己哗啦一下滑开了。等推上电闸开灯去查，表针又立刻掉回零位。\n\n九月廿五 · 白班\n工长不信邪，大白天开着车间顶灯，让人把两百斤的铁箱推上 A 台。B 台纹丝不动，闸门也死死锁着。工长骂老赵夜里犯迷糊，可等傍晚全车间熄灯锁门，我们在南墙窗外听见里头的配重轮组自己空转了一整宿。\n\n九月廿八 · 停工封存补记（老陈笔迹）\n别再撬地砖查连杆了。连着两台秤的那根“线”根本不在水泥底下，它只在暗处浮出来。更邪门的是，这两台秤吃的是各自头顶的明暗——哪怕只把一头定在亮处、另一头留在暗处，连线的脾气也会跟着变。里头东间的吊箱老是莫名其妙自己往下沉，这车间邪性太重，先锁死停工吧。")
		changed.emit("档案已收录：值班簿记下了车间的怪事——两台早断了连杆的承重秤，一到暗处就会隔空联动。")

func meet() -> void:
	met_lan = true
	observed.emit("lan_met", "林岚守在停工车间南墙外。她清晨在监测桩下捡回了老陈摔裂的手电，盼着有人肯查清东边那条失常的山路。")

func share_evidence() -> void:
	shared_evidence = true
	_sync_resident()
	observed.emit("lan_evidence", "已向林岚出示亲历的通行记录。内门已经固定开启，她可沿普通检修路到旧院核对水塔。" if courtyard_access_open else "已向林岚出示亲历的通行记录。她会依据入口的实际状态安排去向：固定通路时去检查水塔，封闭时到据点整理，原状时留在车间。")
	changed.emit("林岚收下了通行记录，接下来会按道路的实际状态行动。")

# 阶段机：A 初识戒备 / B 车间或残页有实证后交底 / C 交还怀表后释然。
func lan_stage() -> String:
	if watch_returned:
		return "C"
	var facts: Dictionary = investigation.facts if investigation != null else {}
	if met_lan and (archive_found or facts.has("document_1")):
		return "B"
	return "A"

func resident_text() -> String:
	var base := _stage_text()
	if shared_evidence:
		if courtyard_access_open or road.entrance_mode == "stabilized":
			return "路通了，我沿东侧林间路进来核对水塔和这边的异常源头，设备和管线替你看着。\n" + base + "\n她已从车间来到旧建筑。"
		if road.entrance_mode == "sealed":
			return "既然封了路，我先到据点整理纸本；普通山路还在，车间也随时能去。\n" + base + "\n她已从车间来到据点。"
		return base + "\n她已看过你的亲历记录。"
	return base

func _stage_text() -> String:
	match lan_stage():
		"C":
			return "（林岚接过那只沾满黑泥的黄铜怀表，拇指在表盖内侧那两行深深的刀刻字上停了很久，指节一点点攥得发白。）\n……这老家伙。表壳都被他拿来撬门栓砸变形了，临了还怕我跟着跳进来，非要在盖子里面刮这么一行字。\n三点十四分……原来那天夜里我们拿着铁撬赶回门外的时候，他就已经不在了。\n谢谢你把他的表带出来，还压住了水塔底下那个黑窟窿。要是没有你，他这口气，还有我自己这半年钻的牛角尖，怕是一辈子都堵在死墙里头了。\n旧院内侧的检修门已经拉开了，我会把水塔周边的管线和信标重新加固一遍，绝不让这儿的黑潮再往上翻。\n去回声水库之前，先回前院暖灯下把心神歇稳，检查好身上的锚定信标和那枚残缺定影铜片。水库底下的那口钟，比山口凶险得多。"
		"B":
			var opening := "……你居然真把东间的吊箱升上来了，连里头那本值班簿也翻过了？" if (hoist.raised or archive_found) else "……你去过二号监测桩了？手里捏着的那半页纸，是当年跟老陈同班的老赵写的吧。"
			return opening + "\n我原本以为你只是个临时来搭把手的普通人，想让你看一眼路知难而退就算了。\n既然你连暗处那层东西都能看穿，我再瞒着你，倒显得我林岚把人当傻子了。你想问什么，直说吧。\n老陈的手电今天突然回到监测桩下，说明那条通往隐藏旧院的缝隙又被水塔底下的东西顶开了。\n我没法像你一样看清暗处的脉络，进去了只会给你添乱。你要是真打算顺着监测点摸进旧院，千万留神暗处游荡的冷影——要是能从院子里面把那扇锈死的检修门拉开，我在外头接应你。"
		_:
			return "你比我想的来得快。\n……站在灯底下让我看看。你脸色怎么这么难看，眼底青得像熬了三天夜？\n算了，既然来了，先别往车间里头乱闯。我叫你上山，是想让你帮我远远盯一眼东边那段去水塔的路。\n前院木屋桌上有前人留下的工具，你要去东边道路监测点，先把趁手的东西带上。\n记住我的话，在路上要是听见风声不对，千万别硬闯；车间里头的事，你更别插手。"

func to_data() -> Dictionary:
	var crate_points: Array = []
	for crate: CharacterBody2D in crates:
		crate_points.append([crate.position.x, crate.position.y])
	return {"lamp_on": lamp_on, "weight_location": weight_location, "archive_found": archive_found, "met_lan": met_lan, "shared_evidence": shared_evidence, "watch_returned": watch_returned, "crates": crate_points, "light_locks": light_locks.duplicate(), "hoist": hoist.to_data()}

func from_data(data: Dictionary) -> void:
	lamp_on = data.lamp_on
	weight_location = data.weight_location
	archive_found = data.archive_found
	met_lan = data.met_lan
	shared_evidence = data.shared_evidence
	watch_returned = bool(data.get("watch_returned", false))
	var saved_crates: Variant = data.get("crates", [])
	for index: int in crates.size():
		if saved_crates is Array and index < saved_crates.size() and saved_crates[index] is Array:
			crates[index].position = Vector2(float(saved_crates[index][0]), float(saved_crates[index][1]))
			crates[index].home = CRATE_HOMES[index]
		else:
			crates[index].position = CRATE_HOMES[index]
	light_locks.clear()
	if data.get("light_locks") is Dictionary:
		for scale: String in data.light_locks:
			light_locks[scale] = bool(data.light_locks[scale])
	hoist.from_data(data.get("hoist", FactoryHoist.DEFAULTS))
	source_loaded = weight_location == "source" or crate_on(POINTS.factory_A)
	remote_link = source_loaded and dark_of("A") and dark_of("B")
	receiver_loaded = weight_location == "receiver" or crate_on(POINTS.factory_B) or remote_link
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
	if data.has("watch_returned") and not data.watch_returned is bool:
		return false
	if data.has("crates") and (not data.crates is Array or data.crates.size() != 2 or data.crates.any(func(point: Variant) -> bool: return not point is Array or point.size() != 2 or not point[0] is float and not point[0] is int)):
		return false
	if data.has("light_locks") and (not data.light_locks is Dictionary or data.light_locks.values().any(func(value: Variant) -> bool: return not value is bool)):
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
	room.draw_floor(canvas)
	# The removable load follows the same work surface as its calibration bed.
	var rack: Vector2 = POINTS.factory_weight
	var source: Vector2 = POINTS.factory_A
	canvas.draw_colored_polygon(PackedVector2Array([rack + Vector2(-24, 12), rack + Vector2(-24, -8), source + Vector2(-39, 7), source + Vector2(-30, 21), rack + Vector2(19, 12)]), Color("3a4b46"))
	canvas.draw_polyline(PackedVector2Array([rack + Vector2(-21, 8), rack + Vector2(14, 8), source + Vector2(-34, 16)]), Color("768073"), 2, true)
	for point: Vector2 in [POINTS.factory_A, POINTS.factory_B]:
		_draw_load_bed(canvas, point)
	var lamp: Vector2 = POINTS.factory_lamp
	canvas.draw_polyline(PackedVector2Array([Vector2(GATE.position.x - 3, GATE.position.y - 25), Vector2(lamp.x - 20, GATE.position.y - 25), lamp + Vector2(-20, -54), lamp + Vector2(0, -54)]), Color("263e3d"), 5, true)
	Art.workshop_control(canvas, 3, Rect2(Vector2(lamp.x - 29, GATE.position.y - 34), Vector2(18, 19.35)))

func _draw_load_bed(canvas: CanvasItem, point: Vector2) -> void:
	canvas.draw_rect(Rect2(point + Vector2(-44, -70), Vector2(88, 20)), Color("293e3a"))
	canvas.draw_line(point + Vector2(-42, -50), point + Vector2(42, -50), Color("718075"), 3, true)
	for x: float in [-27, 27]:
		canvas.draw_line(point + Vector2(x, -58), point + Vector2(x, -12), Color("2e423f"), 8, true)
		canvas.draw_line(point + Vector2(x - 1, -56), point + Vector2(x - 1, -12), Color("879084"), 2, true)
	# 低床边沿与脚底接触；保留原半径30的足压规则，不用方形按钮包围它。
	var outline := PackedVector2Array([Vector2(-31, -20), Vector2(31, -20), Vector2(36, -15), Vector2(36, 15), Vector2(31, 20), Vector2(-31, 20), Vector2(-36, 15), Vector2(-36, -15)])
	for index in outline.size():
		outline[index] += point
	canvas.draw_colored_polygon(outline, Color("2d413e"))
	canvas.draw_polyline(outline + PackedVector2Array([outline[0]]), Color("788276"), 2, true)
	var region: Rect2 = Art.Sheet.WORKSHOP_CALIBRATION_REGIONS[1]
	var size := region.size * (70.0 / region.size.x)
	Art.calibration_part(canvas, 1, Rect2(point - size * 0.5, size))
	for x: float in [-32, 32]:
		for y: float in [-16, 16]:
			canvas.draw_circle(point + Vector2(x, y), 1.7, Color("a39d7c"))

func _draw() -> void:
	if not lamp_on and light_locks.is_empty():
		draw_line(POINTS.factory_A, POINTS.factory_B, Color(0.53, 0.82, 0.81, 0.38), 1, true)
	# 灵视显形下的能量暗线：A→B 暗时连实、B→闸门与 B→绞盘沿缆径。
	var shown := maxf(reveal, 0.55 if scan_left > 0.0 else 0.0)
	if shown > 0.3:
		var wire := Color(0.53, 0.82, 0.81, 0.5 * shown)
		if dark_of("A") and dark_of("B"):
			draw_line(POINTS.factory_A, POINTS.factory_B, wire, 1.6, true)
		else:
			_draw_dashed(POINTS.factory_A, POINTS.factory_B, wire)
		var gate_center := Vector2(GATE.get_center().x, GATE.get_center().y)
		_draw_dashed(POINTS.factory_B, gate_center, wire)
		var cable := PackedVector2Array([POINTS.factory_B + Vector2(35, 0), Vector2(921, POINTS.factory_B.y), Vector2(921, FactoryHoist.POINTS.factory_winch.y), FactoryHoist.POINTS.factory_winch])
		for index in cable.size() - 1:
			_draw_dashed(cable[index], cable[index + 1], wire)

func _draw_dashed(from_point: Vector2, to_point: Vector2, color: Color, dash: float = 9.0) -> void:
	var length := from_point.distance_to(to_point)
	if length <= 1.0:
		return
	var steps := int(length / (dash * 1.7))
	for index in steps + 1:
		var start := from_point.lerp(to_point, float(index) / float(steps + 1))
		var end := from_point.lerp(to_point, minf(1.0, (float(index) + 0.6) / float(steps + 1)))
		draw_line(start, end, color, 1.4, true)
	Art.sliding_gate(self, GATE, gate_open, Color("a59c75"))
	draw_circle(Vector2(GATE.get_center().x, GATE.end.y + 8), 3, Color("c9ac74") if safety_hold else (Color("98e6c1") if gate_open else Color("3f5049")))
	if weight_location in ["source", "receiver"]:
		var weight_point: Vector2 = POINTS.factory_A if weight_location == "source" else POINTS.factory_B
		Art.iron_weight(self, weight_point)

func _draw_prop(canvas: CanvasItem, id: String) -> void:
	if id == "factory_lamp":
		var bounds: Rect2 = props[id].bounds
		Art.workshop_control(canvas, 0, bounds)
		var region: Rect2 = Art.Sheet.WORKSHOP_CONTROLS_REGIONS[0]
		var bulb := bounds.position + (Vector2(245, 262) - region.position) * bounds.size / region.size
		canvas.draw_circle(bulb, 3.8, Color("ffe0a0") if lamp_on else Color("64706d"))
	elif id == "factory_weight":
		Art.weight_rack(canvas, Vector2.ZERO)
		if weight_location == "rack":
			Art.iron_weight(canvas, Vector2(0, -5))
	elif id in ["source_machine", "receiver_machine"]:
		var bounds: Rect2 = props[id].bounds
		Art.calibration_part(canvas, 0, bounds)
		var region: Rect2 = Art.Sheet.WORKSHOP_CALIBRATION_REGIONS[0]
		var dial := bounds.position + (Vector2(347, 150) - region.position) * bounds.size / region.size
		var active: bool = source_loaded if id == "source_machine" else receiver_loaded
		canvas.draw_circle(dial, 11, Color("b9b09a"))
		var needle := Vector2.UP.rotated(0.65 if active else -0.65) * 9.0
		canvas.draw_line(dial, dial + needle, Color("3d423b"), 1.4, true)
		canvas.draw_circle(dial, 1.7, Color("796747"))
		canvas.draw_rect(Rect2(-12, -34, 24, 11), Color("394a43"))
		canvas.draw_string(font, Vector2(-3, -25), "A" if id == "source_machine" else "B", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("d7cba7"))
		var lamp := Vector2(19, -28)
		canvas.draw_circle(lamp, 2.5, Color("98e6c1") if active else Color("3f5049"))
		var flash: float = source_flash if id == "source_machine" else receiver_flash
		if flash > 0.0 and not Art.reduced_motion:
			canvas.draw_circle(lamp, 3.5, Color(0.65, 0.85, 0.72, flash / 0.35))
	elif id == "crate_reset":
		canvas.draw_rect(Rect2(-4, -18, 8, 18), Color("3a4b45"))
		canvas.draw_line(Vector2(0, -14), Vector2(10, -22), Color("c9ac74"), 3, true)
		canvas.draw_circle(Vector2(10, -22), 3.4, Color("8d7a52"))
		canvas.draw_rect(Rect2(-8, -3, 16, 3), Color("26302d"))
	elif id == "factory_archive" and not archive_found:
		var paper := Vector2.ZERO
		canvas.draw_colored_polygon(PackedVector2Array([paper + Vector2(-11, -5), paper + Vector2(7, -6), paper + Vector2(11, 3), paper + Vector2(-7, 5)]), Color("c9c5ad"))
		for line in 3:
			canvas.draw_line(paper + Vector2(-5, -3 + line * 2), paper + Vector2(5, -3 + line * 2), Color("777d6b"), 0.7, true)
