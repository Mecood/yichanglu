extends Control

const UI := preload("res://scripts/game_ui.gd")
const PORTRAITS := [preload("res://assets/art/dialogue/lan-v1.png"), preload("res://assets/art/dialogue/keeper-v1.png"), preload("res://assets/art/dialogue/shen-v1.png"), preload("res://assets/art/dialogue/xu-cheng-v1.png")]

signal closed

var panel := PanelContainer.new()
var portrait := TextureRect.new()
var speaker := Label.new()
var body := Label.new()
var next_button := Button.new()
var close_button := Button.new()
var topics := VBoxContainer.new()
var topic_scroll := ScrollContainer.new()
var heading := Label.new()
var paper := Control.new()
var pages: Array[Dictionary] = []
var page_index: int = 0
var person_name: String = ""
var introduction: bool = false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	# A family: one paper sheet (tile + thin worn frame) behind the dialogue panel; ink text, serif name.
	theme = UI.theme()
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(portrait)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(paper)
	UI.paper_layers(paper, "panel")
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, {"left": 28, "right": 24, "top": 20, "bottom": 18}[side])
	panel.add_child(margin)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	margin.add_child(columns)
	var speech := VBoxContainer.new()
	speech.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speech.add_theme_constant_override("separation", 12)
	columns.add_child(speech)
	speaker.add_theme_color_override("font_color", UI.INK)
	speaker.add_theme_font_override("font", UI.Art.font(true))
	speaker.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	speech.add_child(speaker)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	speech.add_child(body)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	speech.add_child(footer)
	next_button.pressed.connect(advance)
	next_button.size_flags_horizontal = Control.SIZE_SHRINK_END | Control.SIZE_EXPAND
	footer.add_child(next_button)
	var responses := VBoxContainer.new()
	responses.custom_minimum_size.x = 310
	responses.add_theme_constant_override("separation", 10)
	columns.add_child(responses)
	heading.text = "回应 / 话题"
	heading.add_theme_font_size_override("font_size", 16)
	heading.add_theme_color_override("font_color", UI.SECOND)
	responses.add_child(heading)
	topic_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	topic_scroll.follow_focus = true
	topic_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	responses.add_child(topic_scroll)
	topics.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topics.add_theme_constant_override("separation", 8)
	topic_scroll.add_child(topics)
	close_button.text = "结束交谈　Esc"
	close_button.custom_minimum_size.y = 42
	close_button.pressed.connect(func() -> void: closed.emit())
	responses.add_child(close_button)
	resized.connect(_layout)
	_layout()
	hide()

func _layout() -> void:
	var panel_height: float = 184.0 if introduction else 300.0
	panel.offset_left = 32 if size.x >= 1100 else 20
	panel.offset_right = -panel.offset_left
	panel.offset_bottom = -20
	panel.offset_top = -panel_height
	portrait.position = Vector2(48 if size.x >= 1100 else 24, size.y - panel_height - size.y * 0.5)
	portrait.size = Vector2(size.y / 3.0, size.y * 0.5)
	paper.position = Vector2(panel.offset_left, size.y + panel.offset_top)
	paper.size = Vector2(size.x - panel.offset_left * 2.0, -panel.offset_top + panel.offset_bottom)

func open_conversation(name_text: String, person_index: int, lines: Array[Dictionary], choices: Array[Dictionary], large: bool) -> void:
	person_name = name_text
	introduction = person_index < 0
	_layout()
	portrait.texture = null if introduction else PORTRAITS[person_index]
	close_button.text = "跳过开场　Esc" if introduction else "结束交谈　Esc"
	heading.visible = not introduction
	pages.clear()
	for line: Dictionary in lines:
		var remaining: String = line.text
		while not remaining.is_empty():
			var count: int = mini(48, remaining.length())
			if count < remaining.length():
				for index in range(count - 1, maxi(12, count / 2), -1):
					if remaining[index] in "。！？；，":
						count = index + 1
						break
			pages.append({"text": remaining.left(count), "narration": line.narration, "speaker": line.get("speaker", name_text)})
			remaining = remaining.substr(count).strip_edges()
	for child in topics.get_children():
		topics.remove_child(child)
		child.queue_free()
	for choice: Dictionary in choices:
		var button := Button.new()
		button.text = choice.text
		button.disabled = not choice.get("enabled", true)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size.y = 42
		button.pressed.connect(choice.action)
		topics.add_child(button)
	page_index = 0
	topic_scroll.scroll_vertical = 0
	apply_reading_size(large)
	show()
	_show_page()
	var focusables: Array[Control] = [next_button]
	for button: Button in topics.get_children():
		if not button.disabled:
			focusables.append(button)
	focusables.append(close_button)
	for index in focusables.size():
		var control: Control = focusables[index]
		control.focus_neighbor_top = control.get_path_to(focusables[posmod(index - 1, focusables.size())])
		control.focus_neighbor_bottom = control.get_path_to(focusables[(index + 1) % focusables.size()])
		control.focus_neighbor_left = control.focus_neighbor_top
		control.focus_neighbor_right = control.focus_neighbor_bottom
		control.focus_next = control.focus_neighbor_bottom
		control.focus_previous = control.focus_neighbor_top

func apply_reading_size(large: bool) -> void:
	body.add_theme_font_size_override("font_size", 28 if large else 22)
	speaker.add_theme_font_size_override("font_size", 35 if large else 28)
	theme.default_font_size = 25 if large else 20

func advance() -> void:
	if introduction and page_index == pages.size() - 1:
		closed.emit()
		return
	page_index = (page_index + 1) % pages.size()
	_show_page()

func _show_page() -> void:
	var page: Dictionary = pages[page_index]
	speaker.text = "现场记录" if page.narration else str(page.speaker)
	speaker.modulate = Color(1, 1, 1, 0.78) if page.narration else Color.WHITE
	body.text = page.text
	portrait.visible = not page.narration and portrait.texture != null
	next_button.text = "开始清点　E / Enter" if introduction and page_index == pages.size() - 1 else "继续　E / Enter"

func activate_focused() -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if focused is Button and is_ancestor_of(focused) and not focused.disabled:
		focused.pressed.emit()
	else:
		advance()
