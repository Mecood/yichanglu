extends Node2D

const Art := preload("res://scripts/art.gd")
const EnvironmentProp := preload("res://scripts/environment_prop.gd")
const PLATE := preload("res://assets/art/workshop-room/workshop-room-plate-v2.png")
const ORIGIN := Vector2(130, 48)
const SCALE := 0.6
const FLOOR := Rect2(160, 120, 860, 480)
# Apply the same indoor ambient compensation to artwork and live objects, not lights.
const INTERIOR_TINT := Color(1.6, 1.3, 1.1)
const PERIMETER := [Vector2(14, 12), Vector2(1520, 12), Vector2(1535, 300), Vector2(1535, 470), Vector2(1524, 955), Vector2(1450, 963), Vector2(448, 963), Vector2(255, 963), Vector2(8, 964)]
const FURNITURE := {
	"repair_stock": {"point": Vector2(247, 324), "foot": Rect2(-48, -36, 98, 38), "outline": [Vector2(114, 180), Vector2(144, 162), Vector2(274, 165), Vector2(288, 441), Vector2(272, 460), Vector2(115, 459)]},
	"repair_bench": {"point": Vector2(391, 330), "foot": Rect2(-75, -42, 150, 44), "outline": [Vector2(307, 220), Vector2(553, 220), Vector2(567, 353), Vector2(563, 470), Vector2(311, 470), Vector2(306, 396)]},
	"repair_spares": {"point": Vector2(624, 304), "foot": Rect2(-47, -29, 96, 40), "outline": [Vector2(742, 223), Vector2(772, 202), Vector2(868, 204), Vector2(906, 232), Vector2(906, 426), Vector2(744, 426)]},
	"stock_rack": {"point": Vector2(193, 389), "foot": Rect2(-30, -39, 60, 40), "outline": [Vector2(51, 307), Vector2(77, 299), Vector2(103, 371), Vector2(139, 370), Vector2(157, 560), Vector2(151, 571), Vector2(51, 571)]},
	"incoming": {"point": Vector2(228, 557), "foot": Rect2(-54, -41, 108, 41), "outline": [Vector2(54, 629), Vector2(79, 637), Vector2(98, 690), Vector2(148, 665), Vector2(208, 675), Vector2(254, 745), Vector2(254, 850), Vector2(106, 850), Vector2(77, 813), Vector2(53, 811)]},
}
const FOREGROUND := [
	{"foot": 226.0, "outline": [Vector2(1051, 90), Vector2(1116, 92), Vector2(1118, 73), Vector2(1317, 73), Vector2(1319, 94), Vector2(1364, 96), Vector2(1370, 116), Vector2(1445, 116), Vector2(1461, 133), Vector2(1464, 282), Vector2(1354, 282), Vector2(1338, 297), Vector2(1156, 297), Vector2(1141, 282), Vector2(1051, 282)]},
	{"foot": 324.0, "outline": [Vector2(969, 8), Vector2(1010, 8), Vector2(1013, 455), Vector2(970, 455)]},
	{"foot": 624.0, "outline": [Vector2(970, 633), Vector2(1013, 633), Vector2(1015, 881), Vector2(1523, 881), Vector2(1523, 963), Vector2(448, 963), Vector2(450, 882), Vector2(970, 880)]},
	{"foot": 624.0, "outline": [Vector2(8, 881), Vector2(254, 882), Vector2(254, 963), Vector2(8, 963)]},
]

var player: CharacterBody2D
var fixtures: Dictionary = {}
var warm_lights: Array[PointLight2D] = []
var window_lights: Array[PointLight2D] = []
var foreground: Node2D

func camera_blend(point: Vector2) -> float:
	return clampf(minf(minf(point.x - FLOOR.position.x, FLOOR.end.x - point.x), minf(point.y - FLOOR.position.y, FLOOR.end.y - point.y)) / 60.0, 0.0, 1.0)

func _ready() -> void:
	player = get_parent().player
	y_sort_enabled = true
	for id: String in FURNITURE:
		var item: Dictionary = FURNITURE[id]
		var bounds := _outline_bounds(item.outline)
		bounds.position -= item.point
		var prop := EnvironmentProp.new(item.point, bounds, item.foot, player, _draw_fixture.bind(id))
		prop.baked_shadow = true
		prop.self_modulate = INTERIOR_TINT
		prop.name = id.to_pascal_case()
		fixtures[id] = prop
		add_child(prop)
	foreground = Node2D.new()
	foreground.name = "PlateForeground"
	foreground.z_index = 3
	foreground.self_modulate = INTERIOR_TINT
	foreground.draw.connect(_draw_foreground.bind(foreground))
	add_child(foreground)

func _outline_bounds(points: Array) -> Rect2:
	var bounds := Rect2(ORIGIN + points[0] * SCALE, Vector2.ZERO)
	for point: Vector2 in points:
		bounds = bounds.expand(ORIGIN + point * SCALE)
	return bounds

func _paint(canvas: CanvasItem, source: Array, offset := Vector2.ZERO, alpha := 1.0) -> void:
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	for pixel: Vector2 in source:
		points.append(ORIGIN + pixel * SCALE - offset)
		uv.append(pixel / Vector2(1536, 1024))
	canvas.draw_polygon(points, PackedColorArray([Color(1, 1, 1, alpha)]), uv, PLATE)

func draw_floor(canvas: CanvasItem) -> void:
	_paint(canvas, PERIMETER)

func _draw_fixture(canvas: CanvasItem, id: String) -> void:
	_paint(canvas, FURNITURE[id].outline, fixtures[id].position)

func _draw_foreground(canvas: CanvasItem) -> void:
	var actor := Rect2(player.position - Vector2(20, 66), Vector2(40, 78))
	for item: Dictionary in FOREGROUND:
		if player.position.y < item.foot:
			_paint(canvas, item.outline, Vector2.ZERO, 0.6 if _outline_bounds(item.outline).intersects(actor) else 1.0)

func install_lights() -> void:
	var district := get_parent()
	for item: CanvasItem in [district, district.get_node("Terrain"), district.hoist, district.hoist.frame, district.hoist.winch] + district.props.values():
		item.self_modulate = INTERIOR_TINT
	# Elevated lamps light their artwork; ground pools use real collision shadows.
	for item: Array in [[Vector2(442, 239), Vector2(395, 346), 0.65], [Vector2(1299, 163), Vector2(909, 243), 0.55], [Vector2(580, 167), Vector2(478, 309), 0.35]]:
		warm_lights.append(_work_light(ORIGIN + item[0] * SCALE, Vector2(0.65, 0.65), Color("ffd4a0"), item[2], false))
		warm_lights.append(_work_light(item[1], Vector2(1.2, 1.0), Color("ffd4a0"), item[2], true))
	warm_lights.append(_work_light(get_parent().POINTS.factory_lamp + Vector2(0, 9), Vector2(0.9, 0.9), Color("ffd4a0"), 0.5, true))
	for x: float in [365, 803]:
		window_lights.append(_work_light(ORIGIN + Vector2(x, 140) * SCALE, Vector2(0.8, 0.6), Color("b9d2de"), 0.12, false))
	_process(0.0)

func _work_light(point: Vector2, size: Vector2, tint: Color, energy: float, shadows: bool) -> PointLight2D:
	var light := PointLight2D.new()
	light.position = point
	light.texture = Art.soft_disc(Color.WHITE)
	light.scale = size
	light.color = tint
	light.energy = energy
	light.shadow_enabled = shadows
	light.shadow_item_cull_mask = 2
	light.shadow_filter = Light2D.SHADOW_FILTER_PCF5
	add_child(light)
	return light

func _process(_delta: float) -> void:
	player.self_modulate = Color.WHITE.lerp(INTERIOR_TINT, camera_blend(player.position))
	var resident: Node2D = get_parent().resident_body
	resident.self_modulate = Color.WHITE.lerp(INTERIOR_TINT, camera_blend(resident.position))
	for light: PointLight2D in warm_lights:
		light.enabled = get_parent().lamp_on
	if is_instance_valid(foreground):
		foreground.queue_redraw()
