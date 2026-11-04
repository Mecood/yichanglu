extends Node2D

const Art := preload("res://scripts/art.gd")
const EnvironmentBuilding := preload("res://scripts/environment_building.gd")
const EnvironmentTree := preload("res://scripts/environment_tree.gd")
const EnvironmentProp := preload("res://scripts/environment_prop.gd")
const TREE_POSITIONS: Array[Vector2] = [Vector2(120, 745), Vector2(150, 865), Vector2(110, 1240), Vector2(350, 1460), Vector2(460, 1540), Vector2(610, 1490), Vector2(1550, 280), Vector2(1660, 360), Vector2(1600, 490)]

const MAP_SIZE := Vector2(2600, 1800)
const BUILDINGS: Array[Rect2] = [Rect2(290, 735, 330, 205), Rect2(1790, 320, 180, 130), Rect2(1920, 1320, 330, 220), Rect2(1180, 825, 190, 115)]
const ROCKS: Array[Rect2] = [Rect2(790, 790, 130, 110), Rect2(1330, 330, 180, 110), Rect2(1380, 1280, 140, 130)]
const ROAD := [Vector2(480, 1050), Vector2(1060, 1050), Vector2(1060, 620), Vector2(2120, 620)]
const SIGNS := [Vector2(650, 1010), Vector2(1970, 570), Vector2(2050, 1590)]
const SIGN_TEXT := ["调查据点｜沿山路向东到道路监测点；向西北可调查停工车间，也可找林岚了解情况。", "旧试验纸｜仪器没动，灯灭以后，前方却出现了水塔。", "前任记录｜另一地区——回声水库，也发现了类似的接缝。调查员最后写道：别只相信地图。记录中夹着从据点前往水库的路线。"]
const ARCHIVE_REPORT := "旧档案接收箱的留存袋\n\n箱门封条：档案端 D-04 已撤销，停止人工转寄。本机的抵达章不作机构签收凭据。\n\n袋上端号 / 批次：D-04 / 04–06。三封报告相隔数日，落款都是沈砚，发件地为山顶校准站；纸边留着抵达压痕，转寄栏却全部空白。\n\n最后一封的附言：我留在站内保存原始刻度，暂不执行统一固定。若有人来，请带各自现场的记录。行路图夹在院内的前任记录里，回声水库泵房还留着后半程。\n\n现场观察：撤销后的旧地址仍收到报告，但没有转寄。旧信可以解释消息为何断在这里，不能证明写信人此刻仍在站内；还需核对发送端原始纸本。"

const ACTIVITIES := {"parts": Vector2(1260, 985), "workbench": Vector2(370, 1000), "control": Vector2(2260, 590), "expedition": Vector2(460, 1200), "briefing": Vector2(525, 990), "monitor": Vector2(550, 1120), "archive_endpoint": Vector2(2300, 1590)}
const ACTIVITY_NAMES := {"parts": "设备棚零件箱", "workbench": "据点工作台", "control": "入口控制箱", "expedition": "据点出发牌", "briefing": "阅读调查交接单", "monitor": "读取现场监测台", "archive_endpoint": "查看旧接收箱中的留存报告"}
const WALLS: Array[Rect2] = [Rect2(1750, 1190, 650, 24), Rect2(1750, 1660, 650, 24), Rect2(1750, 1190, 24, 494), Rect2(2376, 1190, 24, 494)]

var parts_taken: bool = false
var monitor_installed: bool = false
var font: Font
var props: Dictionary = {}

func _ready() -> void:
	font = Art.font()
	for rect in BUILDINGS + ROCKS:
		_add_collision(rect)
	for rect in [Rect2(-40, -40, 2680, 40), Rect2(-40, 1800, 2680, 40), Rect2(-40, 0, 40, 1800), Rect2(2600, 0, 40, 1800)]:
		_add_collision(rect)
	# 围墙将旧建筑与普通道路隔离，只有异常道路能抵达内部安全落点。
	for rect in WALLS:
		_add_collision(rect)
	for index in BUILDINGS.size():
		var building := EnvironmentBuilding.new()
		building.footprint = BUILDINGS[index]
		building.art_index = index
		building.player = $Player
		add_child(building)
	for point: Vector2 in TREE_POSITIONS:
		var tree := EnvironmentTree.new()
		tree.position = point
		add_child(tree)
	for id: String in ACTIVITIES:
		var bounds := Rect2(-35, -48, 70, 40)
		var footprint := Rect2(-26, -22, 52, 12)
		match id:
			"workbench":
				bounds = Rect2(-35, -58, 70, 45)
				footprint = Rect2(-26, -30, 52, 16)
			"parts":
				bounds = Rect2(-27, -17, 54, 38)
				footprint = Rect2(-22, -2, 44, 14)
			"control":
				bounds = Rect2(-16, -24, 32, 54)
				footprint = Rect2(-12, 12, 24, 16)
			"monitor":
				bounds = Rect2(-23, -70, 46, 65)
				footprint = Rect2(-16, -22, 32, 15)
			"archive_endpoint":
				bounds = Rect2(-35, -88, 70, 84)
				footprint = Rect2(-26, -22, 52, 16)
		props[id] = EnvironmentProp.new(ACTIVITIES[id], bounds, footprint, $Player, _draw_prop.bind(id))
		add_child(props[id])
	for index in SIGNS.size():
		var bounds := Rect2(-22, -35, 44, 35)
		var footprint := Rect2(-3, -5, 6, 6)
		if index == 2:
			bounds = Rect2(-35, -46, 70, 40)
			footprint = Rect2(-26, -22, 52, 14)
		props["sign_%d" % index] = EnvironmentProp.new(SIGNS[index], bounds, footprint, $Player, _draw_sign.bind(index))
		add_child(props["sign_%d" % index])
	var tower := EnvironmentProp.new(Vector2(2280, 1495), Rect2(-40, -145, 80, 145), Rect2(-24, -23, 48, 18), $Player, _draw_tower)
	add_child(tower)
	sync_props()

func sync_props() -> void:
	props.monitor.set_present(monitor_installed)

func _draw_tower(canvas: CanvasItem) -> void:
	Art.prop(canvas, 7, Rect2(-40, -145, 80, 145))

func _draw_sign(canvas: CanvasItem, index: int) -> void:
	if index == 2:
		Art.prop(canvas, 14, Rect2(-35, -46, 70, 40))
		return
	canvas.draw_line(Vector2.ZERO, Vector2(0, -24), Color("b4aa83"), 5)
	canvas.draw_rect(Rect2(-22, -35, 44, 20), Color("b5ab85"))
	canvas.draw_line(Vector2(-14, -25), Vector2(14, -25), Color("455447"), 3)

func _draw_prop(canvas: CanvasItem, id: String) -> void:
	match id:
		"monitor":
			Art.prop(canvas, 10, Rect2(-23, -70, 46, 65))
			canvas.draw_circle(Vector2(2, -46), 4, Color("b7d6b0"))
		"workbench":
			Art.prop(canvas, 8, Rect2(-35, -58, 70, 45))
		"parts":
			if not parts_taken:
				Art.prop(canvas, 9, Rect2(-27, -17, 54, 38))
			else:
				canvas.draw_rect(Rect2(-23, -12, 46, 24), Color("665e49"))
		"control":
			Art.prop(canvas, 10, Rect2(-16, -24, 32, 54))
		"archive_endpoint":
			Art.prop(canvas, 10, Rect2(-20, -88, 40, 60), Color("849084"))
			Art.prop(canvas, 14, Rect2(-35, -44, 70, 40))
			canvas.draw_line(Vector2(-15, -82), Vector2(15, -38), Color("c4b898"), 4.0, true)
		_:
			Art.prop(canvas, 14, Rect2(-35, -48, 70, 40))

func _add_collision(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	collision.shape = shape
	body.position = rect.get_center()
	body.add_child(collision)
	add_child(body)

func nearby_sign(point: Vector2) -> int:
	for index in SIGNS.size():
		if props["sign_%d" % index].can_interact(point, 90.0):
			return index
	return -1

func _draw() -> void:
	Art.ground(self, Color("344e41"), 714)
	Art.terrain_patch(self, PackedVector2Array([Vector2(250, 700), Vector2(585, 680), Vector2(660, 750), Vector2(650, 930), Vector2(765, 1000), Vector2(815, 1115), Vector2(740, 1235), Vector2(545, 1260), Vector2(310, 1215), Vector2(225, 1110), Vector2(210, 900)]), Color("59604e"), 121)
	Art.trail(self, PackedVector2Array([Vector2(700, 1050), Vector2(700, 725), Vector2(650, 670), Vector2(340, 670), Vector2(340, 610)]), 62.0, Color("696950"), 122)
	Art.trail(self, PackedVector2Array([Vector2(1060, 1050), Vector2(1160, 1050), Vector2(1260, 985)]), 58.0, Color("696950"), 122)
	Art.trail(self, PackedVector2Array([Vector2(475, 1035), Vector2(475, 1135), Vector2(460, 1225)]), 62.0, Color("696950"), 122)
	Art.terrain_patch(self, PackedVector2Array([Vector2(1110, 850), Vector2(1180, 790), Vector2(1350, 800), Vector2(1420, 880), Vector2(1410, 1030), Vector2(1320, 1100), Vector2(1160, 1090), Vector2(1100, 1010)]), Color("59604e"), 121)
	Art.terrain_patch(self, PackedVector2Array([Vector2(1670, 340), Vector2(1740, 250), Vector2(1940, 250), Vector2(2040, 320), Vector2(2250, 340), Vector2(2350, 440), Vector2(2340, 660), Vector2(2230, 720), Vector2(1940, 700), Vector2(1800, 590), Vector2(1680, 470)]), Color("4a574c"), 131)
	Art.terrain_patch(self, PackedVector2Array([Vector2(1785, 1320), Vector2(1860, 1240), Vector2(2230, 1250), Vector2(2350, 1330), Vector2(2360, 1590), Vector2(2290, 1650), Vector2(1860, 1640), Vector2(1785, 1580)]), Color("4a574c"), 131)
	Art.trail(self, PackedVector2Array(ROAD), 90.0, Color("59604e"), 121)
	Art.trail(self, PackedVector2Array(ROAD), 64.0, Color("696950"), 122)
	Art.trail(self, PackedVector2Array([Vector2(2120, 620), Vector2(2120, 440)]), 70.0, Color("696950"), 122)
	Art.trail(self, PackedVector2Array([Vector2(2120, 620), Vector2(2260, 620), Vector2(2260, 590)]), 48.0, Color("696950"), 122)
	Art.trail(self, PackedVector2Array([Vector2(1850, 1400), Vector2(1850, 1590), Vector2(2050, 1590), Vector2(2300, 1590)]), 64.0, Color("696950"), 122)
	Art.trail(self, PackedVector2Array([Vector2(2110, 1540), Vector2(2110, 1590)]), 50.0, Color("696950"), 122)
	for rect in ROCKS:
		Art.prop(self, 6, rect.grow(8))
	Art.walls(self, WALLS)
	if monitor_installed:
		_label(ACTIVITIES.monitor + Vector2(-65, 50), "现场监测台", Color("dfd6b2"))
	draw_string(font, ACTIVITIES.archive_endpoint + Vector2(-72, 43), "D-04 旧接收箱", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("c9c6ae"))
	_label(Vector2(1180, 780), "04  设备棚", Color("dfd6b2"))
	_label(Vector2(300, 1025), "01  调查据点", Color("dfd6b2"))
	_label(Vector2(320, 1260), "地区出发牌 · E", Color("dfd6b2"))
	_label(Vector2(1760, 218), "02  道路监测点", Color("cad8ca"))
	_label(Vector2(1850, 1260), "03  隐藏旧建筑", Color("a2b4ab"))
	_label(Vector2(1130, 1010), "山路 →", Color("c2bea3"))

func _label(point: Vector2, text: String, color: Color) -> void:
	draw_string(font, point, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, color)

func nearby_activity(point: Vector2) -> String:
	var nearest := ""
	var distance := INF
	for id: String in ACTIVITIES:
		if id == "monitor" and not monitor_installed:
			continue
		var candidate: float = point.distance_to(ACTIVITIES[id])
		if candidate < distance and props[id].can_interact(point, 80.0):
			nearest = id
			distance = candidate
	return nearest

func walkable_position(point: Vector2) -> bool:
	if resident_blocks_position(point) or tree_blocks_position(point) or prop_blocks_position(point):
		return false
	if point.x >= 6000.0:
		return $Station.walkable_position(point)
	if point.x >= 3000.0:
		return $Reservoir.walkable_position(point)
	if not Rect2(14, 14, 2572, 1772).has_point(point):
		return false
	for rect in BUILDINGS + ROCKS + WALLS:
		if rect.grow(14).has_point(point):
			return false
	return $District.walkable_position(point) and $RoadAnomaly.walkable_position(point)

func resident_blocks_position(point: Vector2) -> bool:
	for body: StaticBody2D in get_tree().get_nodes_in_group("resident_bodies"):
		if body.blocks_point(point):
			return true
	return false

func tree_blocks_position(point: Vector2) -> bool:
	for body: StaticBody2D in get_tree().get_nodes_in_group("tree_bodies"):
		if body.blocks_point(point):
			return true
	return false

func separate_from_blocker(point: Vector2, occupied: Array[Vector2] = []) -> Vector2:
	if resident_blocks_position(point) or tree_blocks_position(point) or prop_blocks_position(point):
		for offset: Vector2 in [Vector2(0, 40), Vector2(-40, 0), Vector2(40, 0), Vector2(0, -40), Vector2(0, 64), Vector2(-64, 0), Vector2(64, 0), Vector2(0, -64), Vector2(-40, 40), Vector2(40, 40), Vector2(-40, -40), Vector2(40, -40)]:
			var candidate := point + offset
			if not walkable_position(candidate):
				continue
			var clear := true
			for other: Vector2 in occupied:
				if candidate.distance_to(other) < 24.0:
					clear = false
					break
			if clear:
				return candidate
	return point

func prop_blocks_position(point: Vector2) -> bool:
	for body: StaticBody2D in get_tree().get_nodes_in_group("prop_bodies"):
		if body.blocks_point(point):
			return true
	return false

func location_name(point: Vector2) -> String:
	if point.x >= 6000.0:
		return "山顶校准站"
	if point.x >= 3000.0:
		return "回声水库"
	if Rect2(140, 100, 900, 620).has_point(point):
		return "停工车间"
	if Rect2(1750, 1190, 650, 494).has_point(point):
		return "隐藏旧建筑"
	if point.distance_to(Vector2(2120, 580)) < 400.0:
		return "道路监测点"
	if point.distance_to(ACTIVITIES.parts) < 220.0:
		return "设备棚"
	if point.distance_to(Vector2(480, 1050)) < 350.0:
		return "调查据点"
	return "山口野外"
