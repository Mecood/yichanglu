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
		var places := {"调查据点": Vector2(480, 1050), "停工车间": Vector2(420, 350), "南门": Vector2(340, 650), "检修口": Vector2(1040, 250), "出发牌": game.world.ACTIVITIES.expedition, "设备棚": Vector2(1260, 985), "监测点": Vector2(2120, 580)}
		if game.investigation.facts.has("visited_O"):
			places["旧建筑"] = Vector2(2050, 1480)
		if game.investigation.facts.has("archive_endpoint"):
			places["D-04 接收箱"] = game.world.ACTIVITIES.archive_endpoint
		if game.monitor_installed:
			places.erase("调查据点")
			places["调查据点 · 监测台"] = Vector2(480, 1050)
		if game.station.disposition != "unresolved":
			places.erase("调查据点")
			places.erase("调查据点 · 监测台")
			places["据点 · 监测与交接" if game.monitor_installed else "据点 · 交接单"] = Vector2(480, 1050)
		return places
	if game.region == "reservoir":
		return {"码头 · 交接单" if game.station.disposition != "unresolved" else "返程码头": game.reservoir.POINTS.reservoir_return, "西岸钟": Vector2(840, 960), "东岸平台": Vector2(1790, 1000), "泵房": Vector2(2100, 490), "北岸长堤": Vector2(1280, 210), "检修笼": Vector2(2290, 880), "分线器": Vector2(1880, 1360)}
	var places := {"出发台 · 交接单" if game.station.disposition != "unresolved" else "出发台": game.station.POINTS.station_return, "校准源": Vector2(900, 1000), "记录终端": Vector2(1800, 1000), "北侧栈道": Vector2(1020, 250)}
	if game.station.met_shen:
		places["沈砚"] = game.station.POINTS.shen
	return places

func walls() -> Array[Rect2]:
	if game.region == "district":
		var result: Array[Rect2] = game.district.WALLS.duplicate()
		if game.investigation.facts.has("visited_O"):
			result.append_array(game.world.WALLS)
		return result
	if game.region == "reservoir":
		return game.reservoir.service.WALLS
	return game.station.WALLS

func gates() -> Array[Rect2]:
	if game.region == "district":
		return [game.district.GATE]
	if game.region == "reservoir":
		return [game.reservoir.GATE, game.reservoir.service.GATE]
	return [game.station.GATE]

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
		for rect: Rect2 in game.world.ROCKS:
			draw_rect(_rect(rect), Color("919986"))
	elif game.region == "reservoir":
		draw_rect(_rect(Rect2(920, 300, 700, 1100)), Color("829e9a"))
		_path(game.reservoir.DETOUR, Color("998a68"), 5)
		_path([Vector2(900, 920), Vector2(1640, 920)], Color("998a68"), 5)
		draw_rect(_rect(Rect2(1940, 350, 280, 220)), Color("687e6d"))
	else:
		draw_rect(_rect(Rect2(460, 330, 1790, 1150)), Color("a5af98"))
		_path(game.station.DETOUR, Color("998a68"), 5)
	for rect: Rect2 in walls():
		draw_rect(_rect(rect), Color("687e6d"))
	for rect: Rect2 in gates():
		var center := _point(rect.get_center())
		var axis := Vector2.DOWN if rect.size.y > rect.size.x else Vector2.RIGHT
		var half := maxf(rect.size.x, rect.size.y) * map_scale * 0.5
		draw_line(center - axis * half, center + axis * half, Color("a1653f"), 3)
		for end: Vector2 in [center - axis * half, center + axis * half]:
			draw_line(end - axis.orthogonal() * 4, end + axis.orthogonal() * 4, Color("a1653f"), 2)
	var label_size: int = 20 if game.preferences.values.large_text else 16
	for title: String in landmarks():
		var point := _point(landmarks()[title])
		draw_rect(Rect2(point - Vector2(3, 3), Vector2(6, 6)), Color("676e50"))
		var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size).x
		var offset := Vector2(-width / 2.0, -12)
		if title in ["出发牌", "返程码头", "码头 · 交接单", "出发台", "出发台 · 交接单"] or title.begins_with("调查据点") or title.begins_with("据点 ·"):
			offset.y = label_size + 10
		elif title == "沈砚":
			offset = Vector2(10, label_size / 3.0)
		elif title == "泵房":
			offset.y = -34
		draw_string(font, point + offset, title, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size, Color("34443b"))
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
