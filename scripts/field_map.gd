extends Control

const Art := preload("res://scripts/art.gd")
# Same value as game_ui.gd AMBER; game_ui preloads this script, so it is not preloaded back.
const AMBER := Color("c49a5d")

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

func landmarks(area: String = "") -> Dictionary:
	if area.is_empty():
		area = game.region
	if area == "district":
		var places := {"调查据点": Vector2(480, 1050), "停工车间": Vector2(420, 350), "南门": Vector2(340, 650), "检修口": Vector2(1040, 250), "出发牌": game.world.ACTIVITIES.expedition, "设备棚": game.world.ACTIVITIES.parts, "监测点": Vector2(2120, 580)}
		if game.investigation.facts.has("visited_O"):
			places["旧建筑"] = Vector2(2050, 1480)
			places["旧院检修门 · 已开" if game.world.courtyard_gate_open else "旧院检修门 · 内插销"] = game.world.COURTYARD_GATE.get_center()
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
	if area == "reservoir":
		return {"码头 · 交接单" if game.station.disposition != "unresolved" else "返程码头": game.reservoir.POINTS.reservoir_return, "西岸钟": Vector2(840, 960), "东岸平台": Vector2(1790, 1000), "泵房": Vector2(2100, 490), "北岸长堤": Vector2(1280, 210), "检修笼": Vector2(2290, 880), "分线器": Vector2(1880, 1360)}
	var places := {"出发台 · 交接单" if game.station.disposition != "unresolved" else "出发台": game.station.POINTS.station_return, "校准源": Vector2(900, 1000), "记录终端": Vector2(1800, 1000), "北侧栈道": Vector2(1020, 250)}
	if game.station.met_shen:
		places["沈砚"] = game.station.POINTS.shen
	return places

func lead_mark() -> Dictionary:
	return game._lead_map_mark()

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
		var result: Array[Rect2] = [game.district.GATE]
		if game.investigation.facts.has("visited_O") and not game.world.courtyard_gate_open:
			result.append(game.world.COURTYARD_GATE)
		return result
	if game.region == "reservoir":
		return [game.reservoir.GATE, game.reservoir.service.GATE]
	return [game.station.GATE]

func _point(local: Vector2) -> Vector2:
	return map_rect.position + local * map_scale

func _rect(rect: Rect2) -> Rect2:
	return Rect2(_point(rect.position), rect.size * map_scale)

func _road(points: Array, scale: float = 1.0) -> void:
	_path(points, Color("777067"), 10.0 * scale)
	_path(points, Color("c9c2b5"), 5.0 * scale)

func _building(rect: Rect2) -> void:
	draw_rect(rect, Color("96978a"))
	var x := rect.position.x + 10.0
	while x < rect.end.x + rect.size.y:
		var a := Vector2(x, rect.position.y)
		var b := Vector2(x - rect.size.y, rect.end.y)
		var t0 := clampf((a.x - rect.end.x) / maxf(1.0, a.x - b.x), 0.0, 1.0)
		var t1 := clampf((a.x - rect.position.x) / maxf(1.0, a.x - b.x), 0.0, 1.0)
		draw_line(a.lerp(b, t0), a.lerp(b, t1), Color("7d7f72"), 1)
		x += 10.0
	draw_rect(rect, Color("575a52"), false, 2)

func _water(rect: Rect2) -> void:
	draw_rect(rect, Color("8d9c9b"))
	var y := rect.position.y + 8.0
	var row := 0
	while y < rect.end.y:
		var x := rect.position.x + 6.0 + (row % 2) * 10.0
		while x < rect.end.x - 12.0:
			draw_line(Vector2(x, y), Vector2(x + 10.0, y), Color("596c6c"), 1)
			x += 24.0
		y += 12.0
		row += 1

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
	# A-family survey sheet: paper base, faint 32px grid, double-line roads, hatched buildings.
	draw_rect(map_rect, Color("ada699"))
	for gx in range(int(map_rect.position.x), int(map_rect.end.x), 32):
		draw_line(Vector2(gx, map_rect.position.y), Vector2(gx, map_rect.end.y), Color("aba69a"), 1)
	for gy in range(int(map_rect.position.y), int(map_rect.end.y), 32):
		draw_line(Vector2(map_rect.position.x, gy), Vector2(map_rect.end.x, gy), Color("aba69a"), 1)
	draw_rect(map_rect, Color("66605a"), false, 1)
	if game.region == "district":
		_road(game.world.ROAD)
		if game.investigation.facts.has("visited_O"):
			_road(game.world.COURTYARD_PATH, 0.6)
		for index in game.world.BUILDINGS.size():
			if index == 2 and not game.investigation.facts.has("visited_O"):
				continue
			_building(_rect(game.world.BUILDINGS[index]))
		for rect: Rect2 in game.world.ROCKS:
			draw_rect(_rect(rect), Color("96978a"))
			draw_rect(_rect(rect), Color("575a52"), false, 2)
	elif game.region == "reservoir":
		_water(_rect(Rect2(920, 300, 700, 1100)))
		_road(game.reservoir.DETOUR)
		_road([Vector2(900, 920), Vector2(1640, 920)])
		_building(_rect(Rect2(1940, 350, 280, 220)))
	else:
		draw_rect(_rect(Rect2(460, 330, 1790, 1150)), Color("a8a296"))
		_road(game.station.DETOUR)
	for rect: Rect2 in walls():
		draw_rect(_rect(rect), Color("4e504b"))
	for rect: Rect2 in gates():
		var center := _point(rect.get_center())
		var axis := Vector2.DOWN if rect.size.y > rect.size.x else Vector2.RIGHT
		var half := maxf(rect.size.x, rect.size.y) * map_scale * 0.5
		draw_line(center - axis * half, center + axis * half, Color("806946"), 4)
		for end: Vector2 in [center - axis * half, center + axis * half]:
			draw_line(end - axis.orthogonal() * 4, end + axis.orthogonal() * 4, Color("806946"), 2)
	var label_size: int = 20 if game.preferences.values.large_text else 16
	for title: String in landmarks():
		var point := _point(landmarks()[title])
		draw_rect(Rect2(point - Vector2(3, 3), Vector2(6, 6)), Color("575a52"))
		var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size).x
		var offset := Vector2(-width / 2.0, -12)
		if title in ["出发牌", "返程码头", "码头 · 交接单", "出发台", "出发台 · 交接单"] or title.begins_with("调查据点") or title.begins_with("据点 ·"):
			offset.y = label_size + 10
		elif title == "沈砚":
			offset = Vector2(10, label_size / 3.0)
		elif title == "泵房":
			offset.y = -34
		draw_string(font, point + offset, title, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size, Color("211e1b"))
	var lead: Dictionary = lead_mark()
	if not lead.is_empty():
		var spot := _point(lead.point)
		var diamond := PackedVector2Array([spot + Vector2(0, -9), spot + Vector2(9, 0), spot + Vector2(0, 9), spot + Vector2(-9, 0)])
		draw_colored_polygon(diamond, AMBER)
		draw_polyline(diamond + PackedVector2Array([diamond[0]]), Color("20352e"), 2, true)
		var lead_width := font.get_string_size(lead.label, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size).x
		var lead_at := spot + Vector2(-lead_width / 2.0, -14)
		draw_rect(Rect2(lead_at + Vector2(-4, -label_size), Vector2(lead_width + 8, label_size + 6)), Color("eee9dcd8"))
		draw_string(font, lead_at, lead.label, HORIZONTAL_ALIGNMENT_LEFT, -1, label_size, Color("6b4a22"))
	for id: int in game.markers.points:
		var local: Vector2 = game.markers.points[id] - origin()
		if not Rect2(0, 0, 2600, 1800).has_point(local):
			continue
		var point := _point(local)
		draw_circle(point, 8, Color("d7bb6e"))
		draw_string(font, point + Vector2(10, 5), str(id), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("34443b"))
	var you := _point(game.player.position - origin())
	draw_circle(you, 4, Color("211e1b"))
	draw_arc(you, 10, 0, TAU, 32, Color("806946"), 3, true)
