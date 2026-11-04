extends Node2D

const Art := preload("res://scripts/art.gd")
const EnvironmentProp := preload("res://scripts/environment_prop.gd")
const EnvironmentBuilding := preload("res://scripts/environment_building.gd")
const ResidentBody := preload("res://scripts/resident_body.gd")
const ServiceCage := preload("res://scripts/service_cage.gd")

signal changed(message: String)
signal observed(id: String, text: String)

const ORIGIN := Vector2(3000, 0)
const SPAWN := Vector2(450, 1100)
const DETOUR := [Vector2(450, 1220), Vector2(680, 1100), Vector2(760, 210), Vector2(1790, 210), Vector2(1800, 1000), Vector2(2100, 1150)]
const GATE := Rect2(1220, 850, 40, 140)
const OBSTACLES: Array[Rect2] = [Rect2(920, 300, 700, 550), Rect2(920, 990, 700, 410), Rect2(1940, 350, 280, 220)]
const POINTS := {"reservoir_return": Vector2(450, 1200), "reservoir_west": Vector2(840, 960), "reservoir_east": Vector2(1750, 1000), "reservoir_latch": Vector2(1700, 830), "reservoir_muffle": Vector2(1840, 1150), "reservoir_archive": Vector2(2100, 620), "reservoir_sign": Vector2(650, 900), "keeper": Vector2(2010, 1150)}
const NAMES := {"reservoir_return": "返回调查据点", "reservoir_west": "敲响西岸钟", "reservoir_east": "敲响东岸钟", "reservoir_latch": "锁定 / 释放机械闸钩", "reservoir_muffle": "开合消音闸", "reservoir_archive": "查看泵房原始记录", "reservoir_sign": "查看长堤指示", "keeper": "与周弥交谈"}
const DEFAULTS := {"bridge_latched": false, "silenced": false, "archive_found": false, "met_keeper": false, "service": ServiceCage.DEFAULTS}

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

func _ready() -> void:
	position = ORIGIN
	font = Art.font()
	var terrain := Node2D.new()
	terrain.name = "Terrain"
	terrain.show_behind_parent = true
	terrain.draw.connect(_draw_ground.bind(terrain))
	add_child(terrain)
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
	resident_body.position = keeper_position()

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
		return "释放机械闸钩" if bridge_latched else "锁定机械闸钩"
	if id == "reservoir_muffle":
		return "打开消音闸" if silenced else "合上消音闸"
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
			observed.emit("reservoir_archive", "沈砚的水库原始记录：道路把目的地移开，工厂把承重移开，水库把声音移开。共同点是条件先确定，作用再抵达别处。他带着原始刻度前往山顶校准站，试图给这些响应找到共同参照。")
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

func measurement(target: Vector2, reach: float = 95.0) -> String:
	var local := target - ORIGIN
	if player.position.distance_to(target) > reach:
		return ""
	if local.distance_to(service.RECEIVER) < 75.0:
		return "检修笼撑杆固定" if service.latched else "检修笼响应 %.1f 秒" % service.remaining
	if local.distance_to(service.POINTS.reservoir_service_route) < 70.0:
		return "分线接收端：" + ("桥闸" if service.receiver_target == "bridge" else "检修笼")
	if local.distance_to(Vector2(1240, 920)) < 120.0:
		return "桥闸固定" if bridge_latched else ("接收脉冲，剩余 %.1f 秒" % echo_remaining if echo_remaining > 0.0 else "无接收脉冲，桥闸待机")
	for point: Vector2 in [Vector2(1050, 920), Vector2(1460, 920), POINTS.reservoir_west, POINTS.reservoir_east]:
		if local.distance_to(point) < 75.0:
			return "声路已消音" if silenced else ("回声正在传播" if not pulses.is_empty() else "收音电路待机，钟口与接收台分离")
	return ""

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
	Art.ground(canvas, Color("40564c"), 223)
	Art.terrain_patch(canvas, PackedVector2Array([Vector2(290, 1030), Vector2(390, 970), Vector2(590, 1000), Vector2(650, 1120), Vector2(600, 1260), Vector2(380, 1300), Vector2(290, 1210)]), Color("59604e"), 121)
	Art.terrain_patch(canvas, PackedVector2Array([Vector2(740, 880), Vector2(880, 880), Vector2(910, 950), Vector2(880, 1040), Vector2(760, 1050), Vector2(710, 980)]), Color("4a574c"), 131)
	Art.terrain_patch(canvas, PackedVector2Array([Vector2(1860, 330), Vector2(1950, 260), Vector2(2200, 260), Vector2(2290, 360), Vector2(2310, 640), Vector2(2200, 740), Vector2(1940, 730), Vector2(1850, 620)]), Color("4a574c"), 131)
	Art.terrain_patch(canvas, PackedVector2Array([Vector2(1690, 1040), Vector2(1820, 960), Vector2(2060, 1050), Vector2(2370, 1080), Vector2(2440, 1220), Vector2(2270, 1330), Vector2(2030, 1440), Vector2(1790, 1450), Vector2(1700, 1280)]), Color("4a574c"), 131)
	Art.trail(canvas, PackedVector2Array(DETOUR), 82.0, Color("696950"), 122)
	Art.trail(canvas, PackedVector2Array([Vector2(450, 1200), Vector2(450, 1100), Vector2(650, 1100), Vector2(760, 1000), Vector2(840, 960)]), 70.0, Color("696950"), 122)
	Art.trail(canvas, PackedVector2Array([Vector2(1800, 640), Vector2(2100, 640), Vector2(2100, 600)]), 64.0, Color("696950"), 122)
	Art.trail(canvas, PackedVector2Array([Vector2(1800, 1000), Vector2(1750, 1000), Vector2(1700, 830)]), 58.0, Color("696950"), 122)
	Art.trail(canvas, PackedVector2Array([Vector2(1750, 1000), Vector2(1840, 1150), Vector2(1880, 1360)]), 64.0, Color("696950"), 122)
	Art.trail(canvas, PackedVector2Array([Vector2(1880, 1360), Vector2(2010, 1360), Vector2(2050, 1200), Vector2(2050, 940), Vector2(2200, 940)]), 64.0, Color("696950"), 122)
	Art.trail(canvas, PackedVector2Array([Vector2(1840, 1150), Vector2(2050, 1150), Vector2(2340, 1120)]), 52.0, Color("696950"), 122)
	Art.surface(canvas, Rect2(880, 260, 780, 1180), Color("566f68"), 732)
	Art.surface(canvas, Rect2(920, 300, 700, 1100), Color("2c5155"), 731)
	canvas.draw_rect(Rect2(920, 300, 700, 1100), Color("84948b"), false, 3.0)
	for y in range(350, 1400, 105):
		canvas.draw_line(Vector2(884, y), Vector2(916, y), Color("40584e"), 2.0)
		canvas.draw_line(Vector2(1624, y), Vector2(1656, y), Color("40584e"), 2.0)

func _draw() -> void:
	for y in range(340, 1400, 85):
		for x in range(950, 1600, 100):
			var wave := PackedVector2Array()
			var time: float = 0.0 if Art.reduced_motion else Time.get_ticks_msec() * 0.0006
			for sample in 6:
				wave.append(Vector2(x + sample * 9, y + sin(sample * 0.6 + x + time) * 2.5))
			draw_polyline(wave, Color(0.39, 0.57, 0.56, 0.24), 1.4, true)
	Art.surface(self, Rect2(900, 850, 740, 140), Color("958e72"), 734)
	for x in range(910, 1640, 25):
		draw_line(Vector2(x, 855), Vector2(x, 985), Color("76775f"), 3)
	draw_line(Vector2(900, 845), Vector2(1640, 845), Color("b7b293"), 5)
	draw_line(Vector2(900, 995), Vector2(1640, 995), Color("b7b293"), 5)
	Art.sliding_gate(self, GATE, gate_open, Color("a6a57f"))
	_text(Vector2(1090, 815), "桥闸固定" if bridge_latched else ("防夹保持" if safety_hold else ("回声窗口 %.1f 秒" % echo_remaining if gate_open else "桥闸：关闭")), 22)
	for side: String in ["west", "east"]:
		var point := Vector2(1050, 920) if side == "west" else Vector2(1460, 920)
		var receiving: bool = echo_remaining > 0.0 and last_receiver == side
		Art.receiver(self, point, echo_remaining if receiving else 0.0, 6.0)
	for pulse: Dictionary in pulses:
		var to: Vector2 = service.RECEIVER if pulse.receiver == "service" else (Vector2(1460, 920) if pulse.receiver == "east" else Vector2(1050, 920))
		draw_circle(pulse.origin.lerp(to, 1.0 - pulse.remaining / 1.2), 8, Color("c1d9c1"))
	_text(Vector2(300, 1050), "回声水库 / 安全码头", 25)
	_text(Vector2(330, 1250), "E 返回据点", 20)
	_text(Vector2(610, 850), "北岸长堤 ↑", 20)
	_text(Vector2(640, 1170), "返程码头 ↙", 20)
	_text(Vector2(730, 1030), "西岸钟", 22)
	_text(Vector2(1690, 1060), "东岸钟", 22)
	_text(Vector2(1640, 790), "机械闸钩：" + ("锁定" if bridge_latched else "释放"), 20)
	_text(Vector2(1770, 1210), "消音闸：" + ("合上" if silenced else "打开"), 20)
	_text(Vector2(1970, 210), "泵房 / 沈砚的记录", 22)
	_text(Vector2(1990, 680), "原始记录" + ("（已收录）" if archive_found else ""), 20)
	_text(Vector2(1050, 170), "北岸检修长堤 · 随时可走", 22)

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
