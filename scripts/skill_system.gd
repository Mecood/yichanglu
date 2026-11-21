extends RefCounted

# A member's abilities from data/skills.json: unlocked state, cooldowns and overload cost checks.
const SKILLS_PATH := "res://data/skills.json"
const DEFAULT_UNLOCKED := ["spirit_sight", "focus_beam"]

static var _skills: Dictionary = {}

var unlocked: Array = DEFAULT_UNLOCKED.duplicate()
var cooldowns: Dictionary = {}

static func skills() -> Dictionary:
	if _skills.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SKILLS_PATH))
		_skills = parsed if parsed is Dictionary else {}
	return _skills

static func skill(id: String) -> Dictionary:
	return skills().get(id, {})

func is_unlocked(id: String) -> bool:
	return id in unlocked

# Unlock every skill whose unlock_flag is in the given story flags; returns the newly unlocked ids.
func unlock_by_flags(flags: Array) -> Array:
	var added: Array = []
	for id: String in skills():
		var flag: String = str(skill(id).get("unlock_flag", ""))
		if not flag.is_empty() and flag in flags and not is_unlocked(id):
			unlocked.append(id)
			added.append(id)
	return added

func can_use_skill(id: String, overload: float = 0.0, max_overload: float = 100.0) -> bool:
	if not is_unlocked(id) or float(cooldowns.get(id, 0.0)) > 0.0:
		return false
	return skill(id).get("kind") == "passive" or overload + float(skill(id).get("overload_cost", 0.0)) <= max_overload or id == "spirit_sight"

func use_skill(id: String, overload: float = 0.0, max_overload: float = 100.0) -> bool:
	if not can_use_skill(id, overload, max_overload):
		return false
	var cooldown: float = float(skill(id).get("cooldown", 0.0))
	if cooldown > 0.0:
		cooldowns[id] = cooldown
	return true

func tick(delta: float) -> void:
	for id: String in cooldowns.keys():
		cooldowns[id] = maxf(0.0, float(cooldowns[id]) - delta)
		if cooldowns[id] <= 0.0:
			cooldowns.erase(id)

func to_data() -> Dictionary:
	return {"unlocked": unlocked.duplicate()}

func from_data(data: Variant) -> void:
	unlocked = DEFAULT_UNLOCKED.duplicate()
	cooldowns = {}
	if data is Dictionary and data.get("unlocked") is Array:
		for id: Variant in data.unlocked:
			if skills().has(str(id)) and not is_unlocked(str(id)):
				unlocked.append(str(id))
