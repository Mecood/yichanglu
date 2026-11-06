extends Node2D

const SaveStore := preload("res://scripts/save_store.gd")
const GameUI := preload("res://scripts/game_ui.gd")
const Preferences := preload("res://scripts/preferences.gd")

const InvestigationLog := preload("res://scripts/investigation_log.gd")

@export var save_path: String = "user://investigation.json"
var force_new_game: bool = false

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
var restart_confirm: ConfirmationDialog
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
var document_fact_id: String = ""
var document_title: String = ""
var start_panel: ColorRect
var start_description: Label
var continue_button: Button
var new_game_button: Button
var boot_result: Dictionary = {}
var quit_confirm: ConfirmationDialog

func _ready() -> void:
	if OS.has_feature("qa_profile") and save_path == "user://investigation.json":
		save_path = "user://tests/release_playtest_v09.json"
	var version: String = ProjectSettings.get_setting("application/config/version", "dev")
	get_window().title = "异域调查录 v" + version + (" · QA" if OS.has_feature("qa_profile") else "")
	store = SaveStore.new(save_path)
	preferences = Preferences.new(save_path.get_basename() + ".prefs.cfg")
	preferences.apply()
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
		session_ready = true
		_save_progress()
	else:
		boot_result = store.load_progress()
		if boot_result.status == "missing":
			session_ready = true
			_save_progress()
		else:
			_open_start_menu()

func _process(delta: float) -> void:
	_frame_player()
	var interaction := _interaction_target()
	interaction_focus.set_target(interaction)
	if get_tree().paused:
		return
	if road.travelling:
		return
	_observe_seam()
	location_label.text = "所在：" + world.location_name(player.position)
	message_remaining = maxf(0.0, message_remaining - delta)
	if message_remaining > 0.0:
		return
	if not interaction.is_empty():
		hint.text = "E  " + interaction.label
		return
	var mouth: String = road.nearby_mouth(player.position)
	if not mouth.is_empty():
		hint.text = "入口已封闭。可在控制箱拆除围挡；普通山路仍可通行。" if mouth == "M" and road.entrance_mode == "sealed" else "沿箭头向前跨过接缝；留意随身设备与路面线形。"
	else:
		hint.text = _exploration_hint()

func _exploration_hint() -> String:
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
			return "已有回声水库路线。据点南侧出发牌可前往，也可继续实验道路和车间。"
		return "东侧山路通往监测点；西北停工车间可调查，据点南侧出发牌可前往其他地区。"
	if region == "reservoir":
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

func _input(event: InputEvent) -> void:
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
		if target.kind == "marker":
			markers.recover_nearby()
			get_viewport().set_input_as_handled()
			return
		if target.kind == "activity":
			_open_activity(target.id)
			get_viewport().set_input_as_handled()
			return
		var sign_index: int = target.id
		if sign_index >= 0:
			hint.text = world.SIGN_TEXT[sign_index]
			if sign_index == 2:
				old_record_found = true
			investigation.add_fact("document_%d" % sign_index, str(world.SIGN_TEXT[sign_index]))
			message_remaining = 8.0
			_save_progress()
			if sign_index in [1, 2]:
				_open_document("document_%d" % sign_index, "旧试验纸" if sign_index == 1 else "前任调查记录")
			get_viewport().set_input_as_handled()

	elif not get_tree().paused and not player.movement_locked:
		if event.is_action_pressed("select_marker") and not event.is_echo():
			_select_tool("marker")
		elif event.is_action_pressed("select_meter") and not event.is_echo():
			_select_tool("meter")
		elif event.is_action_pressed("select_emitter") and not event.is_echo():
			_select_tool("emitter")
		elif event.is_action_pressed("cancel_tool"):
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
	for panel: Control in [map_panel, settings_panel, help_panel, start_panel, activity_panel, journal_panel, pause_panel]:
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
	hint.text = "道路的轮廓正在变化……"
	message_remaining = 0.0
	_refresh_passage_display()

func _refresh_passage_display() -> void:
	var entry: String = "返回口" if road.source_exit != "M" else ("稳定" if road.mode_at_entry == "stabilized" else "自然")
	transition_condition.text = "从%s跨入 · 入线时手电%s\n入口状态：%s" % [road.EXIT_NAMES[road.source_exit], "开启" if road.light_at_entry else "关闭", entry]
	transition_progress.value = 100.0 * road.elapsed / road.travel_seconds

func _on_passage_progress(opacity: float) -> void:
	transition_overlay.color = Color(0.025, 0.05, 0.045, opacity)
	transition_overlay.visible = opacity > 0.001
	transition_content.modulate.a = opacity
	transition_progress.value = 100.0 * road.elapsed / road.travel_seconds

func _on_arrived(exit_id: String) -> void:
	investigation.record_passage(road.source_exit, road.light_at_entry, exit_id, road.mode_at_entry)
	safe_position = player.position
	if exit_id == "B":
		_finish_local_investigation()
	investigation.add_fact("visited_" + exit_id, "已亲自抵达" + str(road.EXIT_NAMES[exit_id]) + "。")
	var exit_name: String = road.EXIT_NAMES[exit_id]
	location_label.text = "所在：" + exit_name
	hint.text = "已到达%s。入口已封闭，可在控制箱拆除围挡或走普通山路离开。" % exit_name if exit_id == "M" and road.entrance_mode == "sealed" else "已到达%s。松开方向键，再沿箭头跨过接缝。" % exit_name
	message_remaining = 5.0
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
	_save_progress()

func _show_message(message: String) -> void:
	hint.text = message
	message_remaining = 4.0

func _build_journal(ui: Control) -> void:
	journal_panel = ColorRect.new()
	ui.add_child(journal_panel)
	journal_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	journal_panel.color = Color(0.04, 0.07, 0.06, 0.94)
	journal_panel.hide()
	var panel := PanelContainer.new()
	journal_panel.add_child(panel)
	panel.anchor_left = 0.12
	panel.anchor_right = 0.88
	panel.anchor_top = 0.06
	panel.anchor_bottom = 0.94
	var margin := MarginContainer.new()
	panel.add_child(margin)
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 16)
	margin.add_child(content)
	content.add_child(_label("调查记录", 28))
	var description := _label("仅记录本轮亲历的事实。可按分类翻阅；阅读时现场暂停，鼠标滚轮翻页。", 16)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(description)
	var filters := HBoxContainer.new()
	content.add_child(filters)
	journal_filters.clear()
	for section: String in ["all", "facts", "experiments", "passages"]:
		var button := Button.new()
		button.text = {"all": "全部记录", "facts": "现场事实", "experiments": "实验对照", "passages": "道路通行"}[section]
		button.toggle_mode = true
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 44
		button.pressed.connect(_set_journal_section.bind(section))
		journal_filters[section] = button
		filters.add_child(button)
	journal_text = RichTextLabel.new()
	journal_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	journal_text.selection_enabled = true
	journal_text.add_theme_constant_override("line_separation", 3)
	content.add_child(journal_text)
	journal_close = Button.new()
	journal_close.text = "返回现场（Tab / Esc）"
	journal_close.custom_minimum_size.y = 44
	journal_close.pressed.connect(_close_journal)
	content.add_child(journal_close)

func _set_journal_section(section: String) -> void:
	journal_text.text = investigation.render(section)
	journal_text.scroll_to_line(0)
	for id: String in journal_filters:
		journal_filters[id].set_pressed_no_signal(id == section)

func _close_journal() -> void:
	markers.pending_placement = false
	journal_panel.hide()
	journal_close.release_focus()
	get_tree().paused = false
	_sync_focus()

func _build_restart_dialog(ui: Control) -> void:
	restart_confirm = ConfirmationDialog.new()
	ui.add_child(restart_confirm)
	restart_confirm.title = "重开本轮"
	restart_confirm.dialog_text = "重开会覆盖当前存档，清除工具、处理结果和调查记录，并回到据点。"
	restart_confirm.ok_button_text = "确认重开"
	restart_confirm.cancel_button_text = "继续当前调查"
	restart_confirm.theme = ui.theme
	restart_confirm.exclusive = true
	restart_confirm.confirmed.connect(_restart_round)
	restart_confirm.canceled.connect(_focus_after_cancel)

func _request_restart() -> void:
	if not pause_panel.visible and not start_panel.visible:
		return
	restart_confirm.popup_centered(Vector2i(600, 180))
	restart_confirm.get_cancel_button().grab_focus()

func _restart_round() -> void:
	var tree := get_tree()
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(action)
	var next_game: Node = load("res://scenes/main.tscn").instantiate()
	next_game.save_path = save_path
	next_game.force_new_game = true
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
	quit_confirm = ConfirmationDialog.new()
	ui.add_child(quit_confirm)
	quit_confirm.exclusive = true
	quit_confirm.canceled.connect(_cancel_failed_quit)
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
	if id == "archive_endpoint":
		_district_observed(id, world.ARCHIVE_REPORT)
		_open_document(id, "旧接收箱 · 留存报告")
		return
	if id == "monitor" and not monitor_installed:
		return
	if id == "aftermath" and station.disposition == "unresolved":
		return
	if id in ["reservoir_return", "station_return"]:
		_travel_region("district")
		return
	if id.begins_with("station_") and id != "station_terminal":
		station.interact(id)
		if id == "station_record":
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
			_open_document(id, "停工事故档案")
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
		_district_observed("briefing", "已接手山口调查据点。沈砚数周未归，后续报告也未送到。新出现的道路、停工车间和居民见闻是三个独立的调查入口。")
	activity_id = id
	markers.pending_placement = false
	get_tree().paused = true
	activity_panel.show()
	_refresh_activity()

func _open_document(fact_id: String, title: String) -> void:
	document_fact_id = fact_id
	document_title = title
	_open_activity("document")

func _refresh_activity() -> void:
	for child in activity_content.get_children():
		activity_content.remove_child(child)
		child.queue_free()
	activity_content.add_child(_label(_activity_name(activity_id), 28))
	var description := _label("", 18)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	activity_content.add_child(description)
	if activity_id == "document":
		description.text = str(investigation.facts[document_fact_id]) + "\n\n已收进调查记录，离开后可按 Tab 重读。阅读时现场暂停。"
	elif activity_id == "briefing":
		description.text = "山口临时调查据点 / 接手时的交接单\n\n前任调查员沈砚数周未归，后续报告也没有送到。\n监测点出现了地图上没有的道路，西北车间仍在停工，林岚留在附近看护设备。\n\n你可以先走山路、去车间，或听听居民的说法。把亲眼见到的事实记下来，一次改变一个条件。没有仪器也能开始调查。\n\nWASD 移动，E 交互，F 手电。Tab 查记录，M 看地区图，H 看手册。"
		if station.met_shen:
			description.text = "当前进展：已亲自找到沈砚。他主动留守校准站核对原始刻度。\n当前方案：" + str(station.OUTCOME_NAMES[station.disposition]) + "\n\n" + aftermath.report_evidence()
			description.text += "\n\n" + ("可回校准站终端预览或调整记录配置；各地区已有处理保留。" if station.records_read else "可在校准站查看原始校准纸，再到终端比较方案。") + "也可以继续实验、检修和使用据点工具。"
		elif station.records_read or investigation.facts.has("archive_endpoint"):
			description.text += "\n\n当前进展：尚未当面找到沈砚。\n" + aftermath.report_evidence()
	elif activity_id == "station_terminal":
		_build_outcome_controls(description)
	elif activity_id == "shen":
		description.text = station.shen_text(investigation.facts.has("archive_endpoint")) + "\n\n" + aftermath.report_evidence() + "\n\n" + aftermath.resident_response("shen")
	elif activity_id == "keeper":
		description.text = reservoir.keeper_text() + "\n\n" + aftermath.resident_response("keeper")
	elif activity_id == "expedition":
		description.text = "根据已取得的路线自主前往另一地区，可随时从当地码头返回。\n正在传播的回声与临时开门计时不存档；跨区时结束这些瞬态。"
		_menu_button(activity_content, "前往回声水库" + ("（已取得路线）" if _knows_reservoir() else "（需前任记录或工厂档案之一）"), _travel_region.bind("reservoir"), _knows_reservoir())
		_menu_button(activity_content, "前往山顶校准站" + ("（已取得路线）" if reservoir.archive_found else "（需水库原始记录）"), _travel_region.bind("station"), reservoir.archive_found)
	elif activity_id == "resident":
		description.text = district.resident_text() + "\n\n" + aftermath.resident_response("resident")
		_menu_button(activity_content, "询问车间停工的原因", _resident_action.bind("factory"))
		_menu_button(activity_content, "出示亲历的通行记录" + ("（已交流）" if district.shared_evidence else ""), _resident_action.bind("share"), investigation.total_passages > 0 and not district.shared_evidence)
	elif activity_id == "workbench":
		description.text = "测距器可提前读取空间特征，不决定道路是否通行。
带回前任记录后，可免费领取一套可拆装的入口处理组件。"
		_menu_button(activity_content, "组装测距器" + ("（已制作）" if player_has_spatial_meter else "（需要设备棚零件）"), _activity_action.bind("craft"), meter_parts_collected and not player_has_spatial_meter)
		var receiver_status := "已加装" if spatial_meter_upgraded else ("接收头在水库检修笼" if not reservoir.service.cache_taken else ("先组装测距器" if not player_has_spatial_meter else "接收头已备齐"))
		_menu_button(activity_content, "加装远距接收头（" + receiver_status + "）", _activity_action.bind("upgrade_meter"), player_has_spatial_meter and reservoir.service.cache_taken and not spatial_meter_upgraded)
		_menu_button(activity_content, "安装现场监测台" + ("（已安装）" if monitor_installed else "（需工厂载荷记录器）"), _activity_action.bind("install_monitor"), district.hoist.module_taken and not monitor_installed)
		var component_status: String = {"unissued": "可领取" if old_record_found else "先取得前任记录", "inventory": "已携带", "installed": "已安装在监测点"}[handling_component_location]
		_menu_button(activity_content, "领取处理组件（" + component_status + "）", _activity_action.bind("component"), old_record_found and handling_component_location == "unissued")
	elif activity_id == "monitor":
		description.text = "现场监测台 / 当前维护信号\n\n" + _monitor_reading() + "\n\n只显示已到访现场的信号，不识别未亲历的道路出口。阅读时现场暂停。"
		_menu_button(activity_content, "将当前快照收进调查记录", _record_monitor_snapshot)
	elif activity_id == "aftermath":
		description.text = aftermath.summary()
	else:
		description.text = "稳定：始终通往旧建筑，失去开灯回据点的捷径。
封闭：停止入口通行，普通山路保留；两者均可拆除。
当前：" + {"natural": "保持原状", "stabilized": "已稳定", "sealed": "已封闭"}[road.entrance_mode]
		var available: bool = handling_component_location == "inventory" and road.entrance_mode == "natural"
		_menu_button(activity_content, "安装稳定锚架", _activity_action.bind("stable"), available)
		_menu_button(activity_content, "安装封闭围挡", _activity_action.bind("seal"), available)
		_menu_button(activity_content, "拆除装置，恢复原规则并返还组件", _activity_action.bind("remove"), handling_component_location == "installed")
		if handling_component_location == "unissued":
			activity_content.add_child(_label("先将旧建筑记录带回据点，即可领取组件。", 16))
	if activity_id in ["resident", "keeper", "shen"] and station.disposition == "published":
		for destination: String in ["district", "reservoir", "station"]:
			if destination != region:
				_menu_button(activity_content, "协作便车：" + {"district": "山口据点", "reservoir": "回声水库", "station": "山顶校准站"}[destination], _travel_region.bind(destination))
	var close := _menu_button(activity_content, "返回现场（Esc）", _close_activity)
	if activity_id in ["aftermath", "document", "briefing"]:
		activity_content.move_child(close, 1)
	_sync_focus()
	close.grab_focus()

func _interaction_target() -> Dictionary:
	if get_tree().paused or player.movement_locked or road.travelling or road.waiting_for_release:
		return {}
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
	return {}

func _activity_bounds(id: String) -> Rect2:
	for area: Node2D in [world, district, reservoir, reservoir.service, station]:
		if area.props.has(id):
			var prop: StaticBody2D = area.props[id]
			return Rect2(prop.to_global(prop.bounds.position), prop.bounds.size)
	if id == "factory_winch":
		var prop: StaticBody2D = district.hoist.winch
		return Rect2(prop.to_global(prop.bounds.position), prop.bounds.size)
	if id == "factory_recorder":
		return Rect2(district.hoist.cargo_position() - Vector2(24, 18), Vector2(48, 36))
	if id in ["resident", "keeper", "shen"]:
		var body: StaticBody2D = {"resident": district.resident_body, "keeper": reservoir.resident_body, "shen": station.resident_body}[id]
		return Rect2(body.global_position - Vector2(22, 44), Vector2(44, 57))
	if id == "aftermath":
		var prop: StaticBody2D = aftermath.props[region]
		return Rect2(prop.to_global(prop.bounds.position), prop.bounds.size)
	return Rect2(district.POINTS[id] - Vector2(35, 35), Vector2(70, 70))

func _nearby_activity() -> String:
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
	return old_record_found or district.archive_found

func _set_camera_region() -> void:
	var camera: Camera2D = player.get_node("Camera2D")
	camera.limit_left = {"district": 0, "reservoir": 3000, "station": 6000}[region]
	camera.limit_right = camera.limit_left + 2600
	_frame_player()
	camera.reset_smoothing()

func _frame_player() -> void:
	var size := get_viewport_rect().size
	var top: float = 0.0
	var bottom: float = size.y
	for panel: Control in hud_panels:
		var rect := panel.get_global_rect()
		if rect.position.y < size.y * 0.5:
			top = maxf(top, rect.end.y)
		else:
			bottom = minf(bottom, rect.position.y)
	# 为人物及其 95 像素内的工具目标留出 HUD 之外的操作空间。
	var camera: Camera2D = player.get_node("Camera2D")
	var local := player.position - Vector2(camera.limit_left, 0)
	var upper := top + 144.0
	var lower := size.y - bottom + 144.0
	camera.offset = Vector2(minf(0, local.x - 48.0) + maxf(0, local.x - 2552.0), minf(0, local.y - upper) + maxf(0, local.y - (1800.0 - lower)))

func _travel_region(destination: String) -> void:
	if destination not in ["district", "reservoir", "station"] or destination == region or road.travelling:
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
	_save_progress()

func _district_changed(message: String) -> void:
	_refresh_inventory()
	_save_progress()
	_show_message(message)
	$World/Soundscape.feedback()

func _resident_action(action: String) -> void:
	if activity_id != "resident" or not activity_panel.visible:
		return
	if action == "share" and investigation.total_passages > 0 and not district.shared_evidence:
		district.share_evidence()
		_refresh_activity()
	elif action == "factory":
		_district_observed("lan_factory", "林岚说：车间的闸门和 B 台相连。先站上台试试，不必搬东西。开关控制车间灯，手电只照亮你面前。东侧检修口一直能走。")
		for child in activity_content.get_children():
			if child is Label and child != activity_content.get_child(0):
				child.text = "林岚：闸门连着 B 台。先站上台试试；开关管车间灯，手电只照你面前。\n沈砚停工后还来过。他没把资料带走，档案在东间。绕东侧检修口也能进去。"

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
	activity_panel.hide()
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
		var water_reading: String = reservoir.measurement(target, reach)
		if water_reading.is_empty():
			return {"error": "请走近钟、收音台或桥闸，再点击测量。"}
		return {"id": "reservoir_measurement", "reading": water_reading}
	var mouth: Vector2 = road.MOUTHS["M"]
	if player.position.distance_to(mouth) > reach or target.distance_to(mouth) > 85.0:
		return {"error": "请走近监测点接缝，并点击接缝测量。" if target.distance_to(mouth) <= 85.0 else "这里没有测量目标。可点击道路接缝或车间承重台。"}
	var reading := ""
	match road.entrance_mode:
		"sealed": reading = "通路关闭"
		"stabilized": reading = "固定单回波，连接不再随手电变化"
		"natural":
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
	var text: String = ("水库测距读数：" if result.id == "reservoir_measurement" else "测距器读数：") + result.reading + "。"
	var road_reading: bool = result.id.begins_with("measurement_")
	if road_reading:
		investigation.add_fact(result.id, text)
	else:
		_district_observed(result.id, text)
	_show_message("测距器：" + result.reading)
	if road_reading:
		_save_progress()

func _refresh_inventory() -> void:
	var monitor_added: bool = monitor_installed and not world.monitor_installed
	world.monitor_installed = monitor_installed
	world.sync_props()
	if monitor_added:
		_separate_blocked_contents()
	world.queue_redraw()
	player.carrying_weight = district.weight_location == "carried"
	player.queue_redraw()
	inventory_label.text = "零件：%s  ·  测距器：%s\n处理组件：%s" % ["有" if meter_parts_collected and not player_has_spatial_meter else "无", ("远距" if spatial_meter_upgraded else "可用") if player_has_spatial_meter else "未制作", {"unissued": "未领取", "inventory": "随身", "installed": "已安装"}[handling_component_location]]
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
	for id: String in tool_buttons:
		var button: Button = tool_buttons[id]
		button.disabled = id == "meter" and not player_has_spatial_meter or id == "emitter" and station.disposition != "research"
		button.set_pressed_no_signal(selected_tool == id)
		if id == "meter":
			button.text = "2 远距" if spatial_meter_upgraded else "2 测距"

func _select_tool(id: String) -> void:
	if get_tree().paused or player.movement_locked:
		return
	if id == "meter" and not player_has_spatial_meter:
		_show_message("尚无测距器。可在设备棚找到零件，到据点组装。")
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
	if start_panel.visible or activity_panel.visible or journal_panel.visible or settings_panel.visible or map_panel.visible or player.movement_locked:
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
	if map_panel.visible:
		map_panel.hide()
		get_tree().paused = map_return_to_pause
		_sync_focus()
		if map_return_to_pause:
			resume_button.grab_focus()
		return
	if start_panel.visible or activity_panel.visible or journal_panel.visible or settings_panel.visible or help_panel.visible or player.movement_locked or restart_confirm.visible or quit_confirm.visible:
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
	else:
		return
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

func _finish_local_investigation() -> void:
	if old_record_found and not ending_returned:
		ending_returned = true
		investigation.add_fact("local_conclusion", "已将前任记录带回据点。局部调查完成，可以继续探索或选择如何处理入口。")

func _snapshot() -> Dictionary:
	if not road.travelling and world.walkable_position(player.position):
		safe_position = player.position
	var placed: Array = []
	for id: int in markers.points:
		var point: Vector2 = markers.points[id]
		placed.append({"id": id, "x": point.x, "y": point.y})
	return {"player": {"x": safe_position.x, "y": safe_position.y, "flashlight": player.flashlight_on}, "entrance_mode": road.entrance_mode, "old_record_found": old_record_found, "meter_parts_collected": meter_parts_collected, "player_has_spatial_meter": player_has_spatial_meter, "handling_component_location": handling_component_location, "ending_returned": ending_returned, "selected_tool": selected_tool, "current_exit": road.current_exit, "markers": placed, "investigation": investigation.to_data(), "district": district.to_data(), "region": region, "reservoir": reservoir.to_data(), "station": station.to_data(), "spatial_meter_upgraded": spatial_meter_upgraded, "monitor_installed": monitor_installed}

func _save_progress() -> bool:
	if not session_ready:
		return true
	var success: bool = store.write_progress(_snapshot())
	save_label.text = "进度已自动保存" if success else store.error
	return success

func _apply_state(data: Dictionary) -> void:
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
	region = data.get("region", "district")
	road.set_mode(data.entrance_mode)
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
		if world.tree_blocks_position(point) or world.prop_blocks_position(point) or world.resident_blocks_position(point):
			var occupied: Array[Vector2] = []
			for other: Dictionary in data.markers:
				if int(other.id) != int(marker.id):
					occupied.append(markers.points.get(int(other.id), Vector2(other.x, other.y)))
			point = world.separate_from_blocker(point, occupied)
		markers.points[int(marker.id)] = point
	markers.preview_enabled = selected_tool == "marker"
	markers.pending_placement = false
	markers.queue_redraw()
	investigation.from_data(data.investigation)
	world.parts_taken = meter_parts_collected
	world.queue_redraw()
	_set_camera_region()
	_update_flashlight(player.flashlight_on)
	_update_markers(3 - markers.points.size())
	_refresh_inventory()

func _quit_game() -> void:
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
	get_tree().paused = pause_panel.visible or start_panel.visible or journal_panel.visible or activity_panel.visible or help_panel.visible or settings_panel.visible or map_panel.visible
	_sync_focus()

func _exit_tree() -> void:
	if is_instance_valid(road):
		road.cue.stop()
	if is_instance_valid(reservoir):
		reservoir.cue.stop()
	# 场景的播放器退出后，留出音频后端释放播放引用的时间。
	OS.delay_msec(100)
