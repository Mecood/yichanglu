extends RefCounted

const Art := preload("res://scripts/art.gd")

const PAPER := Color("dfd7bf")
const INK := Color("304039")
const LIGHT_INK := Color("efe4c8")

static func box(color: Color, border: Color, radius: int = 5) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 9
	style.content_margin_bottom = 9
	return style

static func theme(reading_scale: float = 1.0) -> Theme:
	var result := Theme.new()
	result.default_font = Art.font()
	result.default_font_size = roundi(18 * reading_scale)
	result.set_color("font_color", "Label", INK)
	result.set_color("default_color", "RichTextLabel", INK)
	result.set_color("selection_color", "RichTextLabel", Color("b6b89b"))
	result.set_stylebox("panel", "PanelContainer", box(PAPER, Color("999a7f")))
	result.set_stylebox("panel", "AcceptDialog", box(PAPER, Color("999a7f")))
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var color: Color = {"normal": Color("c7c9ae"), "hover": Color("e7d9ae"), "pressed": Color("b7c1a8"), "disabled": Color("d6d3bd")}[state]
		result.set_stylebox(state, "Button", box(color, Color("8c967d")))
		result.set_color("font_" + ("color" if state == "normal" else state + "_color"), "Button", Color("858b79") if state == "disabled" else INK)
	var focus := box(Color(0, 0, 0, 0), Color("a1653f"))
	focus.set_border_width_all(2)
	result.set_stylebox("focus", "Button", focus)
	result.set_color("font_focus_color", "Button", INK)
	result.set_color("font_hover_pressed_color", "Button", INK)
	return result

static func overlay(ui: Control) -> ColorRect:
	var shade := ColorRect.new()
	ui.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.04, 0.08, 0.065, 0.87)
	shade.hide()
	return shade

static func panel_content(ui: Control) -> VBoxContainer:
	var shade := overlay(ui)
	var paper := PanelContainer.new()
	shade.add_child(paper)
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.anchor_left = 0.16
	paper.anchor_right = 0.84
	paper.anchor_top = 0.10
	paper.anchor_bottom = 0.90
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	paper.add_child(margin)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	margin.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 16)
	scroll.add_child(content)
	content.set_meta("overlay", shade)
	return content

static func _hud_label(game: Node, text: String, size: int) -> Label:
	var label: Label = game._label(text, size)
	label.remove_meta("reading_font_size")
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", LIGHT_INK)
	return label

static func build(game: Node) -> void:
	var ui := Control.new()
	ui.name = "GameInterface"
	game.get_node("UI").add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.theme = theme(1.25 if game.preferences.values.large_text else 1.0)
	var header := PanelContainer.new()
	ui.add_child(header)
	header.position = Vector2(24, 22)
	header.custom_minimum_size.x = 270
	header.add_theme_stylebox_override("panel", box(Color("243a30e8"), Color("75856b")))
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 6)
	header.add_child(stack)
	stack.add_child(_hud_label(game, "异域调查录", 26))
	game.location_label = _hud_label(game, "所在：调查据点", 18)
	stack.add_child(game.location_label)
	var status := HBoxContainer.new()
	status.add_theme_constant_override("separation", 18)
	stack.add_child(status)
	game.flashlight_label = _hud_label(game, "", 16)
	status.add_child(game.flashlight_label)
	game.marker_label = _hud_label(game, "", 16)
	status.add_child(game.marker_label)
	var inventory := PanelContainer.new()
	ui.add_child(inventory)
	inventory.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	inventory.offset_left = -300
	inventory.offset_right = -24
	inventory.offset_top = 22
	inventory.add_theme_stylebox_override("panel", box(Color("243a30e8"), Color("75856b")))
	var inventory_stack := VBoxContainer.new()
	inventory.add_child(inventory_stack)
	game.inventory_label = _hud_label(game, "", 16)
	game.inventory_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inventory_stack.add_child(game.inventory_label)
	game.save_label = _hud_label(game, "", 13)
	game.save_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inventory_stack.add_child(game.save_label)
	var footer := PanelContainer.new()
	ui.add_child(footer)
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	footer.offset_left = 24
	footer.offset_right = -24
	footer.offset_top = -78
	footer.offset_bottom = -20
	game.hint = game._label("", 18)
	game.hint.remove_meta("reading_font_size")
	game.hint.add_theme_font_size_override("font_size", 18)
	game.hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game.hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	game.hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer.add_child(game.hint)
	var tools := HBoxContainer.new()
	ui.add_child(tools)
	tools.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	tools.offset_left = -295
	tools.offset_right = 295
	tools.offset_top = -126
	tools.offset_bottom = -88
	tools.add_theme_constant_override("separation", 6)
	game.hud_panels.assign([header, inventory, footer, tools])
	for id: String in ["marker", "meter", "emitter"]:
		var button := Button.new()
		button.text = {"marker": "1 标记", "meter": "2 测距", "emitter": "3 发射"}[id]
		button.add_theme_font_size_override("font_size", 16)
		button.toggle_mode = true
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(game._select_tool.bind(id))
		tools.add_child(button)
		game.tool_buttons[id] = button
	for title: String in ["Tab 记录", "M 地图", "H 帮助"]:
		var button := Button.new()
		button.text = title
		button.add_theme_font_size_override("font_size", 16)
		button.pressed.connect(game._toggle_journal if title.begins_with("Tab") else (game._toggle_map if title.begins_with("M") else game._toggle_help))
		tools.add_child(button)
	game.transition_overlay = overlay(ui)
	game.transition_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var transition_center := CenterContainer.new()
	game.transition_overlay.add_child(transition_center)
	transition_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game.transition_content = VBoxContainer.new()
	game.transition_content.custom_minimum_size.x = 560
	game.transition_content.add_theme_constant_override("separation", 18)
	transition_center.add_child(game.transition_content)
	var transit_title: Label = game._label("道路正在延伸", 30)
	game.transition_condition = game._label("", 18)
	var transit_hint: Label = game._label("通行中 · Esc 可暂停", 16)
	for label: Label in [transit_title, game.transition_condition, transit_hint]:
		label.add_theme_color_override("font_color", LIGHT_INK)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		game.transition_content.add_child(label)
	game.transition_progress = ProgressBar.new()
	game.transition_progress.show_percentage = false
	game.transition_progress.custom_minimum_size.y = 6
	game.transition_progress.add_theme_stylebox_override("background", box(Color("35463e"), Color("35463e"), 2))
	game.transition_progress.add_theme_stylebox_override("fill", box(Color("b9c5a7"), Color("b9c5a7"), 2))
	game.transition_content.add_child(game.transition_progress)
	var pause_content := panel_content(ui)
	game.pause_panel = pause_content.get_meta("overlay")
	pause_content.add_child(game._label("暂歇 / 调查暂停", 30))
	var description: Label = game._label("关键行动与正常退出会保存调查。\n重开前可以取消，保留当前进度。", 18)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pause_content.add_child(description)
	game.resume_button = game._menu_button(pause_content, "继续探索", game._set_paused.bind(false))
	game._menu_button(pause_content, "操作与调查提示", game._toggle_help)
	game.settings_button = game._menu_button(pause_content, "声音与显示设置", game._open_settings)
	game.restart_button = game._menu_button(pause_content, "重开本轮", game._request_restart)
	game._menu_button(pause_content, "保存并退出", game._quit_game)
	game._build_journal(ui)
	game._build_restart_dialog(ui)
	game._build_progress_panels(ui)
	var help_content := panel_content(ui)
	game.help_panel = help_content.get_meta("overlay")
	help_content.add_child(game._label("随身手册", 30))
	game.help_close = game._menu_button(help_content, "返回现场（H / Esc）", game._toggle_help)
	var help := RichTextLabel.new()
	help.fit_content = true
	help.text = "WASD：移动　F：手电　E：附近交互 / 回收标记\n1：标记　2：测距器　3：研究发射器（解锁后）\n左键：使用当前工具　右键：取消工具\nTab：调查记录　H：本手册　Esc：返回 / 暂停\n\n调查从现场开始。改变一个条件，再比较结果；工具与读记录不会决定道路能否通行。\n\n标记最多三个，两地以上共用，留在原地。靠近标记时 E 优先回收，再按 E 使用设施。\n\n据点南侧出发牌可以切换已取得路线的地区。工厂、水库和校准站都有绕行路线，未理解异常也不必困住。\n\n关键行动后自动保存。临时回声和开门窗口不保存；转场中退出使用此前安全位置。\n\n结论后仍能探索，可重访校准站终端调整方案。"
	help_content.add_child(help)
	help.text += "\n\nM：地区地图，绘有已知地点与当前地图中的标记；未知旧建筑不会提前标在图上。\nF11：全屏；暂停菜单可调整音量、阅读字号与动效。"
	help.text += "\n\n素材与许可\n环境和人物图集由本项目使用图像工具生成；场景、界面与声音由代码制作。中文采用设备系统字体。使用 Godot 引擎，完整许可与素材来源随发行包提供。"
	_build_settings(game, ui)
	var map_content := panel_content(ui)
	game.map_panel = map_content.get_meta("overlay")
	map_content.add_child(game._label("地区图 / 随身测绘", 30))
	game.map_close = game._menu_button(map_content, "返回现场（M / Esc）", game._toggle_map)
	game.field_map = Control.new()
	game.field_map.set_script(preload("res://scripts/field_map.gd"))
	game.field_map.game = game
	game.field_map.custom_minimum_size.y = 400
	map_content.add_child(game.field_map)
	var legend: Label = game._label("橙圈：你的位置；数字：地面标记；棕色短线：闸门位置。\n地图绘出地理通路；闸门开闭与异常连接需现场观察。", 16)
	legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	map_content.add_child(legend)

static func _build_settings(game: Node, ui: Control) -> void:
	var content := panel_content(ui)
	game.settings_panel = content.get_meta("overlay")
	content.add_child(game._label("声音与显示", 30))
	game.settings_close = game._menu_button(content, "保存设置并返回（Esc）", game._close_settings)
	game.preference_skip = game._menu_button(content, "暂不保存，返回暂停", game._leave_settings)
	game.preference_skip.hide()
	game.preference_status = game._label("音量即时生效；设置独立保存，重开调查会保留。", 16)
	game.preference_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(game.preference_status)
	for key: String in ["master", "sfx", "ambience"]:
		var value_label: Label = game._label("", 18)
		content.add_child(value_label)
		game.preference_labels[key] = value_label
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = game.preferences.values[key]
		slider.custom_minimum_size.y = 24
		slider.value_changed.connect(game._set_preference.bind(key))
		content.add_child(slider)
		game.volume_sliders[key] = slider
	for key: String in ["fullscreen", "reduced_motion", "large_text"]:
		var toggle := CheckButton.new()
		toggle.text = {"fullscreen": "全屏（F11）", "reduced_motion": "减少动效（静止角色动画与呼吸）", "large_text": "较大阅读字号（125%，HUD 保持紧凑）"}[key]
		toggle.button_pressed = game.preferences.values[key]
		toggle.toggled.connect(game._set_preference.bind(key))
		content.add_child(toggle)
		game.preference_toggles[key] = toggle
