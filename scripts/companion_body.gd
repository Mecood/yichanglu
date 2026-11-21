extends Node2D

# Minimal companion body: follows the leader at a spacing, or carries out a CompanionCommand
# ({"type": "move_to" | "hold" | "follow" | "suppress", "point": Vector2, "target": Node2D}).
const PuzzleActor := preload("res://scripts/puzzle_actor.gd")
const COMMANDS := ["move_to", "hold", "follow", "suppress"]

var member_id: String = ""
var leader: Node2D
var speed: float = 190.0
var spacing: float = 56.0
var command: Dictionary = {"type": "follow"}
var walkable: Callable = func(_point: Vector2) -> bool: return true

func _init(id: String = "", tags: Array = []) -> void:
	member_id = id
	PuzzleActor.register(self, tags)

func give(order: Dictionary) -> bool:
	if str(order.get("type", "")) not in COMMANDS:
		return false
	if order.type in ["move_to"] and not order.get("point") is Vector2:
		return false
	if order.type == "suppress" and not is_instance_valid(order.get("target")):
		return false
	command = order.duplicate()
	return true

func mode() -> String:
	return {"follow": "follow", "move_to": "interact", "hold": "hold", "suppress": "interact"}[command.type]

func step(delta: float) -> void:
	var goal := global_position
	match command.type:
		"follow":
			if is_instance_valid(leader) and global_position.distance_to(leader.global_position) > spacing:
				goal = leader.global_position + (global_position - leader.global_position).normalized() * spacing
		"move_to":
			goal = command.point
		"suppress":
			if is_instance_valid(command.target):
				var target: Node2D = command.target
				goal = target.global_position + (global_position - target.global_position).normalized() * 90.0
				if target.has_method("take_damage") and global_position.distance_to(target.global_position) <= 110.0:
					target.take_damage(20.0 * delta, ["combat_suppress"])
	var next := global_position.move_toward(goal, speed * delta)
	if walkable.call(next):
		global_position = next

func _physics_process(delta: float) -> void:
	step(delta)
