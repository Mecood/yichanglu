extends Control

# HUD v2 (artifacts/ui-unify-2026-11-19/production/hud-v2/SPEC-HUD-v2.md): idle shows only a one-line lead tag,
# carried tools and three quick buttons; place names, messages and saves appear briefly and leave.
# The old Label nodes stay as state carriers so text generation and priorities are unchanged.
const Art := preload("res://scripts/art.gd")
const FocusBox := preload("res://scripts/focus_box.gd")
const UI_DIR := "res://assets/art/ui/"
const PALE := Color("eae3d5")
const DARK := Color("211e1b")

var game: Node
var clue_wrap := Control.new()
var lead_tag := PanelContainer.new()
var diamond := TextureRect.new()
var tool_row := HBoxContainer.new()
var message_wrap := Control.new()
var message_note := PanelContainer.new()

var quick_row := HBoxContainer.new()
var title_wrap := Control.new()
var title_label: Label
var save_icon := TextureRect.new()
var failure_note := PanelContainer.new()
var failure_label: Label
var data := Control.new()
# Thin bars under the lead tag: mental overload (only while > 0) and focus-beam heat (only while > 0).
var overload_bar := ProgressBar.new()
var heat_bar := ProgressBar.new()
var party_strip: Label
var slots: Dictionary = {}
var badges: Dictionary = {}
var lead_expand_left: float = 0.0
var lead_idle: float = 0.0
var lead_hover: bool = false
var title_left: float = 0.0
var title_seen: Dictionary = {}
var title_text: String = ""
var save_left: float = 0.0
var message_alpha: float = 0.0

static func nine(texture: Texture2D, cut: float, pad: Vector4) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = texture
	for side: int in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_texture_margin(side, cut)
	style.content_margin_left = pad.x
	style.content_margin_top = pad.y
	style.content_margin_right = pad.z
	style.content_margin_bottom = pad.w
	return style

static func texture(name: String) -> Texture2D:
	return load(UI_DIR + name + ".png")

func _init(owner_game: Node) -> void:
	game = owner_game
	name = "HudV2"
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _label(size: int, color: Color, heading: bool = false) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", Art.font(heading))
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func build(ui: Control) -> void:
	ui.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	data.visible = false
	add_child(data)
	game.flashlight_label = Label.new()
	game.marker_label = Label.new()
	game.inventory_label = Label.new()
	game.save_label = Label.new()
	game.location_label = Label.new()
	for carrier: Label in [game.flashlight_label, game.marker_label, game.inventory_label, game.save_label, game.location_label]:
		data.add_child(carrier)
	# Top-left lead tag (canvas origin 12,12 so the visible body starts at 16,16).
	add_child(clue_wrap)
	clue_wrap.position = Vector2(12, 12)
	clue_wrap.size = Vector2(468, 64)
	clue_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lead_tag.add_theme_stylebox_override("panel", nine(texture("hud2-clue-tag-9slice"), 12, Vector4(14, 10, 14, 10)))
	lead_tag.mouse_filter = Control.MOUSE_FILTER_PASS
	lead_tag.mouse_entered.connect(func() -> void: lead_hover = true)
	lead_tag.mouse_exited.connect(func() -> void: lead_hover = false)
	clue_wrap.add_child(lead_tag)
	var tag_row := HBoxContainer.new()
	tag_row.add_theme_constant_override("separation", 6)
	tag_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lead_tag.add_child(tag_row)
	diamond.texture = texture("icons/a-clue-diamond")
	diamond.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	diamond.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	diamond.custom_minimum_size = Vector2(20, 20)
	diamond.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	diamond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag_row.add_child(diamond)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 0)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag_row.add_child(lines)
	game.opening_goal = _label(23 if game.preferences.values.large_text else 18, DARK)
	game.opening_goal.hide()
	lines.add_child(game.opening_goal)
	game.lead_route = _label(14, Color("423e39"))
	game.lead_route.hide()
	lines.add_child(game.lead_route)
	lead_tag.hide()
	for bar: ProgressBar in [overload_bar, heat_bar]:
		bar.show_percentage = false
		bar.max_value = 100.0
		bar.custom_minimum_size = Vector2(160, 4)
		bar.size = Vector2(160, 4)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var back := StyleBoxFlat.new()
		back.bg_color = Color(0.13, 0.12, 0.11, 0.55)
		back.set_corner_radius_all(2)
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color("8aa3aa") if bar == overload_bar else Color("c49a5d")
		fill.set_corner_radius_all(2)
		bar.add_theme_stylebox_override("background", back)
		bar.add_theme_stylebox_override("fill", fill)
		bar.hide()
		add_child(bar)
	party_strip = _label(14, PALE)
	party_strip.add_theme_color_override("font_outline_color", Color("08100f"))
	party_strip.add_theme_constant_override("outline_size", 4)
	party_strip.hide()
	add_child(party_strip)
	# Top-right carried tools; marker / meter / emitter slots are the real tool buttons.
	add_child(tool_row)
	tool_row.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tool_row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tool_row.offset_right = -12
	tool_row.offset_top = 12
	tool_row.add_theme_constant_override("separation", 0)
	tool_row.alignment = BoxContainer.ALIGNMENT_END
	tool_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tool_row.modulate.a = 0.9
	for id: String in ["flashlight", "marker", "meter", "emitter", "weight", "documents"]:
		var slot: Control = Button.new() if id in ["marker", "meter", "emitter"] else Control.new()
		slot.custom_minimum_size = Vector2(46, 58)
		slot.mouse_filter = Control.MOUSE_FILTER_STOP if slot is Button else Control.MOUSE_FILTER_IGNORE
		if slot is Button:
			var button := slot as Button
			button.toggle_mode = true
			button.focus_mode = Control.FOCUS_ALL
			for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
				button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
			button.add_theme_stylebox_override("focus", FocusBox.new())
			button.tooltip_text = {"marker": "1 标记", "meter": "2 测距", "emitter": "3 发射"}[id]
			button.pressed.connect(game._select_tool.bind(id))
			game.tool_buttons[id] = button
		var frame := TextureRect.new()
		frame.name = "Frame"
		frame.texture = texture("hud2-tool-slot")
		frame.size = Vector2(46, 46)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(frame)
		var icon := TextureRect.new()
		icon.name = "Icon"
		icon.texture = texture({"flashlight": "icons/hud2-flashlight-on", "marker": "icons/hud2-marking-tape", "meter": "icons/a-rangefinder", "emitter": "icons/a-transmitter", "weight": "icons/a-iron-weight", "documents": "icons/hud2-document-envelope"}[id])
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		icon.position = Vector2(10, 10)
		icon.size = Vector2(26, 26)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(icon)
		if id in ["marker", "documents"]:
			var badge := TextureRect.new()
			badge.texture = texture("hud2-quantity-badge")
			badge.position = Vector2(22, 34)
			badge.size = Vector2(24, 24)
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var count := _label(14, PALE)
			count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			count.position = Vector2(4, 3)
			count.size = Vector2(16, 16)
			badge.add_child(count)
			slot.add_child(badge)
			badges[id] = count
		tool_row.add_child(slot)
		slots[id] = slot
	save_icon.texture = texture("icons/hud2-save")
	save_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	save_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	save_icon.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	save_icon.offset_left = -56
	save_icon.offset_right = -20
	save_icon.offset_top = 74
	save_icon.offset_bottom = 110
	save_icon.modulate.a = 0.0
	save_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(save_icon)
	# Save failure stays as readable text on the message tag with a seal-red edge.
	failure_note.add_theme_stylebox_override("panel", nine(texture("hud2-message-tag-9slice"), 12, Vector4(14, 10, 14, 10)))
	var seal := StyleBoxFlat.new()
	seal.draw_center = false
	seal.border_color = Color("854b49")
	seal.set_border_width_all(2)
	seal.set_corner_radius_all(4)
	failure_note.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	failure_note.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	failure_note.offset_right = -12
	failure_note.offset_top = 74
	failure_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	failure_label = _label(18, DARK)
	failure_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	failure_label.custom_minimum_size.x = 360
	failure_note.add_child(failure_label)
	var edge := Panel.new()
	edge.add_theme_stylebox_override("panel", seal)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	failure_note.add_child(edge)
	failure_note.hide()
	add_child(failure_note)
	# Bottom-centre message note (events only; idle leaves the bottom empty).
	add_child(message_wrap)
	message_wrap.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	message_wrap.offset_left = -360
	message_wrap.offset_right = 360
	message_wrap.offset_top = -72
	message_wrap.offset_bottom = -30
	message_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	message_note.add_theme_stylebox_override("panel", nine(texture("hud2-message-tag-9slice"), 12, Vector4(14, 10, 14, 10)))
	message_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	message_wrap.add_child(message_note)
	game.hint = _label(18, DARK)
	game.hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_note.add_child(game.hint)
	message_note.hide()
	# Bottom-right quick buttons: icon above, dark key cap below, never covering the icon.
	add_child(quick_row)
	quick_row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	quick_row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	quick_row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	quick_row.offset_right = -20
	quick_row.offset_bottom = -18
	quick_row.add_theme_constant_override("separation", 4)
	quick_row.modulate.a = 0.9
	for entry: Array in [["hud2-notebook", "Tab", "调查记录", game._toggle_journal], ["hud2-map", "M", "地区地图", game._toggle_map], ["hud2-help", "H", "随身手册", game._toggle_help]]:
		var button := Button.new()
		button.custom_minimum_size = Vector2(36, 56)
		button.focus_mode = Control.FOCUS_ALL
		button.tooltip_text = entry[2]
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		button.add_theme_stylebox_override("focus", FocusBox.new())
		button.pressed.connect(entry[3])
		var back := TextureRect.new()
		back.texture = texture("hud2-quick-button")
		back.size = Vector2(36, 36)
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(back)
		var icon := TextureRect.new()
		icon.texture = texture("icons/" + entry[0])
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2(7, 7)
		icon.size = Vector2(22, 22)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(icon)
		var cap := PanelContainer.new()
		cap.add_theme_stylebox_override("panel", nine(texture("hud2-keycap-9slice"), 12, Vector4(4, 0, 4, 0)))
		cap.position = Vector2(0, 30)
		cap.size = Vector2(36, 26)
		cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var key := _label(14, PALE)
		key.text = entry[1]
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cap.add_child(key)
		button.add_child(cap)
		quick_row.add_child(button)
	# Top-centre place title over a soft dark feather (no hard plate).
	add_child(title_wrap)
	title_wrap.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title_wrap.offset_left = -170
	title_wrap.offset_right = 170
	title_wrap.offset_top = 8
	title_wrap.offset_bottom = 76
	title_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var feather := TextureRect.new()
	feather.texture = Art.soft_disc(Color(0.035, 0.04, 0.035, 0.59))
	feather.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	feather.stretch_mode = TextureRect.STRETCH_SCALE
	feather.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	feather.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_wrap.add_child(feather)
	title_label = _label(28, PALE, true)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_label.offset_top = 14
	title_wrap.add_child(title_label)
	title_wrap.modulate.a = 0.0
	game.hud_panels.assign([clue_wrap, tool_row, message_wrap, quick_row])

func set_count(id: String, value: String) -> void:
	if badges.has(id):
		badges[id].text = value
		badges[id].get_parent().visible = not value.is_empty()

func set_slot(id: String, shown: bool, lit: bool) -> void:
	var slot: Control = slots[id]
	slot.visible = shown
	(slot.get_node("Frame") as TextureRect).texture = texture("hud2-tool-slot-selected" if lit else "hud2-tool-slot")

func set_flashlight(enabled: bool) -> void:
	(slots.flashlight.get_node("Icon") as TextureRect).texture = texture("icons/hud2-flashlight-on" if enabled else "icons/a-flashlight-off")
	set_slot("flashlight", slots.flashlight.visible, enabled)

# Lead changed: open the route line for a few seconds, then fold back to one line.
func lead_changed() -> void:
	lead_expand_left = 4.0
	lead_idle = 0.0

func saved(success: bool, text: String) -> void:
	failure_note.visible = not success
	failure_label.text = text
	if success:
		save_left = 1.0

func _process(delta: float) -> void:
	_status_bars()
	var still: bool = Art.reduced_motion
	# Lead tag: one line idle, route line only while expanded; fades to 0.86 after 7 s untouched.
	lead_tag.visible = game.opening_goal.visible
	lead_expand_left = maxf(0.0, lead_expand_left - delta)
	game.lead_route.visible = lead_tag.visible and not game.lead_route.text.is_empty() and (lead_expand_left > 0.0 or lead_hover)
	lead_idle += delta
	var tag_alpha: float = 1.0 if lead_hover or lead_idle < 7.0 or lead_expand_left > 0.0 else 0.86
	lead_tag.modulate.a = tag_alpha if still else move_toward(lead_tag.modulate.a, tag_alpha, delta / 0.15)
	lead_tag.reset_size()
	# Message note: events, situational prompts and the first-room tutorial only.
	var kind: String = game.hint_kind
	var wanted: bool = clue_wrap.visible and not game.hint.text.is_empty() and kind in ["message", "situational", "tutorial"]
	message_alpha = (1.0 if wanted else 0.0) if still else move_toward(message_alpha, 1.0 if wanted else 0.0, delta / (0.12 if wanted else 0.2))
	message_note.visible = message_alpha > 0.01
	message_note.modulate.a = message_alpha
	if message_note.visible:
		var width: float = game.hint.get_theme_font("font").get_string_size(game.hint.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		game.hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if width > 664.0 else TextServer.AUTOWRAP_OFF
		game.hint.custom_minimum_size.x = 664.0 if width > 664.0 else 0.0
		message_note.reset_size()
		message_note.position = Vector2((message_wrap.size.x - message_note.size.x) * 0.5, message_wrap.size.y - message_note.size.y)
	# Place title: only when the place changes, not again for the same name within 8 s.
	var place: String = game.location_label.text.trim_prefix("所在：")
	if place != title_text and clue_wrap.visible and not place.is_empty():
		title_text = place
		var now := Time.get_ticks_msec() / 1000.0
		if now - float(title_seen.get(place, -100.0)) >= 8.0:
			title_label.text = place
			title_left = 2.7
		title_seen[place] = now
	title_left = maxf(0.0, title_left - delta)
	var elapsed := 2.7 - title_left
	title_wrap.visible = clue_wrap.visible and title_left > 0.0
	title_wrap.modulate.a = 1.0 if still else clampf(minf(elapsed / 0.2, title_left / 0.3), 0.0, 1.0)
	# Save quill: a brief mark under the tools, no text.
	save_left = maxf(0.0, save_left - delta)
	save_icon.visible = clue_wrap.visible
	save_icon.modulate.a = (1.0 if save_left > 0.0 else 0.0) if still else clampf(minf((1.0 - save_left) / 0.1, save_left / 0.2), 0.0, 1.0)
	failure_note.visible = failure_note.visible and not game.save_label.text.is_empty()

# Overload / heat bars sit just under the lead tag (or its slot when no lead is shown); hidden at zero so the
# idle HUD stays as small as before. A party strip appears only once two or more people travel together.
func _status_bars() -> void:
	var top: float = 12.0 + (lead_tag.size.y if lead_tag.visible else 0.0) + 6.0
	var shown: bool = clue_wrap.visible
	var overload: float = float(game.party.lead().overload) if game.get("party") != null else 0.0
	overload_bar.visible = shown and overload > 0.05
	overload_bar.value = overload
	overload_bar.position = Vector2(18, top)
	var heat: float = float(game.focus_beam.heat) if is_instance_valid(game.get("focus_beam")) else 0.0
	heat_bar.visible = shown and heat > 0.05
	heat_bar.value = heat
	heat_bar.position = Vector2(18, top + (8.0 if overload_bar.visible else 0.0))
	var members: Array = game.party.active_members() if game.get("party") != null else []
	party_strip.visible = shown and members.size() >= 2
	if party_strip.visible:
		party_strip.text = "　".join(members.map(func(member: Dictionary) -> String: return str(member.name)))
		party_strip.position = Vector2(18, top + 18.0)
