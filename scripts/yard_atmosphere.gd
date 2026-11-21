extends Node2D

# Base yard ambience: warm lamp lights, chimney smoke, a few insects near lamps and a faint figure in one window.
# Purely visual; with reduced motion the smoke and window hold still and the insects are hidden.
const Art := preload("res://scripts/art.gd")
const WARM := Color(1.0, 0.70, 0.40)

var world: Node2D
var phase: float = 0.0
var smoke: Sprite2D
var window_shadow: Sprite2D
var insects: Array[Sprite2D] = []

func _init(owner_world: Node2D) -> void:
	world = owner_world

func _ready() -> void:
	z_index = 4
	var disc := Art.soft_disc(Color.WHITE)
	var glow_material := CanvasItemMaterial.new()
	glow_material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var sources: Array[Array] = []
	for foot: Vector2 in world.YARD_LAMPS:
		sources.append([foot + Vector2(-19.5, -51), 1.15, 1.7, 0.08])
	sources.append([world.YARD_LANTERN + Vector2(0, -7.5), 0.75, 0.8, 0.045])
	# Monitoring-post and courtyard industrial lamps, matched to the reservoir and station lamps.
	for foot: Vector2 in world.REST_LAMPS:
		sources.append([foot + Vector2(-13.27, -76.35), 1.15, 1.7, 0.06])
	for entry: Array in sources:
		var light := PointLight2D.new()
		light.texture = disc
		light.position = entry[0]
		light.color = WARM
		light.energy = entry[1]
		light.texture_scale = entry[2]
		add_child(light)
		# Warm pools double as safe lights for spirit-sight overload recovery (perception_system.gd).
		light.add_to_group("safe_light_zones")
		light.set_meta("zone_radius", 128.0 * light.texture_scale * 0.6)
		var glass := Sprite2D.new()
		glass.texture = Art.soft_disc(Color(1.0, 0.78, 0.48, 0.85))
		glass.position = entry[0]
		glass.scale = Vector2.ONE * entry[3]
		glass.material = glow_material
		add_child(glass)
		# At most three insects per light pool; the lantern gets one.
		for index in (2 if entry[3] > 0.05 else 1):
			var insect := Sprite2D.new()
			insect.texture = load(world.YARD_DIR + "insect-glow.png")
			insect.scale = Vector2.ONE * 0.085
			insect.modulate = Color(1, 1, 1, 0.35)
			insect.material = glow_material
			insect.set_meta("center", entry[0])
			insect.set_meta("seed", float(insects.size()) * 2.3)
			add_child(insect)
			insects.append(insect)
	smoke = Sprite2D.new()
	smoke.texture = load(world.YARD_DIR + "smoke.png")
	smoke.centered = false
	smoke.offset = -Vector2(46, 192)
	smoke.scale = Vector2.ONE * 0.5
	smoke.position = world.YARD_SMOKE
	smoke.modulate = Color(1, 1, 1, 0.16)
	add_child(smoke)
	window_shadow = Sprite2D.new()
	window_shadow.texture = load(world.YARD_DIR + "window-shadow-mask.png")
	window_shadow.position = world.YARD_WINDOW
	window_shadow.scale = Vector2.ONE * 0.24
	window_shadow.modulate = Color(0.10, 0.07, 0.05, 0.0)
	add_child(window_shadow)
	_process(0.0)

func _process(delta: float) -> void:
	var still: bool = Art.reduced_motion
	if not still:
		phase = fmod(phase + delta, 600.0)
	for insect: Sprite2D in insects:
		insect.visible = not still
		var t: float = phase * 0.9 + float(insect.get_meta("seed"))
		insect.position = insect.get_meta("center") + Vector2(cos(t) * 14.0 + sin(t * 2.3) * 4.0, sin(t * 1.4) * 9.0 - 4.0)
	# Smoke rises a little and drifts sideways on an 1.8 s breath; alpha stays inside 0.14..0.20.
	var breath: float = 0.0 if still else fmod(phase, 1.8) / 1.8
	smoke.position = world.YARD_SMOKE + Vector2(sin(phase * 0.7) * 2.0 if not still else 0.0, -breath * 3.0)
	smoke.modulate.a = 0.14 if still else 0.17 + sin(phase * TAU / 1.8) * 0.03
	# A figure passes behind the left window now and then: 0.5 s fades, ~4 s held, ~6 s away; held still when reduced.
	var cycle: float = fmod(phase, 11.0)
	var shown: float = 1.0 if still else clampf(minf(cycle / 0.5, (4.5 - cycle) / 0.5), 0.0, 1.0)
	window_shadow.modulate.a = 0.28 * shown
