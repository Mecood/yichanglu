extends Node2D

const Art := preload("res://scripts/art.gd")
const EnvironmentProp := preload("res://scripts/environment_prop.gd")
const EnvironmentBuilding := preload("res://scripts/environment_building.gd")
const ResidentBody := preload("res://scripts/resident_body.gd")

signal changed(message: String)
signal observed(id: String, text: String)
signal disposition_changed(outcome: String)

const ORIGIN := Vector2(6000, 0)
const SPAWN := Vector2(550, 1100)
const DETOUR := [Vector2(550, 1100), Vector2(620, 250), Vector2(1400, 250), Vector2(1450, 1000)]
const GATE := Rect2(1200, 900, 24, 200)
const WALLS: Array[Rect2] = [Rect2(1200, 350, 24, 550), Rect2(1200, 1100, 24, 350), Rect2(1540, 410, 540, 170)]
const POINTS := {"station_return": Vector2(550, 1200), "station_source": Vector2(900, 1000), "station_record": Vector2(2040, 680), "station_terminal": Vector2(1800, 1000), "shen": Vector2(1680, 720)}
const NAMES := {"station_return": "返回调查据点", "station_source": "发出校准脉冲", "station_record": "查看原始校准纸", "station_terminal": "配置校准记录的去向", "shen": "与沈砚交谈"}
const DEFAULTS := {"records_read": false, "met_shen": false, "disposition": "unresolved"}
const REPORT_REFERENCE := "D-04 / 04–06"
const OUTCOME_NAMES := {"unresolved": "尚未决定", "published": "公开记录", "research": "保留现场研究", "sealed": "封存集中校准器"}
const OUTCOME_TEXT := {"published": "公开原始记录，三地居民建立协作便车，可从林岚、周弥和沈砚处直接前往其他地区。本站实验继续可用。", "research": "保留现场研究，获得便携校准发射器。按 3 选择、左键发射：水库遵守原消音条件，本站遵守发出时的手电条件。", "sealed": "封存集中校准器：停止本站新脉冲，实验闸关闭；北侧检修栈道和返程保留。"}

@onready var player: CharacterBody2D = get_parent().get_node("Player")
var records_read: bool = false
var met_shen: bool = false
var disposition: String = "unresolved"
var response_on: float = 0.0
var response_off: float = 0.0
var pulses: Array[Dictionary] = []
var cooldown: float = 0.0
var gate_open: bool = false
var gate_shape: CollisionShape2D
var font: Font
var resident_body := ResidentBody.new()
var props: Dictionary = {}

func _ready() -> void:
	position = ORIGIN
	font = Art.font()
	var terrain := Node2D.new()
	terrain.name = "Terrain"
	terrain.show_behind_parent = true
	terrain.draw.connect(_draw_ground.bind(terrain))
	add_child(terrain)
	for rect in WALLS + [Rect2(-40, -40, 2680, 40), Rect2(-40, 1800, 2680, 40), Rect2(-40, 0, 40, 1800), Rect2(2600, 0, 40, 1800)]:
		_add_collision(rect)
	gate_shape = _add_collision(GATE)
	for id: String in POINTS:
		if id == "shen":
			continue
		var bounds := Rect2(-34, -62, 68, 38)
		var footprint := Rect2(-25, -38, 50, 12)
		if id == "station_source":
			bounds = Rect2(-20, -90, 40, 60)
			footprint = Rect2(-15, -46, 30, 14)
		elif id == "station_terminal":
			bounds = Rect2(-42, -70, 84, 48)
			footprint = Rect2(-32, -40, 64, 16)
		props[id] = EnvironmentProp.new(POINTS[id], bounds, footprint, player, _draw_prop.bind(id))
		add_child(props[id])
	for wing in 2:
		var building := EnvironmentBuilding.new()
		building.footprint = Rect2(WALLS[2].position + Vector2(wing * WALLS[2].size.x * 0.5, 0), Vector2(WALLS[2].size.x * 0.5, WALLS[2].size.y))
		building.art_index = 2
		building.player = player
		add_child(building)
	resident_body.display_name = "沈砚"
	resident_body.portrait_index = 2
	add_child(resident_body)
	resident_body.position = POINTS.shen
	process_physics_priority = 2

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
	if player.position.x < ORIGIN.x or player.position.x >= ORIGIN.x + 2600:
		return
	cooldown = maxf(0.0, cooldown - delta)
	response_on = maxf(0.0, response_on - delta)
	response_off = maxf(0.0, response_off - delta)
	for index in range(pulses.size() - 1, -1, -1):
		pulses[index].remaining -= delta
		if pulses[index].remaining <= 0.0:
			var light: bool = pulses[index].light
			var portable: bool = pulses[index].portable
			if light:
				response_on = 8.0
			else:
				response_off = 8.0
			pulses.remove_at(index)
			observed.emit("experiment_station_%s_%s" % ["portable" if portable else "fixed", light], ("便携发射器" if portable else "固定校准器") + "｜发送时手电" + ("开启；已延迟抵达上接收台。" if light else "关闭；已延迟抵达下接收台。"))
	var desired: bool = disposition != "sealed" and response_on > 0.0 and response_off > 0.0
	desired = desired or (gate_open and GATE.grow(16).has_point(to_local(player.global_position)))
	if gate_open != desired:
		gate_open = desired
		gate_shape.set_deferred("disabled", gate_open)
	queue_redraw()

func nearby_activity(point: Vector2) -> String:
	for id: String in POINTS:
		if id == "shen":
			if resident_body.can_interact(point, 70.0):
				return id
			continue
		if props[id].can_interact(point, 70.0):
			return id
	return ""

func emit_pulse(portable: bool = false) -> void:
	if disposition == "sealed":
		changed.emit("集中校准器已封存，停止接受新脉冲。北侧检修栈道仍可走。")
		return
	if cooldown > 0.0:
		return
	cooldown = 0.6
	var origin: Vector2 = to_local(player.global_position) - Vector2(0, 20) if portable else POINTS.station_source - Vector2(0, 60)
	pulses.append({"light": player.flashlight_on, "origin": origin, "portable": portable, "remaining": 0.8})
	changed.emit("已发出脉冲，条件记录在发出的一刻。观察两个接收台。")

func interact(id: String) -> void:
	if id == "station_source":
		emit_pulse()
	elif id == "station_record":
		records_read = true
		observed.emit("station_record", "沈砚的校准纸：发出时的条件决定接收端，途中的改动不会追回已经离开的作用。两端同时响应时，屏障闸可开。\n\n发送簿端号 / 批次：" + REPORT_REFERENCE + "。三封报告均记有发送端本地回执，没有人工转寄的签收栏。沈砚在页边写道：旧链路仍选中撤销的档案端；要判断报告去了哪里，应到接收箱核对同批纸本，不能把本地回执当作外界收讫。")
		changed.emit("原始校准纸已收录。可以与沈砚讨论，再到中央终端配置记录。")

func meet() -> void:
	met_shen = true
	observed.emit("shen_met", "已亲自找到沈砚。他说自己主动留守校准站，反对在未验证前统一固定各地异常；他认为报告仍送往撤销的档案端，愿意交出原始记录，让调查者到接收端核对。")

func shen_text(endpoint_seen: bool = false) -> String:
	var reply := "你带来了接收箱留存袋的端号和批次。先与桌上的发送簿对照，再判断链路是否对得上。" if endpoint_seen else "发送簿只有本地回执，我还没有核对旧端的实物。山口水塔旁的旧接收箱 D-04，也许仍留着那批报告；可以先作处理，再回现场核对。"
	if endpoint_seen and records_read:
		reply = "你已经看过校准纸，接收箱的材料也已带到这里。端号、批次和签收栏要按纸本逐项核对；抵达旧箱不等于机构收讫。"
	var next_step := "原始校准纸已收录。可以到终端选择：" if records_read else "先看桌上的校准纸，再到终端选择："
	return "沈砚：我记录的道路、承重和回声，是同一种转移的不同表现，你可以回现场再核对。条件先确定，作用才离开。我留下核对原始刻度，外面却只见到沉默。\n\n" + reply + "\n\n我没有替所有地区作决定。" + next_step + "公开、继续研究，或停止集中接线。你处理过的现场仍由你决定。\n当前方案：" + OUTCOME_NAMES[disposition]

func choose(outcome: String) -> bool:
	if outcome not in ["published", "research", "sealed"] or not records_read or not met_shen:
		return false
	disposition = outcome
	disposition_changed.emit(disposition)
	observed.emit("current_outcome", "当前调查结论：" + str(OUTCOME_NAMES[outcome]) + "。" + str(OUTCOME_TEXT[outcome]) + "各地区已有处理保留，可继续探索或重访终端重新配置。")
	changed.emit("调查已有阶段结论：" + str(OUTCOME_NAMES[outcome]) + "。可继续探索并重访。")
	return true

func clear_transient() -> void:
	pulses.clear()
	response_on = 0.0
	response_off = 0.0
	cooldown = 0.0
	gate_open = false
	gate_shape.set_deferred("disabled", false)
	queue_redraw()

func to_data() -> Dictionary:
	return {"records_read": records_read, "met_shen": met_shen, "disposition": disposition}

func from_data(data: Dictionary) -> void:
	records_read = data.records_read
	met_shen = data.met_shen
	disposition = data.disposition
	clear_transient()
	disposition_changed.emit(disposition)

func activity_name(id: String) -> String:
	return "查看封存的校准器" if id == "station_source" and disposition == "sealed" else str(NAMES[id])

static func valid_data(data: Variant) -> bool:
	if not data is Dictionary or not data.get("records_read") is bool or not data.get("met_shen") is bool:
		return false
	if data.get("disposition") not in OUTCOME_NAMES:
		return false
	return data.disposition == "unresolved" or data.records_read and data.met_shen

func walkable_position(point: Vector2) -> bool:
	var local := point - ORIGIN
	if not Rect2(14, 14, 2572, 1772).has_point(local):
		return false
	for rect in WALLS:
		if rect.grow(14).has_point(local):
			return false
	return gate_open or not GATE.grow(14).has_point(local)

func measurement(target: Vector2, reach: float = 95.0) -> Dictionary:
	if player.position.distance_to(target) > reach:
		return {}
	var local := target - ORIGIN
	if local.distance_to(Vector2(1100, 800)) < 75.0:
		return {"id": "upper", "reading": "上台响应 %.1f 秒" % response_on}
	if local.distance_to(Vector2(1100, 1200)) < 75.0:
		return {"id": "lower", "reading": "下台响应 %.1f 秒" % response_off}
	if local.distance_to(GATE.get_center()) < 90.0:
		return {"id": "gate", "reading": "屏障闸" + ("打开" if gate_open else "关闭")}
	if local.distance_to(POINTS.station_source) < 70.0:
		return {"id": "source", "reading": "新脉冲已停止" if disposition == "sealed" else "待发条件：手电" + ("开启" if player.flashlight_on else "关闭")}
	return {}

func _draw_ground(canvas: CanvasItem) -> void:
	Art.ground(canvas, Color("3d4c44"), 891)
	Art.terrain_patch(canvas, PackedVector2Array([Vector2(410, 1030), Vector2(520, 980), Vector2(690, 1030), Vector2(730, 1200), Vector2(650, 1300), Vector2(440, 1290), Vector2(400, 1180)]), Color("636e63"), 341)
	Art.terrain_patch(canvas, PackedVector2Array([Vector2(690, 850), Vector2(760, 720), Vector2(1150, 710), Vector2(1190, 780), Vector2(1190, 1330), Vector2(1110, 1410), Vector2(760, 1380), Vector2(690, 1260)]), Color("636e63"), 341)
	Art.terrain_patch(canvas, PackedVector2Array([Vector2(1390, 500), Vector2(1530, 350), Vector2(2080, 350), Vector2(2190, 490), Vector2(2200, 950), Vector2(2120, 1180), Vector2(1510, 1200), Vector2(1360, 1040)]), Color("636e63"), 341)
	Art.trail(canvas, PackedVector2Array(DETOUR), 70.0, Color("8b8e75"), 342)
	Art.trail(canvas, PackedVector2Array([Vector2(550, 1200), Vector2(550, 1100), Vector2(740, 1000), Vector2(900, 1000), Vector2(1450, 1000), Vector2(1800, 1000)]), 64.0, Color("8b8e75"), 342)
	Art.trail(canvas, PackedVector2Array([Vector2(1800, 1000), Vector2(1800, 800), Vector2(2040, 680)]), 62.0, Color("8b8e75"), 342)
	Art.trail(canvas, PackedVector2Array([Vector2(1800, 800), Vector2(1680, 720)]), 50.0, Color("8b8e75"), 342)
	Art.walls(canvas, WALLS.slice(0, 2))

func _draw() -> void:
	Art.sliding_gate(self, GATE, gate_open, Color("b9b18b"))
	for light: bool in [true, false]:
		var point := Vector2(1100, 800) if light else Vector2(1100, 1200)
		var remaining: float = response_on if light else response_off
		Art.receiver(self, point, remaining, 8.0, 52.0, Color("d0dfa9"))
		_text(point + Vector2(-110, -45), ("上台" if light else "下台") + " %.1f 秒" % remaining, 20)
	for pulse: Dictionary in pulses:
		var destination := Vector2(1100, 800) if pulse.light else Vector2(1100, 1200)
		draw_circle(pulse.origin.lerp(destination, 1.0 - pulse.remaining / 0.8), 8, Color("d1e0bb"))
	_text(Vector2(400, 1300), "出发台 / E 返回据点", 23)
	_text(Vector2(680, 190), "北侧检修栈道 · 随时可走", 23)
	_text(Vector2(490, 820), "北侧绕行 ↑", 20)
	_text(Vector2(1320, 830), "北侧绕行 ↑", 20)
	_text(Vector2(650, 895), "集中校准器 · 已封存" if disposition == "sealed" else "校准源 · E 发出脉冲", 23)
	_text(Vector2(1280, 1000), "屏障闸：" + ("打开" if gate_open else "关闭"), 22)
	_text(Vector2(1900, 650), "原始记录 →", 23)
	_text(Vector2(1640, 1080), "记录终端：" + str(OUTCOME_NAMES[disposition]), 22)
	_text(Vector2(1440, 1370), "山顶校准站", 30)

func _draw_prop(canvas: CanvasItem, id: String) -> void:
	if id == "station_source":
		Art.prop(canvas, 10, Rect2(-20, -90, 40, 60), Color("82928a") if disposition == "sealed" else Color.WHITE)
		if disposition == "sealed":
			canvas.draw_line(Vector2(-18, -82), Vector2(18, -41), Color("dacdab"), 6.0, true)
			canvas.draw_line(Vector2(18, -82), Vector2(-18, -41), Color("dacdab"), 6.0, true)
	elif id == "station_terminal":
		Art.prop(canvas, 8, Rect2(-42, -70, 84, 48))
	else:
		Art.prop(canvas, 14, Rect2(-34, -62, 68, 38))

func _text(point: Vector2, text: String, size: int) -> void:
	draw_string(font, point, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("e0dcc7"))
