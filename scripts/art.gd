extends RefCounted

const Sheet := preload("res://scripts/art_regions.gd")
const WALL_SURFACE := preload("res://assets/art/wall-surface-v1.png")
static var ground_textures: Dictionary = {}
static var reduced_motion: bool = false
static var shared_fonts: Dictionary = {}
static var shadow_texture: GradientTexture2D

static func soft_disc(center: Color) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([center, Color(center, 0.0)])
	var texture := GradientTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture

static func soft_shadow(canvas: CanvasItem, rect: Rect2) -> void:
	if shadow_texture == null:
		shadow_texture = soft_disc(Color(0.015, 0.025, 0.035, 0.32))
		shadow_texture.width = 128
		shadow_texture.height = 128
	canvas.draw_texture_rect(shadow_texture, rect, false)

# Bundled OFL fonts (assets/fonts): Noto Serif SC 700 for headings, Noto Sans SC 400 for UI and dialogue.
static func font(heading: bool = false) -> Font:
	if not shared_fonts.has(heading):
		var resource := FontVariation.new()
		resource.base_font = load("res://assets/fonts/NotoSerifSC.ttf" if heading else "res://assets/fonts/NotoSansSC.ttf")
		resource.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700 if heading else 400}
		shared_fonts[heading] = resource
	return shared_fonts[heading]

# LXGW WenKai, only for handwritten content: papers, messages and letter bodies.
static func hand_font() -> Font:
	if not shared_fonts.has("hand"):
		shared_fonts["hand"] = load("res://assets/fonts/LXGWWenKai-Regular.ttf")
	return shared_fonts["hand"]

static func prop(canvas: CanvasItem, index: int, destination: Rect2, tint: Color = Color.WHITE) -> void:
	canvas.draw_texture_rect_region(Sheet.ENVIRONMENT, destination, Sheet.ENVIRONMENT_REGIONS[index], tint)

static func slice_prop(canvas: CanvasItem, index: int, destination: Rect2, tint: Color = Color.WHITE) -> void:
	canvas.draw_texture_rect_region(Sheet.SLICE_PROPS, destination, Sheet.SLICE_PROPS_REGIONS[index], tint)

static func calibration_part(canvas: CanvasItem, index: int, destination: Rect2) -> void:
	canvas.draw_texture_rect_region(Sheet.WORKSHOP_CALIBRATION, destination, Sheet.WORKSHOP_CALIBRATION_REGIONS[index])

static func workshop_control(canvas: CanvasItem, index: int, destination: Rect2) -> void:
	canvas.draw_texture_rect_region(Sheet.WORKSHOP_CONTROLS, destination, Sheet.WORKSHOP_CONTROLS_REGIONS[index])

static func iron_weight(canvas: CanvasItem, point: Vector2, width: float = 32.0, grounded: bool = true) -> void:
	var region: Rect2 = Sheet.WORKSHOP_CALIBRATION_REGIONS[3]
	var size := region.size * (width / region.size.x)
	if grounded:
		canvas.draw_ellipse(point + Vector2(0, 5), width * 0.48, 4.0, Color(0.03, 0.06, 0.05, 0.28))
	canvas.draw_texture_rect_region(Sheet.WORKSHOP_CALIBRATION, Rect2(point + Vector2(-size.x * 0.5, 8.0 - size.y), size), region)

static func weight_rack(canvas: CanvasItem, point: Vector2) -> void:
	var region: Rect2 = Sheet.WORKSHOP_CALIBRATION_REGIONS[2]
	var size := region.size * (46.0 / region.size.x)
	calibration_part(canvas, 2, Rect2(point + Vector2(-size.x * 0.5, 10.0 - size.y), size))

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
	if row == 1:
		var region: Rect2 = Sheet.INVESTIGATOR_WEST_REGIONS[frame]
		var height := 0.0
		for pose: Rect2 in Sheet.INVESTIGATOR_WEST_REGIONS:
			height = maxf(height, pose.size.y)
		var factor := 66.0 / height
		canvas.draw_texture_rect_region(Sheet.INVESTIGATOR_WEST, Rect2(Vector2(-Sheet.INVESTIGATOR_WEST_PIVOTS[frame] * factor, 12.0 - region.size.y * factor), region.size * factor), region)
		return
	var index: int = row * 4 + frame
	var region: Rect2 = Sheet.INVESTIGATOR_REGIONS[index]
	var height: float = 0.0
	for column in 4:
		height = maxf(height, Sheet.INVESTIGATOR_REGIONS[row * 4 + column].size.y)
	var scale: float = 66.0 / height
	var destination := Rect2(Vector2(-Sheet.INVESTIGATOR_PIVOTS[index] * scale, 12.0 - region.size.y * scale), region.size * scale)
	canvas.draw_texture_rect_region(Sheet.INVESTIGATOR, destination, region)

static func resident(canvas: CanvasItem, index: int, point: Vector2, facing: int, phase: float) -> void:
	if index == 3:
		var region: Rect2 = Sheet.XU_CHENG_REGIONS[facing]
		var anchor: Vector2 = Sheet.XU_CHENG_FEET[facing]
		var factor := 66.0 / 770.0
		soft_shadow(canvas, Rect2(point + Vector2(-13, 4), Vector2(40, 18)))
		canvas.draw_texture_rect_region(Sheet.XU_CHENG, Rect2(point + Vector2(0, 12) + (region.position - anchor) * factor, region.size * factor), region)
		return
	var frame: int = index * 4 + facing
	var region: Rect2 = Sheet.RESIDENTS_REGIONS[frame]
	var height: float = 0.0
	for direction in 4:
		height = maxf(height, Sheet.RESIDENTS_REGIONS[index * 4 + direction].size.y)
	var scale: float = 66.0 / height
	var breath: float = 0.0 if reduced_motion else sin(phase + index) * 0.4
	var destination := Rect2(point + Vector2(-Sheet.RESIDENTS_PIVOTS[frame] * scale, 12.0 - region.size.y * scale - breath), Vector2(region.size.x * scale, region.size.y * scale + breath))
	soft_shadow(canvas, Rect2(point + Vector2(-13, 4), Vector2(40, 18)))
	canvas.draw_texture_rect_region(Sheet.RESIDENTS, destination, region)

static func ground(canvas: CanvasItem, base: Color, seed_value: int, texture: Texture2D = null) -> void:
	canvas.draw_rect(Rect2(-64, -320, 2728, 2440), base.darkened(0.28) if texture == null else Color("243b30"))
	canvas.draw_rect(Rect2(0, 0, 2600, 1800), base)
	canvas.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	if texture != null:
		canvas.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(2600, 0), Vector2(2600, 1800), Vector2(0, 1800)]), PackedColorArray([base]), PackedVector2Array([Vector2.ZERO, Vector2(2600, 0) / 512.0, Vector2(2600, 1800) / 512.0, Vector2(0, 1800) / 512.0]), texture)
		return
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

static func terrain_edge_alpha(point: Vector2, step: int) -> float:
	if step == 14:
		return 1.0
	var variation := sin(point.x / 19.0 + point.y / 37.0) * 1.25 + sin(point.x / 61.0 - point.y / 23.0) * 1.25
	var current := smoothstep(0.0, 14.0, step + variation)
	var previous := smoothstep(0.0, 14.0, step - 1.0 + variation)
	# Compensate overlap so successive translucent fills form one smooth edge.
	return clampf((current - previous) / maxf(0.0001, 1.0 - previous), 0.0, 1.0)

static func terrain_edge_polygons(points: PackedVector2Array, step: int) -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = []
	for polygon: PackedVector2Array in Geometry2D.offset_polygon(points, 6.0 - step, Geometry2D.JOIN_ROUND):
		var clean := PackedVector2Array()
		# Clipper offsets can repeat near-identical vertices, breaking triangulation.
		for point: Vector2 in polygon:
			if clean.is_empty() or point.distance_squared_to(clean[-1]) > 0.0001:
				clean.append(point)
		if clean.size() > 1 and clean[0].distance_squared_to(clean[-1]) <= 0.0001:
			clean.remove_at(clean.size() - 1)
		result.append(clean)
	return result

static func terrain_patch(canvas: CanvasItem, points: PackedVector2Array, base: Color, seed_value: int, texture: Texture2D = null, blend_edges: bool = false) -> void:
	canvas.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	if blend_edges:
		for step in 15:
			for polygon: PackedVector2Array in terrain_edge_polygons(points, step):
				var uv := PackedVector2Array()
				var colors := PackedColorArray()
				for point: Vector2 in polygon:
					uv.append(point / 512.0)
					colors.append(Color(base, terrain_edge_alpha(point, step)))
				canvas.draw_polygon(polygon, colors, uv, texture)
		return
	for step in 4:
		var alpha: float = [0.12, 0.22, 0.48, 1.0][step]
		for polygon: PackedVector2Array in ([points] if step == 0 else Geometry2D.offset_polygon(points, -step * 3.0)):
			var uv := PackedVector2Array()
			for point: Vector2 in polygon:
				uv.append(point / 512.0)
			var tint := Color.WHITE if texture == null else base
			tint.a *= alpha
			canvas.draw_polygon(polygon, PackedColorArray([tint]), uv, _surface_texture(base, seed_value) if texture == null else texture)

static func trail(canvas: CanvasItem, points: PackedVector2Array, width: float, base: Color, seed_value: int, texture: Texture2D = null, blend_edges: bool = false) -> void:
	var curve := Curve2D.new()
	for index in points.size():
		var tangent := (points[mini(index + 1, points.size() - 1)] - points[maxi(index - 1, 0)]) / 6.0
		curve.add_point(points[index], -tangent.limit_length(60.0), tangent.limit_length(60.0))
	var path := curve.get_baked_points()
	for polygon: PackedVector2Array in Geometry2D.offset_polyline(path, width * 0.5, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND):
		terrain_patch(canvas, polygon, base, seed_value, texture, blend_edges)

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
