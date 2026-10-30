extends Control

const Art := preload("res://scripts/art.gd")

var game: Node
var map_rect := Rect2()
var map_scale: float = 1.0
var font: Font

func _ready() -> void:
	font = Art.font()
	resized.connect(queue_redraw)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func origin() -> Vector2:
	return {"district": Vector2.ZERO, "reservoir": Vector2(3000, 0), "station": Vector2(6000, 0)}[game.region]

func landmarks() -> Dictionary:
	if game.region == "district":
		var places := {"调查据点": Vector2(480, 1050), "停工车间": Vector2(590, 350), "设备棚": Vector2(1260, 985), "监测点": Vector2(2120, 580)}
		if game.investigation.facts.has("visited_O"):
			places["旧建筑"] = Vector2(2050, 1480)
		if game.monitor_installed:
			places.erase("调查据点")
			places["调查据点 · 监测台"] = Vector2(480, 1050)
		if game.station.disposition != "unresolved":
			places.erase("调查据点")
			places.erase("调查据点 · 监测台")
			places["据点 · 监测与交接" if game.monitor_installed else "据点 · 交接单"] = Vector2(480, 1050)
		return places
	if game.region == "reservoir":
		return {"码头 · 交接单" if game.station.disposition != "unresolved" else "返程码头": Vector2(450, 1100), "西岸钟": Vector2(840, 960), "东岸平台": Vector2(1790, 1000), "泵房": Vector2(2100, 490), "北岸长堤": Vector2(1280, 210), "检修笼": Vector2(2290, 880), "分线器": Vector2(1880, 1360)}
	return {"出发台 · 交接单" if game.station.disposition != "unresolved" else "出发台": Vector2(550, 1100), "校准源": Vector2(900, 1000), "记录终端": Vector2(1800, 1000), "沈砚": Vector2(1680, 720), "北侧栈道": Vector2(1020, 250)}

func _point(local: Vector2) -> Vector2:
	return map_rect.position + local * map_scale

func _rect(rect: Rect2) -> Rect2:
	return Rect2(_point(rect.position), rect.size * map_scale)

func _path(points: Array, color: Color, width: float) -> void:
	var path := PackedVector2Array()
	for point: Vector2 in points:
		path.append(_point(point))
	draw_polyline(path, color, width, true)

func _draw() -> void:
	if game == null or size.x < 64 or size.y < 64:
		return
	map_scale = minf((size.x - 32) / 2600.0, (size.y - 32) / 1800.0)
	map_rect = Rect2((size - Vector2(2600, 1800) * map_scale) / 2.0, Vector2(2600, 1800) * map_scale)
	draw_rect(map_rect, Color("c8c9ae"))
	draw_rect(map_rect, Color("8f9d82"), false, 1)
	if game.region == "district":
		_path(game.world.ROAD, Color("998a68"), 7)
		for index in game.world.BUILDINGS.size():
			if index == 2 and not game.investigation.facts.has("visited_O"):
				continue
			draw_rect(_rect(game.world.BUILDINGS[index]), Color("687e6d"))
		draw_rect(_rect(Rect2(140, 100, 900, 520)), Color("728575"), false, 2)
	elif game.region == "reservoir":
		draw_rect(_rect(Rect2(920, 300, 700, 1100)), Color("829e9a"))
		_path([Vector2(650, 1100), Vector2(760, 210), Vector2(1790, 210), Vector2(1800, 1000)], Color("998a68"), 5)
		_path([Vector2(900, 920), Vector2(1640, 920)], Color("998a68"), 5)
		draw_rect(_rect(Rect2(1940, 350, 280, 220)), Color("687e6d"))
		draw_rect(_rect(Rect2(2120, 820, 340, 240)), Color("687e6d"), false, 2)
	else:
		draw_rect(_rect(Rect2(460, 330, 1790, 1150)), Color("a5af98"))
		_path([Vector2(550, 1100), Vector2(620, 250), Vector2(1400, 250), Vector2(1450, 1000)], Color("998a68"), 5)
		_path([Vector2(1200, 350), Vector2(1200, 1450)], Color("687e6d"), 3)
	for title: String in landmarks():
		var point := _point(landmarks()[title])
		draw_rect(Rect2(point - Vector2(3, 3), Vector2(6, 6)), Color("676e50"))
		var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		draw_string(font, point + Vector2(-width / 2.0, -12), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("34443b"))
	for id: int in game.markers.points:
		var local: Vector2 = game.markers.points[id] - origin()
		if not Rect2(0, 0, 2600, 1800).has_point(local):
			continue
		var point := _point(local)
		draw_circle(point, 8, Color("d7bb6e"))
		draw_string(font, point + Vector2(10, 5), str(id), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("34443b"))
	var you := _point(game.player.position - origin())
	draw_circle(you, 6, Color("ac6743"))
	draw_arc(you, 10, 0, TAU, 24, Color("ac6743"), 2, true)
