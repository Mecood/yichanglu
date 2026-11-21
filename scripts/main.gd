extends Node2D

const Prologue := preload("res://scripts/prologue.gd")
const FirstVerification := preload("res://scripts/first_verification.gd")
const ChapterOne := preload("res://scripts/chapter_one.gd")
const SaveStore := preload("res://scripts/save_store.gd")
const GameUI := preload("res://scripts/game_ui.gd")
const ConfirmPanel := preload("res://scripts/confirm_panel.gd")
const PartyState := preload("res://scripts/party_system.gd")
const MysteryLog := preload("res://scripts/mystery_log.gd")
const PerceptionSystem := preload("res://scripts/perception_system.gd")
const FocusBeam := preload("res://scripts/focus_beam.gd")
const FieldEffects := preload("res://scripts/field_effects.gd")
const PuzzleActor := preload("res://scripts/puzzle_actor.gd")
# Phase-one placeholder mysteries (wording to be replaced by the 1D story pass).
const DEFAULT_MYSTERIES := [
	["road", "监测点山路为何总把人带回原桩", ["留意二号监测桩东侧草木倒伏与雾气打旋的位置，对比手电亮起与熄灭时，前方山路接缝的细微差异。", "可开启「灵视感知」或使用「异常探测仪」看清路缝底下的隐藏脉络；若想锁住特定去向的相位，可尝试在接缝旁使用「锚定信标」，或改变随身光源的明暗状态。"], ["【林岚的急信与警示牌】通往旧水塔的山路近来连夜失常，直行跨过石板却总是退回二号监测桩前；草木无风倒伏、虫鸣骤停处似乎藏着看不见的接缝。"]],
	["workshop", "停工车间断连的两台秤如何隔空联动", ["观察车间墙上的照明开关与两台秤表针的对应关系，找找车间里是否有能代替活人持续压住秤台的沉重物件。", "开启「灵视感知」可看清暗处连接 A、B 两台的能量暗线；结合可推动的实体铁箱、「锚定信标」锁定局部明暗态的功能、以及手电聚光照射，尝试分步让 B 台在你穿过闸门时仍保持受力。"]],
	["courtyard", "失踪半年的老陈为何困死在封死的旧院", ["院内游荡的残响冷影会随水塔石槽的黑雾不断再生，优先观察水塔基座溢出源的位置与冷影巡逻的间隙。", "长按手电聚光强照可削减冷影稳定度并将其逼退；靠近水塔基座时，配合手电强照与「锚定信标」封锁溢出裂口，即可彻底压制院内异象。"]],
	["plate_source", "刻纹旧铜盘为何会流落民间并引发沾染", ["压制旧院水塔基座后，仔细搜查石槽裂缝、北侧墙根与仪器箱周边，拼齐铜盘拆改前后的物证。", "在「装备与奇物」页签中佩戴「残缺定影铜片」可降低灵视的心神过载并看清隐藏刻纹；从内侧拉开旧院检修门后，带齐物证与林岚汇合即可开启北上回声水库的路线。"], ["【清点间的觉醒与残单】接触「刻纹旧铜盘（清退04-甲）」与黑潮湿纸后，双眼觉醒灵视，耳底却留下挥之不去的水底沉钟声；随货残单显示铜盘拆自山口水塔，三周前被署名「砚」的人混入民间旧物仓散置。"]],
]
# 亲历线索条目（docs/narrative-redesign-2026-11-21/04 卡片原文）。
const CLUE_ROAD_WITNESS := "【浸水的巡夜目击残页】半年前老陈在二号监测桩前第四次退回时，失手摔灭了铁壳手电，仅两秒钟便在原地凭空消失，半小时后竟在焊死的隐藏旧院铁门内侧拍门呼救。"
const CLUE_ROAD_SENSE := "【现场异常感知】山路接缝处的空间相位并不稳固，常规照明下与无光暗处似乎指向截然不同的去向。"
const CLUE_WORKSHOP_LAYOUT := "【车间现场结构】西侧 A 台与东侧 B 台的地下连杆早已截断，只有让东侧 B 台持续受力，内侧检修闸门与东间吊箱绞盘才会维持开启。"
const CLUE_WORKSHOP_LOG := "【最后三夜值班簿残页】车间顶灯亮起时，两台秤互不相干；一旦拉闸关灯，踩下西侧 A 台竟会隔空牵动东侧 B 台，但人一离开踏板，闸门又会重新落锁。"
const CLUE_WORKSHOP_NOTE := "【老陈的停工补记】连接两台秤的暗线只在暗处浮现，且两台秤各自响应头顶局部的明暗变化。"
const CLUE_COURTYARD_WALL := "【焊死的铁门与水塔黑雾】旧院四周高墙环绕，检修铁门从内侧锈死；院内水塔基座下的圆形石槽被人强行撬开，黑潮与残响冷影正不断从槽口溢出。"
const CLUE_COURTYARD_WATCH := "【老陈的停摆怀表与锡纸遗言】老陈在监测桩摔灭手电后误入旧院裂隙，困于院内直至心神耗尽；怀表停在三点十四分，表盖内刻着叮嘱林岚“别进来找我、把路封死”的遗言。"
const CLUE_COURTYARD_WATCHER := "【墙头的旁观者】老陈临死前看见一名戴眼镜的学者站在东墙高处冷眼记录，证实并非山路天然吃人，而是有人偷走了镇压水塔的器物。"
const CLUE_PLATE_PAGES := "【沈砚的实验残页】曾被守界会除名的学者沈砚半年前撬走水塔基座的旧铜盘，导致老陈误入裂隙遇难；三周前他又将铜盘投入民间清点间，以此筛选能承受沾染的「适配者」。"
const CLUE_PLATE_SHARD := "【残缺定影铜片与下一站】水塔石槽中拾获的崩断副片印证了母盘来历，稍稍压住了耳底钟声；而沈砚已前往北侧回声水库与山顶校准站，试图唤醒水底那口真正的古钟。"
const STALL_HINTS := {"monitor": ["风声在桩前突然断了，肉眼看不清路缝里的脉络。"], "workshop": ["头顶大灯亮着的时候，两台秤之间像隔着一层死水。", "双脚没法同时踩住两头，得找沉重的东西替我压秤。"], "courtyard": ["强光能逼退暗处冷影，可水塔槽口仍在往外渗雾。", "单靠一束光定不住那道裂口，地底的脉络还在乱晃。"]}
const STALL_FAIL_HINT := "光影晃动时山路又折了回来，接缝处还没被定住。"
const LAN_BRANCHES := {
	"a1": "……半年前一个夜班，他在东边监测点巡路，走着走着人就没了。\n那时候我们把后山翻了个底朝天，连半片衣角都没见着。可就在今天早上，他那支刻着名字的旧手电，偏偏端端正正摆在二号监测桩底下。\n灯罩是摔碎的，里头的钨丝也断了，泥却还是湿的……就像他昨晚才刚从那儿摔了一跤。",
	"a2": "里头的电闸和承重秤早就坏透了，没什么好看的。\n上个月停工之前，东间的吊箱莫名其妙自己往下掉，两台断了连杆的旧秤还在夜里自己乱跳。\n我在这儿守着，就是防着不知情的人进去乱拉电闸。你刚上山，别去碰里头那些铁家伙。",
	"a3": "……旧铜盘？\n有个叫沈砚的学者，半年前老陈出事前就打着「实业联合所」前期勘察的名义来过一回；半个月前，他又带着工程队二次上山，签了一批旧零件清退单。\n那人斯斯文文的，看人的眼神却冷得像在看死物。他第二次走后，山路和车间的邪门动静比半年前更凶了……你碰过他清退下山的东西？怪不得你眼底泛着青影。",
	"b1": "……对。那道检修铁门早在十年前就从里头焊死了，院墙足有三米多高，连只山猫都翻不进去。\n可老陈在监测点摔灭手电之后不过半小时，他的声音就从那扇死门后头传了出来。我赶过去的时候，铁门上全是他在里头用硬物砸出来的凹印。\n他隔着门板冲我喊的最后一句话是——‘门从里头锈死了！水塔底下是空的……暗处全是影子，别没灯进来！’ 再之后，里头就只剩下一声接一声像从水底传上来的闷响，直到天亮都没再出声。",
	"b2": "老陈出事之前，就在值班簿上写过——这两台秤的连杆明明锯断了，可只要处在暗处，压下西头就会牵动东头。\n我不让你进车间，是因为上礼拜有个实业联合所派来的年轻技术员，不信邪进去乱踩踏板，被秤台弹出来的一股冷浪直接掀翻在墙角，醒过来之后连话都说不利索了。\n我没想到你不仅避开了反噬，还摸清了用亮光和重物定住它们的门道……看来那只旧铜盘留在你眼睛里的东西，比我想的还要深。",
	"b3": "半年前老陈出事前几天，沈砚第一次拿勘察条子上山，当时他一个人在旧院外头转了整整两天，谁也不知道他那时候在干什么。\n直到半个月前他带工程队二次上山，借着古怪仪器又进了一趟旧院。出来时他冷冷看了我一眼，说水塔底下那件‘百年前的旧枷锁’半年前就取走了，这回只是来收尾复核的，让我们等着听北边水库的动静。\n现在想来，你们清点间收到的那只刻纹旧铜盘，他半年前就从水塔底下偷走了，不知道为什么拖到最近才丢下山去。",
	"c1": "他知道我脾气倔，只要没见着尸首，早晚会自己摸黑往那条路上撞。\n他锡纸上写得清清楚楚——不是山路自己吃人，是有畜生把镇路的东西偷走了，还在墙头上拿活人记观测笔记。\n这块表我贴身收着。从今天起，山口据点前院的工作台、还有车间的工程设备，全归我替你盯着。你去哪儿查，我就在后头给你托底。",
	"c2": "（扫过那页方格坐标纸，眼神冷得像冰）……‘意外样本，缺乏灵视适应性，失去持续观测价值’。\n一条活生生的人命，在他本子上就只是两行冷冰冰的字。而且他还故意把那只刻纹旧铜盘丢进你们清点间，拿你当筛出来的鱼饵。\n你在石槽里捡到的那块残缺定影铜片，既然能压住你耳朵里的响动，就先贴身戴稳了。沈砚既然敢留字引你去水库和山顶，咱们就顺着他的线，去把他的底牌全掀了。",
	"c3": "认识，那是老陈早年的老前辈，在北边的回声水库守了快三十年了。\n二十年前水库出过一场大祸，有人在雾夜里敲错了钟，差点把水底那口不该响的古钟彻底晃醒。打那以后，周弥性子就变得极冷，谁去水库动声路和消音锁，他跟谁拼命。\n沈砚和实业联合所的人强拆了水库的消音锁，周弥现在肯定被逼到了死角。你顺着旧院里的检修路线往北去水库，要是周弥不肯信你，你就把老陈这块怀表和车间的值班记录亮给他看——他认老陈的字，一定会帮你。"
}
const Preferences := preload("res://scripts/preferences.gd")

const InvestigationLog := preload("res://scripts/investigation_log.gd")

@export var save_path: String = "user://investigation.json"
var force_new_game: bool = false
var include_prologue: bool = true
var opening_enabled: bool = false
var prologue: Node2D
var chapter: Node
var verification: Node2D
var verification_transition: bool = false
var opening_document: String = ""
var opening_intro: bool = false
var opening_fade: ColorRect
var opening_fade_tween: Tween
var opening_goal: Label
var lead_route: Label
var lead_marker: Control
var lead_seen: String = ""
var lead_primed: bool = false
var lead_tween: Tween
var journal_lead_title: Label
var journal_lead_detail: Label
var journal_lead_route: Label
var journal_carried: Label
var journal_section: String = "all"
# Copied slips and messages keep their handwriting (LXGW WenKai) inside the journal.
const HAND_OPEN := "[font=res://assets/fonts/LXGWWenKai-Regular.ttf]"
# Carried-paper lines counted on the HUD document pouch.
const PAPER_LINES := ["随货凭条", "署名附件", "联络", "前任纸本"]
const LEAD_NAMES := {"district": "山口据点", "reservoir": "回声水库", "station": "山顶校准站", "opening": "旧物清点间"}

@onready var markers: Node2D = $World/Markers
@onready var world: Node2D = $World
@onready var district: Node2D = $World/District
@onready var reservoir: Node2D = $World/Reservoir
@onready var station: Node2D = $World/Station
@onready var aftermath: Node2D = $World/Aftermath
var region: String = "district"
var pending_outcome: String = ""
var tool_buttons: Dictionary = {}
var hud_panels: Array[Control] = []
# Redesign core (iteration 1B): party, mysteries, spirit sight / overload, focused light, scanner ripples.
var party := PartyState.new()
var mysteries := MysteryLog.new()
var perception: Node
var focus_beam: Node2D
var field_effects: Node2D
var hud: Control
# What the current hint text is: interaction / message / situational / tutorial / idle (presentation only).
var hint_kind: String = "idle"
var help_panel: ColorRect
var help_close: Button
var help_return_to_pause: bool = false
var preferences: RefCounted
var settings_panel: ColorRect
var settings_button: Button
var settings_close: Button
var preference_status: Label
var preference_labels: Dictionary = {}
var volume_sliders: Dictionary = {}
var preference_toggles: Dictionary = {}
var preference_skip: Button
var map_panel: ColorRect
var map_close: Button
var field_map: Control
var map_return_to_pause: bool = false
@onready var road: Node2D = $World/RoadAnomaly
@onready var player: CharacterBody2D = $World/Player
@onready var interaction_focus: Node2D = $World/InteractionFocus
var hint: Label
var flashlight_label: Label
var pause_panel: ColorRect
var resume_button: Button
var message_remaining: float = 0.0
var transition_overlay: ColorRect
var transition_content: VBoxContainer
var transition_condition: Label
var transition_progress: ProgressBar
var location_label: Label
var old_record_found: bool = false
var investigation := InvestigationLog.new()
var marker_label: Label
var journal_panel: ColorRect
var journal_text: RichTextLabel
var journal_close: Button
var journal_filters: Dictionary = {}
var restart_button: Button
var restart_confirm: Control
var store: RefCounted
var session_ready: bool = false
var safe_position := Vector2(480, 1050)
var meter_parts_collected: bool = false
var player_has_spatial_meter: bool = false
var spatial_meter_upgraded: bool = false
var monitor_installed: bool = false
var handling_component_location: String = "unissued"
var ending_returned: bool = false
var selected_tool: String = "marker"
var inventory_label: Label
var save_label: Label
var activity_panel: ColorRect
var activity_content: VBoxContainer
var activity_id: String = ""
var dialogue: Control
var document_fact_id: String = ""
var document_title: String = ""
var start_panel: ColorRect
var start_description: Label
var continue_button: Button
var new_game_button: Button
var boot_result: Dictionary = {}
var quit_confirm: Control
var stall_area: String = ""
var stall_clock: float = 0.0
var stall_index: Dictionary = {"monitor": 0, "workshop": 0, "courtyard": 0}
var stall_fail_shown: bool = false
var fail_returns: int = 0
var gate_seen: bool = false
var workshop_seen: bool = false

func _ready() -> void:
	if OS.has_feature("qa_profile") and save_path == "user://investigation.json":
		save_path = "user://tests/release_playtest_v09.json"
	var version: String = ProjectSettings.get_setting("application/config/version", "dev")
	get_window().title = str(ProjectSettings.get_setting("application/config/name")) + " v" + version + (" · QA" if OS.has_feature("qa_profile") else "")
	store = SaveStore.new(save_path)
	preferences = Preferences.new(save_path.get_basename() + ".prefs.cfg")
	preferences.apply()
	prologue = Prologue.new()
	prologue.position = Vector2(-1200, 0)
	world.add_child(prologue)
	prologue.depart_requested.connect(_depart_opening)
	verification = FirstVerification.new()
	verification.game = self
	world.add_child(verification)
	prologue.verification = verification
	verification.actor.relocated.connect(_separate_blocked_contents)
	chapter = ChapterOne.new()
	chapter.game = self
	world.add_child(chapter)
	_reset_mysteries()
	perception = PerceptionSystem.new()
	perception.name = "Perception"
	add_child(perception)
	perception.setup(self)
	focus_beam = FocusBeam.new()
	focus_beam.name = "FocusBeam"
	world.add_child(focus_beam)
	focus_beam.setup(self)
	field_effects = FieldEffects.new()
	field_effects.name = "FieldEffects"
	field_effects.perception = perception
	field_effects.z_index = 4
	world.add_child(field_effects)
	PuzzleActor.register(player, ["investigator"])
	markers.capacity = party.lead().loadout.beacon_capacity()
	_build_ui()
	player.flashlight_changed.connect(_update_flashlight)
	_update_flashlight(player.flashlight_on)
	road.passage_started.connect(_on_passage_started)
	road.passage_progress.connect(_on_passage_progress)
	road.arrived.connect(_on_arrived)
	markers.changed.connect(_update_markers)
	markers.feedback.connect(_show_message)
	_update_markers(3)
	road.blocked.connect(_show_message.bind("入口已封闭，可在控制箱拆除围挡。"))
	district.changed.connect(_district_changed)
	district.observed.connect(_district_observed)
	district.backlash.connect(_on_backlash)
	district.investigation = investigation
	district.hoist.raised_changed.connect(func() -> void: _mystery("workshop", "", "solved"))
	reservoir.changed.connect(_district_changed)
	reservoir.observed.connect(_district_observed)
	station.changed.connect(_district_changed)
	station.observed.connect(_district_observed)
	aftermath.props_activated.connect(_separate_blocked_contents)
	for resident: StaticBody2D in get_tree().get_nodes_in_group("resident_bodies"):
		resident.relocated.connect(_separate_blocked_contents)
	get_tree().auto_accept_quit = false
	get_tree().root.close_requested.connect(_quit_game)
	_refresh_inventory()
	if force_new_game:
		_begin_opening()
		session_ready = true
		_save_progress()
	else:
		boot_result = store.load_progress()
		if boot_result.status == "missing":
			_begin_opening()
			session_ready = true
			_save_progress()
		else:
			_open_start_menu()

func _process(delta: float) -> void:
	_refresh_opening_guidance()
	_frame_player()
	var interaction := _interaction_target()
	interaction_focus.set_target(interaction)
	# Names show only for the person the player is lined up with (HUD v2), not for everyone nearby.
	var facing_id: String = str(interaction.get("id", ""))
	for entry: Array in [["resident", district.resident_body], ["keeper", reservoir.resident_body], ["shen", station.resident_body], ["liaison", verification.actor]]:
		if is_instance_valid(entry[1]):
			entry[1].targeted = facing_id == entry[0]
	lead_marker.refresh()
	if get_tree().paused:
		return
	if road.travelling:
		return
	if prologue.active:
		location_label.text = "所在：旧物清点间 · 现场对照" if verification.active() else ("所在：旧物清点间 · 冷影未散" if prologue.awakened else "所在：旧物清点间 · 临时清点")
		message_remaining = maxf(0.0, message_remaining - delta)
		if message_remaining <= 0.0:
			hint_kind = "interaction" if not interaction.is_empty() else ("tutorial" if not prologue.awakened else "idle")
			hint.text = ("WASD 移动 · E  " if not verification.active() else "E  ") + str(interaction.label) if not interaction.is_empty() else (verification.current_goal() if verification.active() else "WASD 移动 · 靠近物件按 E · Esc 暂停")
		return
	_tick_stage(delta)
	if region == "district" and old_record_found and not ending_returned and world.BASE_RETURN_AREA.has_point(player.position):
		_finish_local_investigation()
		_refresh_inventory()
		_save_progress()
		_show_message("记录已沿普通山路带回据点。交接板已更新，可继续自由调查。")
	_observe_seam()
	location_label.text = "所在：" + world.location_name(player.position)
	message_remaining = maxf(0.0, message_remaining - delta)
	if message_remaining > 0.0:
		return
	if not interaction.is_empty():
		hint_kind = "interaction"
		hint.text = "E  " + interaction.label
		return
	var mouth: String = road.nearby_mouth(player.position)
	hint_kind = "idle" if mouth.is_empty() else "situational"
	if not mouth.is_empty():
		hint.text = "入口已封闭。可在控制箱拆除围挡；普通山路仍可通行。" if mouth == "M" and road.entrance_mode == "sealed" else "沿箭头向前跨过接缝；留意随身设备与路面线形。"
	else:
		hint.text = _exploration_hint()

func _exploration_hint() -> String:
	if reservoir.archive_found and (opening_enabled or investigation.facts.has("keeper_materials")):
		return _mainline_hint()
	if station.disposition != "unresolved":
		var follow_up: String = {
			"published": "可与三地居民协作出行，也可回校准站终端重新配置。",
			"research": "按 3 选择便携发射器，在水库或校准站实验；终端可重新配置。",
			"sealed": "校准站停止新发送，北侧绕行与返程保留；终端可重新配置。"
		}[station.disposition]
		if region == "reservoir" and reservoir.silenced:
			follow_up = "水库消音闸已合上；东岸可恢复声路，码头可返程。"
		return "当前方案：" + str(station.OUTCOME_NAMES[station.disposition]) + "。" + follow_up
	if region == "district":
		if reservoir.archive_found:
			return "已有山顶校准站路线。据点南侧出发牌可前往，也可继续山口调查。"
		if _knows_reservoir():
			if opening_enabled and not investigation.facts.has("keeper_materials"):
				return "检修对照要交给水库的周弥核查缺页。南侧出发牌可前往；也可先给林岚核图或继续调查。"
			return "已有回声水库路线。据点南侧出发牌可前往，也可继续实验道路和车间。"
		return "监测点出现了地图外的道路。可沿东侧山路前往；西北停工车间也可自由调查。"
	if region == "reservoir":
		if opening_enabled and _knows_reservoir() and not investigation.facts.has("keeper_materials"):
			return "检修对照还在身上。周弥在东岸，可沿北岸长堤去交给他；泵房门口有待核的原附页。"
		if reservoir.archive_found:
			return "已取得校准站路线。码头返回据点后可从出发牌前往，也可继续水库实验。"
		if reservoir.silenced:
			return "消音闸已合上，新钟声不会送出。东岸可恢复声路，北岸长堤仍可绕行。"
		if reservoir.bridge_latched:
			return "桥闸已固定，可直接通行；东岸可释放闸钩恢复回声实验。码头可返程。"
		return "敲钟后观察对岸响应；也可从北岸长堤绕行。码头的出发牌可返回据点。"
	if station.met_shen:
		return "已找到沈砚并收录校准纸，可到记录终端比较方案，也可继续实验或返程。" if station.records_read else "已找到沈砚。站房前仍可查看原始校准纸，再到记录终端比较方案。"
	if station.records_read:
		return "已收录校准纸。可沿北侧栈道寻找留守人员，或继续实验；出发台可返程。"
	return "可实验校准源，或沿北侧检修栈道调查站房。出发台可返回据点。"

func _refresh_opening_guidance() -> void:
	var lead := _current_lead()
	var shown: bool = preferences.values.lead_guide and not str(lead.short).is_empty() and not _lead_blocked()
	opening_goal.visible = shown
	lead_route.visible = shown and not str(lead.route).is_empty()
	if shown:
		opening_goal.text = lead.short
		lead_route.text = lead.route
		_note_lead_change(lead.short)

func _note_lead_change(short: String) -> void:
	# A loaded or freshly opened lead is the baseline; only later progress counts as a change.
	if not lead_primed:
		lead_primed = true
		lead_seen = short
		return
	if short == lead_seen:
		return
	lead_seen = short
	hud.lead_changed()

func _lead_blocked() -> bool:
	return get_tree().paused or opening_intro or verification_transition or dialogue.visible or activity_panel.visible or journal_panel.visible or pause_panel.visible or map_panel.visible or settings_panel.visible or help_panel.visible or start_panel.visible or restart_confirm.visible or quit_confirm.visible

# Leads are read from existing progress only; nothing here gates or changes play.
func _current_lead() -> Dictionary:
	var lead := {"short": "", "detail": "", "region": "", "point": null, "route": "", "target": ""}
	var found := _lead_target()
	if found.is_empty():
		return lead
	lead.merge(found, true)
	if prologue.active and not verification.active():
		lead.detail = prologue.current_goal()
	else:
		lead.detail = verification.current_goal() if verification.active() else _mainline_hint()
	var here := _lead_here()
	if lead.region != here:
		lead.route = "在" + str(LEAD_NAMES[lead.region]) + " · " + _lead_way(here, lead.region)
	return lead

func _lead_way(here: String, area: String) -> String:
	if here == "opening":
		return "从门口随许澄返回" if verification.active() else "从右侧门出发"
	if here == "district":
		return "据点南侧出发牌可前往"
	# Same conditions as the keeper / Shen dialogue choices that ride the service crew directly.
	var facts: Dictionary = investigation.facts
	if here == "reservoir" and area == "station" and facts.has("contact_reply") and not facts.has("meeting_prepared"):
		return "可随检修班直达，或经据点前往"
	if here == "station" and area == "reservoir" and facts.has("meeting_prepared") and not facts.has("meeting_notified"):
		return "可随检修班直达，或经据点前往"
	if area == "district":
		return "码头可返回" if here == "reservoir" else "出发台可返回"
	return "先从" + ("码头" if here == "reservoir" else "出发台") + "返回据点再前往"

func _lead_here() -> String:
	return "opening" if prologue.active else region

func _lead_origin(area: String) -> Vector2:
	return {"opening": prologue.position, "district": Vector2.ZERO, "reservoir": reservoir.ORIGIN, "station": station.ORIGIN}[area]

func _lead_exit(area: String) -> Vector2:
	return {"opening": Prologue.POINTS.leave, "district": world.ACTIVITIES.expedition, "reservoir": reservoir.POINTS.reservoir_return, "station": station.POINTS.station_return}[area]

func _lead(short: String, area: String, point: Variant, target: String = "") -> Dictionary:
	return {"short": short, "region": area, "point": point, "target": target}

func _lead_actor(short: String, id: String) -> Dictionary:
	var actor: Node2D = {"resident": district.resident_body, "keeper": reservoir.resident_body, "shen": station.resident_body, "liaison": verification.actor}[id]
	var area: String = {"resident": "district", "keeper": "reservoir", "shen": "station"}.get(id, "opening" if verification.active() else "reservoir")
	return _lead(short, area, actor.global_position - _lead_origin(area), id)

func _lead_room(short: String, id: String, point: Variant = null) -> Dictionary:
	return _lead(short, "opening", Prologue.POINTS[id] if point == null else point, id)

func _lead_target() -> Dictionary:
	if not opening_enabled:
		return {}
	var facts: Dictionary = investigation.facts
	if prologue.active and not verification.active():
		if not prologue.awakened:
			return _lead_room("查看台灯下的旧铜盘与湿纸", "plate")
		if prologue.contact:
			return _lead_room("将黑潮湿纸与旧铜盘分开", "paper")
		if not prologue.receipt_taken:
			return _lead_room("查看桌角的随货残单", "receipt")
		if not prologue.request_read:
			return _lead_room("阅读木板上林岚的急信", "request")
		return _lead_room("锁好旧物，动身前往山口", "leave")
	if chapter.started():
		return _lead_chapter()
	if verification.active() and not facts.has("perception_verified"):
		if not facts.has("object_provenance"):
			return _lead_room("在工作带旁核看旧盘与搬运留底", "plate")
		match str(verification.state.phase):
			"idle":
				return _lead_actor("找许澄开始遮蔽对照" if verification.state.reported else "向许澄说明你看到的冷影", "liaison")
			"blind":
				for index: int in 2:
					if not int(verification.state.observed) & (1 << index):
						return _lead_room("近处比较两件封套，再指认", "sleeve_%d" % index, Vector2(FirstVerification.SLOTS[index].x, Prologue.POINTS.plate.y))
				return _lead("回到认定的封套前，按 Enter 指认", "opening", null)
			"reveal":
				return _lead_actor("找许澄决定换位重做或暂缓", "liaison")
			"ready_contact":
				return _lead_actor("找许澄确认接触的步骤", "liaison")
			"contact":
				return _lead_room("亲手把湿纸放回旧盘", "paper", Vector2(Prologue.ITEMS.paper.point.x, Prologue.POINTS.paper.y))
			"touching":
				return _lead_room("按 E 把湿纸与旧盘分开", "paper")
		return _lead_actor("向许澄核对双方看到的变化", "liaison")
	if facts.has("perception_verified"):
		return _lead_actor("找许澄核对清退04余货的留底", "liaison")
	if verification.state.arrived:
		if not facts.has("liaison_met"):
			return _lead_actor("与周弥身旁的许澄交谈", "liaison")
		if not verification.state.documents:
			return _lead_actor("把沈砚签认的搬运登记给许澄看", "liaison")
		return _lead_actor("与许澄同回清点间核对旧盘", "liaison")
	if facts.has("meeting_notified"):
		return _lead_actor("找周弥，接应来核查的联络员", "keeper")
	if facts.has("meeting_prepared"):
		return _lead_actor("把约见回单带回东岸交给周弥", "keeper")
	if facts.has("clearance_register"):
		return _lead_actor("把登记抄页给沈砚，请他签回单", "shen")
	if facts.has("contact_reply"):
		return _lead("去校准站纸夹，核清退04搬运登记", "station", station.POINTS.station_record, "station_record")
	if facts.has("help_courier"):
		return _lead_actor("向东岸的周弥领取回信", "keeper")
	if facts.has("help_dispatched"):
		return _lead_actor("找周弥，随检修班送出求助", "keeper")
	if facts.has("shen_handover"):
		return _lead_actor("回水库东岸，把求助副本交给周弥", "keeper")
	if not facts.has("keeper_materials"):
		if not district.met_lan:
			if not facts.has("briefing"):
				return _lead("查看前院木屋与前人留字", "district", world.ACTIVITIES.briefing, "briefing")
			return _lead_actor("去停工车间南墙外找林岚", "resident")
		if not facts.has("visited_O"):
			return _lead("查清道路监测点失常的山路", "district", field_map.landmarks("district")["监测点"])
		if not facts.has("rift_suppressed"):
			return _lead("压制旧院水塔下的异常溢出", "district", world.RIFT_POINT, "tower_rift")
		if not facts.has("watch_picked"):
			return _lead("在旧院水塔旁搜寻老陈下落", "district", world.ACTIVITIES.watch, "watch")
		if not district.watch_returned:
			return _lead_actor("带怀表见林岚，追查回声水库", "resident")
		return _lead_actor("去回声水库东岸找周弥", "keeper")
	if not reservoir.archive_found:
		return _lead("沿北岸长堤去泵房门口读原附页", "reservoir", reservoir.POINTS.reservoir_archive, "reservoir_archive")
	var lead: Dictionary
	if not station.records_read:
		# The station house is unvisited until its paper is read; aim at the named north walkway.
		lead = _lead("沿北侧栈道去读原始校准纸", "station", field_map.landmarks("station")["北侧栈道"])
	elif not station.met_shen:
		lead = _lead_actor("沿北侧栈道找站房前的沈砚", "shen")
	else:
		lead = _lead_actor("向沈砚出示检修对照与泵房原页", "shen")
	if region != "station":
		lead.short = "去山顶校准站，找沈砚取回完整附件"
	return lead

func _lead_chapter() -> Dictionary:
	for id: String in ChapterOne.PRE:
		if chapter.has_fact(id):
			continue
		match id:
			"remainder_tags":
				return _lead("去东岸分线器柜，核对柜内束签", "reservoir", reservoir.service.POINTS.reservoir_service_route, "reservoir_service_route")
			"release_instruction":
				return _lead("去泵房纸夹，核对放行件与回执", "reservoir", reservoir.POINTS.reservoir_archive, "reservoir_archive")
			"release_testimony":
				return _lead_actor("带束签与放行件去校准站问沈砚", "shen")
			"local_stop":
				return _lead_actor("回东岸，把两份原签给周弥看", "keeper")
			"joint_review":
				return _lead_actor("把周弥不拆的决定告诉许澄", "liaison")
			"site_mandate":
				return _lead_actor("找周弥商定怎样停拆、怎样撤离", "keeper")
			"transfer_stopped":
				if chapter.state.plan == "quiet" and not reservoir.silenced:
					return _lead("先去合上东岸消音闸", "reservoir", reservoir.POINTS.reservoir_muffle, "reservoir_muffle")
				return _lead("去分线器柜前核件，停下拆运", "reservoir", reservoir.service.POINTS.reservoir_service_route, "reservoir_service_route")
			"people_safe":
				return _lead_actor("在南侧停步点与周弥当面确认" if int(chapter.state.escort_step) == ChapterOne.ESCORT.size() else "陪周弥沿柜外路走到南侧停步点", "keeper")
			"custody_local":
				return _lead_actor("在南侧与周弥定下余件的保管", "keeper")
			"custody_origin":
				if verification.active():
					return _lead_room("在原台边与许澄核对纸盘保管", "plate")
				return _lead_actor("与许澄同回清点间核对纸盘", "liaison")
			"responsibility_received":
				return _lead_actor("回南侧，把保管记录交给周弥", "keeper")
			"cooperation_offer":
				return _lead_actor("向南侧的许澄询问合作条件", "liaison")
			"chapter_one_closed":
				return _lead_actor("答复许澄的合作邀请", "liaison")
	return {}

func _lead_shown() -> bool:
	return preferences.values.lead_guide and not _lead_blocked() and not road.travelling

# Map marks never name places the map itself would hide; other regions point to the local exit.
func _lead_map_mark() -> Dictionary:
	var lead := _current_lead()
	if not preferences.values.lead_guide or str(lead.short).is_empty() or prologue.active or lead.region == "opening":
		return {}
	if lead.region == region:
		return {} if lead.point == null else {"point": lead.point, "label": "线索"}
	return {"point": _lead_exit(region), "label": "前往" + str(LEAD_NAMES[lead.region])}

func _lead_field_mark() -> Dictionary:
	var lead := _current_lead()
	if not _lead_shown() or str(lead.short).is_empty() or lead.region != _lead_here() or lead.point == null:
		return {}
	var mark := {"anchor": _lead_anchor(lead), "target": lead.target}
	if lead.target in ["resident", "keeper", "shen", "liaison"]:
		mark.actor = {"resident": district.resident_body, "keeper": reservoir.resident_body, "shen": station.resident_body, "liaison": verification.actor}[lead.target]
	return mark

func _lead_anchor(lead: Dictionary) -> Vector2:
	var target: String = lead.target
	var origin := _lead_origin(lead.region)
	var rect := Rect2()
	if target in ["resident", "keeper", "shen", "liaison"]:
		var actor: Node2D = {"resident": district.resident_body, "keeper": reservoir.resident_body, "shen": station.resident_body, "liaison": verification.actor}[target]
		return actor.to_global(Vector2(0, actor.mark_top()))
	if lead.region == "opening":
		if target.begins_with("sleeve_"):
			rect = verification.sleeve_rect(int(target.right(1)))
		elif target == "paper" and verification.active():
			rect = verification.paper_rect()
		elif target in ["plate", "paper", "receipt", "request"]:
			rect = prologue.item_rect("tray" if target == "plate" else target)
		elif target == "leave":
			rect = Prologue.LEAVE_RECT
		return origin + (Vector2(rect.get_center().x, rect.position.y) if rect.has_area() else lead.point)
	if target == "sign_2":
		var sign: StaticBody2D = world.props.sign_2
		rect = Rect2(sign.to_global(sign.bounds.position), sign.bounds.size)
	elif not target.is_empty():
		rect = _activity_bounds(target)
	return Vector2(rect.get_center().x, rect.position.y) if rect.has_area() else origin + lead.point

func _lead_focus_id(focus: Dictionary) -> String:
	if focus.is_empty():
		return ""
	return "sign_%d" % int(focus.id) if focus.get("kind") == "sign" else str(focus.id)

func _mainline_hint() -> String:
	if opening_enabled and prologue.active and not verification.active():
		return prologue.current_goal()
	if chapter.started():
		return chapter.current_goal()
	if investigation.facts.has("perception_verified"):
		return "许澄已记下首次感知对照，愿一同追查清退04余货；旧盘仍分离留在清点间，下一步核查空白提货栏之后的去向。"
	if verification.state.arrived:
		return "许澄已到东岸。亲自向她出示签认搬运原页，再同去原清点间核物；纸本未记的观察须由你当面说明。"
	if investigation.facts.has("meeting_notified"):
		return "约见回单已交周弥回送，东岸等联络员到场。留好搬运原页，旧盘继续分离留置；现场核验尚未开始。"
	if investigation.facts.has("meeting_prepared"):
		return "沈砚已签认搬运登记与约见回单。亲自带回水库东岸交周弥回送；来人尚未到场，不要搬运旧盘。"
	if investigation.facts.has("clearance_register"):
		return "清退04搬运原簿已核，提货栏仍空白。把抄页与协作处回信当面出示给沈砚，请他签约见回单。"
	if investigation.facts.has("contact_reply"):
		return "已从周弥手中领取人工回信。到校准站原始校准纸夹后核对清退04搬运登记，再请沈砚签认约见。"
	if investigation.facts.has("help_courier"):
		return "返程回件由周弥保留。" + ("在东岸当面向他领取回信。" if region == "reservoir" else "回水库东岸向他领取回信。")
	if investigation.facts.has("help_dispatched"):
		return "求助副本已交周弥转交，尚待回信。可随检修班送件并原船返东岸，再向他亲手领取回件。"
	if investigation.facts.has("shen_handover"):
		return "已取得沈砚署名附件与求助副本。亲自交给水库东岸的周弥转交；尚未送出，三设备方案均不影响。"
	if opening_enabled and not ending_returned and not _knows_reservoir():
		if not district.met_lan:
			return "去停工车间南墙外找林岚，问清她遇到的路。WASD 移动，靠近她按 E。"
		return "查清监测点那段把人带回原桩的山路；一次只改变一个条件。不必先做工具或调整入口。"
	if not investigation.facts.has("keeper_materials"):
		if not reservoir.archive_found:
			return "检修对照交给水库东岸的周弥核查；泵房原附页还没读。你可以先找周弥，也可沿北岸长堤去泵房。" if opening_enabled else "水库泵房原附页尚未读。可沿北岸长堤读取，也可先找东岸周弥交检修对照。"
		if opening_enabled:
			return "泵房原附页已读；检修对照仍须当面交给水库东岸的周弥核查。"
		return "泵房原页已读；山口检修对照仍须当面交给水库东岸的周弥，不能替他确认收件。"
	if opening_enabled and not reservoir.archive_found:
		return "周弥已留下检修对照。泵房原附页尚未核；沿北岸长堤到门口阅读，再去校准站找沈砚。"
	if opening_enabled and region != "station":
		return "检修对照与泵房原附页已核。去校准站追回沈砚手中的完整维护附件；据点南侧出发牌可前往。"
	if region != "station":
		return "带周弥已收的检修对照和泵房原页去校准站追回完整附件；据点南侧出发牌可前往。"
	if not station.records_read:
		return "北侧普通栈道可绕过实验闸。先读站房前的原始校准纸，再向沈砚出示材料交接；不必实验或选方案。"
	if not station.met_shen:
		return "原始校准纸已读。沿北侧普通栈道找到站房前的沈砚，当面出示材料，追回完整附件。"
	return "向沈砚明确出示检修对照与泵房原页，取得署名附件和地方决定依据；见人、读纸、选方案都不代替交接。"

func _input(event: InputEvent) -> void:
	if verification_transition:
		get_viewport().set_input_as_handled()
		return
	if prologue.active and event.is_action("flashlight"):
		get_viewport().set_input_as_handled()
		return
	if dialogue.visible and not quit_confirm.visible and event is InputEventKey and (event.is_action("interact") or event.is_action("ui_accept") or event.is_action("ui_cancel")):
		if event.is_pressed() and not event.is_echo():
			if event.is_action("ui_cancel"):
				_close_activity()
			elif event.is_action("interact"):
				dialogue.advance()
			else:
				dialogue.activate_focused()
		get_viewport().set_input_as_handled()
		return
	if opening_intro:
		return
	# Tab 在 GUI 焦点切换之前处理，记录面板始终能用同一按键关闭。
	if event.is_action_pressed("fullscreen") and not event.is_echo():
		_set_preference(not preferences.values.fullscreen, "fullscreen")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("investigation_log") and not event.is_echo():
		if journal_panel.visible or not get_tree().paused:
			_toggle_journal()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("help") and not event.is_echo():
		_toggle_help()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("field_map") and not event.is_echo():
		_toggle_map()
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if verification.active() and not get_tree().paused:
		if event.is_action_pressed("ui_cancel") and (verification.focus_slot >= 0 or verification.state.phase in ["contact", "touching"]):
			verification.make_safe()
			_save_progress()
			_show_message("已收回观察，纸盘保持分离；可以重新比较或从门口暂缓返回。")
			get_viewport().set_input_as_handled()
			return
		if verification.state.phase == "blind" and (event.is_action_pressed("ui_accept") or event.is_action_pressed("use_tool")):
			var index: int = verification.focus_slot
			if event is InputEventMouseButton:
				var point: Vector2 = get_canvas_transform().affine_inverse() * event.position - prologue.position
				if index < 0 or not verification.sleeve_rect(index).has_point(point):
					return
			_show_message(verification.identify(index))
			_save_progress()
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		if start_panel.visible:
			get_viewport().set_input_as_handled()
			return
		if map_panel.visible:
			_toggle_map()
		elif settings_panel.visible:
			_close_settings()
		elif help_panel.visible:
			_toggle_help()
		elif activity_panel.visible:
			_close_activity()
		elif restart_confirm.visible:
			restart_confirm.hide()
			restart_button.grab_focus()
		elif journal_panel.visible:
			_close_journal()
		else:
			_set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()
	elif not get_tree().paused and not road.travelling and not road.waiting_for_release and event.is_action_pressed("interact") and not event.is_echo():
		var target := _interaction_target()
		if target.is_empty():
			return
		if target.kind == "prologue":
			if verification.active():
				if target.id == "liaison":
					_open_activity("liaison")
				elif target.id == "leave":
					verification.leave()
					_set_camera_region()
					_refresh_inventory()
					_save_progress()
					_show_message("随许澄同程到南侧接应位。两处保管安排请亲手交周弥。" if chapter.has_fact("custody_origin") else "随许澄回到东岸。原物继续分离留置，已核记录仍保留。")
				else:
					_show_message(verification.interact(target.id))
					_save_progress()
				get_viewport().set_input_as_handled()
				return
			var result: Dictionary = prologue.interact(target.id, player.global_position)
			_refresh_inventory()
			_save_progress()
			_show_message(result.get("message", ""))
			if not str(result.get("document", "")).is_empty():
				opening_document = result.document
				_open_document("opening", "随货凭条" if target.id == "receipt" else "林岚的口信")
			get_viewport().set_input_as_handled()
			return
		if target.kind == "marker":
			markers.recover_nearby()
			get_viewport().set_input_as_handled()
			return
		if target.kind == "activity":
			_open_activity(target.id)
			get_viewport().set_input_as_handled()
			return
		if target.kind == "crate":
			var crate: CharacterBody2D = _nearby_crate()
			if crate != null:
				crate.pull_toward(player.position)
				_show_message("铁箱被拖近了一步。")
			get_viewport().set_input_as_handled()
			return
		var sign_index: int = target.id
		if sign_index >= 0:
			# Papers open in the reading panel; the footer keeps only a short pointer, not the full page.
			hint_kind = "message"
			hint.text = "已收入调查记录，可按 Tab 重读。" if sign_index in [1, 2] else world.SIGN_TEXT[sign_index]
			if sign_index == 2:
				old_record_found = true
				_refresh_inventory()
			if sign_index == 1:
				_mystery("road", CLUE_ROAD_WITNESS)
			investigation.add_fact("document_%d" % sign_index, str(world.SIGN_TEXT[sign_index]))
			message_remaining = 8.0
			_save_progress()
			if sign_index in [1, 2]:
				_open_document("document_%d" % sign_index, "浸水的巡夜残页" if sign_index == 1 else "沈砚留存纸本")
			get_viewport().set_input_as_handled()

	elif not get_tree().paused and not player.movement_locked and not prologue.active:
		if event.is_action_pressed("select_marker") and not event.is_echo():
			_select_tool("marker")
		elif event.is_action_pressed("select_meter") and not event.is_echo():
			_select_tool("meter")
		elif event.is_action_pressed("select_emitter") and not event.is_echo():
			_select_tool("emitter")
		elif event.is_action_pressed("cancel_tool"):
			# With nothing selected the right button is spirit sight (perception_system.gd), not a cancel.
			if selected_tool == "none":
				return
			selected_tool = "none"
			markers.preview_enabled = false
			markers.pending_placement = false
			_refresh_tools()
			_show_message("已取消使用工具；按工具快捷键或点击工具栏重新选择。")
		elif event.is_action_pressed("use_tool"):
			var target: Vector2 = get_canvas_transform().affine_inverse() * (event as InputEventMouseButton).position
			if selected_tool == "emitter":
				_use_emitter()
			elif selected_tool == "meter":
				_measure(target)
				# The rangefinder doubles as the anomaly scanner: each use also sends a sweep (4 s cooldown).
				perception.scan(player.global_position)
			elif selected_tool == "marker":
				markers.pending_point = target
				markers.pending_placement = true
		else:
			return
		get_viewport().set_input_as_handled()

func _build_ui() -> void:
	GameUI.build(self)
	_sync_focus()

func _sync_focus() -> void:
	var active: Control = null
	for panel: Control in [restart_confirm, quit_confirm, map_panel, settings_panel, help_panel, start_panel, dialogue, activity_panel, journal_panel, pause_panel]:
		if panel.visible:
			active = panel
			break
	for control: Control in $UI/GameInterface.find_children("*", "Control", true, false):
		if control.get_viewport() != get_viewport():
			continue
		if not control.has_meta("default_focus"):
			control.set_meta("default_focus", control.focus_mode)
		control.focus_mode = control.get_meta("default_focus") if active == null or active.is_ancestor_of(control) else Control.FOCUS_NONE

func _label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.set_meta("reading_font_size", font_size)
	label.add_theme_font_size_override("font_size", roundi(font_size * (1.25 if preferences != null and preferences.values.large_text else 1.0)))
	if font_size >= 26:
		label.add_theme_font_override("font", GameUI.Art.font(true))
	return label

func _update_flashlight(enabled: bool) -> void:
	flashlight_label.text = "F 手电：%s" % ("开启" if enabled else "关闭")
	hud.set_flashlight(enabled)

func _set_paused(enabled: bool) -> void:
	journal_panel.hide()
	if enabled:
		markers.pending_placement = false
	get_tree().paused = enabled
	pause_panel.visible = enabled
	_sync_focus()
	if enabled:
		resume_button.grab_focus()
	else:
		resume_button.release_focus()

func _on_passage_started() -> void:
	hint_kind = "message"
	hint.text = "道路的轮廓正在变化……"
	message_remaining = 0.0
	_refresh_passage_display()

func _refresh_passage_display() -> void:
	var entry: String = "返回口" if road.source_exit != "M" else ("稳定" if road.mode_at_entry == "stabilized" else "自然")
	transition_condition.text = "从%s跨入 · 入线时手电%s\n入口状态：%s" % [road.EXIT_NAMES[road.source_exit], "开启" if road.light_at_entry else "关闭", entry]
	transition_progress.value = 100.0 * road.elapsed / road.travel_seconds

# 第一案现场状态：裂隙压制进度、停滞直觉与疑点卡片联动。
func _tick_stage(delta: float) -> void:
	if is_instance_valid(world.rift) and not world.rift.suppressed:
		var anchored := false
		for marker_id: int in markers.points:
			if (markers.points[marker_id] as Vector2).distance_to(world.rift.global_position) <= 95.0:
				anchored = true
		if anchored and focus_beam.beam_hits(world.rift.global_position):
			world.rift.progress += delta
		else:
			world.rift.progress = maxf(0.0, world.rift.progress - delta)
		if world.rift.progress >= 2.5:
			_suppress_rift()
	if not workshop_seen and Rect2(140, 72, 900, 552).has_point(player.position):
		workshop_seen = true
		_mystery("workshop", CLUE_WORKSHOP_LAYOUT)
	if district.gate_open and not gate_seen:
		gate_seen = true
		_mystery("workshop", "", "ready")
	var area := ""
	if Rect2(140, 72, 900, 552).has_point(player.position):
		area = "workshop"
	elif Rect2(1750, 1190, 650, 494).has_point(player.position):
		area = "courtyard"
	elif player.position.distance_to(road.MOUTHS["M"]) <= 400.0:
		area = "monitor"
	if area != stall_area:
		stall_area = area
		stall_clock = 0.0
		return
	if area.is_empty() or stall_index[area] >= STALL_HINTS[area].size():
		return
	stall_clock += delta
	if stall_clock >= 90.0:
		var text: String = STALL_HINTS[area][stall_index[area]]
		if area == "workshop":
			text = STALL_HINTS.workshop[0] if district.lamp_on else STALL_HINTS.workshop[1]
		stall_index[area] += 1
		stall_clock = 0.0
		_show_message(text)

func _suppress_rift() -> void:
	world.suppress_rift()
	investigation.add_fact("rift_suppressed", "手电聚光与锚定信标把翻涌的黑潮压回了水塔基座的石槽，槽底裂缝里露出一角暗青色的金属。")
	_mystery("courtyard", "", "solved")
	_refresh_inventory()
	_save_progress()
	_show_message("水塔基座翻涌的黑潮被强光与锚定信标死死压回石槽，槽底裂缝里露出一角暗青色的金属。院里的冷影像退潮一样散了。")
	$World/Soundscape.feedback()

func _on_backlash() -> void:
	perception.scans.append({"origin": district.POINTS.factory_B, "age": 0.0, "radius": 140.0})
	player.position = world.separate_from_blocker(player.position + Vector2(-60, 0))
	player.velocity = Vector2.ZERO
	perception.set_overload(perception.overload() + 15.0)
	_refresh_inventory()
	_show_message("一股冷浪从秤台弹开——绞盘在亮着的台面上不肯咬合。")

func _mystery(id: String, clue: String = "", status: String = "") -> void:
	if not clue.is_empty():
		mysteries.add_clue(id, clue)
	if not status.is_empty():
		var order := {"unsolved": 0, "ready": 1, "solved": 2}
		var entry: Dictionary = mysteries.card(id)
		if not entry.is_empty() and order[status] > order.get(str(entry.get("status", "unsolved")), 0):
			mysteries.set_status(id, status)

# 旧档或回放后按已发生事实同步疑点卡片。
func _sync_mysteries() -> void:
	var facts: Dictionary = investigation.facts
	if facts.has("document_1"):
		_mystery("road", CLUE_ROAD_WITNESS)
	if facts.has("visited_O"):
		_mystery("road", CLUE_ROAD_SENSE, "ready")
		_mystery("courtyard", CLUE_COURTYARD_WALL, "ready")
	if district.gate_open or district.hoist.raised:
		_mystery("workshop", "", "ready")
	if district.archive_found:
		_mystery("workshop", CLUE_WORKSHOP_LOG)
		_mystery("workshop", CLUE_WORKSHOP_NOTE)
	if district.hoist.raised:
		_mystery("workshop", "", "solved")
	if facts.has("watch_picked"):
		_mystery("courtyard", CLUE_COURTYARD_WATCH)
	if facts.has("archive_endpoint"):
		_mystery("courtyard", CLUE_COURTYARD_WATCHER)
		_mystery("plate_source", CLUE_PLATE_PAGES)
	if facts.has("rift_suppressed"):
		_mystery("courtyard", "", "solved")
	if party.lead().loadout.owns_relic("copper_shard"):
		_mystery("plate_source", CLUE_PLATE_SHARD, "solved")

func _on_passage_progress(opacity: float) -> void:
	transition_overlay.color = Color(0.03, 0.075, 0.08, opacity)
	transition_overlay.visible = opacity > 0.001
	transition_content.modulate.a = opacity
	transition_progress.value = 100.0 * road.elapsed / road.travel_seconds

func _on_arrived(exit_id: String) -> void:
	investigation.record_passage(road.source_exit, road.light_at_entry, exit_id, road.mode_at_entry)
	safe_position = player.position
	var returned_before := ending_returned
	if exit_id == "B":
		_finish_local_investigation()
	investigation.add_fact("visited_" + exit_id, "已亲自抵达" + str(road.EXIT_NAMES[exit_id]) + "。")
	var exit_name: String = road.EXIT_NAMES[exit_id]
	location_label.text = "所在：" + exit_name
	hint_kind = "message"
	hint.text = "已到达%s。入口已封闭，可在控制箱拆除围挡或走普通山路离开。" % exit_name if exit_id == "M" and road.entrance_mode == "sealed" else "已到达%s。松开方向键，再沿箭头跨过接缝。" % exit_name
	if ending_returned and not returned_before:
		hint.text = "记录已带回据点。旧水塔不再只是传闻；交接板已更新，可继续自由调查。"
		$World/Soundscape.feedback()
	if exit_id == "O":
		_mystery("road", CLUE_ROAD_SENSE, "ready")
		_mystery("courtyard", CLUE_COURTYARD_WALL, "ready")
	elif exit_id == "B" and road.source_exit == "M" and road.mode_at_entry == "natural":
		fail_returns += 1
		if fail_returns >= 3 and not stall_fail_shown:
			stall_fail_shown = true
			hint_kind = "message"
			hint.text = STALL_FAIL_HINT
	if road.source_exit == "M" and road.phase_lock >= 0:
		_mystery("road", "", "solved")
	message_remaining = 5.0
	_refresh_inventory()
	_save_progress()

func _observe_seam() -> void:
	if player.position.distance_to(road.MOUTHS["M"]) <= 170.0:
		if road.entrance_mode != "natural":
			investigation.add_fact("mode_" + road.entrance_mode, "曾观察到监测点入口已" + ("稳定，线形保持固定。" if road.entrance_mode == "stabilized" else "封闭，围挡阻止通行。"))
			return
		var light: bool = player.flashlight_on
		investigation.add_fact("seam_light" if light else "seam_dark",
			"在监测点，手电开启时接缝呈暖色双线。" if light else "在监测点，手电关闭时接缝呈冷色断线。")

func _update_markers(remaining: int) -> void:
	marker_label.text = "标记：%d / 3" % remaining
	hud.set_count("marker", str(remaining))
	road.refresh_phase_lock(markers)
	district.refresh_light_locks(markers)
	_save_progress()

func _show_message(message: String) -> void:
	hint_kind = "message"
	hint.text = message
	message_remaining = 4.0

func _build_journal(ui: Control) -> void:
	journal_panel = ColorRect.new()
	ui.add_child(journal_panel)
	journal_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	journal_panel.color = GameUI.SHADE
	journal_panel.hide()
	var panel := PanelContainer.new()
	journal_panel.add_child(panel)
	panel.add_theme_stylebox_override("panel", GameUI.paper_box())
	panel.theme = GameUI.paper_theme(1.25 if preferences.values.large_text else 1.0)
	GameUI.fit_sheet(panel)
	journal_panel.resized.connect(GameUI.fit_sheet.bind(panel))
	var panel_body := Control.new()
	panel_body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(panel_body)
	GameUI.paper_layers(panel_body, "panel")
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel_body.add_child(margin)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 36)
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 26)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	margin.add_child(content)
	var title := _label("调查记录", 30)
	title.add_theme_color_override("font_color", GameUI.INK)
	content.add_child(title)
	var rule := ColorRect.new()
	rule.color = GameUI.EDGE
	rule.custom_minimum_size.y = 1
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(rule)
	var lead_box := PanelContainer.new()
	lead_box.name = "CurrentLead"
	var lead_style := GameUI.flat(Color(GameUI.HOVER, 0.55), GameUI.EDGE, 1, 3, Vector4(16, 8, 14, 8))
	lead_style.border_width_left = 4
	lead_style.border_color = GameUI.AMBER
	lead_box.add_theme_stylebox_override("panel", lead_style)
	content.add_child(lead_box)
	var lead_body := VBoxContainer.new()
	lead_body.add_theme_constant_override("separation", 3)
	lead_box.add_child(lead_body)
	journal_lead_title = _label("", 20)
	journal_lead_title.add_theme_color_override("font_color", GameUI.INK)
	journal_lead_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lead_body.add_child(journal_lead_title)
	journal_lead_detail = _label("", 16)
	journal_lead_detail.add_theme_color_override("font_color", GameUI.INK)
	journal_lead_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lead_body.add_child(journal_lead_detail)
	journal_lead_route = _label("", 16)
	journal_lead_route.add_theme_color_override("font_color", GameUI.SECOND)
	journal_lead_route.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lead_body.add_child(journal_lead_route)
	# Carried papers and credentials: the same lines the old corner inventory generates, listed here for reading.
	var carried_box := PanelContainer.new()
	carried_box.name = "CarriedPapers"
	carried_box.add_theme_stylebox_override("panel", GameUI.flat(Color(GameUI.HOVER, 0.35), GameUI.EDGE, 1, 3, Vector4(16, 6, 14, 6)))
	content.add_child(carried_box)
	journal_carried = _label("", 16)
	journal_carried.add_theme_color_override("font_color", GameUI.INK)
	journal_carried.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	carried_box.add_child(journal_carried)
	var filters := HBoxContainer.new()
	filters.add_theme_constant_override("separation", 8)
	content.add_child(filters)
	journal_filters.clear()
	var tab_off := GameUI.flat(Color("aaa69a"), GameUI.EDGE, 1, 4, Vector4(16, 10, 16, 10))
	var tab_on := GameUI.flat(GameUI.HOVER, GameUI.AMBER, 1, 4, Vector4(16, 10, 16, 8))
	tab_on.border_width_bottom = 3
	for tab: StyleBoxFlat in [tab_off, tab_on]:
		tab.corner_radius_bottom_left = 0
		tab.corner_radius_bottom_right = 0
	for section: String in ["all", "facts", "experiments", "passages"]:
		var button := Button.new()
		button.text = {"all": "全部记录", "facts": "现场事实", "experiments": "实验对照", "passages": "道路通行"}[section]
		button.toggle_mode = true
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 50 if preferences.values.large_text else 44
		button.add_theme_color_override("font_color", GameUI.SECOND)
		button.add_theme_color_override("font_hover_color", GameUI.INK)
		button.add_theme_color_override("font_pressed_color", GameUI.INK)
		button.add_theme_color_override("font_hover_pressed_color", GameUI.INK)
		button.add_theme_stylebox_override("normal", tab_off)
		button.add_theme_stylebox_override("hover", GameUI.flat(GameUI.HOVER, GameUI.EDGE, 1, 4, Vector4(16, 10, 16, 10)))
		button.add_theme_stylebox_override("pressed", tab_on)
		button.add_theme_stylebox_override("hover_pressed", tab_on)
		button.pressed.connect(_set_journal_section.bind(section))
		journal_filters[section] = button
		filters.add_child(button)
	# Second row: current mysteries, equipment & relics, abilities & party (redesign core 1B).
	var extras := HBoxContainer.new()
	extras.add_theme_constant_override("separation", 8)
	content.add_child(extras)
	for section: String in ["mysteries", "gear", "abilities"]:
		var button := Button.new()
		button.text = {"mysteries": "当前疑点", "gear": "装备与奇物", "abilities": "能力与小队"}[section]
		button.toggle_mode = true
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 50 if preferences.values.large_text else 44
		button.add_theme_color_override("font_color", GameUI.SECOND)
		for state: String in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			button.add_theme_color_override(state, GameUI.INK)
		button.add_theme_stylebox_override("normal", tab_off)
		button.add_theme_stylebox_override("hover", GameUI.flat(GameUI.HOVER, GameUI.EDGE, 1, 4, Vector4(16, 10, 16, 10)))
		button.add_theme_stylebox_override("pressed", tab_on)
		button.add_theme_stylebox_override("hover_pressed", tab_on)
		button.pressed.connect(_set_journal_section.bind(section))
		journal_filters[section] = button
		extras.add_child(button)
	journal_text = RichTextLabel.new()
	journal_text.meta_clicked.connect(_journal_link)
	# The opening heading uses [b]; every recorded text is escaped before display.
	journal_text.bbcode_enabled = true
	journal_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	journal_text.selection_enabled = true
	journal_text.add_theme_constant_override("line_separation", 6)
	journal_text.add_theme_color_override("default_color", GameUI.INK)
	journal_text.add_theme_color_override("font_color", GameUI.INK)
	journal_text.add_theme_font_override("bold_font", GameUI.Art.font(true))
	content.add_child(journal_text)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 16)
	content.add_child(footer)
	var note := _label("仅记录本轮亲历的事实", 16)
	note.add_theme_color_override("font_color", GameUI.SECOND)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer.add_child(note)
	journal_close = Button.new()
	journal_close.text = "返回现场（Tab / Esc）"
	journal_close.custom_minimum_size = Vector2(260, 44)
	journal_close.pressed.connect(_close_journal)
	footer.add_child(journal_close)

func _set_journal_section(section: String) -> void:
	_refresh_journal_lead()
	# The three new pages give their whole height to the body: the lead and carried-papers boxes step aside.
	var extra_page: bool = section in ["mysteries", "gear", "abilities"]
	for box_name: String in ["CurrentLead", "CarriedPapers"]:
		var box := journal_panel.find_child(box_name, true, false) as Control
		if box != null:
			box.visible = not extra_page
	if section in ["mysteries", "gear", "abilities"]:
		journal_section = section
		journal_text.text = {"mysteries": _render_mysteries, "gear": _render_gear, "abilities": _render_abilities}[section].call()
		journal_text.scroll_to_line(0)
		for id: String in journal_filters:
			journal_filters[id].set_pressed_no_signal(id == section)
		return
	journal_section = section
	journal_text.text = _bbcode_escape(investigation.render(section, true)).replace(InvestigationLog.HAND_START, HAND_OPEN).replace(InvestigationLog.HAND_END, "[/font]")
	if opening_enabled and section in ["all", "facts"]:
		var opening_notes := "[b]异常初现[/b]\n"
		if prologue.awakened:
			opening_notes += "湿纸与旧盘接触时痕迹重复；分开后活动停止。我仍能看见盘边冷影。\n\n"
		if prologue.receipt_taken:
			opening_notes += HAND_OPEN + _bbcode_escape(Prologue.RECEIPT) + "[/font]\n\n"
		if prologue.request_read:
			opening_notes += HAND_OPEN + _bbcode_escape(Prologue.REQUEST) + "[/font]\n\n"
		journal_text.text = opening_notes + journal_text.text
	journal_text.scroll_to_line(0)
	for id: String in journal_filters:
		journal_filters[id].set_pressed_no_signal(id == section)

static func _bbcode_escape(text: String) -> String:
	return text.replace("[", "[lb]")

func _refresh_journal_lead() -> void:
	var lead := _current_lead()
	if str(lead.short).is_empty():
		journal_lead_title.text = "当前线索"
		journal_lead_detail.text = "暂无主线线索，可自由调查。"
	else:
		journal_lead_title.text = "当前线索：" + str(lead.short)
		journal_lead_detail.text = lead.detail
	journal_lead_route.text = lead.route
	journal_lead_route.visible = not str(lead.route).is_empty()
	journal_carried.text = "随身凭据\n" + inventory_label.text

func _close_journal() -> void:
	markers.pending_placement = false
	journal_panel.hide()
	journal_close.release_focus()
	get_tree().paused = false
	_sync_focus()

func _build_restart_dialog(ui: Control) -> void:
	restart_confirm = ConfirmPanel.new()
	ui.add_child(restart_confirm)
	restart_confirm.title = "重开本轮"
	restart_confirm.dialog_text = "重开会覆盖当前存档，清除工具、处理结果和调查记录，并回到" + ("旧物清点间。" if include_prologue else "据点。")
	restart_confirm.ok_button_text = "确认重开"
	restart_confirm.cancel_button_text = "继续当前调查"
	restart_confirm.theme = ui.theme
	restart_confirm.exclusive = true
	restart_confirm.confirmed.connect(_restart_round)
	restart_confirm.visibility_changed.connect(_sync_focus)
	restart_confirm.canceled.connect(_focus_after_cancel)

func _request_restart() -> void:
	if not pause_panel.visible and not start_panel.visible:
		return
	restart_confirm.popup_centered(Vector2i(600, 180))
	restart_confirm.get_cancel_button().grab_focus()

const LINK := "[url=%s][color=#806946]〔%s〕[/color][/url]"

func _render_mysteries() -> String:
	var lines: PackedStringArray = ["[b]当前疑点[/b]"]
	var open: Array[Dictionary] = mysteries.open_cards()
	if open.is_empty():
		lines.append("眼下没有悬着的疑点。")
	for card: Dictionary in open:
		var status: String = {"unsolved": "仍有未查线索", "ready": "线索已齐，可以去现场验证", "solved": "已解开"}[card.status]
		lines.append("\n[b]？ %s[/b]　（%s）" % [_bbcode_escape(card.title), status])
		for clue: String in card.clues:
			lines.append("· " + _bbcode_escape(clue))
		for hint: String in mysteries.shown_hints(card.id):
			lines.append("[i]思路：%s[/i]" % _bbcode_escape(hint))
		if mysteries.shown_hints(card.id).size() < card.soft_hints.filter(func(text: String) -> bool: return not text.is_empty()).size():
			lines.append(LINK % ["hint:" + card.id, "梳理思路"])
	return "\n".join(lines)

func _render_gear() -> String:
	var loadout = party.lead().loadout
	var lines: PackedStringArray = ["[b]光源[/b]", "%s　%s" % [loadout.light().get("name", ""), _bbcode_escape(str(loadout.light().get("summary", "")))], "\n[b]工具[/b]"]
	for index in 3:
		var id: String = loadout.tool_in_slot(index)
		var item: Dictionary = loadout.item(id)
		var icon: String = {"anchor_beacon": "[img=28]res://assets/art/stage1/icons/icon-beacon.png[/img] ", "anomaly_scanner": "[img=28]res://assets/art/stage1/icons/icon-scanner.png[/img] "}.get(id, "")
		lines.append("%d　%s" % [index + 1, (icon + "%s　%s" % [item.get("name", ""), _bbcode_escape(str(item.get("summary", "")))]) if not id.is_empty() else "（空槽）"])
	lines.append("\n[b]随身奇物[/b]（%d / 2）" % loadout.equipped_relics().size())
	if loadout.owned_relics.is_empty():
		lines.append("还没有得到任何奇物。")
	for id: String in loadout.owned_relics:
		var relic: Dictionary = loadout.item(id)
		if id == "copper_shard":
			lines.append("[img=28]res://assets/art/stage1/icons/relic-copper-shard.png[/img] [img=160]res://assets/art/stage1/relic-copper-shard-large.png[/img]")
		lines.append("%s　%s　%s" % [relic.get("name", id), _bbcode_escape(str(relic.get("summary", ""))), LINK % [("unequip:" if loadout.has_relic(id) else "equip:") + id, "取下" if loadout.has_relic(id) else "佩戴"]])
	return "\n".join(lines)

func _render_abilities() -> String:
	var member: Dictionary = party.lead()
	var lines: PackedStringArray = ["[b]能力[/b]"]
	for id: String in member.skills.skills():
		var skill: Dictionary = member.skills.skill(id)
		var unlocked: bool = member.skills.is_unlocked(id)
		var icon: String = "[img=32]res://assets/art/stage1/icons/%s.png[/img] " % {"spirit_sight": "icon-spirit-sight", "focus_beam": "icon-focus-beam", "phase_lock": "icon-phase-lock", "deep_resonance": "icon-resonance"}.get(id, "icon-spirit-sight")
		lines.append(icon + "%s%s　%s" % [skill.get("name", id), "" if unlocked else "（尚未领会）", _bbcode_escape(str(skill.get("summary", ""))) if unlocked else ""])
	lines.append("\n[b]小队[/b]")
	for entry: Dictionary in party.active_members():
		lines.append("%s　%s　心神 %d / %d" % [entry.name, {"investigator": "调查", "combat": "战斗", "engineer": "工程", "occult": "神秘学"}[entry.role], roundi(entry.overload), roundi(entry.max_overload)])
	if party.active_members().size() < 2:
		lines.append("眼下只有你一个人。")
	return "\n".join(lines)

func _journal_link(meta: Variant) -> void:
	var link := str(meta)
	var loadout = party.lead().loadout
	if link.begins_with("hint:"):
		mysteries.reveal_hint(link.trim_prefix("hint:"))
	elif link.begins_with("equip:"):
		loadout.equip_relic(link.trim_prefix("equip:"))
	elif link.begins_with("unequip:"):
		loadout.unequip_relic(link.trim_prefix("unequip:"))
	_save_progress()
	_set_journal_section(journal_section)

func _reset_mysteries() -> void:
	mysteries.from_data({"cards": []})
	for entry: Array in DEFAULT_MYSTERIES:
		mysteries.add_card(entry[0], entry[1], entry[2])
		if entry.size() > 3:
			for clue: String in entry[3]:
				mysteries.add_clue(entry[0], clue)

# Overload hit 100: after the daze, wake at the nearest warm light; timed windows reset, progress and items stay.
func _perception_rebound(point: Vector2) -> void:
	reservoir.clear_transient()
	station.clear_transient()
	player.position = world.separate_from_blocker(point + Vector2(0, 36))
	player.velocity = Vector2.ZERO
	_frame_player()
	_show_message("一阵晕眩过后，你发现自己站在灯下。")

func _restart_round() -> void:
	var tree := get_tree()
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(action)
	var next_game: Node = load("res://scenes/main.tscn").instantiate()
	next_game.save_path = save_path
	next_game.force_new_game = true
	next_game.include_prologue = include_prologue
	var error := tree.change_scene_to_node(next_game)
	if error != OK:
		push_error("重开失败：%s" % error_string(error))
		return
	tree.paused = false

func _panel_content(ui: Control) -> VBoxContainer:
	return GameUI.panel_content(ui)

func _menu_button(parent: VBoxContainer, text: String, callback: Callable, enabled: bool = true) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 44
	button.disabled = not enabled
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _build_progress_panels(ui: Control) -> void:
	activity_content = _panel_content(ui)
	activity_panel = activity_content.get_meta("overlay")
	var start_content := _panel_content(ui)
	start_panel = start_content.get_meta("overlay")
	start_content.add_child(_label("异域调查录 · v" + str(ProjectSettings.get_setting("application/config/version", "dev")), 32))
	start_description = _label("", 18)
	start_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	start_content.add_child(start_description)
	continue_button = _menu_button(start_content, "继续上次调查", _continue_game)
	new_game_button = _menu_button(start_content, "开始新调查", _request_restart)
	_menu_button(start_content, "退出", _quit_game)
	GameUI.column_buttons(start_content, 56)
	quit_confirm = ConfirmPanel.new()
	ui.add_child(quit_confirm)
	quit_confirm.exclusive = true
	quit_confirm.canceled.connect(_cancel_failed_quit)
	quit_confirm.visibility_changed.connect(_sync_focus)
	quit_confirm.title = "本次进度尚未保存"
	quit_confirm.ok_button_text = "仍然退出"
	quit_confirm.cancel_button_text = "留在游戏"
	quit_confirm.confirmed.connect(func() -> void: get_tree().quit())

func _open_start_menu() -> void:
	start_panel.show()
	_sync_focus()
	get_tree().paused = true
	continue_button.disabled = boot_result.status == "corrupt"
	continue_button.text = "恢复上一份有效存档" if boot_result.status == "backup" else "继续上次调查"
	start_description.text = "发现上次的调查进度。工具、记录和处理结果均可继续。"
	if boot_result.status == "backup":
		start_description.text = "当前存档无法读取，找到上一份有效备份。可恢复该备份，或确认后开始新调查。"
	elif boot_result.status == "corrupt":
		start_description.text = "存档与备份均无法读取，未清空文件。可退出检查文件，或确认后开始新调查。"
	(continue_button if not continue_button.disabled else new_game_button).grab_focus()

func _focus_after_cancel() -> void:
	if start_panel.visible:
		new_game_button.grab_focus()
	else:
		restart_button.grab_focus()

func _continue_game() -> void:
	if boot_result.status not in ["valid", "backup"]:
		return
	continue_button.disabled = true
	new_game_button.disabled = true
	_apply_state(boot_result.data)
	# 碰撞形状的延迟更新完成后再恢复物理，避免首帧把门洞内的人物挤走。
	call_deferred("_finish_continue")

func _finish_continue() -> void:
	start_panel.hide()
	continue_button.disabled = false
	new_game_button.disabled = false
	_sync_focus()
	session_ready = true
	get_tree().paused = false
	_save_progress()

func _open_activity(id: String) -> void:
	if prologue.active:
		if (id == "document" and (document_fact_id == "opening" or verification.active() and ChapterOne.PRE.has(document_fact_id))) or (id == "liaison" and verification.active()):
			pass
		else:
			return
	if id == "liaison":
		if not verification.state.arrived or not verification.actor.can_interact(player.position, 70.0):
			return
		verification.meet()
		_save_progress()
	if id == "courtyard_gate":
		if region != "district" or not world.props.courtyard_gate.can_interact(player.position, 80.0):
			return
		if world.courtyard_gate_open:
			_show_message("两扇门已固定在侧柱旁。沿东侧林间检修路可普通步行往返监测点和据点，异常返回口仍能使用。")
		elif not world.courtyard_gate_inside(player.position):
			_show_message("门从里面插住了。只能从院内拉开内插销；在这一侧够不到。")
		else:
			investigation.add_fact("visited_O", investigation.facts.get("visited_O", "已亲自在旧院内侧查看检修门。"))
			investigation.add_fact(InvestigationLog.COURTYARD_GATE_FACT, "已从旧院内侧拉开检修门插销，将两扇门固定在侧柱旁。以后可沿东侧林间路普通步行进出旧院；监测点封闭时也保留此路。")
			_sync_courtyard_access()
			_save_progress()
			_show_message("内插销已拉开，门扇固定到侧柱旁。普通检修路现在可通往监测点和据点；原来的异常返回口仍保留。")
			$World/Soundscape.feedback()
		return
	if id == "archive_endpoint":
		_district_observed(id, world.ARCHIVE_REPORT)
		_show_message("署名「沈砚」的神秘学实验记录。旧铜盘是他亲手拆走的，而下一个被撬开封压的地方，是北边的回声水库。")
		_open_document(id, "石槽留存袋 · 沈砚的实验残页")
		return
	if id == "watch":
		_district_observed("watch_picked", world.WATCH_TEXT)
		_show_message("老陈随身带着的黄铜怀表，指针停在三点十四分。表盖内侧有刀尖刮出的字，夹层里还塞着半张染血的锡纸。")
		_open_document("watch_picked", "老陈的停摆怀表")
		return
	if id == "copper_shard":
		var loadout = party.lead().loadout
		loadout.grant_relic("copper_shard")
		loadout.equip_relic("copper_shard")
		world.props.copper_shard.set_present(false)
		_district_observed("copper_shard", world.SHARD_CARD)
		_mystery("plate_source", CLUE_PLATE_SHARD, "solved")
		_refresh_inventory()
		_save_progress()
		_show_message("耳膜深处的水底钟鸣，像被一只手按住了钟壁。")
		$World/Soundscape.feedback()
		return
	if id == "crate_reset":
		district.interact(id)
		return
	if id == "monitor" and not monitor_installed:
		return
	if id == "aftermath" and station.disposition == "unresolved":
		return
	if id in ["reservoir_return", "station_return"]:
		_travel_region("district")
		return
	if chapter.started() and id in ["reservoir_archive", "reservoir_service_route"]:
		activity_id = "chapter_pump" if id == "reservoir_archive" else "chapter_splitter"
		get_tree().paused = true
		dialogue.hide()
		activity_panel.show()
		_refresh_activity()
		return
	if id.begins_with("station_") and id != "station_terminal":
		station.interact(id)
		if id == "station_record":
			if investigation.facts.has("contact_reply") and station.props.station_record.can_interact(player.position, 70.0):
				if not investigation.facts.has("clearance_register"):
					_district_observed("clearance_register", station.CLEARANCE_REGISTER_TEXT)
				_refresh_inventory()
				_open_document("clearance_register", "清退04 · 搬运登记原簿")
			else:
				_open_document(id, "原始校准纸")
		return
	if id.begins_with("reservoir_"):
		reservoir.interact(id)
		if id == "reservoir_archive":
			_open_document(id, "泵房原始记录")
		return
	if id.begins_with("factory_"):
		district.interact(id)
		if id == "factory_archive":
			_open_document(id, "停工车间 · 最后三夜值班簿残页")
		return
	if id == "parts":
		if meter_parts_collected:
			_show_message("零件箱已经取空，测距器已组装。按 2 选择，靠近目标后左键测量。" if player_has_spatial_meter else "零件箱已经取空，可回据点工作台组装。")
			return
		meter_parts_collected = true
		world.parts_taken = true
		world.queue_redraw()
		investigation.add_fact("meter_parts", "在设备棚取得了一套旧仪器零件，可在据点组装测距器。")
		_refresh_inventory()
		_save_progress()
		_show_message("取得一套仪器零件。可回据点组装，也可继续直接实验。")
		return
	if id == "workbench":
		_finish_local_investigation()
		_refresh_inventory()
		_save_progress()
	elif id == "resident":
		district.meet()
	elif id == "keeper":
		reservoir.meet()
	elif id == "shen":
		station.meet()
	elif id == "station_terminal":
		pending_outcome = ""
	elif id == "briefing":
		_district_observed("briefing", world.BRIEFING_TEXT)
	activity_id = id
	markers.pending_placement = false
	if id in ["resident", "keeper", "shen", "liaison"]:
		var actor: Node2D = {"resident": district.resident_body, "keeper": reservoir.resident_body, "shen": station.resident_body, "liaison": verification.actor}[id]
		player.velocity = Vector2.ZERO
		if not player.global_position.is_equal_approx(actor.global_position):
			player.facing = player.global_position.direction_to(actor.global_position)
		player._update_beam()
		player.queue_redraw()
		actor.face_player()
	get_tree().paused = true
	if id in ["resident", "keeper", "shen", "liaison"]:
		activity_panel.hide()
		_refresh_dialogue()
		return
	dialogue.hide()
	for hud: Control in hud_panels:
		hud.show()
	activity_panel.show()
	_refresh_activity()

func _open_document(fact_id: String, title: String) -> void:
	document_fact_id = fact_id
	document_title = title
	_open_activity("document")

func _clear_document_chrome(panel_body: Control, overlay: Control) -> void:
	for key: String in ["document_title", "document_close", "document_strip", "document_stamp"]:
		if panel_body.has_meta(key):
			var control := panel_body.get_meta(key) as Control
			if is_instance_valid(control):
				control.queue_free()
			panel_body.remove_meta(key)
	for key: String in ["document_footer", "document_quill"]:
		if overlay.has_meta(key):
			var chrome := overlay.get_meta(key) as Control
			if is_instance_valid(chrome):
				chrome.queue_free()
			overlay.remove_meta(key)

# Document pages use the fixed parchment sheet and quill geometry from the A spec; other activities the shared 990x720 sheet.
func _layout_activity_sheet() -> void:
	var shell := activity_content.get_meta("panel") as Control
	var overlay := activity_content.get_meta("overlay") as Control
	if not shell.get_meta("document_sheet", false):
		GameUI.fit_sheet(shell)
		return
	var area := overlay.size if overlay.size.x > 0 else get_viewport_rect().size
	var small: bool = area.x < 1100.0
	var rect := Rect2(24, 12, 848, 576) if small else Rect2(140, 28, 1000, 744)
	if not small:
		rect.position = ((area - rect.size) * 0.5).floor()
		rect.position.x = minf(rect.position.x, area.x - rect.size.x - 140.0)
	shell.set_anchors_preset(Control.PRESET_TOP_LEFT)
	shell.position = rect.position
	shell.size = rect.size
	if overlay.has_meta("document_quill"):
		var quill := overlay.get_meta("document_quill") as Control
		quill.position = rect.end + (Vector2(-120, -270) if small else Vector2(-160, -352))
		quill.size = Vector2(180, 248) if small else Vector2(240, 330)

func _update_document_scrollbar() -> void:
	if activity_id != "document" or not activity_panel.has_meta("document_footer"):
		return
	var scroll := activity_content.get_meta("scroll") as ScrollContainer
	var bar := scroll.get_v_scroll_bar()
	bar.custom_minimum_size.x = 6
	bar.visible = bar.max_value > bar.page + 1.0

func _refresh_activity() -> void:
	for child in activity_content.get_children():
		activity_content.remove_child(child)
		child.queue_free()
	var activity_shell := activity_content.get_meta("panel") as PanelContainer
	var activity_body := activity_content.get_meta("panel_body") as Control
	var activity_margin := activity_content.get_meta("margin") as MarginContainer
	var activity_scroll := activity_content.get_meta("scroll") as ScrollContainer
	var activity_overlay := activity_content.get_meta("overlay") as Control
	_clear_document_chrome(activity_body, activity_overlay)
	var organization_document := ["contact_reply", "meeting_prepared"].has(document_fact_id)
	var ordinary_document := activity_id == "document" and not organization_document
	for hud: Control in hud_panels:
		hud.visible = not ordinary_document
	var paper_document: bool = activity_id in ["document", "briefing"]
	activity_shell.theme = GameUI.theme(1.25 if preferences.values.large_text else 1.0)
	activity_shell.add_theme_stylebox_override("panel", GameUI.paper_box())
	activity_scroll.add_theme_constant_override("scrollbar_h_separation", 0)
	activity_scroll.get_v_scroll_bar().custom_minimum_size.x = 0
	for side: String in ["left", "right"]:
		activity_margin.add_theme_constant_override("margin_" + side, 36)
	for side: String in ["top", "bottom"]:
		activity_margin.add_theme_constant_override("margin_" + side, 28)
	GameUI.set_paper(activity_body, "parchment" if paper_document else "panel")
	activity_shell.set_meta("document_sheet", paper_document)
	if not activity_overlay.resized.is_connected(_layout_activity_sheet):
		activity_overlay.resized.connect(_layout_activity_sheet)
	_layout_activity_sheet()
	if paper_document:
		var small: bool = get_viewport_rect().size.x < 1100.0
		# Bare parchment page: fixed title and footer, only the text column scrolls, the quill stays outside it.
		activity_margin.add_theme_constant_override("margin_left", 68)
		activity_margin.add_theme_constant_override("margin_top", 160)
		activity_margin.add_theme_constant_override("margin_right", 132 if small else 172)
		activity_margin.add_theme_constant_override("margin_bottom", 152 if small else 172)
		activity_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		activity_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		activity_scroll.add_theme_constant_override("scrollbar_h_separation", 22)
		activity_scroll.scroll_vertical = 0
		var fixed_title := _label(document_title if activity_id == "document" else _activity_name(activity_id), 30)
		fixed_title.add_theme_color_override("font_color", GameUI.INK)
		fixed_title.position = Vector2(68, 57)
		fixed_title.size = Vector2(620, 46)
		fixed_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		activity_body.add_child(fixed_title)
		activity_body.set_meta("document_title", fixed_title)
		if organization_document:
			# Organisation letters: same parchment with a header strip and an abstract stamp; real text stays live.
			var strip := PanelContainer.new()
			strip.add_theme_stylebox_override("panel", GameUI.nine(GameUI.ORG_HEADER, Vector4(16, 8, 16, 8), Vector4(12, 6, 12, 6)))
			strip.position = Vector2(68, 106)
			strip.size = Vector2(560, 48)
			strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var strip_text := Label.new()
			strip_text.text = "联合保管与救援协作处"
			strip_text.add_theme_font_override("font", GameUI.Art.font(true))
			strip_text.add_theme_font_size_override("font_size", 20)
			strip_text.add_theme_color_override("font_color", GameUI.INK)
			strip_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			strip.add_child(strip_text)
			activity_body.add_child(strip)
			activity_body.set_meta("document_strip", strip)
			var stamp := TextureRect.new()
			stamp.texture = GameUI.ORG_STAMP
			stamp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			stamp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			stamp.size = Vector2.ONE * (56.0 if small else 64.0)
			stamp.position = Vector2(700 if not small else 560, 48)
			stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
			activity_body.add_child(stamp)
			activity_body.set_meta("document_stamp", stamp)
	var activity_title := _label(_activity_name(activity_id), 28)
	if paper_document:
		# Preserve the established child indices for document assertions while the visible title is fixed.
		activity_title.visible = false
	activity_content.add_child(activity_title)
	var description := _label("", 18)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if activity_id == "document":
		# Handwritten papers, messages and letter bodies use LXGW WenKai at 22/36 (28/44 large).
		description.add_theme_font_override("font", GameUI.Art.hand_font())
		description.set_meta("reading_font_size", 22)
		description.add_theme_font_size_override("font_size", 28 if preferences.values.large_text else 22)
		description.add_theme_constant_override("line_spacing", 8)
	if paper_document:
		var spacer := Control.new()
		spacer.custom_minimum_size.y = 1
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		activity_content.add_child(spacer)
	activity_content.add_child(description)
	if paper_document:
		# Trim the text viewport to whole lines so an unscrolled page never ends on a half-cut line.
		var small_sheet: bool = get_viewport_rect().size.x < 1100.0
		var sheet_height: float = 576.0 if small_sheet else 744.0
		var base_bottom: float = 152.0 if small_sheet else 172.0
		var line: float = description.get_theme_font("font").get_height(description.get_theme_font_size("font_size")) + description.get_theme_constant("line_spacing")
		var viewport_height: float = sheet_height - 160.0 - base_bottom
		activity_margin.add_theme_constant_override("margin_bottom", int(base_bottom + fmod(viewport_height, line)))
	if activity_id in ["chapter_splitter", "chapter_pump"]:
		description.text = "分线器原工位 / 束签与本班拆运联。核件不改变接线；旧设备仍可自由实验。" if activity_id == "chapter_splitter" else "泵房原纸夹 / 本班放行件另夹在旧检修附页后，旧页不涂改。"
		for option: Dictionary in chapter.choices("splitter" if activity_id == "chapter_splitter" else "pump"):
			_menu_button(activity_content, option.text, option.action)
		if activity_id == "chapter_splitter":
			_menu_button(activity_content, "仍按原规则切换分线器", _chapter_original.bind("reservoir_service_route"))
		else:
			_menu_button(activity_content, "重读原检修附页", _open_document.bind("reservoir_archive", "泵房原始记录"))
		description.text += "\n\n" + chapter.current_goal()
	elif activity_id == "document":
		description.text = opening_document if document_fact_id == "opening" else str(investigation.facts[document_fact_id])
		if organization_document:
			description.text += "\n\n已收进调查记录，离开后可按 Tab 重读。阅读时现场暂停。"
	elif activity_id == "briefing":
		description.text = "山口临时调查据点 / 留给接手人的问题\n\n同一条路，为什么会回到不同的地方？\n\n前任调查员沈砚在监测点留下了试验纸。他曾看见路尽头的旧水塔，后来却没能沿原路找到。\n\n沿东侧山路去现场，记住那里的地标，再试着只改变一个条件。没有仪器也能开始。林岚在附近看护设备，可自愿向她问话。\n\nWASD 行走　E 查看　F 手电\nTab 重读记录　M 地图　H 操作手册"
		if opening_enabled:
			description.text = "林岚借用的前院 / 第一次帮忙\n\n林岚想取回水塔旧图，却走回同一块路牌。她在车间南墙外等你；前院的手电和标记带可以借用，工作台上放着沈砚留下的试验纸。\n\n清点间的冷影会不会也出现在这条路上？先去现场，只改变一个条件，别急着把两件事当成同一种原因。\n\nWASD 行走　E 查看　F 手电\nTab 重读记录　M 地图　H 操作手册"
		if ending_returned and not opening_enabled:
			description.text = "山口调查 / 带回的记录\n\n你已从旧院带回沈砚的纸本与水塔旧图。水塔确实存在；试验纸提示可比较入线时的手电条件，实际通行结果可按 Tab 对照。"
			description.text += "\n\n现场：" + {"natural": "入口保持原状，可继续比较明暗条件。", "stabilized": "入口已固定，开灯或关灯都会通往旧院；返回据点需走普通山路。", "sealed": "入口已封闭，普通山路仍可通行。"}[road.entrance_mode]
			if district.shared_evidence:
				description.text += "\n已向林岚出示记录。" + ("林岚已沿普通检修路到旧院核对水塔。" if world.courtyard_gate_open else {"natural": "她在车间看护设备。", "stabilized": "林岚已到旧院核对水塔和旧图纸。", "sealed": "林岚已回据点整理纸本。"}[road.entrance_mode])
			else:
				description.text += "\n也可向林岚出示记录；是否处理入口由你决定。"
			description.text += "\n\n纸本中夹着回声水库的路线，南侧出发牌可以前往。也可继续自由调查，或到工作台查看可拆装的入口处理组件。"
		if opening_enabled and ending_returned:
			description.text = "下一步 / 水库少了一页检修意见\n\n" + ("周弥已收到对照，暂缓按摘要复用。去泵房门口核对原附页。" if investigation.facts.has("keeper_materials") else "水库正准备复用设备，摘要却少了检修附页。把对照带给回声水库东岸的周弥，先核原页，别让他照缺页摘要复用。南侧出发牌可前往。")
			description.text += "\n\n水塔旧图已带回。" + ("林岚已收下副本核图。" if investigation.facts.has("lan_materials") else "可先找车间南墙外的林岚交图，也可先去水库。")
			description.text += "\n\n通行实验、随货凭条和纸本详文可按 Tab 重读。入口处理与工具制作都可稍后再试。"
		if station.met_shen:
			description.text = "当前进展：已亲自找到沈砚。他主动留守校准站核对原始刻度。\n当前方案：" + str(station.OUTCOME_NAMES[station.disposition]) + "\n\n" + aftermath.report_evidence()
			description.text += "\n\n" + ("可回校准站终端预览或调整记录配置；各地区已有处理保留。" if station.records_read else "可在校准站查看原始校准纸，再到终端比较方案。") + "也可以继续实验、检修和使用据点工具。"
		elif station.records_read or investigation.facts.has("archive_endpoint"):
			description.text += "\n\n当前进展：尚未当面找到沈砚。\n" + aftermath.report_evidence()
		if reservoir.archive_found:
			description.text += "\n\n原页与求助交接：" + _mainline_hint()
		if world.courtyard_gate_open:
			description.text += "\n\n旧院内门已开，监测点东侧的普通检修路可往返。"
			if not opening_enabled:
				description.text += "\n林岚已沿普通路到旧院核对水塔。" if district.shared_evidence else "\n尚未向林岚出示亲历记录，她保持原岗位。"
	elif activity_id == "station_terminal":
		_build_outcome_controls(description)
	elif activity_id == "expedition":
		description.text = "根据已取得的路线自主前往另一地区，可随时从当地码头返回。\n正在传播的回声与临时开门计时不存档；跨区时结束这些瞬态。"
		if opening_enabled and _knows_reservoir():
			description.text += "\n\n" + ("周弥已收到检修对照。可继续核查泵房原附页，已有装置安排保留。" if investigation.facts.has("keeper_materials") else "随身检修对照指出：水库拟复用设备的摘要缺少附页。把材料交给东岸的周弥核查，也可先沿北岸长堤到泵房读原页。")
		_menu_button(activity_content, "前往回声水库" + ("（已取得路线）" if _knows_reservoir() else "（需前任记录或工厂档案之一）"), _travel_region.bind("reservoir"), _knows_reservoir())
		_menu_button(activity_content, "前往山顶校准站" + ("（已取得路线）" if reservoir.archive_found else "（需水库原始记录）"), _travel_region.bind("station"), reservoir.archive_found)
		if reservoir.archive_found:
			description.text += "\n\n" + _mainline_hint()
	elif activity_id == "workbench":
		description.text = "工作台 / 把观察变成工具\n\n测距器能在跨线前比较空间回波；去向仍由现场条件决定。东侧设备棚有可用零件，不制作也能直接实验。"
		_menu_button(activity_content, "组装测距器" + ("（已制作）" if player_has_spatial_meter else "（需要设备棚零件）"), _activity_action.bind("craft"), meter_parts_collected and not player_has_spatial_meter)
		if _knows_reservoir() or reservoir.service.cache_taken or spatial_meter_upgraded:
			var receiver_status := "已加装" if spatial_meter_upgraded else ("接收头在水库检修笼" if not reservoir.service.cache_taken else ("先组装测距器" if not player_has_spatial_meter else "接收头已备齐"))
			_menu_button(activity_content, "加装远距接收头（" + receiver_status + "）", _activity_action.bind("upgrade_meter"), player_has_spatial_meter and reservoir.service.cache_taken and not spatial_meter_upgraded)
		if district.hoist.module_taken or district.archive_found or monitor_installed:
			_menu_button(activity_content, "安装现场监测台" + ("（已安装）" if monitor_installed else "（需工厂载荷记录器）"), _activity_action.bind("install_monitor"), district.hoist.module_taken and not monitor_installed)
		if investigation.total_passages > 0 or old_record_found or handling_component_location != "unissued":
			var component_status: String = {"unissued": "可领取" if old_record_found else "先取得前任记录", "inventory": "已携带", "installed": "已安装在监测点"}[handling_component_location]
			_menu_button(activity_content, "领取处理组件（" + component_status + "）", _activity_action.bind("component"), old_record_found and handling_component_location == "unissued")
			if old_record_found:
				description.text += "\n\n纸本已带回。免费领取同一套组件，可在监测点固定去向或暂时封闭；随时拆除返还。"
	elif activity_id == "monitor":
		description.text = "现场监测台 / 当前维护信号\n\n" + _monitor_reading() + "\n\n只显示已到访现场的信号，不识别未亲历的道路出口。阅读时现场暂停。"
		_menu_button(activity_content, "将当前快照收进调查记录", _record_monitor_snapshot)
	elif activity_id == "aftermath":
		description.text = aftermath.summary()
	else:
		description.text = "稳定：始终通往旧建筑，失去开灯回据点的捷径。
封闭：停止入口通行，普通山路保留；两者均可拆除。
当前：" + {"natural": "保持原状", "stabilized": "已稳定", "sealed": "已封闭"}[road.entrance_mode]
		if world.courtyard_gate_open:
			description.text += "\n旧院检修门已固定开启，封闭异常入口后仍可沿东侧林间路普通步行进出旧院。"
		var available: bool = handling_component_location == "inventory" and road.entrance_mode == "natural"
		_menu_button(activity_content, "安装稳定锚架", _activity_action.bind("stable"), available)
		_menu_button(activity_content, "安装封闭围挡", _activity_action.bind("seal"), available)
		_menu_button(activity_content, "拆除装置，恢复原规则并返还组件", _activity_action.bind("remove"), handling_component_location == "installed")
		if handling_component_location == "unissued":
			activity_content.add_child(_label("先将旧建筑记录带回据点，即可领取组件。", 16))
	var close: Button
	if paper_document:
		var large: bool = preferences.values.large_text
		# HBox root kept for existing footer lookups; the hint sits above the return button inside it.
		var footer := HBoxContainer.new()
		footer.name = "DocumentFooter"
		activity_body.add_child(footer)
		var footer_column := VBoxContainer.new()
		footer_column.add_theme_constant_override("separation", 14 if not large else 8)
		footer.add_child(footer_column)
		footer.anchor_top = 1.0
		footer.anchor_bottom = 1.0
		footer.offset_left = 68
		footer.offset_top = -108
		footer.offset_bottom = -12
		activity_overlay.set_meta("document_footer", footer)
		var document_hint := _label("阅读时暂停 · Tab 重读", 16)
		document_hint.add_theme_color_override("font_color", GameUI.SECOND)
		document_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		footer_column.add_child(document_hint)
		footer.set_meta("document_hint", document_hint)
		close = Button.new()
		close.text = "返回现场（Esc）"
		close.custom_minimum_size = Vector2(260, 48 if large else 42)
		close.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		close.focus_mode = Control.FOCUS_ALL
		close.pressed.connect(_close_activity)
		footer_column.add_child(close)
		footer.set_meta("document_close", close)
		var quill := TextureRect.new()
		quill.name = "DocumentQuill"
		quill.texture = GameUI.QUILL
		quill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		quill.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		quill.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		quill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		activity_overlay.add_child(quill)
		activity_overlay.set_meta("document_quill", quill)
		_layout_activity_sheet()
		call_deferred("_update_document_scrollbar")
	else:
		close = _menu_button(activity_content, "返回现场（Esc）", _close_activity)
	if not paper_document and activity_id in ["aftermath", "document", "briefing"]:
		activity_content.move_child(close, 1)
	_sync_focus()
	close.grab_focus()

func _refresh_dialogue(reply: String = "") -> void:
	if activity_id == "liaison":
		_refresh_liaison_dialogue(reply)
		return
	var name_text: String = {"resident": "林岚", "keeper": "周弥", "shen": "沈砚"}[activity_id]
	var text: String = reply
	if text.is_empty():
		match activity_id:
			"resident": text = district.resident_text()
			"keeper": text = reservoir.keeper_text()
			"shen": text = station.shen_text(investigation.facts.has("archive_endpoint"))
		if opening_enabled and activity_id == "resident":
			pass
		elif opening_enabled and activity_id == "keeper" and investigation.facts.has("keeper_materials"):
			text = "对照我留好了，先不照缺页的摘要复用。原附页在泵房门口；沈砚带着完整刻度上了校准站，得请他把漏掉的条件交出来。"
		elif opening_enabled and activity_id == "shen":
			text = "北侧栈道一直能走，我是自己留下核刻度的。你是为周弥那份检修意见来的？"
			if not investigation.facts.has("keeper_materials"):
				text += "\n请先把检修对照交给水库东岸的周弥，给他留份副本核查。等他确认收件，再来找我交完整附件。"
			elif not reservoir.archive_found:
				text += "\n泵房门口还留着周弥的原附页。沿北岸长堤去核那一页，再带来与完整附件对照。"
			elif not station.records_read:
				text += "\n先看站房前的原始校准纸；带来的对照，也请当面给我看看。"
			else:
				text += "\n检修对照和泵房原页，请当面给我看看。核齐后我签完整附件。"
		if activity_id == "shen" and investigation.facts.has("meeting_prepared"):
			text = "你当面带来的回信和登记抄页，我已对过原簿，约见回单也签给你了。送刻度纸的检修班正要回东岸，你可同行把回单交给周弥。我会配合核页；我只能签认经手的搬运，没见过的事还得由当事人说。北侧普通栈道照常能走。"
		elif activity_id == "shen" and investigation.facts.has("shen_handover"):
			text = "你当面出示的对照与原页，我已核对并签认。完整附件和清退条目交给你，地方有权据此否决我的摘要；我拖交的责任仍在。\n求助副本请交给周弥，他是协作处仍在用的库区人工收件联系人。本站设备怎样配置，不撤销这次交接。"
		elif activity_id == "keeper" and investigation.facts.has("help_dispatched"):
			if verification.state.arrived:
				text = "许澄已随本班检修联络抵岸，我核对过来件留底。她在旁边，签认原页请亲手给她；还没写进纸本的观察，也由你自己说。"
			elif investigation.facts.has("meeting_notified"):
				text = "登记副本和沈砚签的回单已由我接下，随检修袋回送。联络员还没到，我在东岸接应。旧盘继续分开留在清点间；你没写在纸上的经历，等来人后亲口说。"
			elif investigation.facts.has("contact_reply"):
				text = "协作处的原信已经亲手交给你。要去站房核原簿，可以搭送刻度纸的检修班；签好的登记副本带回来，我给你转交。旧盘别带上路。"
			elif investigation.facts.has("help_courier"):
				text = "返程检修袋带回了一封给你和沈砚的信。我核过封套，还没有替你拆开；在这里领走再看。"
			else:
				text = "完整附件我已签收，这下能据原页否决那份摘要了。求助尚待回信：检修班经据点送件，你可以随班去、原船回来；回岸后我把返程袋交给你。也可以只搭去据点，办完自己的事再来。"
		elif activity_id == "keeper" and investigation.facts.has("shen_handover"):
			text = "我也是联合保管与救援协作处的库区收件联系人，检修急件一直由我转交。署名封套还没交给我吧？给我核一遍，就随本班检修袋送出去。"
	if reply.is_empty():
		var next_text: String = chapter.dialogue(activity_id)
		if not next_text.is_empty():
			text = next_text
	var lines: Array[Dictionary] = []
	for paragraph: String in text.split("\n", false):
		lines.append({"text": paragraph.trim_prefix(name_text + "："), "narration": paragraph.begins_with("她已") or paragraph.begins_with("机械通路") or paragraph.begins_with("当前方案：")})
	if activity_id == "shen" and not opening_enabled:
		lines.append({"text": aftermath.report_evidence(), "narration": true})
		lines.append({"text": _mainline_hint(), "narration": true})
	var response: String = aftermath.resident_response(activity_id)
	if not response.is_empty():
		lines.append({"text": response.trim_prefix(name_text + "："), "narration": false})
	var choices: Array[Dictionary] = []
	if activity_id == "resident":
		# The road question stays first so it reads as contextual guidance, not a handoff.
		if opening_enabled and not old_record_found:
			choices.append({"text": "那段路上，该留意什么？", "action": _resident_action.bind("road")})
		# State-changing handoffs come next so they stay visible above the scroll fold.
		if investigation.facts.has("watch_picked") and not district.watch_returned:
			choices.append({"text": "把老陈的怀表交给林岚", "action": _resident_action.bind("watch")})
		if opening_enabled and _knows_reservoir():
			choices.append({"text": "出示检修对照" + ("（已收取）" if investigation.facts.has("lan_materials") else ""), "action": _resident_action.bind("materials"), "enabled": not investigation.facts.has("lan_materials")})
		choices.append({"text": "出示亲历的通行记录" + ("（已交流）" if district.shared_evidence else "（先亲历一次通行）" if investigation.total_passages == 0 else ""), "action": _resident_action.bind("share"), "enabled": investigation.total_passages > 0 and not district.shared_evidence})
		match district.lan_stage():
			"A":
				choices.append({"text": "问问老陈是怎么出事的", "action": _resident_action.bind("a1")})
				choices.append({"text": "打听停工车间里头的情况", "action": _resident_action.bind("a2")})
				choices.append({"text": "掏出那枚刻纹旧铜盘，问她认不认得", "action": _resident_action.bind("a3")})
			"B":
				choices.append({"text": "说清老陈在铁门里的呼救与异常路线", "action": _resident_action.bind("b1")})
				choices.append({"text": "出示亲历通行记录，聊车间承重秤的联动", "action": _resident_action.bind("b2"), "enabled": investigation.total_passages > 0})
				choices.append({"text": "追问沈砚这半年在山口的动作", "action": _resident_action.bind("b3")})
			"C":
				choices.append({"text": "转述老陈最后叮嘱的话", "action": _resident_action.bind("c1")})
				choices.append({"text": "摊开沈砚的实验残页", "action": _resident_action.bind("c2")})
				choices.append({"text": "打听去回声水库找周弥的路线", "action": _resident_action.bind("c3")})
		choices.append({"text": "询问车间停工的原因", "action": _resident_action.bind("factory")})
	if station.disposition == "published":
		for destination: String in ["district", "reservoir", "station"]:
			if destination != region:
				choices.append({"text": "协作便车：" + {"district": "山口据点", "reservoir": "回声水库", "station": "山顶校准站"}[destination], "action": _travel_region.bind(destination)})
	if activity_id == "keeper":
		if _knows_reservoir():
			choices.append({"text": "交给周弥核对检修材料" + ("（已收取）" if investigation.facts.has("keeper_materials") else ""), "action": _keeper_materials, "enabled": not investigation.facts.has("keeper_materials")})
		if investigation.facts.has("shen_handover"):
			choices.push_front({"text": "交出署名求助副本，请周弥转交" + ("（已送出）" if investigation.facts.has("help_dispatched") else ""), "action": _dispatch_help, "enabled": not investigation.facts.has("help_dispatched")})
		if investigation.facts.has("help_dispatched"):
			choices.append({"text": "重读求助转交收条", "action": _open_document.bind("help_dispatched", "求助转交收条 · 尚待回信")})
			if not investigation.facts.has("help_courier"):
				choices.push_front({"text": "随下一班检修联络返据点", "action": _take_help_courier})
				choices.push_front({"text": "随检修班送件，原船返东岸领回件", "action": _take_help_courier.bind(true)})
			else:
				choices.push_front({"text": "领取协作处人工回信" + ("（已领取）" if investigation.facts.has("contact_reply") else ""), "action": _collect_contact_reply, "enabled": not investigation.facts.has("contact_reply")})
		if investigation.facts.has("contact_reply"):
			choices.append({"text": "重读协作处回信", "action": _open_document.bind("contact_reply", "协作处人工回信 · 约见准备")})
			if not investigation.facts.has("meeting_prepared"):
				choices.push_front({"text": "随检修班去校准站核原簿", "action": _travel_region.bind("station")})
		if investigation.facts.has("meeting_prepared"):
			choices.push_front({"text": "交回约见确认单，请周弥回送" + ("（已回送）" if investigation.facts.has("meeting_notified") else ""), "action": _notify_meeting, "enabled": not investigation.facts.has("meeting_notified")})
		choices.append({"text": "再问桥与检修的事", "action": _refresh_dialogue.bind(reservoir.keeper_text())})
		if investigation.facts.has("meeting_notified") and not verification.state.arrived:
			choices.push_front({"text": "接应本班核查来人", "action": _receive_liaison})
	elif activity_id == "shen":
		if opening_enabled and not investigation.facts.has("shen_handover"):
			choices.append({"text": "为什么拖着不交完整原页？", "action": _refresh_dialogue.bind("周弥还在等……我知道。我怕反例一交出去，实验就被叫停，总想着再核一遍。北侧栈道一直能走，是我自己留下，也是我拖着没交。把你带来的意见给我，我得连漏掉的条件一起签清楚。")})
		choices.append({"text": "报告去了哪里？", "action": _dialogue_report})
		var handover_choice := {"text": "出示对照与原页，交接署名附件" + ("（已交接）" if investigation.facts.has("shen_handover") else ""), "action": _handover_shen, "enabled": _can_handover_shen()}
		if _can_handover_shen():
			choices.push_front(handover_choice)
		else:
			choices.append(handover_choice)
		if investigation.facts.has("shen_handover"):
			choices.append({"text": "重读署名维护附件", "action": _open_document.bind("shen_handover", "沈砚署名维护附件 · 求助副本")})
		if investigation.facts.has("contact_reply"):
			choices.push_front({"text": "出示回信与搬运原页，请沈砚签回单" + ("（已签认）" if investigation.facts.has("meeting_prepared") else ""), "action": _prepare_meeting, "enabled": investigation.facts.has("clearance_register") and not investigation.facts.has("meeting_prepared")})
		if investigation.facts.has("meeting_prepared") and not investigation.facts.has("meeting_notified"):
			choices.push_front({"text": "随回程检修班去东岸交件", "action": _travel_region.bind("reservoir")})
	choices = chapter.choices(activity_id) + choices
	dialogue.open_conversation(name_text, {"resident": 0, "keeper": 1, "shen": 2}[activity_id], lines, choices, preferences.values.large_text)
	for hud: Control in hud_panels:
		hud.hide()
	_sync_focus()
	dialogue.next_button.grab_focus()
	_frame_player()

func _refresh_liaison_dialogue(reply: String = "") -> void:
	var text := reply
	if text.is_empty():
		if investigation.facts.has("perception_verified"):
			text = "两次换位和纸的接触变化，我都记下了。你看见的冷影我没看见；我们先把这两种观察分开记。下一步查清退04余货，尤其是空白提货栏之后谁接了手。旧盘继续分离留在清点间，不擅自搬走。"
		elif verification.active():
			text = "先在原台边核对这一盘一纸和搬运留底。纸就放在右边，不急着重新接触。"
			if investigation.facts.has("object_provenance"):
				text = {"idle": "数目与留底对得上，后面的提货栏仍空着。你还有什么没写在纸上的观察，愿意的话，现在说给我听。", "blind": "两件封套还没开。你分别近处看清，选定后我们再一起开封。拿不准也可以先停下。", "reveal": "这轮的指认和开封结果已经记下。你愿意的话，我们再遮起来，换个位置比较。", "ready_contact": "两次位置都对上了。接下来若要比较纸的活动，先说好：你来放回，也随时可以分开。愿意现在试吗？", "contact": "纸还分开放着。你自己决定何时放回盘里；我在这里看纸的变化。", "touching": "我看见纸上的痕迹在重复。现在把纸分开，我们一起看会不会停。", "separated": "纸一离开盘，重复活动就停了。你看见的冷影还在吗？我们把各自真正看见的分开记。"}[verification.state.phase]
				if verification.state.phase == "idle" and verification.state.reported:
					text = "你说分开后冷影仍在。我们先不替它下结论；你愿意的话，就遮住盘换个位置，近处比较。"
		elif not verification.state.documents:
			text = "我是许澄，联合保管与救援协作处做保管核查的。这是来件留底，封套号和周弥回送的签单相符。先让我看看你带的签认原页；我只读过寄来的材料，没见过原物。"
		else:
			text = "签认原页与来件留底已经对过。我陪你去原清点间，盘和湿纸继续留在原处；先核来源，再听你没写进纸本的观察。"
	if reply.is_empty() and chapter.started():
		text = chapter.dialogue("liaison")
	var lines: Array[Dictionary] = [{"text": text, "narration": false}]
	var choices: Array[Dictionary] = []
	var labels := {"documents": "出示签认搬运原页", "visit": "同去原清点间核物", "report": "说明我现在看见的冷影", "compare": "背过身，开始换位对照", "consent": "同意受控接触步骤", "record": "核对并记录本次变化"}
	for action: String in labels:
		if verification.can_act(action):
			choices.append({"text": labels[action], "action": _verification_action.bind(action)})
	choices = chapter.choices("liaison") + choices
	dialogue.open_conversation("许澄", 3, lines, choices, preferences.values.large_text)
	for hud: Control in hud_panels:
		hud.hide()
	_sync_focus()
	dialogue.next_button.grab_focus()
	_frame_player()

func _chapter_action(action: String) -> void:
	var id: String = chapter.act(action)
	if id.is_empty():
		return
	_refresh_inventory()
	_save_progress()
	_open_document(id, {"chapter_one_closed": "第一章 · 被拆开的保护", "cooperation_offer": "有限合作邀请"}.get(id, "清退04 · 现场交接"))

func _chapter_change_plan() -> void:
	if activity_id != "keeper" or not dialogue.visible or not reservoir.resident_body.can_interact(player.position, 70.0) or chapter.state.plan != "quiet" or not chapter.has_fact("site_mandate") or chapter.has_fact("transfer_stopped"):
		return
	chapter.state.plan = "bank"
	# Keep the original signed plan as history; current choice is saved separately.
	_save_progress()
	_refresh_dialogue("改走外侧路，不用为完成拆运停令去改设备。到原柜核件、收回本班拆运联，再在前面接应我。")

func _chapter_original(id: String) -> void:
	if activity_id != "chapter_splitter" or not activity_panel.visible or not reservoir.service.props[id].can_interact(player.position, 70.0):
		return
	_close_activity()
	reservoir.interact(id)

func _receive_liaison() -> void:
	if activity_id != "keeper" or not dialogue.visible or region != "reservoir" or not reservoir.resident_body.can_interact(player.position, 70.0) or not investigation.facts.has("meeting_notified") or verification.state.arrived:
		return
	await _verification_scene_change("arrival")

func _verification_action(action: String) -> void:
	if activity_id != "liaison" or not dialogue.visible or not verification.can_act(action):
		return
	if action in ["visit", "compare"]:
		await _verification_scene_change(action)
	else:
		var reply: String = verification.act(action)
		_refresh_inventory()
		_save_progress()
		if action == "consent":
			_close_activity()
			_show_message(reply)
		else:
			_refresh_liaison_dialogue(reply)

func _verification_scene_change(action: String) -> void:
	if action == "courier" and (verification_transition or activity_id != "keeper" or not dialogue.visible or region != "reservoir" or not reservoir.resident_body.can_interact(player.position, 70.0) or not investigation.facts.has("help_dispatched") or investigation.facts.has("help_courier")):
		return
	_close_activity()
	verification_transition = true
	player.movement_locked = true
	player.velocity = Vector2.ZERO
	for movement: String in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(movement)
	var veil := ColorRect.new()
	veil.color = Color("15252b")
	veil.size = get_viewport_rect().size
	$UI.add_child(veil)
	await get_tree().create_timer(0.22).timeout
	var message := ""
	if action == "arrival":
		verification.arrive()
		_separate_blocked_contents()
		message = "本班检修联络抵岸。周弥核过来件留底，许澄已在他身旁等候；请亲自与她交谈。"
	elif action == "visit":
		verification.enter()
		message = "你与许澄同程回到原清点间。她带来封套，旧盘仍留在原工作带，纸继续分开放置。"
	elif action == "compare":
		message = verification.act("compare")
	elif action == "courier":
		var return_point: Vector2 = player.position
		_travel_region("district")
		_travel_region("reservoir")
		player.position = return_point
		safe_position = return_point
		road.previous_position = return_point
		_district_observed("help_courier", reservoir.HELP_COURIER_TEXT + "\n本班原船返抵东岸，回件仍在周弥手中，尚未领取。")
		message = "你随检修班经据点送交封套，原船返回东岸。周弥接过返程袋，留着给你的信：走近向他领取。"
	veil.queue_free()
	player.movement_locked = false
	verification_transition = false
	_set_camera_region()
	_refresh_inventory()
	_save_progress()
	_show_message(message)

func _dialogue_report() -> void:
	_refresh_dialogue(station.shen_text(investigation.facts.has("archive_endpoint")).split("\n\n")[1])

func _interaction_target() -> Dictionary:
	if get_tree().paused or player.movement_locked or road.travelling or road.waiting_for_release:
		return {}
	if prologue.active:
		var target: Dictionary = verification.target() if verification.active() else prologue.nearby_interaction(player.global_position)
		if target.is_empty():
			return {}
		return {"kind": "prologue", "id": target.id, "label": target.label, "bounds": target.bounds, "badge_point": target.badge_point, "large_text": preferences.values.large_text}
	var shard: String = world.nearby_activity(player.position)
	if shard == "copper_shard":
		return {"kind": "activity", "id": shard, "label": _activity_name(shard), "bounds": _activity_bounds(shard)}
	var marker_id: int = markers.nearest_marker()
	if marker_id >= 0:
		return {"kind": "marker", "id": marker_id, "label": "回收标记 %d" % marker_id, "bounds": Rect2(markers.points[marker_id] - Vector2(14, 25), Vector2(28, 39))}
	var activity := _nearby_activity()
	if not activity.is_empty():
		return {"kind": "activity", "id": activity, "label": _activity_name(activity), "bounds": _activity_bounds(activity)}
	var sign_index: int = world.nearby_sign(player.position)
	if sign_index >= 0:
		var prop: StaticBody2D = world.props["sign_%d" % sign_index]
		return {"kind": "sign", "id": sign_index, "label": "查看记录" if sign_index == 2 else "查看路牌 / 试验纸", "bounds": Rect2(prop.to_global(prop.bounds.position), prop.bounds.size)}
	var crate: CharacterBody2D = _nearby_crate()
	if crate != null:
		return {"kind": "crate", "id": "crate", "label": "拉动铁箱", "bounds": Rect2(crate.global_position - Vector2(15, 30), Vector2(30, 40))}
	return {}

func _nearby_crate() -> CharacterBody2D:
	if region != "district":
		return null
	for crate: CharacterBody2D in district.crates:
		if player.position.distance_to(crate.global_position) <= 62.0:
			return crate
	return null

func _activity_bounds(id: String) -> Rect2:
	if id == "tower_rift":
		return Rect2(world.RIFT_POINT - Vector2(30, 60), Vector2(60, 90))
	for area: Node2D in [world, district, reservoir, reservoir.service, station]:
		if area.props.has(id):
			var prop: StaticBody2D = area.props[id]
			return Rect2(prop.to_global(prop.bounds.position), prop.bounds.size)
	if id == "factory_winch":
		var prop: StaticBody2D = district.hoist.winch
		return Rect2(prop.to_global(prop.bounds.position), prop.bounds.size)
	if id == "factory_recorder":
		return Rect2(district.hoist.cargo_position() - district.hoist.CARGO_SIZE * 0.5, district.hoist.CARGO_SIZE)
	if id in ["factory_A", "factory_B"]:
		return Rect2(district.POINTS[id] + district.LOAD_BOUNDS.position, district.LOAD_BOUNDS.size)
	if id == "liaison":
		return Rect2(verification.actor.global_position - Vector2(16, 54), Vector2(32, 66))
	if id in ["resident", "keeper", "shen"]:
		var body: StaticBody2D = {"resident": district.resident_body, "keeper": reservoir.resident_body, "shen": station.resident_body}[id]
		return Rect2(body.global_position - Vector2(22, 44), Vector2(44, 57))
	if id == "aftermath":
		var prop: StaticBody2D = aftermath.props[region]
		return Rect2(prop.to_global(prop.bounds.position), prop.bounds.size)
	return Rect2(district.POINTS[id] - Vector2(35, 35), Vector2(70, 70))

func _nearby_activity() -> String:
	if verification.state.arrived and verification.actor.can_interact(player.position, 70.0):
		return "liaison"
	var handoff: String = aftermath.nearby_activity(player.position)
	if not handoff.is_empty():
		return handoff
	if region == "station":
		return station.nearby_activity(player.position)
	if region == "reservoir":
		return reservoir.nearby_activity(player.position)
	var local: String = district.nearby_activity(player.position)
	return local if not local.is_empty() else world.nearby_activity(player.position)

func _activity_name(id: String) -> String:
	if chapter.started():
		if id in ["reservoir_service_route", "reservoir_archive"]:
			return "分线器 · 核件与拆运联" if id == "reservoir_service_route" else "泵房纸夹 · 本班放行件"
		if id == "keeper":
			return "周弥 · 南侧保管接应" if chapter.has_fact("people_safe") else "周弥 · 本班停拆与撤离"
	if id in ["chapter_splitter", "chapter_pump"]:
		return "分线器原工位" if id == "chapter_splitter" else "泵房纸夹 · 本班放行件"
	if id == "liaison":
		return "许澄 · 保管核查来访"
	if id == "keeper" and investigation.facts.has("shen_handover"):
		if investigation.facts.has("meeting_notified"):
			return "周弥 · 约见回单已回送"
		if investigation.facts.has("contact_reply"):
			return "周弥 · 人工回信与约见"
		if investigation.facts.has("help_courier"):
			return "周弥 · 领取返程回信"
		return "周弥 · 求助已转交" if investigation.facts.has("help_dispatched") else "周弥 · 转交署名求助"
	if id == "station_record" and investigation.facts.has("contact_reply"):
		return "核对纸夹后的清退04搬运登记"
	if id == "courtyard_gate":
		return world.courtyard_gate_name(player.position)
	if id == "parts" and meter_parts_collected:
		return "检查零件空箱"
	if id == "document":
		return document_title
	if id == "aftermath":
		return "当前调查 · 现场交接单"
	if station.NAMES.has(id):
		return station.activity_name(id)
	if reservoir.NAMES.has(id):
		return reservoir.activity_name(id)
	if reservoir.service.NAMES.has(id):
		return reservoir.service.activity_name(id)
	if district.hoist.NAMES.has(id):
		return district.hoist.activity_name(id)
	return district.activity_name(id) if district.NAMES.has(id) else str(world.ACTIVITY_NAMES[id])

func _knows_reservoir() -> bool:
	return old_record_found or district.archive_found or investigation.facts.has("archive_endpoint")

func _set_camera_region() -> void:
	var camera: Camera2D = player.get_node("Camera2D")
	camera.limit_bottom = 1800
	camera.limit_left = {"district": 0, "reservoir": 3000, "station": 6000}[region]
	camera.limit_right = camera.limit_left + 2600
	_frame_player()
	camera.reset_smoothing()

func _sync_camera_smoothing(camera: Camera2D, enabled: bool) -> void:
	if camera.position_smoothing_enabled == enabled:
		return
	# The room offset already cancels player movement; smoothing that offset would reintroduce drift.
	camera.position_smoothing_enabled = enabled
	camera.reset_smoothing()

func _frame_player(view_scale: float = 1.5) -> void:
	var size := get_viewport_rect().size
	var top: float = 0.0
	var bottom: float = size.y
	for panel: Control in hud_panels:
		var rect := panel.get_global_rect()
		if rect.position.y < size.y * 0.5:
			top = maxf(top, rect.end.y)
		else:
			bottom = minf(bottom, rect.position.y)
	if opening_intro:
		top = 16.0
		bottom = dialogue.panel.position.y - 12.0
	if is_instance_valid(prologue) and prologue.active:
		var opening_camera: Camera2D = player.get_node("Camera2D")
		opening_camera.limit_left = -2300
		opening_camera.limit_right = 300
		opening_camera.limit_top = -1000
		opening_camera.limit_bottom = 1400
		var opening_zoom := minf((size.x - 48.0) / Prologue.ART_RECT.size.x, (bottom - top - 24.0) / Prologue.ART_RECT.size.y)
		opening_zoom = minf(opening_zoom, 2.2 * minf(size.x / 1280.0, size.y / 800.0))
		opening_camera.zoom = Vector2.ONE * opening_zoom
		opening_camera.offset = prologue.position + Prologue.ART_RECT.get_center() - player.position + Vector2(0, (size.y - top - bottom) * 0.5 / opening_zoom)
		_sync_camera_smoothing(opening_camera, false)
		return
	# 为人物及其 95 像素内的工具目标留出 HUD 之外的操作空间。
	var camera: Camera2D = player.get_node("Camera2D")
	var workshop: float = district.room.camera_blend(player.position) if region == "district" and not dialogue.visible else 0.0
	view_scale = lerpf(view_scale, 1.25, workshop)
	camera.limit_top = roundi(-160.0 * workshop)
	var zoom := view_scale * minf(size.x / 1280.0, size.y / 800.0)
	camera.zoom = Vector2.ONE * zoom
	var local := player.position - Vector2(camera.limit_left, 0)
	var upper := top / zoom + 130.0
	var lower := (size.y - bottom) / zoom + 130.0
	var offset_y := clampf(-24.0, local.y - (1800.0 - lower), local.y - upper)
	camera.offset = Vector2(minf(0, local.x - 48.0) + maxf(0, local.x - 2552.0), offset_y)
	if workshop > 0.0:
		var half_width := size.x * 0.5 / zoom
		var base_x := clampf(player.position.x, camera.limit_left + half_width, camera.limit_right - half_width)
		var room_offset := Vector2(clampf(590.0 - base_x, 130.0 - half_width, half_width - 130.0), maxf(-110.0, 130.0 - (bottom - size.y * 0.5) / zoom))
		var half_height := size.y * 0.5 / zoom
		var base_y := clampf(player.position.y, camera.limit_top + half_height, camera.limit_bottom - half_height)
		var north_edge: float = district.room.ORIGIN.y + district.room.PERIMETER[0].y * district.room.SCALE
		room_offset.y = maxf(room_offset.y, north_edge + (size.y * 0.5 - size.y * 0.075) / zoom - base_y)
		camera.offset = camera.offset.lerp(room_offset, workshop)
	if dialogue.visible:
		var actor: Node2D = {"resident": district.resident_body, "keeper": reservoir.resident_body, "shen": station.resident_body, "liaison": verification.actor}[activity_id]
		camera.offset = (actor.global_position - player.global_position) * 0.5 + Vector2(0, (size.y - dialogue.panel.position.y) * 0.5 / zoom)
		camera.force_update_scroll()
	_sync_camera_smoothing(camera, workshop <= 0.0)

func _travel_region(destination: String) -> void:
	if prologue.active or destination not in ["district", "reservoir", "station"] or destination == region or road.travelling:
		return
	if destination == "reservoir" and not _knows_reservoir():
		return
	if destination == "station" and not reservoir.archive_found:
		return
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(action)
	_close_activity()
	reservoir.clear_transient()
	station.clear_transient()
	region = destination
	player.position = {"district": Vector2(460, 1140), "reservoir": reservoir.ORIGIN + reservoir.SPAWN, "station": station.ORIGIN + station.SPAWN}[region]
	player.velocity = Vector2.ZERO
	player.movement_locked = false
	road.previous_position = player.position
	markers.pending_placement = false
	safe_position = player.position
	_set_camera_region()
	investigation.add_fact("region_" + region, "已亲自抵达" + {"district": "山口据点", "reservoir": "回声水库", "station": "山顶校准站"}[region] + "。")
	_save_progress()
	_show_message("已抵达" + world.location_name(player.position) + "。出发台可返程，已有的现场状态与标记保留。")

func _district_observed(id: String, text: String) -> void:
	if investigation.facts.get(id, "") == text:
		return
	investigation.add_fact(id, text)
	match id:
		"factory_archive":
			_mystery("workshop", CLUE_WORKSHOP_LOG)
			_mystery("workshop", CLUE_WORKSHOP_NOTE)
		"archive_endpoint":
			_mystery("courtyard", CLUE_COURTYARD_WATCHER)
			_mystery("plate_source", CLUE_PLATE_PAGES)
		"watch_picked":
			_mystery("courtyard", CLUE_COURTYARD_WATCH)
	_save_progress()

func _district_changed(message: String) -> void:
	_refresh_inventory()
	_save_progress()
	_show_message(message)
	$World/Soundscape.feedback()

func _resident_action(action: String) -> void:
	if activity_id != "resident" or not dialogue.visible:
		return
	if action == "materials" and opening_enabled and _knows_reservoir() and not investigation.facts.has("lan_materials"):
		_district_observed("lan_materials", "已当面向林岚出示" + ("水塔旧图与检修对照，她留下副本核图。" if old_record_found else "车间检修抄件，她留下副本核查；水塔旧图尚未取回。") + "缺页须带给水库周弥核对；此事不证明清点间与山口同源。")
		_refresh_dialogue("这份" + ("水塔图我能用来核管线，检修对照也留下副本。" if old_record_found else "车间抄件先留一份；水塔旧图还在院内，不急着逼你走那条路。") + "\n沈砚这页说水库准备照摘要复用，可附页没跟过去。请把对照带给周弥核查；你不必替他把所有装置都改一遍。\n先把各处材料分开核实，不能只凭一处相似就认定原因。")
	elif action == "share" and investigation.total_passages > 0 and not district.shared_evidence:
		district.share_evidence()
		_refresh_dialogue()
	elif action == "factory":
		_district_observed("lan_factory", "林岚说：车间的闸门和 B 台相连。先站上台试试，不必搬东西。开关控制车间灯，手电只照亮你面前。东侧检修口一直能走。")
		_refresh_dialogue("闸门连着 B 台。先站上台试试；开关管车间灯，手电只照你面前。\n沈砚停工后还来过。他没把资料带走，档案在东间。绕东侧检修口也能进去。")
	elif action == "watch" and investigation.facts.has("watch_picked") and not district.watch_returned:
		district.watch_returned = true
		_district_observed("watch_returned", "林岚接过了老陈停摆的怀表，读完了表盖夹层里那半张锡纸。")
		_refresh_dialogue()
		_save_progress()
	elif action in LAN_BRANCHES:
		_refresh_dialogue(LAN_BRANCHES[action])
	elif action == "road":
		_refresh_dialogue("从前院沿东侧山路到监测点，先记住那块路牌。要是又走回来，想想刚才带着什么、有什么变了；一次只改一样再试。\n我只要拿回水塔的管线图，工具和入口装置都不急。那座院子若能从里面开门，往后检修就能走普通路了。")

func _keeper_materials() -> void:
	if activity_id != "keeper" or not dialogue.visible or region != "reservoir" or not reservoir.resident_body.can_interact(player.position, 70.0) or not _knows_reservoir() or investigation.facts.has("keeper_materials"):
		return
	_district_observed("keeper_materials", "已当面将山口检修对照交给周弥。他留下副本，暂缓只按‘保持响应’摘要复用设备，要求与泵房门口的原附页核查；现有桥、声路和检修笼状态保留，未固定桥时仍走北岸长堤。")
	_refresh_dialogue("‘保持响应’？我写给他的可不止这四个字。我先不按这份摘要复用，副本留给我。\n停下新发送，不会把已经送出的响应追回。原附页在泵房门口，你核过后去校准站找沈砚，叫他把完整意见交出来。" + ("桥未固定，北岸长堤能走。" if not reservoir.bridge_latched else "桥已固定，可以沿桥走。"))

func _can_handover_shen() -> bool:
	return station.met_shen and station.records_read and reservoir.archive_found and investigation.facts.has("keeper_materials") and not investigation.facts.has("shen_handover")

func _handover_shen() -> void:
	if activity_id != "shen" or not dialogue.visible or region != "station" or not station.resident_body.can_interact(player.position, 70.0) or not _can_handover_shen():
		return
	_district_observed("shen_handover", station.HANDOVER_TEXT)
	_refresh_inventory()
	_open_document("shen_handover", "沈砚署名维护附件 · 求助副本")
	_show_message("沈砚核对材料，签名交出完整原页。求助副本仍须亲自带给周弥转交。")

func _dispatch_help() -> void:
	if activity_id != "keeper" or not dialogue.visible or region != "reservoir" or not reservoir.resident_body.can_interact(player.position, 70.0) or not investigation.facts.has("shen_handover") or investigation.facts.has("help_dispatched"):
		return
	_district_observed("help_dispatched", reservoir.HELP_DISPATCH_TEXT)
	_refresh_inventory()
	_open_document("help_dispatched", "求助转交收条 · 尚待回信")
	_show_message("周弥接过署名封套、核对附件，签收后收入外送检修袋。已送出，尚待人工回信。")

func _take_help_courier(return_with_boat: bool = false) -> void:
	if activity_id != "keeper" or not dialogue.visible or region != "reservoir" or not reservoir.resident_body.can_interact(player.position, 70.0) or not investigation.facts.has("help_dispatched") or investigation.facts.has("help_courier"):
		return
	if return_with_boat:
		await _verification_scene_change("courier")
		return
	_travel_region("district")
	if region == "district":
		_district_observed("help_courier", reservoir.HELP_COURIER_TEXT)
		_refresh_inventory()
		_show_message("随本班检修联络抵达据点。下一次回东岸，向周弥领取返程袋中的回件。")

func _collect_contact_reply() -> void:
	if activity_id != "keeper" or not dialogue.visible or region != "reservoir" or not reservoir.resident_body.can_interact(player.position, 70.0) or not investigation.facts.has("help_courier") or investigation.facts.has("contact_reply"):
		return
	_district_observed("contact_reply", reservoir.CONTACT_REPLY_TEXT)
	_refresh_inventory()
	_open_document("contact_reply", "协作处人工回信 · 约见准备")
	_show_message("周弥核过返程封套，亲手交来回信。先核站房纸夹中的搬运登记，再请沈砚签回单。")

func _prepare_meeting() -> void:
	if activity_id != "shen" or not dialogue.visible or region != "station" or not station.resident_body.can_interact(player.position, 70.0) or not investigation.facts.has("contact_reply") or not investigation.facts.has("clearance_register") or investigation.facts.has("meeting_prepared"):
		return
	_district_observed("meeting_prepared", station.MEETING_PREPARED_TEXT)
	_refresh_inventory()
	_open_document("meeting_prepared", "沈砚签认 · 约见准备回单")
	_show_message("沈砚核对原簿、签好约见回单。带登记副本和回单亲手交周弥回送。")

func _notify_meeting() -> void:
	if activity_id != "keeper" or not dialogue.visible or region != "reservoir" or not reservoir.resident_body.can_interact(player.position, 70.0) or not investigation.facts.has("meeting_prepared") or investigation.facts.has("meeting_notified"):
		return
	_district_observed("meeting_notified", reservoir.MEETING_NOTIFIED_TEXT)
	_refresh_inventory()
	_open_document("meeting_notified", "约见回单转交收条 · 待到场核验")
	_show_message("周弥收下登记副本与签名回单，收入回送检修袋。联络员尚未到场，原物继续分离留置。")

func _activity_action(action: String) -> void:
	match action:
		"craft":
			if not meter_parts_collected or player_has_spatial_meter:
				return
			player_has_spatial_meter = true
			investigation.add_fact("meter_crafted", "已组装便携测距器。按 2 选择，走近接缝左键测量。")
		"component":
			if not old_record_found or handling_component_location != "unissued":
				return
			handling_component_location = "inventory"
		"upgrade_meter":
			if not player_has_spatial_meter or not reservoir.service.cache_taken or spatial_meter_upgraded:
				return
			spatial_meter_upgraded = true
			investigation.add_fact("meter_upgraded", "已在据点加装远距接收头，测量范围从 95 扩到 230 世界像素，可读取承重台与校准站的实时响应；未亲历出口仍只显示空间特征。")
		"install_monitor":
			if not district.hoist.module_taken or monitor_installed:
				return
			monitor_installed = true
			investigation.add_fact("monitor_installed", "在据点接好了现场监测台，可读取已到访地区的维护信号并保存当前快照。装置在出发牌北侧，不改变道路通行。")
		"stable", "seal":
			if handling_component_location != "inventory" or road.entrance_mode != "natural":
				return
			handling_component_location = "installed"
			road.set_mode("stabilized" if action == "stable" else "sealed")
		"remove":
			if handling_component_location != "installed":
				return
			handling_component_location = "inventory"
			road.set_mode("natural")
	_refresh_inventory()
	_save_progress()
	_refresh_activity()

func _close_activity() -> void:
	if opening_intro:
		opening_intro = false
		if is_instance_valid(opening_fade_tween):
			opening_fade_tween.kill()
		if is_instance_valid(opening_fade):
			opening_fade.queue_free()
		message_remaining = 0.0
	activity_panel.hide()
	dialogue.hide()
	for hud: Control in hud_panels:
		hud.show()
	markers.pending_placement = false
	get_tree().paused = false
	_sync_focus()

func _monitor_reading() -> String:
	var lines: Array[String] = ["车间：灯" + ("亮" if district.lamp_on else "灭") + "；配重" + {"rack": "在原架", "source": "在 A 台", "receiver": "在 B 台", "carried": "随身搬运"}[district.weight_location], "A 台负载：" + ("有" if district.source_loaded else "无") + "；B 台响应：" + ("有" if district.receiver_loaded else "无") + "；闸门：" + ("开" if district.gate_open else "关")]
	if investigation.facts.has("region_reservoir"):
		lines.append("水库：桥" + ("固定" if reservoir.bridge_latched else "随响应开关") + "；声路" + ("消音" if reservoir.silenced else "开放"))
		lines.append("分线目标：" + ("桥闸" if reservoir.service.receiver_target == "bridge" else "检修笼") + "；笼门撑杆：" + ("挂起" if reservoir.service.latched else "释放"))
	if investigation.facts.has("region_station"):
		lines.append("校准站：上台 %.1f 秒 / 下台 %.1f 秒；屏障闸%s" % [station.response_on, station.response_off, "开" if station.gate_open else "关"])
		lines.append("记录配置：" + str(station.OUTCOME_NAMES[station.disposition]))
	if not investigation.facts.has("region_reservoir") or not investigation.facts.has("region_station"):
		lines.append("未到访现场的设备信号尚未接入。")
	return "\n".join(lines)

func _record_monitor_snapshot() -> void:
	if activity_id != "monitor" or not monitor_installed:
		return
	_district_observed("monitor_snapshot", "据点监测快照：\n" + _monitor_reading())
	_show_message("当前维护信号已收进调查记录；再次采样会更新这页快照。")

func _build_outcome_controls(description: Label) -> void:
	if not pending_outcome.is_empty():
		description.text = station.OUTCOME_TEXT[pending_outcome] + "\n各地区已有处理保留；以后可以重访本终端重新配置。"
		_menu_button(activity_content, "确认方案：" + str(station.OUTCOME_NAMES[pending_outcome]), _confirm_outcome)
		_menu_button(activity_content, "返回比较其他方案", _preview_outcome.bind(""))
		return
	var next_step := "先与沈砚交谈并查看原始校准纸，再决定记录的用途。"
	if station.records_read and station.met_shen:
		next_step = "已与沈砚交谈，原始校准纸已收录。可以预览并确认方案，也可以继续调查。"
	elif station.records_read:
		next_step = "原始校准纸已收录；请先与沈砚交谈，再决定记录的用途。"
	elif station.met_shen:
		next_step = "已与沈砚交谈；请查看原始校准纸，再决定记录的用途。"
	description.text = "当前：" + str(station.OUTCOME_NAMES[station.disposition]) + "\n现场：道路" + {"natural": "保持原状", "stabilized": "已固定", "sealed": "已封闭"}[road.entrance_mode] + "；车间配重" + {"rack": "在原架", "source": "在 A 台", "receiver": "在 B 台", "carried": "随身搬运"}[district.weight_location] + "；水库桥" + ("固定" if reservoir.bridge_latched else "依赖回声") + "。\n" + next_step + "结论后可继续探索。"
	description.text += "\n\n" + aftermath.report_evidence()
	description.text += "\n\n原页与求助交接：" + _mainline_hint()
	for outcome: String in ["published", "research", "sealed"]:
		_menu_button(activity_content, str(station.OUTCOME_NAMES[outcome]), _preview_outcome.bind(outcome), station.records_read and station.met_shen)
	if station.disposition != "unresolved":
		_menu_button(activity_content, "查看当前现场交接单", _open_activity.bind("aftermath"))

func _preview_outcome(outcome: String) -> void:
	pending_outcome = outcome
	_refresh_activity()

func _confirm_outcome() -> void:
	if activity_id != "station_terminal" or pending_outcome.is_empty():
		return
	if selected_tool == "emitter" and pending_outcome != "research":
		selected_tool = "none"
		markers.preview_enabled = false
	if station.choose(pending_outcome):
		pending_outcome = ""
		_refresh_activity()

func _use_emitter() -> void:
	if station.disposition != "research":
		return
	if region == "reservoir":
		reservoir.send_echo("reservoir_west" if player.position.x < 4240 else "reservoir_east", true)
	elif region == "station":
		station.emit_pulse(true)
	else:
		_show_message("这里没有接收校准脉冲的设施。发射器可用于水库和校准站。")

func _meter_range() -> float:
	return 230.0 if spatial_meter_upgraded else 95.0

func _meter_reading(target: Vector2) -> Dictionary:
	if not player_has_spatial_meter:
		return {"error": "尚无测距器。可在设备棚找到零件，到据点组装。"}
	var reach: float = _meter_range()
	if player.position.distance_to(target) > reach:
		return {"error": "超出测距范围（%d 世界像素），请走近目标再点击测量。" % int(reach)}
	if region == "station" or region == "district":
		var site_reading: Dictionary = station.measurement(target, reach) if region == "station" else district.measurement(target, reach)
		if not site_reading.is_empty():
			site_reading.id = "site_measurement_" + region + "_" + site_reading.id
			return site_reading
		if region == "station":
			return {"error": "请走近校准源、接收台或屏障闸，再点击测量。"}
	if region == "reservoir":
		var water_reading: Dictionary = reservoir.measurement(target, reach)
		if water_reading.is_empty():
			return {"error": "请走近钟、收音台、桥闸或分线器，再点击测量。"}
		water_reading.id = "reservoir_measurement_" + water_reading.id
		return water_reading
	var mouth: Vector2 = road.MOUTHS["M"]
	if player.position.distance_to(mouth) > reach or target.distance_to(mouth) > 85.0:
		return {"error": "请走近监测点接缝，并点击接缝测量。" if target.distance_to(mouth) <= 85.0 else "这里没有测量目标。可点击道路接缝或车间承重台。"}
	var reading := ""
	match road.entrance_mode:
		"sealed": reading = "通路关闭"
		"stabilized": reading = "固定单回波，连接不再随手电变化"
		"natural":
			if road.phase_lock >= 0:
				reading = "单回波 / 相位被锚定"
				if investigation.facts.has("visited_O"):
					reading += " · 与隐藏旧院出口特征一致"
			else:
				reading = "双回波 / 短距" if player.flashlight_on else "单回波 / 长距"
				var target_exit := "B" if player.flashlight_on else "O"
				if investigation.facts.has("visited_" + target_exit):
					reading += " · 与" + str(road.EXIT_NAMES[target_exit]) + "出口特征一致"
	return {"id": "measurement_%s_%s" % [road.entrance_mode, player.flashlight_on], "reading": reading}

func _measure(target: Vector2) -> void:
	if not player_has_spatial_meter:
		return
	var result := _meter_reading(target)
	if result.has("error"):
		_show_message(result.error)
		return
	var text: String = ("水库测距读数：" if result.id.begins_with("reservoir_measurement_") else "测距器读数：") + result.reading + "。"
	var road_reading: bool = result.id.begins_with("measurement_")
	if road_reading:
		text = "监测点测距（测量时入口%s，手电%s）：%s。" % [{"natural": "保持原状", "stabilized": "已固定", "sealed": "已封闭"}[road.entrance_mode], "开启" if player.flashlight_on else "关闭", result.reading]
		investigation.add_fact(result.id, text)
	else:
		_district_observed(result.id, text)
	_show_message("测距器：" + result.reading)
	if road_reading:
		_save_progress()

func _sync_courtyard_access() -> void:
	world.set_courtyard_gate_open(investigation.facts.has(InvestigationLog.COURTYARD_GATE_FACT))
	if district.courtyard_access_open != world.courtyard_gate_open:
		district.courtyard_access_open = world.courtyard_gate_open
		district._sync_resident()

func _refresh_inventory() -> void:
	_sync_courtyard_access()
	var monitor_added: bool = monitor_installed and not world.monitor_installed
	world.monitor_installed = monitor_installed
	world.sync_props()
	if monitor_added:
		_separate_blocked_contents()
	world.queue_redraw()
	player.carrying_weight = district.weight_location == "carried"
	player.queue_redraw()
	inventory_label.text = "随身：手电 · 标记带"
	if prologue.active:
		inventory_label.text = "清点旧物" + (" · 凭条已收好" if prologue.receipt_taken else "")
	elif opening_enabled:
		inventory_label.text += "\n随货凭条：清退 04（" + ("已核同批拆改" if investigation.facts.has("shen_handover") else "尚待查问") + "）"
	if investigation.facts.has("shen_handover"):
		inventory_label.text += "\n署名附件：原件留存；求助" + ("已有回信" if investigation.facts.has("contact_reply") else "已转交，待回信" if investigation.facts.has("help_dispatched") else "副本待交周弥")
	if investigation.facts.has("help_courier"):
		inventory_label.text += "\n联络：" + ("回单已回送，待到场" if investigation.facts.has("meeting_notified") else "签名回单待回送" if investigation.facts.has("meeting_prepared") else "搬运登记待签认" if investigation.facts.has("clearance_register") else "回信已收，待核原簿" if investigation.facts.has("contact_reply") else "返程回件待领取")
	if verification.state.arrived:
		inventory_label.text = inventory_label.text.replace("回单已回送，待到场", "回单已回送，来人已到")
		inventory_label.text += "\n许澄：" + ("首次对照已记" if investigation.facts.has("perception_verified") else "现场核查中" if verification.active() else "已到东岸")
	if meter_parts_collected and not player_has_spatial_meter:
		inventory_label.text += "\n旧仪器零件：可在工作台组装"
	if player_has_spatial_meter:
		inventory_label.text += "\n测距器：" + ("远距" if spatial_meter_upgraded else "可用")
	if old_record_found:
		inventory_label.text += "\n前任纸本：" + ("已带回据点" if ending_returned else "已收好，可带回据点")
	if handling_component_location != "unissued":
		inventory_label.text += "\n处理组件：" + ("随身" if handling_component_location == "inventory" else "已安装")
	if reservoir.service.cache_taken and not spatial_meter_upgraded:
		inventory_label.text += "\n远距接收头：待加装"
	if district.hoist.module_taken and not monitor_installed:
		inventory_label.text += "\n载荷记录器：可安装监测台"
	if player.carrying_weight:
		inventory_label.text += "\n正在搬运车间铁配重（可带到两个承重台）"
	if station.disposition == "research":
		inventory_label.text += "\n校准发射器：可用（3 / 左键）"
	if station.disposition != "unresolved":
		inventory_label.text += "\n结论：" + str(station.OUTCOME_NAMES[station.disposition])
	_refresh_tools()

func _separate_blocked_contents() -> void:
	if is_instance_valid(verification) and verification.active():
		return
	if world.prop_blocks_position(player.position) or world.resident_blocks_position(player.position):
		player.position = world.separate_from_blocker(player.position)
		safe_position = player.position
		road.previous_position = player.position
	for id: int in markers.points:
		if world.prop_blocks_position(markers.points[id]) or world.resident_blocks_position(markers.points[id]):
			var occupied: Array[Vector2] = []
			for other: int in markers.points:
				if other != id:
					occupied.append(markers.points[other])
			markers.points[id] = world.separate_from_blocker(markers.points[id], occupied)
	markers.queue_redraw()

func _refresh_tools() -> void:
	flashlight_label.visible = not prologue.active
	marker_label.visible = not prologue.active
	player.beam_light.visible = not prologue.active
	for id: String in tool_buttons:
		var button: Button = tool_buttons[id]
		button.disabled = prologue.active or id == "meter" and not player_has_spatial_meter or id == "emitter" and station.disposition != "research"
		button.visible = not button.disabled
		button.set_pressed_no_signal(selected_tool == id)
		if id == "meter":
			button.tooltip_text = "2 远距" if spatial_meter_upgraded else "2 测距"
		hud.set_slot(id, button.visible, selected_tool == id)
	hud.set_slot("flashlight", not prologue.active, player.flashlight_on)
	hud.set_slot("marker", tool_buttons.marker.visible, selected_tool == "marker")
	hud.set_slot("weight", district.weight_location == "carried" and not prologue.active, false)
	var papers: int = 0
	for line: String in inventory_label.text.split("\n"):
		for prefix: String in PAPER_LINES:
			papers += int(line.begins_with(prefix))
	hud.set_slot("documents", papers > 0 and not prologue.active, false)
	hud.set_count("documents", str(papers) if papers > 0 else "")

func _select_tool(id: String) -> void:
	if get_tree().paused or player.movement_locked or prologue.active:
		return
	if id == "meter" and not player_has_spatial_meter:
		perception.scan(player.global_position)
		_show_message("尚无测距器，直接放出探测波。可在设备棚找到零件，到据点组装一台测距器。")
		return
	if id == "emitter" and station.disposition != "research":
		_show_message("便携发射器由校准站的现场研究方案提供。")
		return
	selected_tool = id
	markers.preview_enabled = id == "marker"
	markers.pending_placement = false
	_refresh_tools()
	_show_message({"marker": "已选标记：范围圈内放置；圆圈可用，叉号不可用。靠近旧标记 E 回收。", "meter": "已选%s测距器：范围 %d；圆圈可测，叉号不可测。左键取得读数。" % ["远距" if spatial_meter_upgraded else "", int(_meter_range())], "emitter": "已选校准发射器：左键发射，可用于水库与校准站。"}[id])

func _toggle_journal() -> void:
	if journal_panel.visible:
		_close_journal()
	elif not get_tree().paused and not player.movement_locked:
		markers.pending_placement = false
		_set_journal_section("all")
		journal_panel.show()
		_sync_focus()
		get_tree().paused = true
		journal_close.grab_focus()

func _toggle_help() -> void:
	if help_panel.visible:
		help_panel.hide()
		_sync_focus()
		get_tree().paused = help_return_to_pause
		if help_return_to_pause:
			resume_button.grab_focus()
		return
	if start_panel.visible or activity_panel.visible or dialogue.visible or journal_panel.visible or settings_panel.visible or map_panel.visible or player.movement_locked:
		return
	if restart_confirm.visible or quit_confirm.visible or get_tree().paused and not pause_panel.visible:
		return
	help_return_to_pause = pause_panel.visible
	markers.pending_placement = false
	help_panel.show()
	_sync_focus()
	get_tree().paused = true
	help_close.grab_focus()

func _toggle_map() -> void:
	if prologue.active:
		if not get_tree().paused:
			_show_message("还在清点间。读完林岚的口信，出发去山口后可查看当地地图。")
		return
	if map_panel.visible:
		map_panel.hide()
		get_tree().paused = map_return_to_pause
		_sync_focus()
		if map_return_to_pause:
			resume_button.grab_focus()
		return
	if start_panel.visible or activity_panel.visible or dialogue.visible or journal_panel.visible or settings_panel.visible or help_panel.visible or player.movement_locked or restart_confirm.visible or quit_confirm.visible:
		return
	map_return_to_pause = pause_panel.visible
	markers.pending_placement = false
	map_panel.show()
	field_map.queue_redraw()
	get_tree().paused = true
	_sync_focus()
	map_close.grab_focus()

func _open_settings() -> void:
	if not pause_panel.visible or restart_confirm.visible or quit_confirm.visible:
		return
	_refresh_preference_labels()
	if not preferences.error.is_empty() and preferences.error != "设置已保存。":
		preference_status.text = preferences.error
		preference_skip.show()
	settings_panel.show()
	_sync_focus()
	get_tree().paused = true
	settings_close.grab_focus()

func _close_settings() -> void:
	if not preferences.save():
		preference_status.text = preferences.error
		preference_skip.show()
		return
	_leave_settings()

func _leave_settings() -> void:
	settings_panel.hide()
	_sync_focus()
	get_tree().paused = true
	resume_button.grab_focus()

func _set_preference(value: Variant, key: String) -> void:
	if not preferences.update(key, value):
		return
	preferences.apply()
	_refresh_preference_labels()
	if key == "large_text":
		_refresh_reading_size()
	elif key == "fullscreen":
		preference_toggles.fullscreen.set_pressed_no_signal(value)
	var saved: bool = preferences.save()
	if settings_panel.visible:
		preference_status.text = preferences.error
		preference_skip.visible = not saved

func _refresh_preference_labels() -> void:
	for key: String in preference_labels:
		preference_labels[key].text = {"master": "总音量", "sfx": "效果音", "ambience": "环境声"}[key] + "   %d%%" % roundi(preferences.values[key] * 100.0)

func _refresh_reading_size() -> void:
	var scale: float = 1.25 if preferences.values.large_text else 1.0
	$UI/GameInterface.theme.default_font_size = roundi(18 * scale)
	for label: Label in $UI/GameInterface.find_children("*", "Label", true, false):
		if label.has_meta("reading_font_size"):
			label.add_theme_font_size_override("font_size", roundi(label.get_meta("reading_font_size") * scale))
	dialogue.apply_reading_size(preferences.values.large_text)

func _finish_local_investigation() -> void:
	if old_record_found and not ending_returned:
		ending_returned = true
		investigation.add_fact("local_conclusion", "已将水塔旧图与沈砚纸本带回前院，检修对照留副本于交接板，原件随身；可找林岚核图，或带对照去水库核查缺页。局部调查完成，入口保持玩家实际安排。" if opening_enabled else "已将前任记录带回据点。局部调查完成，可以继续探索或选择如何处理入口。")

func _snapshot() -> Dictionary:
	if not prologue.active and not road.travelling and world.walkable_position(player.position):
		safe_position = player.position
	var placed: Array = []
	for id: int in markers.points:
		var point: Vector2 = markers.points[id]
		placed.append({"id": id, "x": point.x, "y": point.y})
	var data := {"player": {"x": safe_position.x, "y": safe_position.y, "flashlight": player.flashlight_on}, "entrance_mode": road.entrance_mode, "phase_lock": road.phase_lock, "old_record_found": old_record_found, "meter_parts_collected": meter_parts_collected, "player_has_spatial_meter": player_has_spatial_meter, "handling_component_location": handling_component_location, "ending_returned": ending_returned, "selected_tool": selected_tool, "current_exit": road.current_exit, "markers": placed, "investigation": investigation.to_data(), "district": district.to_data(), "region": region, "reservoir": reservoir.to_data(), "station": station.to_data(), "spatial_meter_upgraded": spatial_meter_upgraded, "monitor_installed": monitor_installed}
	if opening_enabled:
		data.opening = prologue.to_data()
		var local_point: Vector2 = prologue.to_local(player.global_position) if prologue.active and not verification.active() else Prologue.START_POSITION
		local_point /= Prologue.ROOM_SCALE
		data.opening.player = {"x": local_point.x, "y": local_point.y}
	data.verification = verification.to_data()
	data.party = party.to_data()
	data.mysteries = mysteries.to_data()
	if chapter.started():
		data.chapter_one = chapter.to_data()
	return data

func _save_progress() -> bool:
	if not session_ready:
		return true
	var success: bool = store.write_progress(_snapshot())
	save_label.text = "进度已自动保存" if success else store.error
	hud.saved(success, store.error)
	return success

func _apply_state(data: Dictionary) -> void:
	# Format-3 saves have no party or mysteries: they start with the default investigator and placeholder cards.
	party.from_data(data.get("party", {}))
	if data.has("mysteries"):
		mysteries.from_data(data.mysteries)
		# Format-4 saves before the redesign only had road_loop/cold_shadow: rebuild the current cards.
		if mysteries.card("road").is_empty():
			_reset_mysteries()
	else:
		_reset_mysteries()
	markers.capacity = party.lead().loadout.beacon_capacity()
	investigation.from_data(data.investigation)
	world.set_courtyard_gate_open(investigation.facts.has(InvestigationLog.COURTYARD_GATE_FACT))
	district.courtyard_access_open = world.courtyard_gate_open
	old_record_found = data.old_record_found
	meter_parts_collected = data.meter_parts_collected
	player_has_spatial_meter = data.player_has_spatial_meter
	spatial_meter_upgraded = data.get("spatial_meter_upgraded", false)
	monitor_installed = data.get("monitor_installed", false)
	world.monitor_installed = monitor_installed
	world.sync_props()
	handling_component_location = data.handling_component_location
	ending_returned = data.ending_returned
	selected_tool = data.selected_tool
	district.from_data(data.get("district", district.DEFAULTS))
	reservoir.from_data(data.get("reservoir", reservoir.DEFAULTS))
	station.from_data(data.get("station", station.DEFAULTS))
	chapter.from_data(data.get("chapter_one", ChapterOne.DEFAULTS))
	region = data.get("region", "district")
	road.set_mode(data.entrance_mode)
	road.phase_lock = int(data.get("phase_lock", -1))
	road.current_exit = data.current_exit
	player.position = Vector2(data.player.x, data.player.y)
	player.position = world.separate_from_blocker(player.position)
	if not world.walkable_position(player.position):
		player.position = {"district": road.MOUTHS[data.current_exit] + road.LANDING_OFFSET, "reservoir": reservoir.ORIGIN + reservoir.SPAWN, "station": station.ORIGIN + station.SPAWN}[region]
	safe_position = player.position
	road.previous_position = player.position
	road.travelling = false
	road.waiting_for_release = false
	player.movement_locked = false
	player.flashlight_on = data.player.flashlight
	player.queue_redraw()
	road.queue_redraw()
	markers.points.clear()
	for marker: Dictionary in data.markers:
		var point := Vector2(marker.x, marker.y)
		if not world.walkable_position(point):
			var occupied: Array[Vector2] = []
			for other: Dictionary in data.markers:
				if int(other.id) != int(marker.id):
					occupied.append(markers.points.get(int(other.id), Vector2(other.x, other.y)))
			point = world.separate_from_blocker(point, occupied)
		markers.points[int(marker.id)] = point
	markers.preview_enabled = selected_tool == "marker"
	markers.pending_placement = false
	markers.queue_redraw()
	world.parts_taken = meter_parts_collected
	world.queue_redraw()
	opening_enabled = data.has("opening")
	world.apply_rift_state(investigation.facts.has("rift_suppressed"), investigation.facts.has("copper_shard"))
	if district.watch_returned:
		district.courtyard_access_open = true
		district._sync_resident()
	_sync_mysteries()
	if opening_enabled:
		prologue.from_data(data.opening)
	prologue.set_active(opening_enabled and not prologue.departed)
	if prologue.active:
		var point := Vector2(data.opening.player.x, data.opening.player.y) * Prologue.ROOM_SCALE
		player.position = prologue.position + (point if prologue.walkable(point) else Prologue.START_POSITION)
		road.previous_position = player.position
		markers.preview_enabled = false
	verification.from_data(data.get("verification", FirstVerification.DEFAULTS))
	_set_camera_region()
	_update_flashlight(player.flashlight_on)
	_update_markers(3 - markers.points.size())
	_refresh_inventory()
	lead_primed = false
	if data.get("verification", {}).get("phase", "") in ["contact", "touching"]:
		_show_message("上次接触对照中断，纸盘已先分离，尚未记为完成。可向许澄重新确认步骤。")

func _quit_game() -> void:
	verification.make_safe()
	if session_ready:
		preferences.save()
	if _save_progress():
		get_tree().quit()
	else:
		markers.pending_placement = false
		get_tree().paused = true
		quit_confirm.dialog_text = store.error + "
仍然退出将丢失尚未保存的进度。"
		quit_confirm.popup_centered(Vector2i(600, 180))
		quit_confirm.get_cancel_button().grab_focus()

func _cancel_failed_quit() -> void:
	get_tree().paused = pause_panel.visible or start_panel.visible or journal_panel.visible or activity_panel.visible or dialogue.visible or help_panel.visible or settings_panel.visible or map_panel.visible
	_sync_focus()
	if dialogue.visible:
		dialogue.next_button.grab_focus()

func _exit_tree() -> void:
	if is_instance_valid(road):
		road.cue.stop()
	if is_instance_valid(reservoir):
		reservoir.cue.stop()
	# 场景的播放器退出后，留出音频后端释放播放引用的时间。
	OS.delay_msec(100)

func _begin_opening() -> void:
	if not include_prologue:
		return
	opening_enabled = true
	lead_primed = false
	prologue.set_active(true)
	player.position = prologue.position + Prologue.START_POSITION
	road.previous_position = player.position
	markers.preview_enabled = false
	_refresh_inventory()
	_set_camera_region()
	opening_intro = true
	get_tree().paused = true
	player.velocity = Vector2.ZERO
	for hud: Control in hud_panels:
		hud.hide()
	var lines: Array[Dictionary] = [
		{"text": "替人清点旧物，本来只是份临时的活。把这箱东西点清，就能收工。", "narration": false},
		{"text": "这箱旧物潮得反常。清点清单压在台灯底下，最先要处理的是那件还在往下淌黑水的刻纹旧铜盘。", "narration": false},
		{"text": "“有空来山口帮我看看路。我在停工车间南墙外。”", "narration": false, "speaker": "林岚 · 墙上口信（节录）"},
		{"text": "忙完再去找她。先把铜盘和粘在上面的湿纸理清楚——那纸贴在盘上，像长在盘里。", "narration": false}
	]
	var choices: Array[Dictionary] = []
	dialogue.open_conversation("我 · 自语", -1, lines, choices, preferences.values.large_text)
	_sync_focus()
	dialogue.next_button.grab_focus()
	location_label.text = "所在：旧物清点间 · 临时清点"
	if not preferences.values.reduced_motion:
		opening_fade = GameUI.overlay($UI/GameInterface)
		opening_fade.color = Color.BLACK
		opening_fade.show()
		opening_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		opening_fade_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		opening_fade_tween.tween_property(opening_fade, "color:a", 0.0, 0.65)
		opening_fade_tween.tween_callback(opening_fade.hide)

func _depart_opening() -> void:
	if not prologue.active or not prologue.departed:
		return
	prologue.set_active(false)
	player.position = Vector2(480, 1050)
	player.velocity = Vector2.ZERO
	safe_position = player.position
	road.previous_position = player.position
	markers.preview_enabled = selected_tool == "marker"
	_refresh_inventory()
	_set_camera_region()
