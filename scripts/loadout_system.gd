extends RefCounted

# One member's equipment: a light, three tool slots (keys 1/2/3) and two relic slots. Effects are read from
# data/items.json through the query methods below; nothing else hard-codes item behaviour.
const ITEMS_PATH := "res://data/items.json"
const DEFAULT_LIGHT := "investigator_flashlight"
const DEFAULT_TOOLS := ["anchor_beacon", "anomaly_scanner", ""]

static var _items: Dictionary = {}

var light_slot: String = DEFAULT_LIGHT
var tool_slots: Array = DEFAULT_TOOLS.duplicate()
var relic_slots: Array = ["", ""]
var owned_relics: Array = []

static func items() -> Dictionary:
	if _items.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ITEMS_PATH))
		_items = parsed if parsed is Dictionary else {}
	return _items

static func item(id: String) -> Dictionary:
	return items().get(id, {})

func has_relic(id: String) -> bool:
	return id in relic_slots

func owns_relic(id: String) -> bool:
	return id in owned_relics

func grant_relic(id: String) -> void:
	if item(id).get("slot") == "relic" and not owns_relic(id):
		owned_relics.append(id)

# Equip an owned relic into the first free slot (or the given slot). Returns false when not possible.
func equip_relic(id: String, slot: int = -1) -> bool:
	if not owns_relic(id) or has_relic(id):
		return false
	var index: int = slot if slot >= 0 else relic_slots.find("")
	if index < 0 or index >= relic_slots.size():
		return false
	relic_slots[index] = id
	return true

func unequip_relic(id: String) -> bool:
	var index: int = relic_slots.find(id)
	if index < 0:
		return false
	relic_slots[index] = ""
	return true

func equipped_relics() -> Array:
	return relic_slots.filter(func(id: String) -> bool: return not id.is_empty())

# Product of every equipped relic's overload multiplier (1.0 with none).
func get_overload_multiplier() -> float:
	var multiplier := 1.0
	for id: String in equipped_relics():
		multiplier *= float(item(id).get("overload_multiplier", 1.0))
	return multiplier

func whisper_threshold(base: float = 75.0) -> float:
	var threshold := base
	for id: String in equipped_relics():
		threshold += float(item(id).get("whisper_threshold_delta", 0.0))
	return threshold

func reveals(kind: String) -> bool:
	for id: String in equipped_relics():
		if kind in item(id).get("reveals", []):
			return true
	return false

func tool_in_slot(index: int) -> String:
	return str(tool_slots[index]) if index >= 0 and index < tool_slots.size() else ""

func light() -> Dictionary:
	return item(light_slot)

func focus_settings() -> Dictionary:
	return light().get("focus", {})

func beacon_capacity() -> int:
	return int(item("anchor_beacon").get("capacity", 3)) if "anchor_beacon" in tool_slots else 0

func to_data() -> Dictionary:
	return {"light_slot": light_slot, "tool_slots": tool_slots.duplicate(), "relic_slots": relic_slots.duplicate(), "owned_relics": owned_relics.duplicate()}

func from_data(data: Variant) -> void:
	light_slot = DEFAULT_LIGHT
	tool_slots = DEFAULT_TOOLS.duplicate()
	relic_slots = ["", ""]
	owned_relics = []
	if not data is Dictionary:
		return
	if item(str(data.get("light_slot", ""))).get("slot") == "light":
		light_slot = data.light_slot
	if data.get("tool_slots") is Array and data.tool_slots.size() == 3:
		tool_slots = data.tool_slots.map(func(id: Variant) -> String: return str(id) if item(str(id)).get("slot") == "tool" else "")
	if data.get("owned_relics") is Array:
		for id: Variant in data.owned_relics:
			grant_relic(str(id))
	if data.get("relic_slots") is Array and data.relic_slots.size() == 2:
		for index in 2:
			var id := str(data.relic_slots[index])
			if owns_relic(id) and not has_relic(id):
				relic_slots[index] = id

static func valid_data(data: Variant) -> bool:
	return data is Dictionary and data.get("tool_slots", []) is Array and data.get("relic_slots", []) is Array and data.get("owned_relics", []) is Array
