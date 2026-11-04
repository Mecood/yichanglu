extends RefCounted

const Sheet := preload("res://scripts/art_regions.gd")
const WALL_SURFACE := preload("res://assets/art/wall-surface-v1.png")
static var ground_textures: Dictionary = {}
static var reduced_motion: bool = false
static var shared_fonts: Dictionary = {}

static func font(heading: bool = false) -> SystemFont:
	if not shared_fonts.has(heading):
		var resource := SystemFont.new()
		resource.font_names = PackedStringArray(["Songti SC", "Noto Serif CJK SC", "Hiragino Sans GB"]) if heading else PackedStringArray(["Hiragino Sans GB", "PingFang SC", "Noto Sans CJK SC", "Microsoft YaHei"])
		shared_fonts[heading] = resource
	return shared_fonts[heading]

static func prop(canvas: CanvasItem, index: int, destination: Rect2, tint: Color = Color.WHITE) -> void:
	canvas.draw_texture_rect_region(Sheet.ENVIRONMENT, destination, Sheet.ENVIRONMENT_REGIONS[index], tint)

static func iron_weight(canvas: CanvasItem, point: Vector2, width: float = 32.0, grounded: bool = true) -> void:
	var region: Rect2 = Sheet.IRON_WEIGHT_REGIONS[0]
	var size := region.size * (width / region.size.x)
	if grounded:
		canvas.draw_ellipse(point + Vector2(0, 5), width * 0.48, 4.0, Color(0.03, 0.06, 0.05, 0.28))
	canvas.draw_texture_rect_region(Sheet.IRON_WEIGHT, Rect2(point + Vector2(-size.x * 0.5, 8.0 - size.y), size), region)

static func weight_rack(canvas: CanvasItem, point: Vector2) -> void:
	var region: Rect2 = Sheet.WEIGHT_RACK_REGIONS[0]
	var size := region.size * (50.0 / region.size.x)
	canvas.draw_texture_rect_region(Sheet.WEIGHT_RACK, Rect2(point - size * 0.5, size), region)

static func receiver(canvas: CanvasItem, point: Vector2, remaining: float, window: float, width: float = 44.0, active_color: Color = Color("b8ded2")) -> void:
	var region: Rect2 = Sheet.RECEIVER_REGIONS[0]
	var size := region.size * (width / region.size.x)
	canvas.draw_ellipse(point + Vector2(0, size.y * 0.35), width * 0.45, 4.0, Color(0.03, 0.06, 0.05, 0.25))
	canvas.draw_texture_rect_region(Sheet.RECEIVER, Rect2(point - size * 0.5, size), region)
	canvas.draw_circle(point, 7.0, active_color if remaining > 0.0 else Color("304740"))
	canvas.draw_arc(point, 7.0, 0, TAU, 24, Color("8eaa98"), 1.5, true)
	if remaining > 0.0:
		canvas.draw_arc(point, width * 0.6, -PI * 0.5, -PI * 0.5 + TAU * clampf(remaining / window, 0.0, 1.0), 40, active_color, 2.0, true)

static func gate_panels(rect: Rect2, opened: bool) -> Array[Rect2]:
	if opened:
		var pocket: float = minf(16.0, rect.size.y * 0.2)
		return [Rect2(rect.position - Vector2(0, pocket), Vector2(rect.size.x, pocket)), Rect2(Vector2(rect.position.x, rect.end.y), Vector2(rect.size.x, pocket))]
	var half := Vector2(rect.size.x, rect.size.y * 0.5)
	return [Rect2(rect.position, half), Rect2(rect.position + Vector2(0, half.y), half)]

static func sliding_gate(canvas: CanvasItem, rect: Rect2, opened: bool, tint: Color) -> void:
	for panel: Rect2 in gate_panels(rect, opened):
		canvas.draw_rect(Rect2(panel.position + Vector2(2, 2), panel.size), Color(0.03, 0.06, 0.05, 0.3))
		canvas.draw_rect(panel, tint.darkened(0.38))
		canvas.draw_rect(panel.grow(-2), tint)
		for y in range(int(panel.position.y) + 4, int(panel.end.y) - 1, 7 if opened else 14):
			canvas.draw_line(Vector2(panel.position.x + 3, y), Vector2(panel.end.x - 3, y), tint.darkened(0.4), 2.0, true)
		canvas.draw_line(panel.position + Vector2(1, 1), Vector2(panel.position.x + 1, panel.end.y - 1), tint.lightened(0.3), 1.5, true)
	for y: float in [rect.position.y, rect.end.y]:
		canvas.draw_rect(Rect2(rect.position.x - 4, y - 2, rect.size.x + 8, 4), Color("526257"))
		canvas.draw_line(Vector2(rect.position.x - 3, y - 2), Vector2(rect.end.x + 3, y - 2), Color("bbc2a5"), 1.5, true)
	var center := rect.get_center()
	if opened:
		for side: float in [-1.0, 1.0]:
			var tip := center + Vector2(side * minf(8.0, rect.size.x * 0.35), 0)
			canvas.draw_polyline(PackedVector2Array([tip + Vector2(-side * 4, -4), tip, tip + Vector2(-side * 4, 4)]), Color("a5cbbb"), 2.0, true)
	else:
		canvas.draw_line(center + Vector2(-rect.size.x * 0.5 + 3, 0), center + Vector2(rect.size.x * 0.5 - 3, 0), Color("dbc59a"), 3.0, true)

static func hero(canvas: CanvasItem, facing: Vector2, walk_phase: float, moving: bool) -> void:
	var row: int = (1 if facing.x < 0 else 2) if absf(facing.x) > absf(facing.y) else (3 if facing.y < 0 else 0)
	var frame: int = int(walk_phase * 0.67) % 4 if moving and not reduced_motion else 1
	var index: int = row * 4 + frame
	var region: Rect2 = Sheet.INVESTIGATOR_REGIONS[index]
	var height: float = 0.0
	for column in 4:
		height = maxf(height, Sheet.INVESTIGATOR_REGIONS[row * 4 + column].size.y)
	var scale: float = 54.0 / height
	var destination := Rect2(Vector2(-Sheet.INVESTIGATOR_PIVOTS[index] * scale, 12.0 - region.size.y * scale), region.size * scale)
	canvas.draw_texture_rect_region(Sheet.INVESTIGATOR, destination, region)

static func resident(canvas: CanvasItem, index: int, point: Vector2, facing: int, phase: float) -> void:
	var frame: int = index * 4 + facing
	var region: Rect2 = Sheet.RESIDENTS_REGIONS[frame]
	var height: float = 0.0
	for direction in 4:
		height = maxf(height, Sheet.RESIDENTS_REGIONS[index * 4 + direction].size.y)
	var scale: float = 55.0 / height
	var breath: float = 0.0 if reduced_motion else sin(phase + index) * 0.4
	var destination := Rect2(point + Vector2(-Sheet.RESIDENTS_PIVOTS[frame] * scale, 12.0 - region.size.y * scale - breath), Vector2(region.size.x * scale, region.size.y * scale + breath))
	canvas.draw_ellipse(point + Vector2(0, 12), 15.0, 6.0, Color(0.05, 0.09, 0.08, 0.24))
	canvas.draw_texture_rect_region(Sheet.RESIDENTS, destination, region)

static func ground(canvas: CanvasItem, base: Color, seed_value: int) -> void:
	canvas.draw_rect(Rect2(-64, -320, 2728, 2440), base.darkened(0.28))
	canvas.draw_rect(Rect2(0, 0, 2600, 1800), base)
	canvas.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	canvas.draw_texture_rect(_surface_texture(base, seed_value), Rect2(0, 0, 2600, 1800), true)
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	for index in 250:
		var point := Vector2(random.randf_range(0, 2600), random.randf_range(0, 1800))
		canvas.draw_line(point, point + Vector2(4, -7), Color(0.57, 0.64, 0.47, 0.14), 1.4, true)

static func surface(canvas: CanvasItem, rect: Rect2, base: Color, seed_value: int) -> void:
	canvas.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	canvas.draw_rect(rect, base)
	canvas.draw_texture_rect(_surface_texture(base, seed_value), rect, true)

static func walls(canvas: CanvasItem, rectangles: Array[Rect2]) -> void:
	canvas.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for rect: Rect2 in rectangles:
		canvas.draw_rect(Rect2(rect.position + Vector2(3, 5), rect.size), Color(0.04, 0.08, 0.06, 0.3))
		canvas.draw_rect(Rect2(rect.position + Vector2(0, 3), rect.size), Color("35483e"))
	for rect: Rect2 in rectangles:
		var points := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
		var uv := PackedVector2Array()
		for point: Vector2 in points:
			uv.append(point / 128.0)
		canvas.draw_polygon(points, PackedColorArray([Color.WHITE]), uv, WALL_SURFACE)
		if rect.size.x > rect.size.y:
			canvas.draw_line(rect.position + Vector2(0, 1), Vector2(rect.end.x, rect.position.y + 1), Color(0.67, 0.71, 0.61, 0.7), 1.5)
			canvas.draw_line(Vector2(rect.position.x, rect.end.y - 1), rect.end - Vector2(0, 1), Color("435348"), 2.0)
			for x in range(int(rect.position.x) + 32, int(rect.end.x), 64):
				canvas.draw_line(Vector2(x, rect.position.y + 2), Vector2(x, rect.end.y - 2), Color(0.17, 0.23, 0.19, 0.55), 1.3)
		else:
			canvas.draw_line(rect.position + Vector2(1, 0), Vector2(rect.position.x + 1, rect.end.y), Color(0.67, 0.71, 0.61, 0.7), 1.5)
			canvas.draw_line(Vector2(rect.end.x - 1, rect.position.y), rect.end - Vector2(1, 0), Color("435348"), 2.0)
			for y in range(int(rect.position.y) + 32, int(rect.end.y), 64):
				canvas.draw_line(Vector2(rect.position.x + 2, y), Vector2(rect.end.x - 2, y), Color(0.17, 0.23, 0.19, 0.55), 1.3)

static func terrain_patch(canvas: CanvasItem, points: PackedVector2Array, base: Color, seed_value: int) -> void:
	canvas.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	for step in 4:
		var alpha: float = [0.12, 0.22, 0.48, 1.0][step]
		for polygon: PackedVector2Array in ([points] if step == 0 else Geometry2D.offset_polygon(points, -step * 3.0)):
			var uv := PackedVector2Array()
			for point: Vector2 in polygon:
				uv.append(point / 512.0)
			canvas.draw_polygon(polygon, PackedColorArray([Color(1.0, 1.0, 1.0, alpha)]), uv, _surface_texture(base, seed_value))

static func trail(canvas: CanvasItem, points: PackedVector2Array, width: float, base: Color, seed_value: int) -> void:
	var curve := Curve2D.new()
	for index in points.size():
		var tangent := (points[mini(index + 1, points.size() - 1)] - points[maxi(index - 1, 0)]) / 6.0
		curve.add_point(points[index], -tangent.limit_length(60.0), tangent.limit_length(60.0))
	var path := curve.get_baked_points()
	for polygon: PackedVector2Array in Geometry2D.offset_polyline(path, width * 0.5, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND):
		terrain_patch(canvas, polygon, base, seed_value)

static func _surface_texture(base: Color, seed_value: int) -> NoiseTexture2D:
	var key := base.to_html() + str(seed_value)
	if ground_textures.has(key):
		return ground_textures[key]
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.035
	noise.fractal_octaves = 5
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.32, 0.58, 0.76, 1.0])
	gradient.colors = PackedColorArray([base.darkened(0.08), base.darkened(0.035), base, base.lightened(0.012), base.lightened(0.025)])
	var texture := NoiseTexture2D.new()
	texture.width = 512
	texture.height = 512
	texture.seamless = true
	texture.noise = noise
	texture.color_ramp = gradient
	ground_textures[key] = texture
	return texture
