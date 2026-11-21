extends Node2D

const Art := preload("res://scripts/art.gd")
const EnvironmentProp := preload("res://scripts/environment_prop.gd")
const EnvironmentBuilding := preload("res://scripts/environment_building.gd")
const ResidentBody := preload("res://scripts/resident_body.gd")

signal changed(message: String)
signal observed(id: String, text: String)
signal disposition_changed(outcome: String)

const ORIGIN := Vector2(6000, 0)
const GroundCover := preload("res://scripts/ground_cover.gd")
# Station art pack (artifacts/station-art-2026-11-20): painted ground (1.5 px per world px) and the two static barrier
# walls replace the flat surfaces; 85 decorative pieces and four industrial lamps carry no collision.
const GROUND := preload("res://assets/art/station/ground.png")
const WALL_NORTH := preload("res://assets/art/station/barrier-wall-north.png")
const WALL_SOUTH := preload("res://assets/art/station/barrier-wall-south.png")
# Same gentle lift as the yard and reservoir plates.
const LIFT := Color(1.10, 1.10, 1.10)
const LAMP_BULB := Vector2(-13.27, -76.35)
# [image, foot point (station-local), foot pivot in image px]
const DECOR := [["res://assets/art/station/alpine-rocks-a.png", Vector2(360, 910), Vector2(89.55, 78)], ["res://assets/art/station/alpine-rocks-a.png", Vector2(650, 880), Vector2(89.55, 78)], ["res://assets/art/station/alpine-rocks-a.png", Vector2(1020, 1485), Vector2(89.55, 78)], ["res://assets/art/station/alpine-rocks-a.png", Vector2(2270, 1030), Vector2(89.55, 78)], ["res://assets/art/station/alpine-rocks-a.png", Vector2(1660, 1320), Vector2(89.55, 78)], ["res://assets/art/station/alpine-rocks-b.png", Vector2(820, 590), Vector2(107.11, 46)], ["res://assets/art/station/alpine-rocks-b.png", Vector2(2320, 950), Vector2(107.11, 46)], ["res://assets/art/station/alpine-rocks-b.png", Vector2(1350, 1560), Vector2(107.11, 46)], ["res://assets/art/station/alpine-rocks-b.png", Vector2(460, 1370), Vector2(107.11, 46)], ["res://assets/art/station/wind-pine-a.png", Vector2(380, 730), Vector2(32.69, 114)], ["res://assets/art/station/wind-pine-a.png", Vector2(2320, 930), Vector2(32.69, 114)], ["res://assets/art/station/wind-pine-a.png", Vector2(900, 1540), Vector2(32.69, 114)], ["res://assets/art/station/wind-pine-a.png", Vector2(1640, 200), Vector2(32.69, 114)], ["res://assets/art/station/wind-pine-b.png", Vector2(1030, 520), Vector2(83.15, 63)], ["res://assets/art/station/wind-pine-b.png", Vector2(1300, 830), Vector2(83.15, 63)], ["res://assets/art/station/wind-pine-b.png", Vector2(2340, 1240), Vector2(83.15, 63)], ["res://assets/art/station/wind-pine-b.png", Vector2(400, 1440), Vector2(83.15, 63)], ["res://assets/art/station/wind-pine-b.png", Vector2(1600, 1500), Vector2(83.15, 63)], ["res://assets/art/station/survey-tripod.png", Vector2(1325, 670), Vector2(41.5, 129)], ["res://assets/art/station/survey-tripod.png", Vector2(2280, 745), Vector2(41.5, 129)], ["res://assets/art/station/survey-tripod.png", Vector2(355, 1150), Vector2(41.5, 129)], ["res://assets/art/station/survey-tripod.png", Vector2(1320, 1260), Vector2(41.5, 129)], ["res://assets/art/station/weather-mast.png", Vector2(2290, 430), Vector2(41.0, 227)], ["res://assets/art/station/weather-mast.png", Vector2(760, 150), Vector2(41.0, 227)], ["res://assets/art/station/weather-mast.png", Vector2(2290, 1390), Vector2(41.0, 227)], ["res://assets/art/station/equipment-case.png", Vector2(2240, 620), Vector2(49.0, 65)], ["res://assets/art/station/equipment-case.png", Vector2(1300, 720), Vector2(49.0, 65)], ["res://assets/art/station/equipment-case.png", Vector2(410, 1360), Vector2(49.0, 65)], ["res://assets/art/station/equipment-case.png", Vector2(2200, 1090), Vector2(49.0, 65)], ["res://assets/art/station/equipment-case.png", Vector2(1360, 1175), Vector2(49.0, 65)], ["res://assets/art/station/cable-hatch.png", Vector2(1280, 1280), Vector2(49.5, 51)], ["res://assets/art/station/cable-hatch.png", Vector2(1520, 1135), Vector2(49.5, 51)], ["res://assets/art/station/cable-hatch.png", Vector2(2240, 860), Vector2(49.5, 51)], ["res://assets/art/station/cable-hatch.png", Vector2(365, 1210), Vector2(49.5, 51)], ["res://assets/art/station/boardwalk-post.png", Vector2(560, 350), Vector2(17.5, 79)], ["res://assets/art/station/boardwalk-post.png", Vector2(535, 610), Vector2(17.5, 79)], ["res://assets/art/station/boardwalk-post.png", Vector2(515, 860), Vector2(17.5, 79)], ["res://assets/art/station/boardwalk-post.png", Vector2(760, 190), Vector2(17.5, 79)], ["res://assets/art/station/boardwalk-post.png", Vector2(1030, 190), Vector2(17.5, 79)], ["res://assets/art/station/boardwalk-post.png", Vector2(1320, 190), Vector2(17.5, 79)], ["res://assets/art/station/boardwalk-post.png", Vector2(1470, 380), Vector2(17.5, 79)], ["res://assets/art/station/boardwalk-post.png", Vector2(1485, 630), Vector2(17.5, 79)], ["res://assets/art/station/boardwalk-post.png", Vector2(1510, 880), Vector2(17.5, 79)], ["res://assets/art/yard-v2/tree-slender.png", Vector2(190, 470), Vector2(86.0, 392)], ["res://assets/art/yard-v2/tree-slender.png", Vector2(2450, 700), Vector2(86.0, 392)], ["res://assets/art/yard-v2/tree-slender.png", Vector2(1920, 1600), Vector2(86.0, 392)], ["res://assets/art/yard-v2/tree-halfdead.png", Vector2(310, 1510), Vector2(95.0, 294)], ["res://assets/art/yard-v2/tree-halfdead.png", Vector2(2470, 1320), Vector2(95.0, 294)], ["res://assets/art/yard-v2/tree-sapling.png", Vector2(490, 720), Vector2(48.0, 160)], ["res://assets/art/yard-v2/tree-sapling.png", Vector2(2220, 1370), Vector2(48.0, 160)], ["res://assets/art/yard-v2/tree-sapling.png", Vector2(930, 170), Vector2(48.0, 160)], ["res://assets/art/yard-v2/wall-segment.png", Vector2(300, 1280), Vector2(70.0, 66)], ["res://assets/art/yard-v2/wall-segment.png", Vector2(1670, 1410), Vector2(70.0, 66)], ["res://assets/art/yard-v2/wall-segment.png", Vector2(2380, 1180), Vector2(70.0, 66)], ["res://assets/art/yard-v2/cable-reel.png", Vector2(2310, 805), Vector2(25.0, 67)], ["res://assets/art/yard-v2/cable-reel.png", Vector2(475, 1390), Vector2(25.0, 67)], ["res://assets/art/yard-v2/cable-reel.png", Vector2(1320, 740), Vector2(25.0, 67)], ["res://assets/art/yard-v2/tarp-crate.png", Vector2(2310, 590), Vector2(73.0, 92)], ["res://assets/art/yard-v2/tarp-crate.png", Vector2(450, 1450), Vector2(73.0, 92)], ["res://assets/art/yard-v2/toolbox.png", Vector2(2320, 700), Vector2(50.0, 46)], ["res://assets/art/yard-v2/toolbox.png", Vector2(1290, 760), Vector2(50.0, 46)], ["res://assets/art/yard-v2/toolbox.png", Vector2(410, 1305), Vector2(50.0, 46)], ["res://assets/art/yard-v2/grass-a.png", Vector2(830, 550), Vector2(36.0, 80)], ["res://assets/art/yard-v2/grass-a.png", Vector2(1060, 1500), Vector2(36.0, 80)], ["res://assets/art/yard-v2/grass-a.png", Vector2(2270, 1280), Vector2(36.0, 80)], ["res://assets/art/yard-v2/grass-a.png", Vector2(1330, 1510), Vector2(36.0, 80)], ["res://assets/art/yard-v2/grass-a.png", Vector2(410, 780), Vector2(36.0, 80)], ["res://assets/art/yard-v2/grass-b.png", Vector2(1280, 600), Vector2(40.5, 44)], ["res://assets/art/yard-v2/grass-b.png", Vector2(1470, 1350), Vector2(40.5, 44)], ["res://assets/art/yard-v2/grass-b.png", Vector2(2210, 1220), Vector2(40.5, 44)], ["res://assets/art/yard-v2/grass-b.png", Vector2(390, 1400), Vector2(40.5, 44)], ["res://assets/art/yard-v2/road-stones.png", Vector2(350, 1330), Vector2(40.5, 46)], ["res://assets/art/yard-v2/road-stones.png", Vector2(1300, 1460), Vector2(40.5, 46)], ["res://assets/art/yard-v2/road-stones.png", Vector2(2240, 940), Vector2(40.5, 46)], ["res://assets/art/yard-v2/road-stones.png", Vector2(2340, 810), Vector2(40.5, 46)], ["res://assets/art/reservoir/industrial-lamp.png", Vector2(380, 1100), Vector2(50.83, 211)], ["res://assets/art/reservoir/industrial-lamp.png", Vector2(1295, 1160), Vector2(50.83, 211)], ["res://assets/art/reservoir/industrial-lamp.png", Vector2(2210, 735), Vector2(50.83, 211)], ["res://assets/art/reservoir/industrial-lamp.png", Vector2(2150, 1070), Vector2(50.83, 211)], ["res://assets/art/reservoir/iron-railing.png", Vector2(920, 175), Vector2(88.98, 70)], ["res://assets/art/reservoir/iron-railing.png", Vector2(1540, 1430), Vector2(88.98, 70)], ["res://assets/art/reservoir/warning-post.png", Vector2(1320, 1320), Vector2(22.5, 96)], ["res://assets/art/reservoir/warning-post.png", Vector2(2210, 1150), Vector2(22.5, 96)], ["res://assets/art/reservoir/supply-crate.png", Vector2(2310, 655), Vector2(39.07, 79)], ["res://assets/art/reservoir/supply-crate.png", Vector2(530, 1390), Vector2(39.07, 79)]]
const LAMPS: Array[Vector2] = [Vector2(380, 1100), Vector2(1295, 1160), Vector2(2210, 735), Vector2(2150, 1070)]
const SPAWN := Vector2(550, 1100)
const DETOUR := [Vector2(550, 1100), Vector2(620, 250), Vector2(1400, 250), Vector2(1450, 1000)]
const GATE := Rect2(1200, 900, 24, 200)
const WALLS: Array[Rect2] = [Rect2(1200, 350, 24, 550), Rect2(1200, 1100, 24, 350), Rect2(1540, 410, 540, 170)]
const POINTS := {"station_return": Vector2(550, 1200), "station_source": Vector2(900, 1000), "station_record": Vector2(2040, 680), "station_terminal": Vector2(1800, 1000), "shen": Vector2(1680, 720)}
const NAMES := {"station_return": "返回调查据点", "station_source": "发出校准脉冲", "station_record": "查看原始校准纸", "station_terminal": "配置校准记录的去向", "shen": "与沈砚交谈"}
const DEFAULTS := {"records_read": false, "met_shen": false, "disposition": "unresolved"}
const REPORT_REFERENCE := "D-04 / 04–06"
const HANDOVER_TEXT := "署名维护附件 / 沈砚交接原页\n\n山口检修对照与泵房原附页已当面核齐，周弥已收到对照。完整维护附件及清退条目交持件人，地方可留副本。\n\n维护附件：道路在跨线时取手电条件，本站在脉冲发出时取条件。水库停新发送不能追回在途响应；桥闸、声路、检修笼各自记载。车间则记持续承重，不能拿一次脉冲替代负载。未亲历处请核原页，别再缩成一句“保持响应”。\n\n清退条目 04：旧维护设施附件与旧盘同批拆改，可对随货凭条或登记原簿；不能证明所有异常同源。余货去向及谁曾接触旧盘，待查。\n\n沈砚签认：北侧栈道一直能走。我自己留下核刻度，怕反例让实验停下，拖着没交附件。周弥可据原页否决复用摘要，林岚可留图核查；本站三方案不替地方决定。这份签名不抵销我拖交的责任。\n\n署名求助副本 / 沈砚：请联合保管与救援协作处复核清退 04 余货流向，协助保管及现场安全核查。附山口检修对照、泵房原附页、完整维护附件、清退条目。库区收件联系人周弥转交，不走撤销的 D-04 档案端。请持件人带回东岸当面交他，原页自留。"
const CLEARANCE_REGISTER_TEXT := "清退 04 搬运登记 / 站房纸夹原簿留底\n\n出库栏：旧盘一件，随清退维护件转入旧物清点间；湿纸包与旧盘隔层装箱，按干燥、分离要求交存。签名栏：沈砚，原签仍在。清点间随货凭条另留，不在本簿中。\n\n附件栏：道路维护件、水库检修附件与本站刻度页同批拆交，各自的维持条件分别记载。此栏能对上署名维护附件的清退编号，不能把同批货物写成同一种异常。\n\n后续提货栏空白。这里只记下当时送入清点间，不能据此断定旧盘现在原位、谁曾接触，或余货已经再度转运。须由保管核查人员对照独立封存记录与原物。\n\n本页抄录了出库栏、原签和空白提货栏，原簿留底不涂改。请持回信与此页当面请沈砚签认，再回送周弥约见。"
const MEETING_PREPARED_TEXT := "约见准备回单 / 沈砚签认\n\n你出示的协作处人工回信和搬运登记抄页，我已对过纸夹原簿。出库栏与原签属实，后续提货栏仍空白。登记说明旧盘曾送往清点间，不能替现场核查补上去向。\n\n我同意在水库东岸与保管核查联络员共同核页，把登记副本、清退附件与本回单一并交周弥回送。原簿和你留存的原页可供来人对照；纸盘继续分开留置，不把原物带上路。\n\n我会按原页说明各地的条件，也会说明当时为何拖交。我签这张回单不抵销遗漏的责任；地方仍可据完整附件否决复用摘要，本站设备方案照旧。\n\n如你有这批纸本没有记下的经历，请到会面时自己向来人说明。我只能签认我经手的搬运和记录。\n\n签认：沈砚。此回单待亲手交回周弥。"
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
	for entry: Array in DECOR:
		add_child(GroundCover.new(entry[1], load(entry[0]), entry[2], get_parent().get_node("Player")))
	var bulb_material := CanvasItemMaterial.new()
	bulb_material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	bulb_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for foot: Vector2 in LAMPS:
		# Matched to the yard and reservoir lamps.
		var light := PointLight2D.new()
		light.texture = Art.soft_disc(Color.WHITE)
		light.position = foot + LAMP_BULB
		light.color = Color("f3ca80")
		light.energy = 1.15
		light.texture_scale = 1.7
		add_child(light)
		# Warm pools double as safe lights for spirit-sight overload recovery (perception_system.gd).
		light.add_to_group("safe_light_zones")
		light.set_meta("zone_radius", 128.0 * light.texture_scale * 0.6)
		var bulb := Sprite2D.new()
		bulb.texture = Art.soft_disc(Color(1.0, 0.82, 0.52, 0.9))
		bulb.position = foot + LAMP_BULB
		bulb.scale = Vector2.ONE * 0.06
		bulb.material = bulb_material
		bulb.z_index = 4
		add_child(bulb)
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
	observed.emit("shen_met", "已亲自找到沈砚。他主动留守校准站，北侧普通栈道一直是退路。他担心反例令实验被叫停，拖延了完整附件交接；见面不等于他已收到玩家材料或已经交权。旧发送簿仍须与接收端实物分开核对。")

func shen_text(endpoint_seen: bool = false) -> String:
	var reply := "你带来了接收箱留存袋的端号和批次。先与桌上的发送簿对照，再判断链路是否对得上。" if endpoint_seen else "发送簿只有本地回执，我还没有核对旧端的实物。山口水塔旁的旧接收箱 D-04，也许仍留着那批报告；可以先作处理，再回现场核对。"
	if endpoint_seen and records_read:
		reply = "你已经看过校准纸，接收箱的材料也已带到这里。端号、批次和签收栏要按纸本逐项核对；抵达旧箱不等于机构收讫。"
	var next_step := "原始校准纸已收录。可以到终端选择：" if records_read else "先看桌上的校准纸，再到终端选择："
	return "沈砚：北侧栈道一直能走。我自己留下核刻度；怕反例叫停实验，完整附件就一直拖着没交。不是谁把我困在这里。\n\n" + reply + "\n\n先看原始校准纸。若你带来山口对照与泵房原附页，请明确出示，也说明周弥的收件情况；没交到我手上的材料，我不能当作看过。本站的设备方案不等于完成这次原页交接。\n" + next_step + "公开、继续研究，或停止集中接线。你处理过的现场仍由你决定。\n当前方案：" + OUTCOME_NAMES[disposition]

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
	# The plate holds the pads, paths and boardwalk; the two static barrier walls replace Art.walls and leave
	# y=900..1100 clear for the moving gate (WALLS collisions unchanged).
	canvas.draw_texture_rect(GROUND, Rect2(0, 0, 2600, 1800), false, LIFT)
	canvas.draw_texture_rect(WALL_NORTH, Rect2(1198, 348, 28, 554), false, LIFT)
	canvas.draw_texture_rect(WALL_SOUTH, Rect2(1198, 1098, 28, 354), false, LIFT)

func _draw() -> void:
	Art.sliding_gate(self, GATE, gate_open, Color("b9b18b"))
	for light: bool in [true, false]:
		var point := Vector2(1100, 800) if light else Vector2(1100, 1200)
		var remaining: float = response_on if light else response_off
		Art.receiver(self, point, remaining, 8.0, 52.0, Color("d0dfa9"))
		if remaining > 0.0:
			_text(point + Vector2(-110, -45), ("上台" if light else "下台") + " %.1f 秒" % remaining, 20)
	for pulse: Dictionary in pulses:
		var destination := Vector2(1100, 800) if pulse.light else Vector2(1100, 1200)
		draw_circle(pulse.origin.lerp(destination, 1.0 - pulse.remaining / 0.8), 8, Color("d1e0bb"))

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
	# A thin dark outline keeps the live receiver countdown readable on the pale concrete.
	draw_string_outline(font, point, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color("10120fcc"))
	draw_string(font, point, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("e0dcc7"))
