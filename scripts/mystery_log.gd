extends RefCounted

# Current mysteries shown first in the journal: a question, the clues the player has met, and two soft hints
# that open only when the player asks to think it through. Status: unsolved -> ready (clues complete) -> solved.
const STATUSES := ["unsolved", "ready", "solved"]

var cards: Array[Dictionary] = []

func add_card(id: String, title: String, hints: Array = []) -> Dictionary:
	var existing := card(id)
	if not existing.is_empty():
		return existing
	var entry := {"id": id, "title": title, "status": "unsolved", "clues": [], "soft_hints": (hints + ["", ""]).slice(0, 2), "hints_shown": 0}
	cards.append(entry)
	return entry

func card(id: String) -> Dictionary:
	for entry: Dictionary in cards:
		if entry.id == id:
			return entry
	return {}

func add_clue(id: String, clue: String) -> void:
	var entry := card(id)
	if not entry.is_empty() and clue not in entry.clues:
		entry.clues.append(clue)

func set_status(id: String, status: String) -> bool:
	var entry := card(id)
	if entry.is_empty() or status not in STATUSES:
		return false
	entry.status = status
	return true

# "梳理思路": reveal one more soft hint; returns the hint text, or "" when none are left.
func reveal_hint(id: String) -> String:
	var entry := card(id)
	if entry.is_empty() or entry.status == "solved":
		return ""
	var hints: Array = entry.soft_hints.filter(func(text: String) -> bool: return not text.is_empty())
	if entry.hints_shown >= hints.size():
		return ""
	entry.hints_shown += 1
	return hints[entry.hints_shown - 1]

func shown_hints(id: String) -> Array:
	var entry := card(id)
	return [] if entry.is_empty() else entry.soft_hints.slice(0, entry.hints_shown)

func open_cards() -> Array[Dictionary]:
	return cards.filter(func(entry: Dictionary) -> bool: return entry.status != "solved")

func to_data() -> Dictionary:
	return {"cards": cards.duplicate(true)}

func from_data(data: Variant) -> void:
	cards.clear()
	if not valid_data(data):
		return
	for row: Dictionary in data.cards:
		var entry := add_card(str(row.id), str(row.title), row.get("soft_hints", []))
		entry.status = str(row.get("status", "unsolved")) if str(row.get("status")) in STATUSES else "unsolved"
		for clue: Variant in row.get("clues", []):
			add_clue(entry.id, str(clue))
		entry.hints_shown = clampi(int(row.get("hints_shown", 0)), 0, 2)

static func valid_data(data: Variant) -> bool:
	if not data is Dictionary or not data.get("cards") is Array:
		return false
	for row: Variant in data.cards:
		if not row is Dictionary or not row.get("id") is String or not row.get("title") is String:
			return false
	return true
