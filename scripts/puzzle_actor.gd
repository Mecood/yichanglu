extends RefCounted

# PuzzleActor: anything that may stand on, hold or trigger a mechanism — any party member, a pushable crate or a
# placed beacon. Mechanisms ask this helper instead of checking the player directly.
const GROUP := "puzzle_actors"
# Abilities a mechanism or threat can require or be countered by.
const ACTION_TAGS := ["heavy_lift", "tech_stabilize", "occult_seal", "combat_suppress"]

static func register(node: Node, tags: Array = [], weight: float = 1.0) -> void:
	node.add_to_group(GROUP)
	node.set_meta("action_tags", tags.duplicate())
	node.set_meta("actor_weight", weight)

static func tags(node: Node) -> Array:
	return node.get_meta("action_tags", [])

static func has_tag(node: Node, tag: String) -> bool:
	return tag in tags(node)

static func actor_position(node: Node) -> Vector2:
	return node.get_meta("actor_point") if node.has_meta("actor_point") else (node as Node2D).global_position

# Actors whose position lies within radius of point; optionally only those carrying a tag.
static func actors_near(tree: SceneTree, point: Vector2, radius: float, tag: String = "") -> Array[Node]:
	var found: Array[Node] = []
	for node: Node in tree.get_nodes_in_group(GROUP):
		if (tag.is_empty() or has_tag(node, tag)) and actor_position(node).distance_to(point) <= radius:
			found.append(node)
	return found

static func total_weight(actors: Array[Node]) -> float:
	var weight := 0.0
	for node: Node in actors:
		weight += float(node.get_meta("actor_weight", 1.0))
	return weight

# True when the actors present together cover every required tag (e.g. one engineer + one occultist).
static func satisfies(actors: Array[Node], required: Array) -> bool:
	for tag: String in required:
		if actors.filter(func(node: Node) -> bool: return has_tag(node, tag)).is_empty():
			return false
	return true
