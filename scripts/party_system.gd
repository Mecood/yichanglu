extends RefCounted

# PartyState: every member's stats, equipment, skills and command mode. Phase one has only the investigator,
# but the player's overload, loadout and skills are read and saved through here.
const LoadoutSystem := preload("res://scripts/loadout_system.gd")
const SkillSystem := preload("res://scripts/skill_system.gd")
const ROLES := ["investigator", "combat", "engineer", "occult"]
const MODES := ["lead", "follow", "hold", "interact"]

var members: Array[Dictionary] = []

func _init() -> void:
	reset()

static func make_member(id: String, member_name: String, role: String, mode: String = "follow") -> Dictionary:
	var loadout := LoadoutSystem.new()
	var skills := SkillSystem.new()
	if role != "investigator":
		loadout.tool_slots = ["", "", ""]
		skills.unlocked = []
	return {"id": id, "name": member_name, "role": role, "hp": 100.0, "max_hp": 100.0, "overload": 0.0, "max_overload": 100.0, "loadout": loadout, "skills": skills, "mode": mode, "unlocked": true}

func reset() -> void:
	members.clear()
	members.append(make_member("investigator", "调查员", "investigator", "lead"))

func lead() -> Dictionary:
	for member: Dictionary in members:
		if member.mode == "lead":
			return member
	return members[0]

func member(id: String) -> Dictionary:
	for entry: Dictionary in members:
		if entry.id == id:
			return entry
	return {}

func add_member(id: String, member_name: String, role: String) -> Dictionary:
	if not member(id).is_empty() or role not in ROLES:
		return member(id)
	var entry := make_member(id, member_name, role)
	members.append(entry)
	return entry

func active_members() -> Array[Dictionary]:
	return members.filter(func(entry: Dictionary) -> bool: return entry.unlocked)

# The HUD only shows a party strip once someone actually travels with the investigator.
func shows_party_hud() -> bool:
	return active_members().size() >= 2

func set_mode(id: String, mode: String) -> bool:
	var entry := member(id)
	if entry.is_empty() or mode not in MODES or (mode == "lead" and entry.role != "investigator"):
		return false
	entry.mode = mode
	return true

func to_data() -> Dictionary:
	var rows: Array = []
	for entry: Dictionary in members:
		rows.append({"id": entry.id, "name": entry.name, "role": entry.role, "hp": entry.hp, "max_hp": entry.max_hp, "overload": entry.overload, "max_overload": entry.max_overload, "loadout": entry.loadout.to_data(), "skills": entry.skills.to_data(), "mode": entry.mode, "unlocked": entry.unlocked})
	return {"members": rows}

# Unknown or old saves (format 3 and earlier have no party) fall back to the default single investigator.
func from_data(data: Variant) -> void:
	reset()
	if not valid_data(data):
		return
	members.clear()
	for row: Dictionary in data.members:
		var entry := make_member(str(row.id), str(row.get("name", row.id)), str(row.role), str(row.get("mode", "follow")))
		for key: String in ["hp", "max_hp", "overload", "max_overload"]:
			entry[key] = clampf(float(row.get(key, entry[key])), 0.0, 1000.0)
		entry.overload = clampf(entry.overload, 0.0, entry.max_overload)
		entry.unlocked = bool(row.get("unlocked", true))
		entry.loadout.from_data(row.get("loadout", {}))
		entry.skills.from_data(row.get("skills", {}))
		members.append(entry)
	if members.filter(func(entry: Dictionary) -> bool: return entry.role == "investigator").is_empty():
		reset()

static func valid_data(data: Variant) -> bool:
	if not data is Dictionary or not data.get("members") is Array or data.members.is_empty():
		return false
	for row: Variant in data.members:
		if not row is Dictionary or not row.get("id") is String or str(row.get("role")) not in ROLES or str(row.get("mode", "follow")) not in MODES:
			return false
		if row.has("loadout") and not LoadoutSystem.valid_data(row.loadout):
			return false
	return true
