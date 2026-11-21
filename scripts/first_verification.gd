extends Node2D

const Art := preload("res://scripts/art.gd")
const Prologue := preload("res://scripts/prologue.gd")
const ResidentBody := preload("res://scripts/resident_body.gd")
const SLEEVE := preload("res://assets/art/opening/isolation-sleeve-v2.png")
const SLEEVE_UV := Rect2(32, 363, 1190, 527)
const SLEEVE_FACTOR := 36.0 / 1184.0
const SLEEVE_CENTER := Vector2(627, 626.5)
const SLOTS := [Vector2(108, 46), Vector2(152, 46)]
const ROOM_ACTOR := Vector2(250, 114)
const OBSERVATION_ALPHA := 0.08
const DEFAULTS := {"arrived": false, "documents": false, "reported": false, "active": false, "phase": "idle", "rounds": 0, "first_side": -1, "side": -1, "observed": 0, "selected": -1, "player": {"x": 160.0, "y": 350.0}}
const MET := "许澄当面出示了协作处保管核查的来件留底，与周弥转交的回信及沈砚签回单相符。她随检修联络到东岸，尚未核查原物，也没有确认我的个人感知。"
const PROVENANCE := "在原清点间，向许澄出示搬运登记与留底，一同核对留置的一盘一纸及分离状态。清退04编号来自货单和原簿，不是盘上的刻号；空白提货栏仍不能证明后续去向。她只确认这次现场与送达记录能相互对照，并未补齐更早保管链。"
const VERIFIED := "许澄记录了两轮遮蔽换位：我先近身比较，再在开封前指认有冷影的封套，两次均与实际留盘位置对应。随后经同意，我亲自使湿纸接盘，又将二者分开；她看见纸的重复活动随接触开始、随分离停止，未声称看见我所见的冷影。\n这是值得共同追查的初步感知证据，不说明力量的最终来源，也不证明各地异常同源。旧盘和纸仍分开放在原清点间，尚未移交搬运；许澄愿继续一起核查清退04余货。我尚未加入组织。"

var game: Node2D
var actor := ResidentBody.new()
var state: Dictionary = DEFAULTS.duplicate(true)
var focus_slot: int = -1
var observation_alpha: float = -1.0

func _ready() -> void:
	actor.display_name = "许澄"
	actor.portrait_index = 3
	add_child(actor)
	_sync_actor()

func active() -> bool:
	return state.active

func _sync_actor() -> void:
	actor.visible = state.arrived
	actor.collision_layer = 1 if state.arrived else 0
	if state.arrived:
		actor.add_to_group("resident_bodies")
		var rendezvous: Vector2 = game.reservoir.keeper_position()
		if is_instance_valid(game.chapter) and game.chapter.has_fact("custody_origin"):
			rendezvous = game.chapter.ESCORT.back()
		actor.relocate(game.prologue.position + ROOM_ACTOR if active() else game.reservoir.ORIGIN + rendezvous + Vector2(72, 56))
	else:
		actor.remove_from_group("resident_bodies")

func _process(_delta: float) -> void:
	if state.arrived and not active():
		_sync_actor()
	if active() and focus_slot >= 0 and not _near_slot(focus_slot):
		focus_slot = -1
	_update_observation_visibility()
	if active():
		game.prologue.queue_redraw()

func _update_observation_visibility() -> void:
	var observing: bool = active() and state.phase == "blind" and focus_slot in [0, 1]
	var body: Rect2 = game.player.get_global_transform() * Rect2(-20, -54, 40, 66)
	var obscured: bool = observing and body.intersects(game.prologue.get_global_transform() * sleeve_rect(focus_slot))
	if obscured:
		if observation_alpha < 0.0:
			observation_alpha = game.player.modulate.a
		# Both focused sleeves get the same cutaway; only the existing residue differs.
		game.player.modulate.a = minf(observation_alpha, OBSERVATION_ALPHA)
	elif observation_alpha >= 0.0:
		game.player.modulate.a = observation_alpha
		observation_alpha = -1.0

func _exit_tree() -> void:
	if observation_alpha >= 0.0 and is_instance_valid(game) and is_instance_valid(game.player):
		game.player.modulate.a = observation_alpha

func arrive() -> void:
	if state.arrived or not game.investigation.facts.has("meeting_notified"):
		return
	state.arrived = true
	_sync_actor()

func meet() -> void:
	if not state.arrived or not actor.can_interact(game.player.position, 70.0):
		return
	game.investigation.add_fact("liaison_met", MET)

func can_act(action: String) -> bool:
	var facts: Dictionary = game.investigation.facts
	if not state.arrived or not actor.can_interact(game.player.position, 70.0) or not facts.has("liaison_met"):
		return false
	match action:
		"documents": return not state.documents and not active()
		"visit": return state.documents and not active()
		"report": return active() and facts.has("object_provenance") and not state.reported
		"compare": return active() and state.reported and state.phase in ["idle", "reveal"]
		"consent": return active() and state.phase == "ready_contact"
		"record": return active() and state.phase == "separated" and state.rounds == 2
	return false

func act(action: String) -> String:
	if not can_act(action):
		return "请先到本人面前，按实际材料与现场进度继续。"
	match action:
		"documents":
			state.documents = true
			return "原签与寄来的副本对得上。旧盘留在清点间是对的；我带了封套，陪你回原处核物，不把盘搬来。"
		"report":
			state.reported = true
			return "你刚才说，分开后仍能看到一道冷影。我先不替它下结论。你愿意背过身，让我遮住盘、换个位置，再自己近处比较吗？"
		"compare":
			if state.rounds == 0:
				state.first_side = randi_range(0, 1)
			state.side = state.first_side if state.rounds == 0 else 1 - int(state.first_side)
			state.phase = "blind"
			state.observed = 0
			state.selected = -1
			focus_slot = -1
			return "许澄在你转身时装好两件同外观封套。一件留盘，一件只有硬衬。走近分别按E观察，比较后指认，再开封核对。"
		"consent":
			state.phase = "contact"
			return "两轮位置已核对。现在仍未接触；你可亲手把湿纸放回盘里，再按E分开。若想中止，按Esc，我会先将它们分离。"
		"record":
			state.phase = "complete"
			game.investigation.add_fact("perception_verified", VERIFIED)
			return "我看见纸动了，也看见分开就停。你指出的影子我看不见，但两次遮蔽位置与你的观察相合。这值得一起查。盘先照原样分开留在这里，我们接着核清退04的余货。"
	return ""

func enter() -> void:
	if not can_act("visit"):
		return
	state.active = true
	game.prologue.set_active(true)
	game.player.position = game.prologue.position + Prologue.START_POSITION
	game.player.velocity = Vector2.ZERO
	game.markers.preview_enabled = false
	_sync_actor()

func make_safe() -> void:
	if state.phase in ["contact", "touching"]:
		state.phase = "ready_contact"
	focus_slot = -1
	_update_observation_visibility()

func leave() -> void:
	make_safe()
	state.active = false
	game.prologue.set_active(false)
	game.player.position = game.safe_position
	if game.chapter.has_fact("custody_origin"):
		game.player.position = game.reservoir.ORIGIN + game.chapter.ESCORT.back() + Vector2(100, 96)
	game.player.velocity = Vector2.ZERO
	game.road.previous_position = game.player.position
	game.markers.preview_enabled = game.selected_tool == "marker"
	_sync_actor()

func _near_slot(index: int) -> bool:
	return active() and index in [0, 1] and game.player.position.distance_to(game.prologue.position + Vector2(SLOTS[index].x, 80.22)) <= 30.0

func sleeve_rect(index: int) -> Rect2:
	return Rect2(SLOTS[index] + (SLEEVE_UV.position - SLEEVE_CENTER) * SLEEVE_FACTOR, SLEEVE_UV.size * SLEEVE_FACTOR)

func paper_rect() -> Rect2:
	var item: Dictionary = Prologue.ITEMS.paper
	var size: Vector2 = item.region.size * (item.width / item.region.size.x)
	var center: Vector2 = Prologue.ITEMS.tray.point if state.phase == "touching" else item.point
	return Rect2(center - size * 0.5, size)

func target() -> Dictionary:
	if not active():
		return {}
	if actor.can_interact(game.player.position, 70.0):
		return {"id": "liaison", "label": "与许澄核对现场", "bounds": Rect2(actor.global_position - Vector2(16, 54), Vector2(32, 66)), "badge_point": actor.global_position + Vector2(30, -68)}
	var ids := {"plate": Vector2(140, 80.22), "paper": Vector2(176, 80.22), "leave": Prologue.POINTS.leave}
	if state.phase == "touching":
		ids.paper = Vector2(158, 80.22)
	if state.phase == "blind":
		ids.erase("plate")
		ids.erase("paper")
		ids.sleeve_0 = Vector2(SLOTS[0].x, 80.22)
		ids.sleeve_1 = Vector2(SLOTS[1].x, 80.22)
	elif state.phase == "reveal":
		ids.plate = Vector2(SLOTS[int(state.side)].x, 80.22)
	var nearest := ""
	var distance := 30.0
	for id: String in ids:
		var next: float = game.player.position.distance_to(game.prologue.position + ids[id])
		if next < distance:
			nearest = id
			distance = next
	if nearest.is_empty():
		return {}
	var bounds: Rect2
	var label: String
	if nearest.begins_with("sleeve_"):
		bounds = sleeve_rect(int(nearest.right(1)))
		label = "近处观察封套；比较后Enter指认"
	else:
		bounds = Prologue.LEAVE_RECT if nearest == "leave" else (game.prologue.item_rect("tray") if nearest == "plate" else paper_rect())
		if nearest == "plate" and state.phase == "reveal":
			bounds.position.x += SLOTS[int(state.side)].x - 140.0
		label = {"plate": "核看原盘与留置来源", "paper": "将湿纸分开" if state.phase == "touching" else "将湿纸放回旧盘" if state.phase == "contact" else "查看分离保管的湿纸", "leave": "暂缓核查，随许澄返回东岸"}[nearest]
		if nearest == "plate" and game.chapter.can_record("custody_origin"):
			label = "与许澄核原处分离与保管交接"
		if nearest == "leave" and game.chapter.has_fact("custody_origin"):
			label = "与许澄同程到南侧接应位"
	return {"id": nearest, "label": label, "bounds": Rect2(game.prologue.position + bounds.position, bounds.size), "badge_point": game.prologue.position + Vector2(bounds.get_center().x, 230 if nearest == "leave" else -18)}

func interact(id: String) -> String:
	if id == "plate" and game.chapter.can_act("custody_origin"):
		game._chapter_action("custody_origin")
		return "原台边的保管核对已由双方记录，纸盘继续分离；把地方副本交回南侧周弥。"
	if target().get("id", "") != id:
		return ""
	if id.begins_with("sleeve_"):
		focus_slot = int(id.right(1))
		state.observed = int(state.observed) | (1 << focus_slot)
		return "静下来看清轮廓。走到另一件按E比较；回到要指认的封套，再按Enter或点封套。Esc可先收回观察。"
	if id == "plate":
		game.investigation.add_fact("object_provenance", PROVENANCE)
		return "许澄对照一盘一纸和搬运留底：数量、原处分离状态相合。编号来自货单，后续提货栏仍是空白。她还不知道你能看见什么。" if not state.reported else "原物与搬运留底已当面核过；这不等于其余清退物都已找到。"
	if id == "paper":
		if state.phase == "contact":
			state.phase = "touching"
			return "你将湿纸放回盘里，纸上的痕迹重复移动。许澄：我看见纸动了，先按E把它分开。"
		if state.phase == "touching":
			state.phase = "separated"
			return "你亲手分开纸盘，重复活动停了。冷影仍在。去向许澄核对她实际看见的变化。"
		return "湿纸继续在右侧分开放着，未征得同意前不重新接触。"
	return ""

func identify(index: int) -> String:
	if state.phase != "blind" or not _near_slot(index) or state.observed != 3 or focus_slot != index:
		return "先近处比较两件，再对当前观察的封套指认；不是凭位置猜测。"
	state.selected = index
	focus_slot = -1
	if index == state.side:
		state.rounds = int(state.rounds) + 1
		state.phase = "ready_contact" if state.rounds == 2 else "reveal"
		return "开封后，原盘确在你指认的封套里。许澄已记下开封前的指认；来她面前，再换位比较一次。" if state.rounds == 1 else "第二次开封，盘仍与先前指认相合。两次位置不同，纸一直分开放着；先和许澄商量是否做接触前后对照。"
	state.phase = "reveal"
	return "开封后，这件只有硬衬，盘在另一件。许澄：这次先记待核，不用勉强。你可再观察，也可先中止。"

func current_goal() -> String:
	if state.phase == "complete" and game.chapter.started():
		return game.chapter.current_goal()
	if not game.investigation.facts.has("object_provenance"):
		return "在原工作带近处核看旧盘与搬运留底；纸盘保持分离。"
	return {"idle": "与许澄说明你现在看到的痕迹，再决定是否做遮蔽对照。", "blind": "两件分别E观察；当前封套Enter / 左键指认。Esc暂缓。", "reveal": "开封结果已可见。找许澄决定换位重做或暂缓。", "ready_contact": "两次遮蔽已核对。找许澄确认接触步骤；纸盘仍分开。", "contact": "同意步骤后，亲手E将湿纸放回旧盘；Esc可中止。", "touching": "纸的活动正在重复；亲手E把湿纸分开，Esc也会先分离。", "separated": "活动已停。向许澄核对双方实际看到的变化。", "complete": "首次感知对照已记录；原物仍分离留此，和许澄继续核清退04余货。"}[state.phase]

func draw_items(canvas: CanvasItem, offset: Vector2) -> void:
	var room: Node2D = game.prologue
	var plate_rect: Rect2 = room.item_rect("tray")
	if state.phase in ["blind", "reveal"]:
		plate_rect.position.x += SLOTS[int(state.side)].x - 140.0
	if state.phase != "blind":
		canvas.draw_texture_rect_region(Prologue.OBJECTS, Rect2(plate_rect.position - offset, plate_rect.size), Prologue.ITEMS.tray.region)
	var paper_bounds := paper_rect()
	if state.phase == "touching":
		if not Art.reduced_motion:
			paper_bounds.position.x += sin(room.phase * 2.6) * 0.45
	canvas.draw_texture_rect_region(Prologue.OBJECTS, Rect2(paper_bounds.position - offset, paper_bounds.size), Prologue.ITEMS.paper.region)
	if state.phase == "blind":
		for index: int in 2:
			var rect := sleeve_rect(index)
			canvas.draw_texture_rect_region(SLEEVE, Rect2(rect.position - offset, rect.size), SLEEVE_UV)
	# Only the protagonist's focused observation exposes this subjective residue.
	if (state.phase == "blind" and focus_slot == state.side) or (state.phase != "blind" and game.investigation.facts.has("object_provenance")):
		var center: Vector2 = plate_rect.get_center() + Vector2(2.16, -2.16)
		var size: Vector2 = Prologue.ITEMS.hand.region.size * (10.0 / Prologue.ITEMS.hand.region.size.x)
		canvas.draw_texture_rect_region(Prologue.OBJECTS, Rect2(center - size * 0.5 - offset, size), Prologue.ITEMS.hand.region, Color(1, 1, 1, 0.65))

func to_data() -> Dictionary:
	var result := state.duplicate(true)
	if active():
		var point: Vector2 = (game.player.position - game.prologue.position) / Prologue.ROOM_SCALE
		result.player = {"x": point.x, "y": point.y}
	return result

func from_data(data: Dictionary) -> void:
	state = data.duplicate(true)
	make_safe()
	if active():
		game.prologue.set_active(true)
		var point := Vector2(state.player.x, state.player.y) * Prologue.ROOM_SCALE
		game.player.position = game.prologue.position + (point if game.prologue.walkable(point) and point.distance_to(ROOM_ACTOR) >= 25.0 else Prologue.START_POSITION)
	_sync_actor()

static func valid_data(data: Variant, facts: Dictionary) -> bool:
	if not data is Dictionary:
		return false
	for key: String in ["arrived", "documents", "reported", "active"]:
		if not data.get(key) is bool:
			return false
	if data.get("phase") not in ["idle", "blind", "reveal", "ready_contact", "contact", "touching", "separated", "complete"]:
		return false
	if not data.active and data.phase in ["contact", "touching"]:
		return false
	for key: String in ["rounds", "first_side", "side", "observed", "selected"]:
		var value: Variant = data.get(key)
		if not (value is int or value is float) or not is_finite(float(value)) or float(int(value)) != float(value):
			return false
	# JSON reads integral numbers as floats; Array membership compares their types too.
	if data.rounds < 0 or data.rounds > 2 or int(data.first_side) not in [-1, 0, 1] or int(data.side) not in [-1, 0, 1] or int(data.selected) not in [-1, 0, 1] or data.observed < 0 or data.observed > 3:
		return false
	var point: Variant = data.get("player")
	if not point is Dictionary:
		return false
	for axis: String in ["x", "y"]:
		if not (point.get(axis) is int or point.get(axis) is float) or not is_finite(float(point[axis])):
			return false
	if not Prologue.SAVE_RECT.grow(-12).has_point(Vector2(point.x, point.y)):
		return false
	if (data.arrived and not facts.has("meeting_notified")) or (facts.has("liaison_met") and not data.arrived) or (data.documents and not facts.has("liaison_met")) or (facts.has("object_provenance") and not data.documents) or (data.reported and not facts.has("object_provenance")) or (data.active and not data.documents):
		return false
	if data.phase == "idle":
		return data.rounds == 0 and data.first_side == -1 and data.side == -1 and data.observed == 0 and data.selected == -1 and not facts.has("perception_verified")
	if not data.reported or data.first_side < 0 or data.side < 0:
		return false
	if data.phase == "blind" and (data.rounds > 1 or data.selected != -1 or data.side != (data.first_side if data.rounds == 0 else 1 - data.first_side)):
		return false
	if data.phase == "reveal" and (data.rounds > 1 or data.observed != 3 or data.selected < 0):
		return false
	if data.phase == "reveal":
		if data.rounds == 0 and (data.side != data.first_side or data.selected == data.side):
			return false
		if data.rounds == 1 and ((data.side == data.first_side) != (data.selected == data.side)):
			return false
	if data.phase in ["ready_contact", "contact", "touching", "separated", "complete"] and (data.rounds != 2 or data.observed != 3 or data.selected != data.side or data.side != 1 - data.first_side):
		return false
	return facts.has("perception_verified") == (data.phase == "complete")
