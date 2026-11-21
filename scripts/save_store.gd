extends RefCounted

const Prologue := preload("res://scripts/prologue.gd")
const ChapterOne := preload("res://scripts/chapter_one.gd")
const FirstVerification := preload("res://scripts/first_verification.gd")
const District := preload("res://scripts/district.gd")
const InvestigationLog := preload("res://scripts/investigation_log.gd")
const Reservoir := preload("res://scripts/reservoir.gd")
const Station := preload("res://scripts/station.gd")
# Format 4 adds the party (loadout, skills, overload) and current mysteries; 1-3 still load with defaults.
const FORMAT_VERSION: int = 4
const MAX_SAVE_BYTES: int = 262144

var path: String
var error: String = ""

func _init(file_path: String) -> void:
	path = file_path

func load_progress() -> Dictionary:
	var primary := _read(path)
	if primary.status == "valid":
		return primary
	var backup := _read(path + ".bak")
	if backup.status == "valid":
		backup.status = "backup"
		return backup
	return {"status": "missing" if primary.status == "missing" and backup.status == "missing" else "corrupt", "data": {}}

func _read(file_path: String) -> Dictionary:
	if not FileAccess.file_exists(file_path):
		return {"status": "missing", "data": {}}
	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null or file.get_length() > MAX_SAVE_BYTES:
		return {"status": "corrupt", "data": {}}
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK:
		return {"status": "corrupt", "data": {}}
	var wrapper: Variant = parser.data
	if not wrapper is Dictionary or not wrapper.get("payload") is String:
		return {"status": "corrupt", "data": {}}
	var version: Variant = wrapper.get("version")
	if not (version is int or version is float) or int(version) != version or int(version) not in [1, 2, 3, FORMAT_VERSION]:
		return {"status": "corrupt", "data": {}}
	var body: String = wrapper.payload
	if wrapper.get("checksum") != body.sha256_text():
		return {"status": "corrupt", "data": {}}
	if parser.parse(body) != OK:
		return {"status": "corrupt", "data": {}}
	var data: Variant = parser.data
	return {"status": "valid", "data": data} if valid_data(data) else {"status": "corrupt", "data": {}}

func valid_data(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	if data.has("party") and not preload("res://scripts/party_system.gd").valid_data(data.party):
		return false
	if data.has("mysteries") and not preload("res://scripts/mystery_log.gd").valid_data(data.mysteries):
		return false
	for key in ["old_record_found", "meter_parts_collected", "player_has_spatial_meter", "ending_returned"]:
		if not data.get(key) is bool:
			return false
	if data.get("entrance_mode") not in ["natural", "stabilized", "sealed"] or data.get("current_exit") not in ["B", "M", "O"]:
		return false
	var component: Variant = data.get("handling_component_location")
	if component not in ["unissued", "inventory", "installed"]:
		return false
	if (data.entrance_mode != "natural") != (component == "installed"):
		return false
	if component != "unissued" and not data.old_record_found:
		return false
	if data.player_has_spatial_meter and not data.meter_parts_collected:
		return false
	if data.ending_returned and not data.old_record_found:
		return false
	# v0.3 文件没有地区字段，读取后由场景补默认值，保留原调查进度。
	if data.has("district"):
		if not District.valid_data(data.district):
			return false
	if data.get("region", "district") not in ["district", "reservoir", "station"]:
		return false
	if data.has("reservoir") and not Reservoir.valid_data(data.reservoir):
		return false
	if data.has("station") and not Station.valid_data(data.station):
		return false
	var upgraded: Variant = data.get("spatial_meter_upgraded", false)
	if not upgraded is bool:
		return false
	if upgraded and (not data.player_has_spatial_meter or not data.get("reservoir", {}).get("service", {}).get("cache_taken", false)):
		return false
	if not data.get("monitor_installed", false) is bool:
		return false
	if data.get("monitor_installed", false) and not data.get("district", {}).get("hoist", {}).get("module_taken", false):
		return false
	if data.get("region", "district") == "reservoir":
		if not data.has("reservoir") or not (data.old_record_found or data.get("district", {}).get("archive_found", false)):
			return false
	if data.get("region", "district") == "station" and not (data.has("station") and data.get("reservoir", {}).get("archive_found", false)):
		return false
	if data.get("selected_tool") not in ["marker", "meter", "emitter", "none"] or (data.selected_tool == "meter" and not data.player_has_spatial_meter):
		return false
	if data.selected_tool == "emitter" and data.get("station", {}).get("disposition", "unresolved") != "research":
		return false
	var player: Variant = data.get("player")
	if not _point_valid(player) or not player.get("flashlight") is bool:
		return false
	var coordinate_region: String = "station" if player.x >= 6000.0 else ("reservoir" if player.x >= 3000.0 else "district")
	if coordinate_region != data.get("region", "district"):
		return false
	var markers: Variant = data.get("markers")
	if not markers is Array or markers.size() > 3:
		return false
	var ids: Array = []
	for marker: Variant in markers:
		if not _point_valid(marker) or not (marker.get("id") is int or marker.get("id") is float):
			return false
		var id: float = float(marker.id)
		if not is_finite(id) or id != float(int(id)) or int(id) not in [1, 2, 3] or int(id) in ids:
			return false
		ids.append(int(id))
	if data.has("opening"):
		if not Prologue.valid_data(data.opening):
			return false
		var point: Variant = data.opening.get("player")
		if not point is Dictionary:
			return false
		for axis: String in ["x", "y"]:
			if not (point.get(axis) is int or point.get(axis) is float) or not is_finite(float(point[axis])):
				return false
		if not Prologue.SAVE_RECT.grow(-12).has_point(Vector2(point.x, point.y)):
			return false
	var log_data: Variant = data.get("investigation")
	if not log_data is Dictionary or not log_data.get("facts") is Dictionary:
		return false
	# Permanent handoffs reserve their own slots; ordinary facts keep their capacity.
	var opened: bool = log_data.facts.has(InvestigationLog.COURTYARD_GATE_FACT)
	var delivered: int = 0
	for fact: String in InvestigationLog.MATERIAL_FACTS + InvestigationLog.MAINLINE_FACTS + InvestigationLog.CHAPTER_FACTS.keys():
		delivered += int(log_data.facts.has(fact))
	if log_data.facts.size() - int(opened) - delivered > 128 or (opened and not log_data.facts.has("visited_O")):
		return false
	for key: Variant in log_data.facts:
		if not key is String or not log_data.facts[key] is String or log_data.facts[key].length() > 2048:
			return false
	if not log_data.get("passages") is Array or log_data.passages.size() > 12:
		return false
	for row: Variant in log_data.passages:
		if not row is String or row.length() > 512:
			return false
	if not log_data.get("condition_counts") is Dictionary or not log_data.get("returns_seen") is Array:
		return false
	for source: Variant in log_data.returns_seen:
		if source not in ["B", "O"]:
			return false
	for value: Variant in [log_data.get("total_passages"), log_data.condition_counts.get("on"), log_data.condition_counts.get("off")]:
		if not (value is int or value is float) or not is_finite(float(value)) or value < 0 or value > 1000000000 or float(int(value)) != float(value):
			return false
	if data.has("district") and data.district.shared_evidence and log_data.total_passages < 1:
		return false
	for fact: String in InvestigationLog.MATERIAL_FACTS:
		if log_data.facts.has(fact):
			if not (data.old_record_found or data.get("district", {}).get("archive_found", false)):
				return false
			if fact == "lan_materials" and not data.get("district", {}).get("met_lan", false):
				return false
			if fact == "keeper_materials" and not data.get("reservoir", {}).get("met_keeper", false):
				return false
	if log_data.facts.has("shen_handover"):
		if not log_data.facts.has("keeper_materials") or not data.get("reservoir", {}).get("archive_found", false) or not data.get("station", {}).get("met_shen", false) or not data.get("station", {}).get("records_read", false):
			return false
	for fact: String in InvestigationLog.MAINLINE_FACTS:
		if log_data.facts.has(fact) and log_data.facts[fact].strip_edges().is_empty():
			return false
	var prerequisites := {"help_dispatched": "shen_handover", "help_courier": "help_dispatched", "contact_reply": "help_courier", "clearance_register": "contact_reply", "meeting_prepared": "clearance_register", "meeting_notified": "meeting_prepared", "liaison_met": "meeting_notified", "object_provenance": "liaison_met", "perception_verified": "object_provenance"}
	for fact: String in prerequisites:
		if log_data.facts.has(fact) and not log_data.facts.has(prerequisites[fact]):
			return false
	if not ChapterOne.valid_data(data.get("chapter_one", ChapterOne.DEFAULTS), log_data.facts):
		return false
	if not FirstVerification.valid_data(data.get("verification", FirstVerification.DEFAULTS), log_data.facts):
		return false
	if data.get("verification", {}).get("active", false) and data.get("region", "district") != "reservoir":
		return false
	if data.has("opening") and not data.opening.departed:
		if data.get("region", "district") != "district" or data.current_exit != "B" or data.old_record_found or data.meter_parts_collected or data.selected_tool != "marker" or not markers.is_empty() or not log_data.facts.is_empty() or log_data.total_passages != 0 or not log_data.returns_seen.is_empty():
			return false
		for state: String in ["district", "reservoir", "station"]:
			var defaults: Dictionary = {"district": District.DEFAULTS, "reservoir": Reservoir.DEFAULTS, "station": Station.DEFAULTS}[state]
			if data.get(state, defaults) != defaults:
				return false
	return log_data.passages.size() <= log_data.total_passages and log_data.condition_counts.on + log_data.condition_counts.off <= log_data.total_passages

func _point_valid(point: Variant) -> bool:
	if not point is Dictionary:
		return false
	for key in ["x", "y"]:
		if not (point.get(key) is int or point.get(key) is float) or not is_finite(float(point[key])):
			return false
	return (point.x >= 14 and point.x <= 2586 or point.x >= 3014 and point.x <= 5586 or point.x >= 6014 and point.x <= 8586) and point.y >= 14 and point.y <= 1786

func write_progress(data: Dictionary) -> bool:
	error = ""
	if not valid_data(data):
		error = "存档状态未通过校验，已保留原文件。"
		return false
	var directory := ProjectSettings.globalize_path(path.get_base_dir())
	var result := DirAccess.make_dir_recursive_absolute(directory)
	if result != OK:
		error = "无法创建存档目录：" + error_string(result)
		return false
	var body := JSON.stringify(data)
	var encoded := JSON.stringify({"version": FORMAT_VERSION, "payload": body, "checksum": body.sha256_text()})
	if encoded.to_utf8_buffer().size() > MAX_SAVE_BYTES:
		error = "存档内容超过大小限制，已保留原文件。"
		return false
	if not _write_file(path + ".tmp", encoded):
		return false
	if _read(path + ".tmp").status != "valid":
		error = "临时存档校验失败，已保留原文件。"
		return false
	if _read(path).status == "valid":
		if not _write_file(path + ".bak.tmp", FileAccess.get_file_as_string(path)):
			return false
		if not _replace(path + ".bak.tmp", path + ".bak"):
			return false
	return _replace(path + ".tmp", path)

func _write_file(file_path: String, text: String) -> bool:
	var file := FileAccess.open(file_path, FileAccess.WRITE)
	if file == null:
		error = "无法写入存档：" + error_string(FileAccess.get_open_error())
		return false
	file.store_string(text)
	file.flush()
	var result := file.get_error()
	file.close()
	if result != OK:
		error = "存档写入失败：" + error_string(result)
	return result == OK

func _replace(source: String, target: String) -> bool:
	var result := DirAccess.rename_absolute(ProjectSettings.globalize_path(source), ProjectSettings.globalize_path(target))
	if result != OK:
		error = "无法替换存档，已保留旧文件：" + error_string(result)
	return result == OK
