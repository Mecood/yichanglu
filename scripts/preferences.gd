extends RefCounted

const Art := preload("res://scripts/art.gd")
const DEFAULTS := {"master": 0.9, "sfx": 0.9, "ambience": 0.65, "fullscreen": false, "reduced_motion": false, "large_text": false, "lead_guide": true, "sight_toggle": false}
var values: Dictionary = DEFAULTS.duplicate()
var path: String
var error: String = ""

func _init(file_path: String) -> void:
	path = file_path
	var config := ConfigFile.new()
	var result := config.load(path)
	if result == ERR_FILE_NOT_FOUND:
		return
	if result != OK:
		error = "设置文件无法读取，使用默认设置。调查存档未改变。"
		return
	for key: String in DEFAULTS:
		var value: Variant = config.get_value("preferences", key, DEFAULTS[key])
		if not update(key, value):
			error = "部分设置无效，已保留对应默认值。"

func update(key: String, value: Variant) -> bool:
	if key not in DEFAULTS:
		return false
	if DEFAULTS[key] is bool:
		if not value is bool:
			return false
	elif not (value is int or value is float) or not is_finite(float(value)) or value < 0.0 or value > 1.0:
		return false
	values[key] = value
	return true

func save() -> bool:
	var config := ConfigFile.new()
	for key: String in DEFAULTS:
		config.set_value("preferences", key, values[key])
	var result := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	if result == OK:
		result = config.save(path + ".tmp")
	if result == OK:
		result = DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), ProjectSettings.globalize_path(path))
	error = "设置已保存。" if result == OK else "设置暂未保存：" + error_string(result)
	return result == OK

func apply() -> void:
	for name: String in ["Master", "SFX", "Ambience"]:
		var key: String = {"Master": "master", "SFX": "sfx", "Ambience": "ambience"}[name]
		var index := AudioServer.get_bus_index(name)
		var gain: float = float(values[key])
		AudioServer.set_bus_mute(index, gain <= 0.0)
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(gain * gain, 0.0001)) + {"Master": 0.0, "SFX": -12.0, "Ambience": -18.0}[name])
	Art.reduced_motion = values.reduced_motion
	if DisplayServer.get_name() != "headless":
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if values.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != mode:
			DisplayServer.window_set_mode(mode)
