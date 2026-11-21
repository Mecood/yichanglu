extends Node2D

const Art := preload("res://scripts/art.gd")
const EnvironmentProp := preload("res://scripts/environment_prop.gd")
const ROOM := preload("res://assets/art/opening/clearing-room-v2.png")
const OBJECTS := preload("res://assets/art/opening/clearing-objects-v1.png")
const WORKBAND := preload("res://assets/art/opening/sorting-workband-v1.png")
const ROOM_SCALE := 0.54
const ART_RECT := Rect2(0, -43.2, 388.8, 259.2)
const RECT := Rect2(6.48, 35.1, 375.84, 180.9)
# Saves retain the original design coordinates; only world positions use ROOM_SCALE.
const SAVE_RECT := Rect2(0, 0, 720, 480)
const START_POSITION := Vector2(86.4, 189)
const PASSAGE_Y := 162.0
# The hero draws feet at center.y + 12; a 13px circle contacts 25px before that painted line.
const TABLE := Rect2(36, 35.1, 181, 30.12)
const WALLS: Array[Rect2] = [Rect2(-20, -100, 440, 135.1), Rect2(-20, 35.1, 26.48, 180.9), Rect2(382.32, 35.1, 37.68, 180.9), Rect2(6.48, 204.12, 271.62, 11.88), Rect2(326.7, 204.12, 55.62, 11.88), Rect2(-20, 216, 440, 20)]
const FURNITURE := {
	"workband": {"region": Rect2(14, 108, 1746, 737), "anchor": Vector2(887, 839), "scale": 0.106, "point": Vector2(127, 90.22), "foot": TABLE}
}
# The single installation's back upstand meets y35.1; this is the flat surface below it.
const TABLETOP := Rect2(43, 38.9, 169, 13.2)
const ITEMS := {
	"tray": {"region": Rect2(36, 716, 375, 207), "point": Vector2(140, 46), "width": 28.0},
	"paper": {"region": Rect2(440, 692, 331, 228), "point": Vector2(176, 45.6), "width": 16.0},
	"receipt": {"region": Rect2(798, 743, 182, 128), "point": Vector2(205, 45.6), "width": 12.0},
	"request": {"region": Rect2(1017, 705, 185, 199), "point": Vector2(64.354, 26.355), "width": 16.0},
	"hand": {"region": Rect2(1249, 654, 251, 299), "point": Vector2(142.16, 43.84), "width": 10.0}
}
# Handle the paper midway between tray and drying place, within reach in either state.
# Door threshold drawn as the leave interaction frame; shared by the room, first verification and lead marker.
const LEAVE_RECT := Rect2(278.1, 189, 48.6, 24.3)
const POINTS := {"plate": Vector2(140, 80.22), "paper": Vector2(158, 80.22), "receipt": Vector2(205, 80.22), "request": Vector2(64.354, 80.22), "leave": Vector2(302.4, 197.1)}
const RECEIPT := "浸潮的随货残单\n\n起运旧址：山口 · 水塔南侧旧院（地下基座拆出）\n器物标号：清退04-甲 · 刻纹旧铜盘（缺角母盘一只，附浸潮封纸）\n\n（原单据中段有一行老式铅印小字：「高危封压遗物，严禁脱离底座，须原封移交联合保管——」，但这行字被人用粗黑墨水重重涂死，旁边用钢笔改写成：「破损废铜，转入民间旧物仓散置」。）\n\n页脚钢笔旁注（字迹斯文克制，墨色冷淡）：\n「拆自山口旧基座，无须回库。三周前混入山下旧物仓散置；七日内记异常回流。——砚」"
const REQUEST := "林岚托下山货车捎来的急信\n\n见字速来。\n这几天山口邪门得很。通往旧水塔的那段山路像是活了过来，我连着三晚想过去核对管线，明明一步没停地往前走，抬头却总是退回据点门前的旧路桩。\n\n更让我心里发毛的是今天清晨。我在道路监测点的木桩底下，捡到了老陈那支摔裂的旧手电——可老陈半年前就在那段路上没了踪影，当时搜遍了整座山谷，连半片衣角都没找着，他的手电怎么会突然冒出来？\n\n我守在停工车间南墙外，不敢一个人乱闯。前院木屋给你留了灯，桌上的工具你随便用。你夜班一完就上山来帮我看看，记住，夜里走山路千万留神脚下的影子。\n——林岚"

class OpeningProp extends EnvironmentProp:
	func _process(_delta: float) -> void:
		if not present:
			return
		var local := to_local(player.global_position)
		z_index = 3 if local.y + 12.0 < 0.0 else 1
		modulate.a = 0.6 if z_index == 3 and bounds.intersects(Rect2(local - Vector2(20, 44), Vector2(40, 56))) else 1.0
		queue_redraw()

signal progress_changed(message: String)
signal depart_requested

var active: bool = false
var contact: bool = true
var awakened: bool = false
var receipt_taken: bool = false
var request_read: bool = false
var departed: bool = false
var phase: float = 0.0
var collision_shapes: Array[CollisionShape2D] = []
var fixtures: Dictionary = {}
var lamp: PointLight2D
var verification: Node2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	y_sort_enabled = true
	var unlit := CanvasItemMaterial.new()
	unlit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unlit
	for id: String in FURNITURE:
		var item: Dictionary = FURNITURE[id]
		var bounds := Rect2((item.region.position - item.anchor) * item.scale, item.region.size * item.scale)
		var prop := OpeningProp.new(item.point, bounds, Rect2(item.foot.position - item.point, item.foot.size), get_parent().get_node("Player"), _draw_fixture.bind(id))
		prop.name = id.to_pascal_case()
		prop.baked_shadow = true
		prop.material = unlit
		fixtures[id] = prop
		add_child(prop)
	for rect: Rect2 in WALLS:
		var body := StaticBody2D.new()
		body.position = rect.get_center()
		var shape := CollisionShape2D.new()
		var rectangle := RectangleShape2D.new()
		rectangle.size = rect.size
		shape.shape = rectangle
		body.add_child(shape)
		add_child(body)
		collision_shapes.append(shape)
	lamp = PointLight2D.new()
	lamp.texture = Art.soft_disc(Color.WHITE)
	lamp.position = ITEMS.tray.point
	lamp.color = Color(1.0, 0.78, 0.48)
	lamp.energy = 0.8
	lamp.texture_scale = 2.2 * ROOM_SCALE
	add_child(lamp)
	set_active(active)

func set_active(enabled: bool) -> void:
	active = enabled
	visible = enabled
	set_process(enabled)
	for shape: CollisionShape2D in collision_shapes:
		shape.set_deferred("disabled", not enabled)
	for prop: StaticBody2D in fixtures.values():
		prop.set_present(enabled)
	if is_instance_valid(lamp):
		lamp.enabled = enabled

func _process(delta: float) -> void:
	if not Art.reduced_motion:
		phase += delta
	queue_redraw()

func walkable(local_point: Vector2) -> bool:
	# The player's 13px body can stop a fraction short of the physics contact boundary.
	if not RECT.grow(-12).has_point(local_point):
		return false
	for rect: Rect2 in WALLS:
		if local_point.distance_to(local_point.clamp(rect.position, rect.end)) < 12.0:
			return false
	for item: Dictionary in FURNITURE.values():
		var rect: Rect2 = item.foot
		if local_point.distance_to(local_point.clamp(rect.position, rect.end)) < 12.0:
			return false
	return true

func nearby_interaction(global_point: Vector2) -> Dictionary:
	if not active:
		return {}
	var local_point := to_local(global_point)
	var nearest: String = ""
	var distance: float = 30.0
	for id: String in POINTS:
		var next: float = local_point.distance_to(POINTS[id])
		if next <= distance:
			var ray := PhysicsRayQueryParameters2D.create(global_point, to_global(POINTS[id]), 1)
			if next < 1.0 or get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
				nearest = id
				distance = next
	if nearest.is_empty():
		return {}
	var labels := {"plate": "查看刻纹旧铜盘", "paper": "揭开贴在铜盘上的湿纸" if contact else "将湿纸放回旧盘作对照", "receipt": "拾取桌角的随货残单" if not receipt_taken else "重读随货残单", "request": "阅读木板上林岚的急信", "leave": "锁好旧物，连夜赶往山口"}
	var bounds := LEAVE_RECT if nearest == "leave" else item_rect("tray" if nearest == "plate" else nearest)
	var badge_point := Vector2(bounds.get_center().x, 230 if nearest == "leave" else -18)
	return {"id": nearest, "label": labels[nearest], "point": to_global(POINTS[nearest]), "bounds": Rect2(to_global(bounds.position), bounds.size), "badge_point": to_global(badge_point)}

func interact(id: String, global_point: Vector2) -> Dictionary:
	var target := nearby_interaction(global_point)
	if target.is_empty() or target.id != id:
		return {}
	var message := ""
	var document := ""
	match id:
		"plate":
			message = "沉甸甸的青铜圆盘，外圈缺了一角，内壁刻着一圈圈深浅不一的同心弧槽。那张浸着黑潮的湿纸死死贴在盘心，纸面每隔两三秒就轻微抽动一下，像是底下有什么东西正隔着铜盘往外顶。先把湿纸揭开看看。" if contact else "湿纸已经挪开，盘面不再颤动。可只要定睛去看，铜盘缺口处仍缠着一缕挥之不去的冷影，耳底的沉钟声也会跟着变重。"
		"paper":
			var first := not awakened
			contact = not contact
			awakened = true
			if not contact:
				message = "盘面上的抽动停了，手影散了——可眼底的冷青、耳底的沉钟和暗角的影子都留下了。" if first else "湿纸重新撤离，桌面上的手影散去。但眼底的冷光和耳边的闷响已经扎了根，单靠分开它们救不了我自己。"
			else:
				message = "湿纸刚一碰触铜盘，那只苍白手影立刻在桌面上重聚，水痕又开始沿着旧槽攀爬。异象确实是由接触激发的——不能让它继续开着，立刻把纸盘分开。"
		"receipt":
			receipt_taken = true
			document = RECEIPT
			message = "残单上的旧警示被人用黑墨涂死了，页脚还留着一行冷淡的钢笔批注。这只旧铜盘是三周前被人特意混进民间旧物仓的。"
		"request":
			request_read = true
			document = REQUEST
			message = "林岚信里提到的山口旧水塔，恰恰就是这只旧铜盘运出来的地方。"
		"leave":
			if not awakened or contact:
				return {"message": "台灯下的湿纸还在顺着铜盘抽动。先把纸和盘彻底分开，不能留着这东西在屋里继续发作。"}
			if not receipt_taken:
				return {"message": "桌角还压着那张随货残单。先弄清这只旧铜盘是从哪儿运来的，出门才有头绪。"}
			if not request_read:
				return {"message": "墙边木板上钉着林岚托人捎来的急信，出门前先看一眼她那边出了什么事。"}
			departed = true
			progress_changed.emit("已将旧铜盘锁入暗匣，收妥残单与急信。为查明沾染源头并核实老陈遗物，连夜动身赶往山口。")
			depart_requested.emit()
			return {"message": "山口旧水塔、半年前失踪的老陈、还有那个在残单上署名「砚」的人……所有线头都系在同一处。想活命，今晚就得上山。"}
		_:
			return {}
	progress_changed.emit(message)
	queue_redraw()
	return {"message": message, "document": document}

func current_goal() -> String:
	if not awakened:
		return "查看台灯下的旧铜盘与湿纸"
	if contact:
		return "将黑潮湿纸与旧铜盘分开"
	if not receipt_taken:
		return "查看桌角的随货残单"
	if not request_read:
		return "阅读木板上林岚的急信"
	return "锁好旧物，动身前往山口"

func to_data() -> Dictionary:
	return {"contact": contact, "awakened": awakened, "receipt_taken": receipt_taken, "request_read": request_read, "departed": departed}

func from_data(data: Dictionary) -> void:
	contact = data.contact
	awakened = data.awakened
	receipt_taken = data.receipt_taken
	request_read = data.request_read
	departed = data.departed
	queue_redraw()

static func valid_data(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	for key: String in ["contact", "awakened", "receipt_taken", "request_read", "departed"]:
		if not data.get(key) is bool:
			return false
	if not data.contact and not data.awakened:
		return false
	return not data.departed or (data.awakened and not data.contact and data.receipt_taken and data.request_read)

func item_rect(id: String) -> Rect2:
	var item: Dictionary = ITEMS[id]
	var size: Vector2 = item.region.size * (item.width / item.region.size.x)
	var point: Vector2 = ITEMS.tray.point + Vector2(0, -0.54) if id == "paper" and contact else item.point
	return Rect2(point - size * 0.5, size)

func _draw_item(canvas: CanvasItem, id: String, offset: Vector2, tint := Color.WHITE) -> void:
	var rect := item_rect(id)
	rect.position -= offset
	if contact and not Art.reduced_motion:
		if id == "paper":
			rect.position.x += sin(phase * 2.6) * 0.45
		elif id == "hand":
			rect.position.y += sin(phase * 2.6) * 0.6
	canvas.draw_texture_rect_region(OBJECTS, rect, ITEMS[id].region, tint)

func _draw_fixture(canvas: CanvasItem, id: String) -> void:
	var item: Dictionary = FURNITURE[id]
	canvas.draw_texture_rect_region(WORKBAND, Rect2((item.region.position - item.anchor) * item.scale, item.region.size * item.scale), item.region)
	if is_instance_valid(verification) and verification.active():
		verification.draw_items(canvas, item.point)
		_draw_item(canvas, "request", item.point)
		return
	_draw_item(canvas, "tray", item.point)
	_draw_item(canvas, "paper", item.point)
	_draw_item(canvas, "request", item.point)
	if not receipt_taken:
		_draw_item(canvas, "receipt", item.point)
	if contact or awakened:
		_draw_item(canvas, "hand", item.point, Color(1, 1, 1, 0.65 + sin(phase * 2.0) * 0.12 if contact and not Art.reduced_motion else 0.45))

func _draw() -> void:
	# Near-black surround so the room reads as an interior on a dark ground; a faint halo eases the edge.
	draw_rect(ART_RECT.grow(1000), Color("0b0c0d"))
	for step: int in range(6, 0, -1):
		draw_rect(ART_RECT.grow(step * 5.0), Color(0.11, 0.10, 0.09, 0.07))
	draw_texture_rect(ROOM, ART_RECT, false)
