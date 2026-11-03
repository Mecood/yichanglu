extends RefCounted

const Sheet := preload("res://scripts/art_regions.gd")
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

static func resident(canvas: CanvasItem, index: int, point: Vector2) -> void:
	var region: Rect2 = Sheet.RESIDENTS_REGIONS[index]
	var scale: float = 55.0 / region.size.y
	var breath: float = 0.0 if reduced_motion else sin(Time.get_ticks_msec() * 0.0018 + index) * 0.4
	var destination := Rect2(point + Vector2(-Sheet.RESIDENTS_PIVOTS[index] * scale, 12.0 - region.size.y * scale - breath), Vector2(region.size.x * scale, region.size.y * scale + breath))
	canvas.draw_ellipse(point + Vector2(0, 12), 15.0, 6.0, Color(0.05, 0.09, 0.08, 0.24))
	canvas.draw_texture_rect_region(Sheet.RESIDENTS, destination, region)

static func ground(canvas: CanvasItem, base: Color, seed_value: int) -> void:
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
