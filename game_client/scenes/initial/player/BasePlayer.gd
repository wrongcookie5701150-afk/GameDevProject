# res://scenes/initial/player/BasePlayer.gd
class_name BasePlayer
extends CharacterBody2D

signal interaction_requested(player: BasePlayer)
signal interacted_with(target: Node)

@export var move_speed: float = 125.0
@export var movement_enabled: bool = true
@export var interaction_area_path: NodePath = ^"InteractionArea"

@onready var _interaction_area: Area2D = get_node_or_null(interaction_area_path) as Area2D

func _physics_process(_delta: float) -> void:
	if not movement_enabled:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var direction: Vector2 = Input.get_vector("Left", "Right", "Up", "Down")
	velocity = direction * move_speed
	move_and_slide()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE):
		interact()

func set_movement_enabled(enabled: bool) -> void:
	movement_enabled = enabled
	if not enabled:
		velocity = Vector2.ZERO

func interact() -> void:
	if not movement_enabled:
		return

	interaction_requested.emit(self)
	if not is_instance_valid(_interaction_area):
		return

	var candidates: Array[Node] = []

	# Collect overlapping interactable objects (Area2D from InteractObject)
	for target: Area2D in _interaction_area.get_overlapping_areas():
		var parent_node: Node = target.get_parent()
		if parent_node and parent_node.has_method("interact") and not candidates.has(parent_node):
			candidates.append(parent_node)

	# Also collect overlapping bodies (fallback)
	for target: Node2D in _interaction_area.get_overlapping_bodies():
		if target.has_method("interact") and not candidates.has(target):
			candidates.append(target)

	if candidates.is_empty():
		return

	var shape_node := _interaction_area.get_node_or_null("CollisionShape2D") as Node2D
	var ref_pos: Vector2 = shape_node.global_position if shape_node else _interaction_area.global_position
	var best_target: Node = candidates[0]
	var best_dist_sq: float = INF
	for c: Node in candidates:
		if c is Node2D:
			var c2d := c as Node2D
			if "visible" in c2d and not c2d.visible:
				continue
			var d_sq: float = ref_pos.distance_squared_to(c2d.global_position)
			if d_sq < best_dist_sq:
				best_dist_sq = d_sq
				best_target = c

	best_target.call("interact")
	interacted_with.emit(best_target)
