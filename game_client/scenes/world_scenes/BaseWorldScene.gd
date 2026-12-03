# res://scenes/world_scenes/BaseWorldScene.gd
class_name BaseWorldScene
extends Node2D

signal tutorial_completed

@export var player_node: BasePlayer
var note_board_ui: Control

func _ready() -> void:
	setup_scene()

func setup_scene() -> void:
	if not player_node:
		player_node = find_child("Player", true, false) as BasePlayer

	if player_node and not player_node.interaction_requested.is_connected(_on_player_interacted):
		player_node.interaction_requested.connect(_on_player_interacted)

	_setup_inventory_ui()

func open_note_board() -> void:
	if not note_board_ui:
		var nb_controls: Array[Node] = find_children("NoteBoard", "Control", true, false)
		if not nb_controls.is_empty():
			note_board_ui = nb_controls[0] as Control
	if not note_board_ui:
		var nb_scene = load("res://scenes/initial/note_board.tscn")
		if nb_scene:
			note_board_ui = nb_scene.instantiate() as Control
			var canvas = find_child("CanvasLayer", true, false)
			if canvas:
				canvas.add_child(note_board_ui)
			else:
				var new_canvas: CanvasLayer = CanvasLayer.new()
				new_canvas.name = "NoteBoardCanvas"
				add_child(new_canvas)
				new_canvas.add_child(note_board_ui)
	if note_board_ui:
		if note_board_ui.has_signal("closed") and not note_board_ui.closed.is_connected(_on_note_board_closed):
			note_board_ui.closed.connect(_on_note_board_closed)
		var inv = get_node_or_null("/root/InventoryManager")
		if inv:
			inv.hide_inventory()
		if note_board_ui.has_method("open_board"):
			note_board_ui.open_board()
		else:
			note_board_ui.show()

func _on_note_board_closed() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv:
		inv.show_inventory()

func _setup_inventory_ui() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and inv.has_method("show_inventory"):
		inv.show_inventory()
	if find_child("InventoryBar", true, false):
		return
	var inv_scene: PackedScene = load("res://ui/overlays/inventory_bar.tscn")
	if not inv_scene:
		return
	var inv_ui: Control = inv_scene.instantiate() as Control
	if not inv_ui:
		return
	inv_ui.name = "InventoryBar"
	var canvas = find_child("CanvasLayer", true, false)
	if canvas:
		canvas.add_child(inv_ui)
	else:
		var new_canvas: CanvasLayer = CanvasLayer.new()
		new_canvas.name = "InventoryCanvas"
		add_child(new_canvas)
		new_canvas.add_child(inv_ui)

func trigger_event(event_id: StringName) -> void:
	if event_id == &"tutorial_finish":
		tutorial_completed.emit()

func _on_player_interacted(_player: BasePlayer) -> void:
	# Override ฟังก์ชั่นนี้ในฉากย่อยเพื่อเช็กการโต้ตอบ
	pass

# ---------------------------------------------------------------------------
# OOP Playground State Persistence Hooks
# ---------------------------------------------------------------------------
func get_world_state_id() -> String:
	return scene_file_path if not scene_file_path.is_empty() else name

func capture_world_state() -> Dictionary:
	var data: Dictionary = {}
	if is_instance_valid(player_node):
		data["player_position"] = player_node.global_position
		if "last_direction" in player_node:
			data["player_facing"] = player_node.last_direction
	var custom: Dictionary = _capture_custom_world_state()
	for k in custom.keys():
		data[k] = custom[k]
	return data

func apply_world_state(state: Dictionary) -> void:
	if state.is_empty():
		return
	if is_instance_valid(player_node) and state.has("player_position"):
		var saved_pos: Variant = state["player_position"]
		if saved_pos is Vector2:
			player_node.global_position = saved_pos
	if is_instance_valid(player_node) and state.has("player_facing") and "last_direction" in player_node:
		player_node.last_direction = state["player_facing"]
	_apply_custom_world_state(state)

func save_playground_state() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state:
		inv.playground_state.save_world(get_world_state_id(), capture_world_state())

func restore_playground_state() -> bool:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state:
		var key: String = get_world_state_id()
		if inv.playground_state.has_world(key):
			apply_world_state(inv.playground_state.load_world(key))
			return true
	return false

func _capture_custom_world_state() -> Dictionary:
	return {}

func _apply_custom_world_state(_state: Dictionary) -> void:
	pass
