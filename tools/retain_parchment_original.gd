@tool
extends EditorPlugin

# Godot normally packs only the texture import; retain the accepted original too.
class OriginalPaper extends EditorExportPlugin:
	func _get_name() -> String:
		return "OriginalPaper"
	func _export_file(path: String, _type: String, _features: PackedStringArray) -> void:
		if path == "res://assets/art/ui/parchment-scroll-v2.png":
			add_file(path, FileAccess.get_file_as_bytes(path), false)

var exporter := OriginalPaper.new()
func _enter_tree() -> void:
	add_export_plugin(exporter)
func _exit_tree() -> void:
	remove_export_plugin(exporter)
