extends Node2D

const Art := preload("res://scripts/art.gd")
const EnvironmentProp := preload("res://scripts/environment_prop.gd")
const EnvironmentBuilding := preload("res://scripts/environment_building.gd")
const ResidentBody := preload("res://scripts/resident_body.gd")
const ServiceCage := preload("res://scripts/service_cage.gd")

signal changed(message: String)
signal observed(id: String, text: String)

const ORIGIN := Vector2(3000, 0)
const GroundCover := preload("res://scripts/ground_cover.gd")
# Reservoir art pack (artifacts/reservoir-art-2026-11-20): one painted ground (1.5 px per world px) and a bridge deck
# replace the flat surfaces; 109 decorative pieces and six industrial lamps carry no collision.
const GROUND := preload("res://assets/art/reservoir/ground.png")
const BRIDGE_DECK := preload("res://assets/art/reservoir/bridge-deck.png")
# Same gentle lift as the base yard plate so the two areas read at one brightness under the cold modulate.
const LIFT := Color(1.10, 1.10, 1.10)
const LAMP_BULB := Vector2(-13.27, -76.35)
# [image, foot point (reservoir-local), foot pivot in image px]
const DECOR := [["res://assets/art/reservoir/reeds-a.png", Vector2(909, 690), Vector2(44.08, 139)], ["res://assets/art/reservoir/reeds-a.png", Vector2(1643, 1180), Vector2(44.08, 139)], ["res://assets/art/reservoir/reeds-a.png", Vector2(932, 1335), Vector2(44.08, 139)], ["res://assets/art/reservoir/reeds-b.png", Vector2(1635, 505), Vector2(61.96, 67)], ["res://assets/art/reservoir/reeds-b.png", Vector2(899, 1260), Vector2(61.96, 67)], ["res://assets/art/reservoir/reeds-b.png", Vector2(1590, 1375), Vector2(61.96, 67)], ["res://assets/art/reservoir/wet-rocks-a.png", Vector2(901, 800), Vector2(41.29, 59)], ["res://assets/art/reservoir/wet-rocks-a.png", Vector2(1642, 1105), Vector2(41.29, 59)], ["res://assets/art/reservoir/wet-rocks-a.png", Vector2(940, 320), Vector2(41.29, 59)], ["res://assets/art/reservoir/wet-rocks-b.png", Vector2(1643, 655), Vector2(74.08, 29)], ["res://assets/art/reservoir/wet-rocks-b.png", Vector2(899, 1080), Vector2(74.08, 29)], ["res://assets/art/reservoir/wet-rocks-b.png", Vector2(1460, 1418), Vector2(74.08, 29)], ["res://assets/art/reservoir/mooring-post.png", Vector2(907, 1155), Vector2(27.0, 69)], ["res://assets/art/reservoir/mooring-post.png", Vector2(1645, 1280), Vector2(27.0, 69)], ["res://assets/art/reservoir/mooring-post.png", Vector2(380, 1208), Vector2(27.0, 69)], ["res://assets/art/reservoir/water-gauge.png", Vector2(1644, 395), Vector2(18.5, 163)], ["res://assets/art/reservoir/water-gauge.png", Vector2(904, 1380), Vector2(18.5, 163)], ["res://assets/art/reservoir/barrels.png", Vector2(2262, 535), Vector2(28.38, 99)], ["res://assets/art/reservoir/barrels.png", Vector2(2485, 855), Vector2(28.38, 99)], ["res://assets/art/reservoir/barrels.png", Vector2(350, 1250), Vector2(28.38, 99)], ["res://assets/art/reservoir/barrels.png", Vector2(1880, 940), Vector2(28.38, 99)], ["res://assets/art/reservoir/drain-hose.png", Vector2(2290, 620), Vector2(21.71, 57)], ["res://assets/art/reservoir/drain-hose.png", Vector2(2470, 1190), Vector2(21.71, 57)], ["res://assets/art/reservoir/drain-hose.png", Vector2(525, 1280), Vector2(21.71, 57)], ["res://assets/art/reservoir/drain-hose.png", Vector2(1905, 980), Vector2(21.71, 57)], ["res://assets/art/reservoir/valve-manifold.png", Vector2(2258, 425), Vector2(56.13, 93)], ["res://assets/art/reservoir/valve-manifold.png", Vector2(2455, 710), Vector2(56.13, 93)], ["res://assets/art/reservoir/valve-manifold.png", Vector2(1920, 1290), Vector2(56.13, 93)], ["res://assets/art/reservoir/warning-post.png", Vector2(1965, 930), Vector2(22.5, 96)], ["res://assets/art/reservoir/warning-post.png", Vector2(2168, 1080), Vector2(22.5, 96)], ["res://assets/art/reservoir/warning-post.png", Vector2(610, 1255), Vector2(22.5, 96)], ["res://assets/art/reservoir/industrial-lamp.png", Vector2(1905, 900), Vector2(50.83, 211)], ["res://assets/art/reservoir/industrial-lamp.png", Vector2(2480, 1025), Vector2(50.83, 211)], ["res://assets/art/reservoir/industrial-lamp.png", Vector2(2235, 1260), Vector2(50.83, 211)], ["res://assets/art/reservoir/industrial-lamp.png", Vector2(780, 145), Vector2(50.83, 211)], ["res://assets/art/reservoir/industrial-lamp.png", Vector2(1720, 145), Vector2(50.83, 211)], ["res://assets/art/reservoir/industrial-lamp.png", Vector2(350, 1130), Vector2(50.83, 211)], ["res://assets/art/reservoir/iron-railing.png", Vector2(1010, 150), Vector2(88.98, 70)], ["res://assets/art/reservoir/iron-railing.png", Vector2(1460, 150), Vector2(88.98, 70)], ["res://assets/art/reservoir/iron-railing.png", Vector2(865, 670), Vector2(88.98, 70)], ["res://assets/art/reservoir/iron-railing.png", Vector2(1674, 760), Vector2(88.98, 70)], ["res://assets/art/reservoir/iron-railing.png", Vector2(1720, 1430), Vector2(88.98, 70)], ["res://assets/art/reservoir/loading-pallet.png", Vector2(380, 1285), Vector2(44.81, 51)], ["res://assets/art/reservoir/loading-pallet.png", Vector2(2300, 700), Vector2(44.81, 51)], ["res://assets/art/reservoir/loading-pallet.png", Vector2(550, 1250), Vector2(44.81, 51)], ["res://assets/art/reservoir/supply-crate.png", Vector2(420, 1280), Vector2(39.07, 79)], ["res://assets/art/reservoir/supply-crate.png", Vector2(2270, 690), Vector2(39.07, 79)], ["res://assets/art/reservoir/supply-crate.png", Vector2(2490, 1215), Vector2(39.07, 79)], ["res://assets/art/yard-v2/tree-slender.png", Vector2(170, 470), Vector2(86.0, 392)], ["res://assets/art/yard-v2/tree-slender.png", Vector2(380, 650), Vector2(86.0, 392)], ["res://assets/art/yard-v2/tree-slender.png", Vector2(470, 380), Vector2(86.0, 392)], ["res://assets/art/yard-v2/tree-slender.png", Vector2(2480, 310), Vector2(86.0, 392)], ["res://assets/art/yard-v2/tree-slender.png", Vector2(2380, 1450), Vector2(86.0, 392)], ["res://assets/art/yard-v2/tree-slender.png", Vector2(550, 1590), Vector2(86.0, 392)], ["res://assets/art/yard-v2/tree-broadleaf.png", Vector2(340, 880), Vector2(102.0, 225)], ["res://assets/art/yard-v2/tree-broadleaf.png", Vector2(2420, 620), Vector2(102.0, 225)], ["res://assets/art/yard-v2/tree-broadleaf.png", Vector2(225, 1380), Vector2(102.0, 225)], ["res://assets/art/yard-v2/tree-broadleaf.png", Vector2(2220, 1610), Vector2(102.0, 225)], ["res://assets/art/yard-v2/tree-sapling.png", Vector2(525, 780), Vector2(48.0, 160)], ["res://assets/art/yard-v2/tree-sapling.png", Vector2(2320, 785), Vector2(48.0, 160)], ["res://assets/art/yard-v2/tree-sapling.png", Vector2(2470, 1420), Vector2(48.0, 160)], ["res://assets/art/yard-v2/tree-sapling.png", Vector2(1080, 1570), Vector2(48.0, 160)], ["res://assets/art/yard-v2/shrub-a.png", Vector2(610, 740), Vector2(53.0, 70)], ["res://assets/art/yard-v2/shrub-a.png", Vector2(520, 1000), Vector2(53.0, 70)], ["res://assets/art/yard-v2/shrub-a.png", Vector2(1710, 470), Vector2(53.0, 70)], ["res://assets/art/yard-v2/shrub-a.png", Vector2(2350, 760), Vector2(53.0, 70)], ["res://assets/art/yard-v2/shrub-a.png", Vector2(1930, 1440), Vector2(53.0, 70)], ["res://assets/art/yard-v2/shrub-a.png", Vector2(790, 1510), Vector2(53.0, 70)], ["res://assets/art/yard-v2/shrub-b.png", Vector2(560, 1290), Vector2(45.0, 62)], ["res://assets/art/yard-v2/shrub-b.png", Vector2(1700, 1260), Vector2(45.0, 62)], ["res://assets/art/yard-v2/shrub-b.png", Vector2(2390, 1250), Vector2(45.0, 62)], ["res://assets/art/yard-v2/shrub-b.png", Vector2(1820, 1545), Vector2(45.0, 62)], ["res://assets/art/yard-v2/shrub-b.png", Vector2(1100, 1475), Vector2(45.0, 62)], ["res://assets/art/yard-v2/fern-a.png", Vector2(590, 770), Vector2(46.0, 56)], ["res://assets/art/yard-v2/fern-a.png", Vector2(505, 1020), Vector2(46.0, 56)], ["res://assets/art/yard-v2/fern-a.png", Vector2(1705, 700), Vector2(46.0, 56)], ["res://assets/art/yard-v2/fern-a.png", Vector2(2320, 745), Vector2(46.0, 56)], ["res://assets/art/yard-v2/fern-a.png", Vector2(2410, 1260), Vector2(46.0, 56)], ["res://assets/art/yard-v2/fern-a.png", Vector2(815, 1470), Vector2(46.0, 56)], ["res://assets/art/yard-v2/fern-b.png", Vector2(570, 1300), Vector2(33.5, 50)], ["res://assets/art/yard-v2/fern-b.png", Vector2(1688, 1290), Vector2(33.5, 50)], ["res://assets/art/yard-v2/fern-b.png", Vector2(1780, 1500), Vector2(33.5, 50)], ["res://assets/art/yard-v2/fern-b.png", Vector2(2520, 1280), Vector2(33.5, 50)], ["res://assets/art/yard-v2/grass-a.png", Vector2(910, 540), Vector2(36.0, 80)], ["res://assets/art/yard-v2/grass-a.png", Vector2(1690, 560), Vector2(36.0, 80)], ["res://assets/art/yard-v2/grass-a.png", Vector2(1730, 1315), Vector2(36.0, 80)], ["res://assets/art/yard-v2/grass-a.png", Vector2(2440, 1270), Vector2(36.0, 80)], ["res://assets/art/yard-v2/grass-a.png", Vector2(520, 1320), Vector2(36.0, 80)], ["res://assets/art/yard-v2/grass-a.png", Vector2(630, 1650), Vector2(36.0, 80)], ["res://assets/art/yard-v2/grass-b.png", Vector2(895, 1430), Vector2(40.5, 44)], ["res://assets/art/yard-v2/grass-b.png", Vector2(1610, 1470), Vector2(40.5, 44)], ["res://assets/art/yard-v2/grass-b.png", Vector2(2320, 1420), Vector2(40.5, 44)], ["res://assets/art/yard-v2/grass-b.png", Vector2(545, 950), Vector2(40.5, 44)], ["res://assets/art/yard-v2/grass-b.png", Vector2(1900, 1490), Vector2(40.5, 44)], ["res://assets/art/yard-v2/tarp-crate.png", Vector2(2320, 550), Vector2(73.0, 92)], ["res://assets/art/yard-v2/tarp-crate.png", Vector2(480, 1285), Vector2(73.0, 92)], ["res://assets/art/yard-v2/cable-reel.png", Vector2(2325, 645), Vector2(25.0, 67)], ["res://assets/art/yard-v2/cable-reel.png", Vector2(315, 1240), Vector2(25.0, 67)], ["res://assets/art/yard-v2/toolbox.png", Vector2(2260, 660), Vector2(50.0, 46)], ["res://assets/art/yard-v2/toolbox.png", Vector2(515, 1245), Vector2(50.0, 46)], ["res://assets/art/yard-v2/work-mat.png", Vector2(2280, 650), Vector2(67.5, 42)], ["res://assets/art/yard-v2/work-mat.png", Vector2(515, 1270), Vector2(67.5, 42)], ["res://assets/art/yard-v2/wall-segment.png", Vector2(665, 1420), Vector2(70.0, 66)], ["res://assets/art/yard-v2/wall-segment.png", Vector2(1800, 1495), Vector2(70.0, 66)], ["res://assets/art/yard-v2/wall-segment.png", Vector2(2390, 1540), Vector2(70.0, 66)], ["res://assets/art/yard-v2/road-stones.png", Vector2(620, 1230), Vector2(40.5, 46)], ["res://assets/art/yard-v2/road-stones.png", Vector2(1720, 1390), Vector2(40.5, 46)], ["res://assets/art/yard-v2/road-stones.png", Vector2(2370, 740), Vector2(40.5, 46)], ["res://assets/art/yard-v2/road-stones.png", Vector2(1890, 1480), Vector2(40.5, 46)]]
const LAMPS: Array[Vector2] = [Vector2(1905, 900), Vector2(2480, 1025), Vector2(2235, 1260), Vector2(780, 145), Vector2(1720, 145), Vector2(350, 1130)]
const SPAWN := Vector2(450, 1100)
const DETOUR := [Vector2(450, 1220), Vector2(680, 1100), Vector2(760, 210), Vector2(1790, 210), Vector2(1800, 1000), Vector2(2100, 1150)]
const GATE := Rect2(1220, 850, 40, 140)
const OBSTACLES: Array[Rect2] = [Rect2(920, 300, 700, 550), Rect2(920, 990, 700, 410), Rect2(1940, 350, 280, 220)]
const POINTS := {"reservoir_return": Vector2(450, 1200), "reservoir_west": Vector2(840, 960), "reservoir_east": Vector2(1750, 1000), "reservoir_latch": Vector2(1700, 830), "reservoir_muffle": Vector2(1840, 1150), "reservoir_archive": Vector2(2100, 620), "reservoir_sign": Vector2(650, 900), "keeper": Vector2(2010, 1150)}
const RECEIVERS := {"west": Vector2(1050, 920), "east": Vector2(1460, 920)}
const NAMES := {"reservoir_return": "返回调查据点", "reservoir_west": "敲响西岸钟", "reservoir_east": "敲响东岸钟", "reservoir_latch": "锁定 / 释放机械闸钩", "reservoir_muffle": "开合消音闸", "reservoir_archive": "查看泵房原始记录", "reservoir_sign": "查看长堤指示", "keeper": "与周弥交谈"}
const DEFAULTS := {"bridge_latched": false, "silenced": false, "archive_found": false, "met_keeper": false, "service": ServiceCage.DEFAULTS}
const HELP_DISPATCH_TEXT := "求助转交收条 / 周弥\n\n副本由我接下：山口检修对照、泵房原附页、沈砚署名的完整维护附件、清退 04 条目及货物流向复核请求，逐项核齐。原件请你留好。\n\n我兼任联合保管与救援协作处的库区收件联系人。这份封套随检修袋转交该处保管与救援核查的值守人，走现行人工联络，不投旧 D-04 箱。\n\n已送出、尚待回信。有回信我会替你留在东岸，再一起核对下一步。随货凭条也请收好，旧盘先照原来的分离办法保管，别为了送件把它带上路。\n\n签收：周弥"
const HELP_COURIER_TEXT := "检修联络 / 随班返据点\n\n周弥核对过的署名封套随本班检修袋经据点人工交接。我随班返回据点；返程检修袋由周弥接回东岸，回岸后向他当面领取回件。此行未改动各地装置，也尚未拆阅回信。"
const CONTACT_REPLY_TEXT := "联合保管与救援协作处 / 保管核查值守回信\n致沈砚及持件人，经库区联系人周弥转交。\n\n本次人工送来的署名封套已收妥。我们想查清：同批旧物里，还有什么去了别处？请核站房纸夹后的清退 04 搬运登记，抄下出库栏与原签，请沈砚当面签认。随货凭条若不在，原簿与附件留底也能相互核对。\n\n登记副本和约见回单请交周弥回送。收到回单后，保管核查联络员将到水库东岸会面，带独立封存记录与隔离封套。先核原物和搬运经过，再做现场对照；同批拆改，还须分别查各处原因。\n\n旧盘和纸留在原处，继续分开保管。纸上未写的观察，请到场后亲口说明。\n\n署名：协作处保管核查值守。\n交付注 / 周弥：返程检修袋带回，封套已核，现交持件人。"
const MEETING_NOTIFIED_TEXT := "约见回单转交收条 / 周弥\n\n沈砚签认的清退 04 搬运登记副本和约见回单，已由我接下，随检修袋回送协作处保管核查值守。\n\n联络员还没到，我在东岸接应。原页请留好，来人要当面核；旧盘与纸继续分开放在清点间，到那里再做对照。纸上没记的亲历，也等你自己说。\n\n签收：周弥"

@onready var player: CharacterBody2D = get_parent().get_node("Player")
var bridge_latched: bool = false
var silenced: bool = false
var archive_found: bool = false
var met_keeper: bool = false
var gate_open: bool = false
var safety_hold: bool = false
var echo_remaining: float = 0.0
var last_receiver: String = ""
var pulses: Array[Dictionary] = []
var ring_cooldown: float = 0.0
var gate_shape: CollisionShape2D
var font: Font
var cue := AudioStreamPlayer.new()
var resident_body := ResidentBody.new()
var service := ServiceCage.new()
var props: Dictionary = {}
var chapter_keeper_position := Vector2.INF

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
		var light := PointLight2D.new()
		light.texture = Art.soft_disc(Color.WHITE)
		light.position = foot + LAMP_BULB
		light.color = Color("f3ca80")
		# Matched to the base yard road lamps.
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
	for rect in OBSTACLES + [Rect2(-40, -40, 2680, 40), Rect2(-40, 1800, 2680, 40), Rect2(-40, 0, 40, 1800), Rect2(2600, 0, 40, 1800)]:
		_add_collision(rect)
	gate_shape = _add_collision(GATE)
	for id: String in POINTS:
		if id == "keeper":
			continue
		var bounds := Rect2(-30, -44, 60, 34)
		var footprint := Rect2(-22, -24, 44, 12)
		if id in ["reservoir_west", "reservoir_east"]:
			bounds = Rect2(-26, -30, 52, 56)
			footprint = Rect2(-20, 8, 40, 16)
		elif id == "reservoir_latch":
			bounds = Rect2(-27, -28, 54, 56)
			footprint = Rect2(-18, 10, 36, 14)
		elif id == "reservoir_muffle":
			bounds = Rect2(-18, -24, 36, 54)
			footprint = Rect2(-13, 12, 26, 16)
		props[id] = EnvironmentProp.new(POINTS[id], bounds, footprint, player, _draw_prop.bind(id))
		add_child(props[id])
	var building := EnvironmentBuilding.new()
	building.footprint = OBSTACLES[2]
	building.art_index = 1
	building.player = player
	add_child(building)
	add_child(service)
	service.changed.connect(changed.emit)
	service.observed.connect(observed.emit)
	service.latch_changed.connect(_sync_keeper)
	resident_body.display_name = "周弥"
	resident_body.portrait_index = 1
	add_child(resident_body)
	_sync_keeper()
	cue.bus = &"SFX"
	cue.volume_db = -7.0
	cue.stream = _bell_sound()
	add_child(cue)
	process_physics_priority = 2

func keeper_position() -> Vector2:
	return Vector2(2340, 1120) if service.latched else POINTS.keeper

func _sync_keeper() -> void:
	resident_body.relocate(chapter_keeper_position if chapter_keeper_position.is_finite() else keeper_position())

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
	ring_cooldown = maxf(0.0, ring_cooldown - delta)
	echo_remaining = maxf(0.0, echo_remaining - delta)
	for index in range(pulses.size() - 1, -1, -1):
		pulses[index].remaining -= delta
		if pulses[index].remaining <= 0.0:
			var receiver: String = pulses[index].receiver
			if receiver == "service":
				service.receive_echo()
			else:
				last_receiver = receiver
				echo_remaining = 6.0
			var pulse: Dictionary = pulses[index]
			var destination: String = {"service": "检修笼", "east": "东岸收音台", "west": "西岸收音台"}[receiver]
			observed.emit("experiment_water_%s_%s_%s" % ["portable" if pulse.portable else "bell", pulse.source, receiver], _sender_name(pulse.source, pulse.portable) + "｜发送时声路开启，接线目标：" + destination + "；已延迟抵达，接收端获得回声窗口。")
			pulses.remove_at(index)
			cue.pitch_scale = 0.8 if receiver == "east" else 1.0
			cue.volume_db = -7.0
			cue.play()
	var desired: bool = bridge_latched or echo_remaining > 0.0
	safety_hold = gate_open and not desired and GATE.grow(16).has_point(to_local(player.global_position))
	if gate_open != (desired or safety_hold):
		gate_open = desired or safety_hold
		gate_shape.set_deferred("disabled", gate_open)
	queue_redraw()

func _sender_name(id: String, portable: bool) -> String:
	var bank := "西" if id == "reservoir_west" else "东"
	return "便携发射器（" + bank + "侧）" if portable else bank + "岸钟"

func nearby_activity(point: Vector2) -> String:
	var service_activity: String = service.nearby_activity(point)
	if not service_activity.is_empty():
		return service_activity
	for id: String in POINTS:
		if id == "keeper":
			if resident_body.can_interact(point, 70.0):
				return id
			continue
		if props[id].can_interact(point, 70.0):
			return id
	return ""

func activity_name(id: String) -> String:
	if id == "reservoir_latch":
		# Device state lives in the prompt now that the scene no longer carries floating status text.
		return "释放机械闸钩 · 桥闸已固定" if bridge_latched else "锁定机械闸钩 · 桥闸未固定"
	if id == "reservoir_muffle":
		return "打开消音闸 · 现已合上" if silenced else "合上消音闸 · 现已打开"
	return str(NAMES[id])

func interact(id: String) -> void:
	if service.NAMES.has(id):
		service.interact(id)
		return
	match id:
		"reservoir_west", "reservoir_east":
			send_echo(id)
		"reservoir_latch":
			bridge_latched = not bridge_latched
			observed.emit("bridge_latch_" + str(bridge_latched), "已" + ("用机械闸钩固定桥闸，无需维持回声即可通行。" if bridge_latched else "释放机械闸钩，桥闸重新依赖回声窗口。"))
			changed.emit("闸钩已" + ("锁定。桥闸保持打开，可以自由往返。" if bridge_latched else "释放。北岸长堤仍可绕行。"))
		"reservoir_muffle":
			silenced = not silenced
			observed.emit("echo_muffle_" + str(silenced), "已" + ("合上消音闸。新钟声不再形成远端回声，已发出的信号继续传播。" if silenced else "打开消音闸，新钟声可以再次传播。"))
			changed.emit("消音闸已" + ("合上。已在传播途中的回声不会取消。" if silenced else "打开。新的钟声会恢复远端响应。"))
		"reservoir_archive":
			archive_found = true
			observed.emit("reservoir_archive", "泵房原始记录 / 留存的检修附页\n\n周弥的检修意见：桥的机械闸钩与声路的消音闸分开安排。停下新发送，不会撤回在途响应；确认旧响应结束后再接近活动部件。桥未固定时走北岸长堤，不把钟当普通通行信号。不能只按‘保持响应’四字复用设备。\n\n沈砚留注：复用摘要未附这一页，须拿完整意见与现场结果核查后再交接。道路、车间与水库有相似处，但车间持续依赖负载，水库发送后延迟抵达，不能用同一句摘要代替各地条件。\n\n他带着原始刻度前往山顶校准站，核对未完成的共同参照；从水库前往站内的路线留在页背。")
			changed.emit("原始记录已收录。下一条线索指向山顶校准站，可以先返程，也可继续实验水库。")
		"reservoir_sign":
			observed.emit("reservoir_detour", "水库指示：桥闸仅在收音台响应时开启。北岸长堤始终开放，不必等桥。东岸设有机械闸钩和消音闸。")
			changed.emit("长堤指示：向北走到水面尽头，可沿北岸绕到东侧；桥边收音台亮起时也可过桥。")

func send_echo(id: String, portable: bool = false) -> void:
	if id not in ["reservoir_west", "reservoir_east"] or ring_cooldown > 0.0:
		return
	ring_cooldown = 0.5
	if silenced:
		cue.pitch_scale = 0.45
		cue.volume_db = -18.0
		cue.play()
		changed.emit("消音闸已合上。" + ("便携发射器没有送出新的远端脉冲。" if portable else "钟只发出本地闷响，没有新的回声离开钟口。"))
		observed.emit("experiment_water_%s_%s_muted" % ["portable" if portable else "bell", id], _sender_name(id, portable) + "｜发送时消音闸合上，未发出新的远端回声。")
		return
	if pulses.size() >= 4:
		return
	var target: String = "service" if service.receiver_target == "service" else ("east" if id == "reservoir_west" else "west")
	var origin: Vector2 = to_local(player.global_position) - Vector2(0, 20) if portable else POINTS[id]
	pulses.append({"receiver": target, "source": id, "origin": origin, "portable": portable, "remaining": 1.2})
	changed.emit(("便携脉冲已发出。" if portable else "钟声离开了钟口。") + ("当前接线通往检修笼，留意笼旁收音台。" if target == "service" else "留意对岸收音台的波纹与桥闸指示。"))

func meet() -> void:
	met_keeper = true
	observed.emit("keeper_met", "水库看守周弥希望检修时不再等待回声窗口，也希望不再反复敲钟。东岸的机械闸钩和消音闸分别控制通行与新回声。")

func keeper_text() -> String:
	if service.latched:
		return "周弥：撑杆挂上了，我能自己进去检查。分线器能把同一阵回声送给桥，也能送给检修笼。\n" + ("接收头已经取走了，拿回据点给测距器加装吧。" if service.cache_taken else "笼里还有备用接收头，可以拿去给测距器用；没有仪器也能先收着。") + "\n" + ("桥也固定了，消音后仍能自由检修。" if bridge_latched else "桥还按原来的响应开关，北岸也能绕。")
	var service_note := "\n东南检修笼还关着，可试分线器改接线。里面有备用接收头，内侧撑杆能让检修人员自由出入。"
	if bridge_latched and silenced:
		return "周弥：桥固定了，也终于安静了。我可以自己沿桥检查管线。沈砚当时怕人把方便当作没有代价，他把每一种处理都写进了记录。\n机械通路已打开，新的远端回声已停止；两处装置仍可恢复。" + service_note
	if bridge_latched:
		return "周弥：闸钩固定后，走桥不用等钟了。你还想保留回声做实验的话，也行；做完再决定要不要合上东岸的消音闸。" + service_note
	if silenced:
		return "周弥：现在安静了，不过桥还没固定。得走北岸长堤检修，或重新打开消音闸再试。还好这条路一直在。" + service_note
	return "周弥：钟声从对岸回来，桥只肯开一会儿。我沿北岸走了好多年，比较慢，倒不用等。\n东岸的闸钩能固定桥，沈砚的纸在泵房门口。东南检修笼还关着，分线器可以改接线；我想进去检查，里面有备用接收头可给测距器用。"

func clear_transient() -> void:
	pulses.clear()
	echo_remaining = 0.0
	ring_cooldown = 0.0
	last_receiver = ""
	safety_hold = false
	gate_open = bridge_latched
	gate_shape.set_deferred("disabled", gate_open)
	service.clear_transient()
	cue.stop()
	queue_redraw()

func to_data() -> Dictionary:
	return {"bridge_latched": bridge_latched, "silenced": silenced, "archive_found": archive_found, "met_keeper": met_keeper, "service": service.to_data()}

func from_data(data: Dictionary) -> void:
	bridge_latched = data.bridge_latched
	silenced = data.silenced
	archive_found = data.archive_found
	met_keeper = data.met_keeper
	service.from_data(data.get("service", ServiceCage.DEFAULTS))
	clear_transient()

static func valid_data(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	for key: String in ["bridge_latched", "silenced", "archive_found", "met_keeper"]:
		if not data.get(key) is bool:
			return false
	return not data.has("service") or ServiceCage.valid_data(data.service)

func walkable_position(point: Vector2) -> bool:
	var local := point - ORIGIN
	if not Rect2(14, 14, 2572, 1772).has_point(local):
		return false
	for rect in OBSTACLES:
		if rect.grow(14).has_point(local):
			return false
	if not service.walkable_position(local):
		return false
	return gate_open or not GATE.grow(14).has_point(local)

func measurement(target: Vector2, reach: float = 95.0) -> Dictionary:
	var local := target - ORIGIN
	if player.position.distance_to(target) > reach:
		return {}
	if local.distance_to(service.RECEIVER) < 75.0:
		return {"id": "service_receiver", "reading": _receiver_reading("service", "检修笼收音台", service.remaining)}
	if local.distance_to(service.POINTS.reservoir_service_route) < 70.0:
		return {"id": "service_route", "reading": "回声分线器：接向" + ("桥闸" if service.receiver_target == "bridge" else "检修笼")}
	if local.distance_to(GATE.get_center()) < 120.0:
		var state := "关闭；无接收脉冲"
		if bridge_latched:
			state = "机械固定"
		elif safety_hold:
			state = "防夹保持；回声窗口已结束"
		elif echo_remaining > 0.0:
			state = "回声窗口 %.1f 秒" % echo_remaining
		return {"id": "gate", "reading": "桥闸：" + state}
	for side: String in ["west", "east"]:
		if local.distance_to(RECEIVERS[side]) < 75.0:
			var remaining: float = echo_remaining if last_receiver == side else 0.0
			return {"id": "receiver_" + side, "reading": _receiver_reading(side, ("西岸" if side == "west" else "东岸") + "收音台", remaining)}
	for side: String in ["west", "east"]:
		var source: String = "reservoir_" + side
		if local.distance_to(POINTS[source]) < 75.0:
			var pending := 0
			for pulse: Dictionary in pulses:
				if pulse.source == source and not pulse.portable:
					pending += 1
			return {"id": "bell_" + side, "reading": ("西岸" if side == "west" else "东岸") + "钟口：" + ("声路已消音" if silenced else "声路开启") + "；本钟在途回声 %d" % pending}
	return {}

func _receiver_reading(receiver: String, caption: String, remaining: float) -> String:
	var pending := 0
	for pulse: Dictionary in pulses:
		if pulse.receiver == receiver:
			pending += 1
	return caption + "：" + ("响应 %.1f 秒" % remaining if remaining > 0.0 else "未响应") + "；在途回声 %d" % pending

func _bell_sound() -> AudioStreamWAV:
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = 22050
	var samples := PackedByteArray()
	samples.resize(11025 * 2)
	for index in 11025:
		var time := index / 22050.0
		var value := (sin(TAU * 440.0 * time) + 0.3 * sin(TAU * 1133.0 * time)) * exp(-time * 8.0) * minf(1.0, time * 200.0)
		samples.encode_s16(index * 2, int(value * 6000.0))
	sound.data = samples
	return sound

func _draw_ground(canvas: CanvasItem) -> void:
	# The painted plate already holds grass, paths, banks and the pond; nothing flat is drawn under it.
	canvas.draw_texture_rect(GROUND, Rect2(0, 0, 2600, 1800), false, LIFT)

func _draw() -> void:
	for y in range(340, 1400, 85):
		for x in range(950, 1600, 100):
			var wave := PackedVector2Array()
			var time: float = 0.0 if Art.reduced_motion else Time.get_ticks_msec() * 0.0006
			for sample in 6:
				wave.append(Vector2(x + sample * 9, y + sin(sample * 0.6 + x + time) * 2.5))
			draw_polyline(wave, Color(0.42, 0.60, 0.58, 0.16), 1.2, true)
	# Painted deck (walkable Rect2(900, 850, 740, 140) unchanged); its solid slot sits under the moving gate.
	draw_texture_rect(BRIDGE_DECK, Rect2(898, 833, 744, 174), false, LIFT)
	Art.sliding_gate(self, GATE, gate_open, Color("a6a57f"))
	# Only the live echo window is shown in the scene; static captions moved into the approach prompts.
	if gate_open and not bridge_latched or safety_hold:
		_text(Vector2(1090, 815), "防夹保持" if safety_hold else "回声窗口 %.1f 秒" % echo_remaining, 22)
	for side: String in ["west", "east"]:
		var point: Vector2 = RECEIVERS[side]
		var receiving: bool = echo_remaining > 0.0 and last_receiver == side
		Art.receiver(self, point, echo_remaining if receiving else 0.0, 6.0)
	for pulse: Dictionary in pulses:
		var to: Vector2 = service.RECEIVER if pulse.receiver == "service" else RECEIVERS[pulse.receiver]
		draw_circle(pulse.origin.lerp(to, 1.0 - pulse.remaining / 1.2), 8, Color("c1d9c1"))

func _draw_prop(canvas: CanvasItem, id: String) -> void:
	if id in ["reservoir_east", "reservoir_west"]:
		Art.prop(canvas, 11, Rect2(-26, -30, 52, 56))
	elif id == "reservoir_latch":
		Art.prop(canvas, 15, Rect2(-27, -28, 54, 56))
	elif id == "reservoir_muffle":
		Art.prop(canvas, 10, Rect2(-18, -24, 36, 54))
	else:
		Art.prop(canvas, 14, Rect2(-30, -44, 60, 34))

func _text(point: Vector2, text: String, size: int) -> void:
	draw_string(font, point, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("e0dcc7"))
