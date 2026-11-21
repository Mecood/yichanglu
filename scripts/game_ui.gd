extends RefCounted

const Art := preload("res://scripts/art.gd")
const FocusBox := preload("res://scripts/focus_box.gd")
# Legacy textures kept loadable for old evidence; the A family below is the live UI.
const JOURNAL_PAPER := preload("res://assets/art/ui/journal-paper-grain-v1.png")
const PARCHMENT := preload("res://assets/art/ui/parchment-scroll-v2.png")
const PANEL_FRAME := preload("res://assets/art/ui/a-panel-a-9slice.png")
const PANEL_TILE := preload("res://assets/art/ui/a-panel-paper-tile.png")
const PARCH_FRAME := preload("res://assets/art/ui/a-parchment-a-9slice.png")
const PARCH_TILE := preload("res://assets/art/ui/a-parchment-paper-tile.png")
const QUILL := preload("res://assets/art/ui/a-quill-a.png")
const ORG_HEADER := preload("res://assets/art/ui/a-organization-header.png")
const ORG_STAMP := preload("res://assets/art/ui/a-organization-stamp.png")
const HUD_CLUE := preload("res://assets/art/ui/a-hud-clue-9slice.png")
const SLOT_NORMAL := preload("res://assets/art/ui/a-item-slot-normal.png")
const SLOT_SELECTED := preload("res://assets/art/ui/a-item-slot-selected.png")
const INTERACTION_FRAME := preload("res://assets/art/ui/a-interaction-9slice.png")
const KEYCAP := preload("res://assets/art/ui/a-keycap-9slice.png")
const ICONS := {
	"flashlight_on": preload("res://assets/art/ui/icons/a-flashlight-on.png"),
	"flashlight_off": preload("res://assets/art/ui/icons/a-flashlight-off.png"),
	"marker": preload("res://assets/art/ui/icons/a-marking-tape.png"),
	"meter": preload("res://assets/art/ui/icons/a-rangefinder.png"),
	"emitter": preload("res://assets/art/ui/icons/a-transmitter.png"),
	"weight": preload("res://assets/art/ui/icons/a-iron-weight.png"),
	"documents": preload("res://assets/art/ui/icons/a-document-envelope.png"),
	"clue": preload("res://assets/art/ui/icons/a-clue-diamond.png"),
	"arrow": preload("res://assets/art/ui/icons/a-direction-arrow.png")
}

# A family palette (artifacts/ui-unify-2026-11-19/production/SPEC.md section 1).
const PAPER := Color("b6b0a3")
const TEX_BASE := Color("ada699")
const INK := Color("211e1b")
# Darkened from #423E39 so secondary text keeps >= 4.5:1 on the darkest parchment fibre.
const SECOND := Color("322e2a")
const EDGE := Color("66605a")
const AMBER := Color("806946")
const SEAL := Color("854b49")
const HOVER := Color("c6c0b4")
const PRESSED := Color("9d978c")
const DISABLED := Color("aaa69e")
const DISABLED_EDGE := Color("817c73")
const DISABLED_INK := Color("68635b")
const SHADE := Color("08100ff0")
const CONFIRM_SHADE := Color("08100fb8")
const SAVE_NOTE := Color("9ca39e")
# Brighter amber for marks drawn over the dark scene/HUD (lead row rule, flash), unchanged from before.
const HUD_AMBER := Color("c49a5d")
# Light text drawn straight over the dark scene (location name, transition), never on paper.
const LIGHT_INK := Color("eee8d9")
const MUTED_INK := Color("b9b5a7")
const CINEMA := Color("171916e8")
const CINEMA_BORDER := Color("5a584d")

static var _generated: Dictionary = {}

static func flat(bg: Color, border: Color, width: int = 1, radius: int = 4, pad: Vector4 = Vector4(16, 9, 16, 9)) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	style.anti_aliasing = true
	style.content_margin_left = pad.x
	style.content_margin_top = pad.y
	style.content_margin_right = pad.z
	style.content_margin_bottom = pad.w
	return style

# Kept for call sites that still need a small plain box (transition bar, map chips).
static func box(color: Color, border: Color, radius: int = 5) -> StyleBoxFlat:
	return flat(color, border, 1, radius, Vector4(12, 8, 12, 8))

static func frame_style(kind: String = "panel") -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = PARCH_FRAME if kind == "parchment" else PANEL_FRAME
	var cut: float = 64.0 if kind == "parchment" else 24.0
	for side: int in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_texture_margin(side, cut)
	if kind == "parchment":
		style.content_margin_left = 64
		style.content_margin_top = 56
		style.content_margin_right = 64
		style.content_margin_bottom = 56
	else:
		style.set_content_margin_all(24)
	style.draw_center = true
	style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	return style

static func paper_box() -> StyleBox:
	return StyleBoxEmpty.new()

static func archive_box() -> StyleBox:
	return StyleBoxEmpty.new()

static func parchment_box() -> StyleBox:
	return StyleBoxEmpty.new()

static func nine(texture: Texture2D, cut: Vector4, pad: Vector4) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = texture
	style.texture_margin_left = cut.x
	style.texture_margin_top = cut.y
	style.texture_margin_right = cut.z
	style.texture_margin_bottom = cut.w
	style.content_margin_left = pad.x
	style.content_margin_top = pad.y
	style.content_margin_right = pad.z
	style.content_margin_bottom = pad.w
	return style

# Two-layer paper: a clipped 1:1 TILE fibre layer inset 8 (panel) / 32 (parchment) under the transparent-centre frame.
static func paper_layers(body: Control, kind: String = "panel") -> void:
	if not body.has_meta("paper_clip"):
		var clip := Control.new()
		clip.name = "PaperClip"
		clip.clip_contents = true
		clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tile := TextureRect.new()
		tile.name = "PaperTile"
		tile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tile.stretch_mode = TextureRect.STRETCH_TILE
		tile.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		tile.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip.add_child(tile)
		tile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var frame := Panel.new()
		frame.name = "PaperFrame"
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		body.add_child(clip)
		body.move_child(clip, 0)
		body.add_child(frame)
		body.move_child(frame, 1)
		frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		body.set_meta("paper_clip", clip)
		body.set_meta("paper_frame", frame)
	set_paper(body, kind)

static func set_paper(body: Control, kind: String) -> void:
	var clip := body.get_meta("paper_clip") as Control
	var frame := body.get_meta("paper_frame") as Panel
	var inset: float = 32.0 if kind == "parchment" else 8.0
	clip.set_anchors_preset(Control.PRESET_FULL_RECT)
	clip.offset_left = inset
	clip.offset_top = inset
	clip.offset_right = -inset
	clip.offset_bottom = -inset
	(clip.get_child(0) as TextureRect).texture = PARCH_TILE if kind == "parchment" else PANEL_TILE
	frame.add_theme_stylebox_override("panel", frame_style(kind))
	body.set_meta("paper_kind", kind)

static func _texture(key: String, size: Vector2i, painter: Callable) -> ImageTexture:
	if not _generated.has(key):
		var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
		for y in size.y:
			for x in size.x:
				image.set_pixel(x, y, painter.call(Vector2(x + 0.5, y + 0.5)))
		_generated[key] = ImageTexture.create_from_image(image)
	return _generated[key]

static func _over(base: Color, top: Color, coverage: float) -> Color:
	var alpha := clampf(coverage, 0.0, 1.0) * top.a
	return Color(lerpf(base.r, top.r, alpha), lerpf(base.g, top.g, alpha), lerpf(base.b, top.b, alpha), maxf(base.a, alpha))

static func _knob(diameter: float, fill: Color, border: Color, width: float) -> ImageTexture:
	var size := int(ceil(diameter)) + 2
	return _texture("knob_%s_%s_%s" % [diameter, fill.to_html(), width], Vector2i(size, size), func(p: Vector2) -> Color:
		var d := p.distance_to(Vector2(size, size) * 0.5)
		var r := diameter * 0.5
		var color := _over(Color(0, 0, 0, 0), border, r + 0.5 - d)
		return _over(color, fill, r - width + 0.5 - d))

# 44x24 switch: track colour + knob side + a paper check mark when on, so state is not colour-only.
static func switch_icon(on: bool, disabled: bool = false) -> ImageTexture:
	var track: Color = DISABLED if disabled else (AMBER if on else Color("98948b"))
	var edge: Color = DISABLED_EDGE if disabled else EDGE
	return _texture("switch_%s_%s" % [on, disabled], Vector2i(44, 24), func(p: Vector2) -> Color:
		var inner := Vector2(clampf(p.x, 12, 32), 12)
		var d := p.distance_to(inner)
		var color := _over(Color(0, 0, 0, 0), edge, 12.5 - d)
		color = _over(color, track, 11.5 - d)
		var knob := Vector2(32 if on else 12, 12)
		var k := p.distance_to(knob)
		color = _over(color, INK, 8.5 - k)
		color = _over(color, PAPER if not disabled else DISABLED, 7.5 - k)
		if on:
			var check := minf(Geometry2D.get_closest_point_to_segment(p, Vector2(8, 12), Vector2(11, 15)).distance_to(p), Geometry2D.get_closest_point_to_segment(p, Vector2(11, 15), Vector2(17, 8)).distance_to(p))
			color = _over(color, PAPER, 1.4 - check)
		return color)

static func theme(reading_scale: float = 1.0) -> Theme:
	var result := Theme.new()
	result.default_font = Art.font()
	result.default_font_size = roundi(20 * reading_scale)
	result.set_color("font_color", "Label", INK)
	result.set_color("default_color", "RichTextLabel", INK)
	result.set_color("selection_color", "RichTextLabel", HOVER)
	result.set_stylebox("panel", "PanelContainer", StyleBoxEmpty.new())
	result.set_stylebox("panel", "Panel", StyleBoxEmpty.new())
	var pressed := flat(PRESSED, INK, 2, 4, Vector4(16, 10, 16, 8))
	pressed.border_width_bottom = 4
	var styles := {"normal": flat(PAPER, EDGE, 1), "hover": flat(HOVER, EDGE, 2), "pressed": pressed, "hover_pressed": pressed, "disabled": flat(DISABLED, DISABLED_EDGE, 1)}
	for type_name: String in ["Button", "CheckButton"]:
		for state: String in styles:
			var style: StyleBox = styles[state]
			if type_name == "CheckButton":
				# A switch row is the whole hit area; only hover/press tint it lightly.
				style = flat(Color(0, 0, 0, 0) if state in ["normal", "disabled"] else Color(HOVER, 0.55) if state == "hover" else Color(PRESSED, 0.45), Color(0, 0, 0, 0), 0, 4, Vector4(8, 6, 8, 6))
			result.set_stylebox(state, type_name, style)
		result.set_stylebox("focus", type_name, FocusBox.new())
		for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			result.set_color(state, type_name, INK)
		result.set_color("font_disabled_color", type_name, DISABLED_INK)
	for state: String in ["checked", "checked_mirrored"]:
		result.set_icon(state, "CheckButton", switch_icon(true))
	for state: String in ["unchecked", "unchecked_mirrored"]:
		result.set_icon(state, "CheckButton", switch_icon(false))
	result.set_icon("checked_disabled", "CheckButton", switch_icon(true, true))
	result.set_icon("unchecked_disabled", "CheckButton", switch_icon(false, true))
	result.set_constant("h_separation", "CheckButton", 24)
	for type_name: String in ["VScrollBar", "HScrollBar"]:
		var track := flat(Color("a29d93"), Color(0, 0, 0, 0), 0, 3, Vector4(3, 3, 3, 3))
		result.set_stylebox("scroll", type_name, track)
		result.set_stylebox("scroll_focus", type_name, track)
		result.set_stylebox("grabber", type_name, flat(EDGE, EDGE, 0, 3, Vector4(3, 16, 3, 16)))
		result.set_stylebox("grabber_highlight", type_name, flat(Color("423e39"), INK, 1, 3, Vector4(3, 16, 3, 16)))
		result.set_stylebox("grabber_pressed", type_name, flat(INK, INK, 1, 3, Vector4(3, 16, 3, 16)))
	var slider := flat(Color("8d897f"), Color(0, 0, 0, 0), 0, 3, Vector4(0, 3, 0, 3))
	result.set_stylebox("slider", "HSlider", slider)
	result.set_stylebox("grabber_area", "HSlider", flat(AMBER, Color(0, 0, 0, 0), 0, 3, Vector4(0, 3, 0, 3)))
	result.set_stylebox("grabber_area_highlight", "HSlider", flat(AMBER, Color(0, 0, 0, 0), 0, 3, Vector4(0, 3, 0, 3)))
	result.set_stylebox("focus", "HSlider", FocusBox.new())
	result.set_icon("grabber", "HSlider", _knob(16, PAPER, INK, 2))
	result.set_icon("grabber_highlight", "HSlider", _knob(18, HOVER, INK, 2))
	result.set_icon("grabber_disabled", "HSlider", _knob(16, DISABLED, DISABLED_EDGE, 1))
	result.set_stylebox("focus", "ScrollContainer", StyleBoxEmpty.new())
	return result

static func paper_theme(reading_scale: float = 1.0) -> Theme:
	return theme(reading_scale)

static func parchment_theme(reading_scale: float = 1.0) -> Theme:
	return theme(reading_scale)

static func overlay(ui: Control) -> ColorRect:
	var shade := ColorRect.new()
	ui.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = SHADE
	shade.hide()
	return shade

# Centred main sheet, at most 990x720, keeping >= 24/16 px safe margins in small windows.
static func fit_sheet(sheet: Control, max_size: Vector2 = Vector2(990, 720)) -> void:
	if sheet.get_meta("document_sheet", false):
		return
	var area := sheet.get_parent_area_size()
	var margin := Vector2(maxf(24.0, (area.x - max_size.x) * 0.5), maxf(16.0, (area.y - max_size.y) * 0.5))
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.offset_left = roundf(margin.x)
	sheet.offset_right = -roundf(margin.x)
	sheet.offset_top = roundf(margin.y)
	sheet.offset_bottom = -roundf(margin.y)

static func panel_content(ui: Control) -> VBoxContainer:
	var shade := overlay(ui)
	var paper := PanelContainer.new()
	shade.add_child(paper)
	fit_sheet(paper)
	shade.resized.connect(fit_sheet.bind(paper))
	var panel_body := Control.new()
	panel_body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.add_child(panel_body)
	paper_layers(panel_body, "panel")
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 36)
	for side: String in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	panel_body.add_child(margin)
	# Scrolling body above a fixed footer row; pages move their return action into the footer.
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	margin.add_child(column)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var footer := HBoxContainer.new()
	footer.name = "SheetFooter"
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 16)
	footer.hide()
	column.add_child(footer)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 16)
	scroll.add_child(content)
	content.set_meta("overlay", shade)
	content.set_meta("panel", paper)
	content.set_meta("panel_body", panel_body)
	content.set_meta("scroll", scroll)
	content.set_meta("margin", margin)
	content.set_meta("footer", footer)
	return content

# Move a page's return / leave buttons out of the scrolling body into its fixed footer.
static func to_footer(content: VBoxContainer, buttons: Array) -> void:
	var footer := content.get_meta("footer") as HBoxContainer
	for button: Control in buttons:
		button.reparent(footer, false)
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		button.custom_minimum_size.x = maxf(button.custom_minimum_size.x, 300.0)
	footer.show()

static func _hud_label(game: Node, text: String, size: int) -> Label:
	var label: Label = game._label(text, size)
	label.remove_meta("reading_font_size")
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_font_override("font", Art.font())
	label.add_theme_color_override("font_color", LIGHT_INK)
	return label

# Light caption over the scene with a thin dark outline so it holds on bright and dark ground.
static func scene_caption(label: Label, size: int, heading: bool = false) -> void:
	label.remove_meta("reading_font_size")
	label.add_theme_font_override("font", Art.font(heading))
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", LIGHT_INK)
	label.add_theme_color_override("font_outline_color", Color("08100f"))
	label.add_theme_constant_override("outline_size", 4)

static func hud_slot(id: String) -> TextureRect:
	var slot := TextureRect.new()
	slot.name = "Slot_" + id
	slot.texture = SLOT_NORMAL
	slot.custom_minimum_size = Vector2(44, 44)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.texture = ICONS.get(id, ICONS.flashlight_on if id == "flashlight" else ICONS.documents)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	icon.position = Vector2(6, 6)
	icon.size = Vector2(32, 32)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(icon)
	return slot

static func slot_badge(slot: Control, label: Label) -> void:
	label.add_theme_font_override("font", Art.font())
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", LIGHT_INK)
	label.add_theme_color_override("font_outline_color", Color("08100f"))
	label.add_theme_constant_override("outline_size", 4)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(-8, 34)
	label.size = Vector2(60, 18)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(label)

# "key cap + small caption" tool button: still a real focusable, clickable Button.
static func keycap_button(key: String, caption: String) -> Button:
	var button := Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_font_override("font", Art.font())
	var cap := PanelContainer.new()
	cap.name = "Keycap"
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap.add_theme_stylebox_override("panel", nine(KEYCAP, Vector4(10, 10, 10, 10), Vector4(8, 3, 8, 3)))
	var key_label := Label.new()
	key_label.text = key
	key_label.add_theme_font_override("font", Art.font())
	key_label.add_theme_font_size_override("font_size", 14)
	key_label.add_theme_color_override("font_color", INK)
	key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.add_child(key_label)
	button.add_child(cap)
	var key_width: float = Art.font().get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 16.0
	cap.position = Vector2(4, 1)
	cap.size = Vector2(maxf(26.0, key_width), 26)
	var normal := flat(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 4, Vector4(cap.size.x + 10, 4, 8, 4))
	var hover := flat(Color(PAPER, 0.35), Color(0, 0, 0, 0), 0, 4, normal.get_margin(SIDE_LEFT) * Vector4(1, 0, 0, 0) + Vector4(0, 4, 8, 4))
	var selected := flat(Color(PAPER, 0.55), AMBER, 0, 4, hover.get_margin(SIDE_LEFT) * Vector4(1, 0, 0, 0) + Vector4(0, 4, 8, 4))
	selected.border_width_bottom = 2
	for state: String in ["normal", "disabled"]:
		button.add_theme_stylebox_override(state, normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", selected)
	button.add_theme_stylebox_override("hover_pressed", selected)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, LIGHT_INK)
	button.add_theme_color_override("font_outline_color", Color("08100f"))
	button.add_theme_constant_override("outline_size", 4)
	button.custom_minimum_size = Vector2(0, 30)
	return button

static func build(game: Node) -> void:
	var ui := Control.new()
	ui.name = "GameInterface"
	game.get_node("UI").add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.theme = theme(1.25 if game.preferences.values.large_text else 1.0)
	game.lead_marker = Control.new()
	game.lead_marker.set_script(preload("res://scripts/lead_marker.gd"))
	game.lead_marker.game = game
	ui.add_child(game.lead_marker)
	# HUD v2: lead tag, carried tools, quick buttons; place title, messages and saves only when they happen.
	game.hud = preload("res://scripts/hud_v2.gd").new(game)
	game.hud.build(ui)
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
	game.transition_progress.add_theme_stylebox_override("background", flat(Color("2d3029"), Color("2d3029"), 0, 2, Vector4.ZERO))
	game.transition_progress.add_theme_stylebox_override("fill", flat(AMBER, AMBER, 0, 2, Vector4.ZERO))
	game.transition_content.add_child(game.transition_progress)
	var pause_content := panel_content(ui)
	game.pause_panel = pause_content.get_meta("overlay")
	pause_content.add_child(game._label("暂歇 / 调查暂停", 30))
	var description: Label = game._label("关键行动与正常退出会保存调查。\n重开前可以取消，保留当前进度。", 16)
	description.add_theme_color_override("font_color", SECOND)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pause_content.add_child(description)
	game.resume_button = game._menu_button(pause_content, "继续探索", game._set_paused.bind(false))
	game._menu_button(pause_content, "操作与调查提示", game._toggle_help)
	game.settings_button = game._menu_button(pause_content, "声音与显示设置", game._open_settings)
	game.restart_button = game._menu_button(pause_content, "重开本轮", game._request_restart)
	game._menu_button(pause_content, "保存并退出", game._quit_game)
	column_buttons(pause_content, 52)
	game._build_journal(ui)
	game._build_restart_dialog(ui)
	game._build_progress_panels(ui)
	game.dialogue = load("res://scripts/npc_dialogue.gd").new()
	ui.add_child(game.dialogue)
	game.dialogue.closed.connect(game._close_activity)
	var help_content := panel_content(ui)
	game.help_panel = help_content.get_meta("overlay")
	help_content.add_child(game._label("随身手册", 30))
	game.help_close = game._menu_button(help_content, "返回现场（H / Esc）", game._toggle_help)
	var help := RichTextLabel.new()
	help.fit_content = true
	help.text = "WASD：移动　F：手电　E：附近交互 / 回收标记\n1：标记　2：测距器　3：研究发射器（解锁后）\n左键：使用当前工具　右键：取消工具\nTab：调查记录　H：本手册　Esc：返回 / 暂停\n\n调查从现场开始。改变一个条件，再比较结果；工具与读记录不会决定道路能否通行。\n\n标记最多三个，两地以上共用，留在原地。靠近标记时 E 优先回收，再按 E 使用设施。\n\n据点南侧出发牌可以切换已取得路线的地区。工厂、水库和校准站都有绕行路线，未理解异常也不必困住。\n\n关键行动后自动保存。临时回声和开门窗口不保存；转场中退出使用此前安全位置。\n\n结论后仍能探索，可重访校准站终端调整方案。"
	help_content.add_child(help)
	help.text += "\n\nM：地区地图，绘有已知地点与当前地图中的标记；未知旧建筑不会提前标在图上。\nF11：全屏；暂停菜单可调整音量、阅读字号与动效。"
	help.text += "\n\n素材与许可\n环境和人物图集由本项目使用图像工具生成；场景、界面与声音由代码制作。界面字体为思源宋体（Noto Serif SC）、思源黑体（Noto Sans SC）与霞鹜文楷（LXGW WenKai），均按 SIL Open Font License 1.1 随包提供，许可全文见 assets/fonts。使用 Godot 引擎，完整许可与素材来源随发行包提供。"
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
	var legend: Label = game._label("橙圈：你的位置；数字：标记；棕线：闸门；琥珀菱形：线索。\n地图绘出地理通路；闸门开闭与异常连接需现场观察。", 16)
	legend.add_theme_color_override("font_color", SECOND)
	legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	map_content.add_child(legend)
	to_footer(map_content, [game.map_close])
	# Confirmation sheets always sit above every other panel.
	for sheet: Control in [game.restart_confirm, game.quit_confirm]:
		ui.move_child(sheet, -1)

# Menu buttons in one centred column (A pause/start: max width 540).
static func column_buttons(content: VBoxContainer, height: int) -> void:
	for child: Node in content.get_children():
		if child is Button:
			child.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			child.custom_minimum_size = Vector2(540, height)

static func _build_settings(game: Node, ui: Control) -> void:
	var content := panel_content(ui)
	game.settings_panel = content.get_meta("overlay")
	content.add_child(game._label("声音与显示", 30))
	game.settings_close = game._menu_button(content, "保存设置并返回（Esc）", game._close_settings)
	game.preference_skip = game._menu_button(content, "暂不保存，返回暂停", game._leave_settings)
	game.preference_skip.hide()
	game.preference_status = game._label("音量即时生效；设置独立保存，重开调查会保留。", 16)
	game.preference_status.add_theme_color_override("font_color", SECOND)
	game.preference_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(game.preference_status)
	for key: String in ["master", "sfx", "ambience"]:
		var value_label: Label = game._label("", 22)
		value_label.add_theme_font_override("font", Art.font(true))
		content.add_child(value_label)
		game.preference_labels[key] = value_label
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = game.preferences.values[key]
		slider.custom_minimum_size.y = 28
		slider.value_changed.connect(game._set_preference.bind(key))
		content.add_child(slider)
		game.volume_sliders[key] = slider
	for key: String in ["fullscreen", "reduced_motion", "large_text", "lead_guide", "sight_toggle"]:
		var toggle := CheckButton.new()
		toggle.text = {"fullscreen": "全屏（F11）", "reduced_motion": "减少动效（静止角色动画与呼吸）", "large_text": "较大阅读字号（125%，HUD 保持紧凑）", "lead_guide": "显示当前线索与方位标记", "sight_toggle": "灵视操作方式：点按切换（关闭时为按住）"}[key]
		toggle.button_pressed = game.preferences.values[key]
		toggle.custom_minimum_size.y = 44
		toggle.toggled.connect(game._set_preference.bind(key))
		content.add_child(toggle)
		game.preference_toggles[key] = toggle
	to_footer(content, [game.preference_skip, game.settings_close])
