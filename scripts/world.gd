extends Node2D

const MAP_SIZE := Vector2(2600, 1800)
const BUILDINGS: Array[Rect2] = [Rect2(290, 735, 330, 205), Rect2(1790, 320, 180, 130), Rect2(1920, 1320, 330, 220), Rect2(1180, 825, 190, 115)]
const ROCKS: Array[Rect2] = [Rect2(790, 790, 130, 110), Rect2(1330, 330, 180, 110), Rect2(1380, 1280, 140, 130)]
const ROAD := [Vector2(480, 1050), Vector2(1060, 1050), Vector2(1060, 620), Vector2(2120, 620)]
const SIGNS := [Vector2(650, 1010), Vector2(1970, 570), Vector2(2050, 1590)]
const SIGN_TEXT := ["调查据点｜沿山路向东到道路监测点；向西北可调查停工车间，也可找林岚了解情况。", "旧试验纸｜仪器没动，灯灭以后，前方却出现了水塔。", "前任记录｜另一地区——回声水库，也发现了类似的接缝。调查员最后写道：别只相信地图。记录中夹着从据点前往水库的路线。"]

const ACTIVITIES := {"parts": Vector2(1260, 985), "workbench": Vector2(370, 1000), "control": Vector2(2260, 590), "expedition": Vector2(460, 1200)}
const ACTIVITY_NAMES := {"parts": "设备棚零件箱", "workbench": "据点工作台", "control": "入口控制箱", "expedition": "据点出发牌"}
const WALLS: Array[Rect2] = [Rect2(1750, 1190, 650, 24), Rect2(1750, 1660, 650, 24), Rect2(1750, 1190, 24, 494), Rect2(2376, 1190, 24, 494)]

var parts_taken: bool = false
var font := SystemFont.new()

func _ready() -> void:
	font.font_names = PackedStringArray(["Hiragino Sans GB"])
	for rect in BUILDINGS + ROCKS:
		_add_collision(rect)
	for rect in [Rect2(-40, -40, 2680, 40), Rect2(-40, 1800, 2680, 40), Rect2(-40, 0, 40, 1800), Rect2(2600, 0, 40, 1800)]:
		_add_collision(rect)
	# 围墙将旧建筑与普通道路隔离，只有异常道路能抵达内部安全落点。
	for rect in WALLS:
		_add_collision(rect)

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
		if point.distance_to(SIGNS[index]) <= 90.0:
			return index
	return -1

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, MAP_SIZE), Color("263d35"))
	for x in range(0, 2600, 80):
		for y in range(0, 1800, 80):
			var offset := Vector2((x * 7 + y * 3) % 47, (x + y * 11) % 41)
			draw_line(Vector2(x, y) + offset, Vector2(x + 6, y - 8) + offset, Color("314b3e"), 2)
	draw_rect(Rect2(240, 680, 510, 500), Color("455045"))
	draw_rect(Rect2(1710, 270, 650, 470), Color("3d4b44"))
	var road_points := PackedVector2Array(ROAD)
	draw_polyline(road_points, Color("4d5749"), 130, true)
	draw_polyline(road_points, Color("77735c"), 96, true)
	draw_polyline(road_points, Color("969075"), 2, true)
	for rect in ROCKS:
		draw_rect(rect.grow(5), Color("23342e"))
		draw_rect(rect, Color("5a695d"))
		draw_line(rect.position, rect.position + Vector2(rect.size.x, 0), Color("7b8876"), 4)
	for index in BUILDINGS.size():
		var rect := BUILDINGS[index]
		draw_rect(Rect2(rect.position + Vector2(12, 16), rect.size), Color(0, 0, 0, 0.22))
		draw_rect(rect, Color("303b37"))
		draw_rect(rect.grow(-9), Color("5f6f62") if index == 0 else Color("4d5d57"))
		draw_line(rect.position + Vector2(0, rect.size.y / 2), rect.end - Vector2(0, rect.size.y / 2), Color("93a18a"), 3)
		draw_rect(Rect2(rect.position + Vector2(25, 20), Vector2(34, 24)), Color("c9b476"))
		draw_rect(Rect2(rect.position + Vector2(rect.size.x / 2 - 16, rect.size.y - 14), Vector2(32, 14)), Color("c1ae7c"))
	for point in [Vector2(150, 380), Vector2(370, 450), Vector2(700, 500), Vector2(1160, 180), Vector2(1570, 880), Vector2(1250, 1450), Vector2(500, 1460), Vector2(180, 1290), Vector2(2450, 850)]:
		_draw_tree(point)
	# 水塔和记录桌是旧建筑独有地标，帮助辨认出口。
	draw_circle(Vector2(2280, 1380), 37, Color("879a92"))
	draw_line(Vector2(2255, 1400), Vector2(2255, 1490), Color("879a92"), 5)
	draw_line(Vector2(2305, 1400), Vector2(2305, 1490), Color("879a92"), 5)
	draw_rect(Rect2(2020, 1575, 60, 30), Color("8e805d"))
	draw_rect(Rect2(2037, 1578, 24, 16), Color("dfd5b8"))
	for point in SIGNS.slice(0, 2):
		draw_line(point, point + Vector2(0, -24), Color("b4aa83"), 5)
		draw_rect(Rect2(point + Vector2(-22, -35), Vector2(44, 20)), Color("b5ab85"))
		draw_line(point + Vector2(-14, -25), point + Vector2(14, -25), Color("455447"), 3)
	for rect in WALLS:
		draw_rect(rect, Color("718078"))
	for id: String in ACTIVITIES:
		var point: Vector2 = ACTIVITIES[id]
		draw_rect(Rect2(point - Vector2(23, 12), Vector2(46, 24)), Color("a29470"))
		if id != "parts" or not parts_taken:
			draw_rect(Rect2(point - Vector2(10, 7), Vector2(20, 14)), Color("ced3b3"))
	_label(Vector2(1180, 795), "04  设备棚", Color("dfd6b2"))
	_label(Vector2(300, 980), "01  调查据点", Color("dfd6b2"))
	_label(Vector2(320, 1260), "地区出发牌 · E", Color("dfd6b2"))
	_label(Vector2(1760, 240), "02  道路监测点", Color("cad8ca"))
	_label(Vector2(1850, 1260), "03  隐藏旧建筑", Color("a2b4ab"))
	_label(Vector2(1130, 1010), "山路 →", Color("c2bea3"))

func _draw_tree(point: Vector2) -> void:
	draw_circle(point + Vector2(12, 16), 57, Color(0, 0, 0, 0.16))
	draw_circle(point, 52, Color("1d332c"))
	draw_circle(point + Vector2(-12, -12), 36, Color("355246"))
	draw_circle(point + Vector2(12, -19), 24, Color("425f4c"))

func _label(point: Vector2, text: String, color: Color) -> void:
	draw_string(font, point, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, color)

func nearby_activity(point: Vector2) -> String:
	for id: String in ACTIVITIES:
		if point.distance_to(ACTIVITIES[id]) <= 80.0:
			return id
	return ""

func walkable_position(point: Vector2) -> bool:
	if point.x >= 6000.0:
		return $Station.walkable_position(point)
	if point.x >= 3000.0:
		return $Reservoir.walkable_position(point)
	if not Rect2(14, 14, 2572, 1772).has_point(point):
		return false
	for rect in BUILDINGS + ROCKS + WALLS:
		if rect.grow(14).has_point(point):
			return false
	return $District.walkable_position(point)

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
