extends SceneTree

# A family contrast (WCAG ratio): body text >= 5.5:1 and secondary text >= 4.5:1 against the darkest
# fibre of each paper tile, plus button / disabled states on their solid fills.
const GameUI := preload("res://scripts/game_ui.gd")

var failures: int = 0

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)

func _channel(value: float) -> float:
	return value / 12.92 if value <= 0.04045 else pow((value + 0.055) / 1.055, 2.4)

func _luminance(color: Color) -> float:
	return 0.2126 * _channel(color.r) + 0.7152 * _channel(color.g) + 0.0722 * _channel(color.b)

func _ratio(a: Color, b: Color) -> float:
	var la := _luminance(a)
	var lb := _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)

func _darkest(texture: Texture2D) -> Color:
	var image := texture.get_image()
	if image.is_compressed():
		image.decompress()
	var darkest := Color.WHITE
	for y in range(0, image.get_height(), 3):
		for x in range(0, image.get_width(), 3):
			var pixel := image.get_pixel(x, y)
			if pixel.a > 0.99 and _luminance(pixel) < _luminance(darkest):
				darkest = pixel
	return darkest

func _initialize() -> void:
	var theme := GameUI.theme()
	var ink: Color = theme.get_color("font_color", "Label")
	for entry: Array in [["panel", GameUI.PANEL_TILE], ["parchment", GameUI.PARCH_TILE]]:
		var paper := _darkest(entry[1])
		print("UI contrast %s darkest=%s ink=%.3f secondary=%.3f" % [entry[0], paper.to_html(false), _ratio(ink, paper), _ratio(GameUI.SECOND, paper)])
		_check(_ratio(ink, paper) >= 5.5, "%s body ink >= 5.5:1 on darkest fibre" % entry[0])
		_check(_ratio(GameUI.SECOND, paper) >= 4.5, "%s secondary text >= 4.5:1 on darkest fibre" % entry[0])
	_check(_ratio(theme.get_color("default_color", "RichTextLabel"), GameUI.TEX_BASE) >= 5.5, "RichText ink readable on paper base")
	for state: String in ["normal", "hover", "pressed"]:
		var fill := (theme.get_stylebox(state, "Button") as StyleBoxFlat).bg_color
		_check(_ratio(theme.get_color("font_color", "Button"), fill) >= 5.5, "button %s text >= 5.5:1" % state)
	var disabled := (theme.get_stylebox("disabled", "Button") as StyleBoxFlat).bg_color
	# SPEC disabled pair #68635B on #AAA69E is 2.46:1 (WCAG exempts inactive controls); keep it from getting fainter.
	_check(_ratio(theme.get_color("font_disabled_color", "Button"), disabled) >= 2.4, "disabled button text keeps the SPEC contrast")
	_check(theme.get_stylebox("focus", "Button").get_script() == preload("res://scripts/focus_box.gd"), "keyboard focus uses the outline-plus-underline shape")
	print("UI contrast: %d failures" % failures)
	quit(1 if failures > 0 else 0)
