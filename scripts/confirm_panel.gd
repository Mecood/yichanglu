extends ColorRect

# Same-family confirmation sheet replacing the engine ConfirmationDialog; keeps its small API.
const GameUI := preload("res://scripts/game_ui.gd")

signal confirmed
signal canceled

var exclusive: bool = true
var title: String = "":
	set(value):
		title = value
		if is_instance_valid(title_label):
			title_label.text = value
var dialog_text: String = "":
	set(value):
		dialog_text = value
		if is_instance_valid(text_label):
			text_label.text = value
		_layout()
var ok_button_text: String = "确定":
	set(value):
		ok_button_text = value
		if is_instance_valid(ok_button):
			ok_button.text = value
var cancel_button_text: String = "取消":
	set(value):
		cancel_button_text = value
		if is_instance_valid(cancel_button):
			cancel_button.text = value
var sheet := Control.new()
var title_label := Label.new()
var text_label := Label.new()
var buttons := BoxContainer.new()
var ok_button := Button.new()
var cancel_button := Button.new()
var body := VBoxContainer.new()

func _init() -> void:
	color = GameUI.CONFIRM_SHADE
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sheet)
	GameUI.paper_layers(sheet, "panel")
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 32)
	sheet.add_child(margin)
	body.add_theme_constant_override("separation", 18)
	margin.add_child(body)
	title_label.add_theme_font_override("font", GameUI.Art.font(true))
	title_label.add_theme_font_size_override("font_size", 22)
	body.add_child(title_label)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(text_label)
	buttons.add_theme_constant_override("separation", 22)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(buttons)
	for button: Button in [cancel_button, ok_button]:
		button.custom_minimum_size = Vector2(292, 48)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		buttons.add_child(button)
	cancel_button.pressed.connect(_cancel)
	ok_button.pressed.connect(func() -> void:
		hide()
		confirmed.emit())
	resized.connect(_layout)

func _ready() -> void:
	title_label.text = title
	text_label.text = dialog_text
	ok_button.text = ok_button_text
	cancel_button.text = cancel_button_text

func get_ok_button() -> Button:
	return ok_button

func get_cancel_button() -> Button:
	return cancel_button

func popup_centered(_size: Vector2i = Vector2i.ZERO) -> void:
	show()
	_layout()
	cancel_button.grab_focus()

func _cancel() -> void:
	hide()
	canceled.emit()

func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		_cancel()

func _layout() -> void:
	if not is_inside_tree():
		return
	var area := get_rect().size
	var width := minf(680.0, area.x - 48.0)
	# Two 292px buttons need 606px; narrower sheets stack them so neither label is clipped.
	buttons.vertical = width < 670.0
	for button: Button in [cancel_button, ok_button]:
		button.custom_minimum_size.x = width - 64.0 if buttons.vertical else 292.0
	# Measure the wrapped warning at the real text width so the sheet only grows as far as its words need.
	text_label.custom_minimum_size.x = width - 64.0
	text_label.size_flags_vertical = Control.SIZE_FILL
	var needed: float = title_label.get_combined_minimum_size().y + text_label.get_line_count() * text_label.get_line_height() + buttons.get_combined_minimum_size().y + 36.0 + 64.0
	var height := clampf(maxf(needed, 220.0), 220.0, area.y - 48.0)
	sheet.position = ((area - Vector2(width, height)) * 0.5).round()
	sheet.size = Vector2(width, height)
