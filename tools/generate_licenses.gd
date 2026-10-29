extends SceneTree

func _initialize() -> void:
	var file := FileAccess.open("res://LICENSES.txt", FileAccess.WRITE)
	if file == null:
		quit(1)
		return
	file.store_string("异域调查录 — 引擎与第三方组件许可\nGenerated from Godot " + Engine.get_version_info().string + "\n\n")
	file.store_string(Engine.get_license_text())
	file.store_string("\n\nThird-party component notices supplied by this Godot build:\n\n")
	var notices := Engine.get_license_info()
	for name: String in notices:
		file.store_string(name + "\n" + str(notices[name]) + "\n\n")
	file.close()
	print("Saved engine notices: LICENSES.txt")
	quit()
