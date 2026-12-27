extends BaseWorldScene

## Act 1B Flashback Bedroom Exploration (v2.2 Flow Update):
## - Uses user-authored TutorialUI CanvasLayer & [x] close button directly (no forced checklist).
## - Controls Playground/InspectTutotial visibility strictly when near an InteractObject.
## - Prevents accidental [Spacebar] interaction when far from objects or while TutorialUI/modals are open.
## - Skips NoteBoard overhaul (opens existing NoteBoard as-is).
## - BookShelf grants March's business card -> ItemPickupShowcase -> unlocks Call March in [Tab] UniversalItemPanel.

const SCENE_03_PATH: String = "res://scenes/scene_03_incident/Scene_03_Incident.tscn"
const SCENE_04_PATH: String = "res://scenes/scene_04_investigation_intro/Scene_04_Investigation_Intro.tscn"
const UNIVERSAL_ITEM_PANEL_SCENE: PackedScene = preload("res://ui/overlays/universal_item_panel.tscn")
const ITEM_PICKUP_SHOWCASE_SCENE: PackedScene = preload("res://ui/overlays/item_pickup_showcase.tscn")
const MAY_THOUGHT_BUBBLE_SCENE: PackedScene = preload("res://ui/overlays/may_thought_bubble.tscn")
const FONT_THAI_REG: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Regular.ttf")
const FONT_THAI_BOLD: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")

const IDLE_CALL_UNLOCK_SEC: float = 10.0

@onready var playground: Playground = get_node_or_null("Playground") as Playground
@onready var tutorial_ui: CanvasLayer = get_node_or_null("TutorialUI") as CanvasLayer
@onready var tutorial_close_btn: Button = get_node_or_null("TutorialUI/Exit") as Button if get_node_or_null("TutorialUI/Exit") else get_node_or_null("TutorialUI/Button") as Button
@onready var present_time_transition: CanvasLayer = get_node_or_null("PresentTimeTransition") as CanvasLayer

var _tutorial_blink_timer: float = 0.0
var _restored_from_state: bool = false

var room_map: Node2D
var object_detail: Label

var _overlay_layer: CanvasLayer = null
var _may_thought_bubble: Control = null
var _universal_item_panel: Control = null
var _item_pickup_showcase: Control = null

var _nearby_object: InteractObject = null
var _nearby_objects: Array[InteractObject] = []
var _post_collect_idle_accum: float = 0.0
var _flashback_transitioning: bool = false
var _transition_layer: CanvasLayer = null

var _last_interact_frame: int = -1
var _last_interact_obj: InteractObject = null


func _ready() -> void:
	super._ready()

	room_map = get_node_or_null("Playground/Room")
	if not room_map:
		room_map = get_node_or_null("Playground/Map")
	player_node = get_node_or_null("Playground/Player") as BasePlayer
	if not player_node:
		player_node = find_child("Player", true, false) as BasePlayer

	if player_node:
		object_detail = player_node.get_node_or_null("ObjectDatail") as Label
	if not object_detail:
		object_detail = find_child("ObjectDatail", true, false) as Label
	if object_detail:
		object_detail.hide()

	process_mode = Node.PROCESS_MODE_PAUSABLE

	var inv := get_node_or_null("/root/InventoryManager")
	if inv and inv.has_method("hide_inventory"):
		inv.hide_inventory()

	var st: Object = _get_story_state()
	if st and "flashback_started" in st:
		st.flashback_started = true

	var restored: bool = restore_playground_state()
	_restored_from_state = restored
	if not restored:
		set_room_mood("night_tense", true)

	_connect_all_interact_objects()
	if not restored:
		_place_player_near_desktop()

	_setup_runtime_overlays()
	_setup_tutorial_ui()

	if playground:
		playground.set_inspect_tutorial_visible(false)

	if inv and inv.has_signal("panel_item_added") and not inv.panel_item_added.is_connected(_on_panel_item_added):
		inv.panel_item_added.connect(_on_panel_item_added)

	_evaluate_call_march_unlock()

	if has_node("/root/GlobalSettings"):
		if GlobalSettings.has_method("unlock_story_scene"):
			GlobalSettings.unlock_story_scene(2)
		GlobalSettings.preload_scene_async(SCENE_03_PATH)
		GlobalSettings.preload_scene_async(SCENE_04_PATH)

	if not TelemetryManager.active_timers.has("T01"):
		TelemetryManager.start_task_timer("T01")


func _exit_tree() -> void:
	super._exit_tree()
	var inv := get_node_or_null("/root/InventoryManager")
	if inv and inv.has_signal("panel_item_added") and inv.panel_item_added.is_connected(_on_panel_item_added):
		inv.panel_item_added.disconnect(_on_panel_item_added)


func _setup_runtime_overlays() -> void:
	if playground and playground.universal_item_panel:
		_universal_item_panel = playground.universal_item_panel
	if playground and playground.item_pickup_showcase:
		_item_pickup_showcase = playground.item_pickup_showcase

	_overlay_layer = CanvasLayer.new()
	_overlay_layer.name = "Scene02RuntimeOverlays"
	_overlay_layer.layer = 24
	add_child(_overlay_layer)

	if MAY_THOUGHT_BUBBLE_SCENE:
		_may_thought_bubble = MAY_THOUGHT_BUBBLE_SCENE.instantiate() as Control
		_overlay_layer.add_child(_may_thought_bubble)

	if not _universal_item_panel and UNIVERSAL_ITEM_PANEL_SCENE:
		_universal_item_panel = UNIVERSAL_ITEM_PANEL_SCENE.instantiate() as Control
		_overlay_layer.add_child(_universal_item_panel)
	if _universal_item_panel:
		if _universal_item_panel.has_signal("item_inspected") and not _universal_item_panel.is_connected("item_inspected", _on_item_inspected_in_panel):
			_universal_item_panel.connect("item_inspected", _on_item_inspected_in_panel)
		if _universal_item_panel.has_signal("panel_closed") and not _universal_item_panel.is_connected("panel_closed", _on_item_panel_closed):
			_universal_item_panel.connect("panel_closed", _on_item_panel_closed)
		if _universal_item_panel.has_signal("call_march_requested") and not _universal_item_panel.is_connected("call_march_requested", _on_call_march_requested):
			_universal_item_panel.connect("call_march_requested", _on_call_march_requested)

	if not _item_pickup_showcase and ITEM_PICKUP_SHOWCASE_SCENE:
		_item_pickup_showcase = ITEM_PICKUP_SHOWCASE_SCENE.instantiate() as Control
		_overlay_layer.add_child(_item_pickup_showcase)
	if _item_pickup_showcase:
		if _item_pickup_showcase.has_signal("showcase_closed") and not _item_pickup_showcase.is_connected("showcase_closed", _on_showcase_closed):
			_item_pickup_showcase.connect("showcase_closed", _on_showcase_closed)


func _setup_tutorial_ui() -> void:
	if not tutorial_ui:
		return
	tutorial_ui.layer = 30
	var task_panel := tutorial_ui.get_node_or_null("TaskObjective") as Control
	if task_panel:
		task_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if tutorial_close_btn and not tutorial_close_btn.pressed.is_connected(_close_tutorial_ui):
		tutorial_close_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tutorial_close_btn.focus_mode = Control.FOCUS_NONE
		tutorial_close_btn.pressed.connect(_close_tutorial_ui)
	# Only show TutorialUI once right after Cutscene 1 (never after exiting PC / returning to room)
	if _restored_from_state or _get_story_flag("scene02_tutorial_shown_once") or _get_story_flag("scene02_tutorial_dismissed"):
		tutorial_ui.hide()
	else:
		_set_story_flag("scene02_tutorial_shown_once", true)
		tutorial_ui.hide()
		_show_may_thought("ไฟล์งานโดนล็อกหมดเลย... ลองสำรวจห้องดูก่อน!", "shout")
		var scene_ref: WeakRef = weakref(self)
		get_tree().create_timer(2.0).timeout.connect(func() -> void:
			var s := scene_ref.get_ref() as Node
			if is_instance_valid(s) and s.get("tutorial_ui") and not bool(s.call("_get_story_flag", "scene02_tutorial_dismissed")):
				(s.get("tutorial_ui") as CanvasLayer).show()
		)


func _pulse_tutorial_exit_button() -> void:
	if not tutorial_close_btn or not tutorial_ui or not tutorial_ui.visible:
		return
	tutorial_close_btn.pivot_offset = tutorial_close_btn.size * 0.5
	var tw := create_tween()
	tw.tween_property(tutorial_close_btn, "modulate", Color(1.0, 0.85, 0.35, 1.0), 0.16)
	tw.parallel().tween_property(tutorial_close_btn, "scale", Vector2(1.18, 1.18), 0.16)
	tw.tween_property(tutorial_close_btn, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.18)
	tw.parallel().tween_property(tutorial_close_btn, "scale", Vector2.ONE, 0.18)
	tw.tween_property(tutorial_close_btn, "modulate", Color(1.0, 0.85, 0.35, 1.0), 0.16)
	tw.parallel().tween_property(tutorial_close_btn, "scale", Vector2(1.14, 1.14), 0.16)
	tw.tween_property(tutorial_close_btn, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.18)
	tw.parallel().tween_property(tutorial_close_btn, "scale", Vector2.ONE, 0.18)


func _close_tutorial_ui() -> void:
	_set_story_flag("scene02_tutorial_dismissed", true)
	if tutorial_ui:
		tutorial_ui.hide()


func _process(delta: float) -> void:
	super._process(delta)
	if _flashback_transitioning:
		return

	if tutorial_ui and tutorial_ui.visible:
		_tutorial_blink_timer += delta
		if _tutorial_blink_timer >= 5.0:
			_tutorial_blink_timer = 0.0
			_pulse_tutorial_exit_button()
	else:
		_tutorial_blink_timer = 0.0

	var modal_open: bool = _is_any_modal_open()
	if is_instance_valid(player_node):
		player_node.set_movement_enabled(not modal_open)

	if playground:
		playground.set_inspect_tutorial_visible((not modal_open) and _nearby_object != null)

	if modal_open:
		return

	# Unlock Call March if player holds March's card and idles for a bit
	if _has_march_card() and not _get_story_flag("flashback_can_call_march"):
		_post_collect_idle_accum += delta
		if _post_collect_idle_accum >= IDLE_CALL_UNLOCK_SEC:
			_set_story_flag("flashback_can_call_march", true)
			_evaluate_call_march_unlock()
			_show_may_thought("ได้นามบัตรพี่มาร์ชแล้ว... ลองกด [Tab] เปิดดูแล้วโทรปรึกษาพี่มาร์ชดีกว่า!", "normal")


func _is_any_modal_open() -> bool:
	# TutorialUI is intentionally non-blocking so players can test WASD/Space/Tab/Esc live until clicking Exit
	if playground and playground.is_dialogue_active():
		return true
	if _item_pickup_showcase and _item_pickup_showcase.visible:
		return true
	if _universal_item_panel and _universal_item_panel.visible:
		return true
	if note_board_ui and note_board_ui.visible:
		return true
	return false


func _show_may_thought(text: String, _emotion: String = "confuse") -> void:
	if playground and playground.has_method("show_player_bubble"):
		playground.call("show_player_bubble", text, 4.5)
	elif _may_thought_bubble and _may_thought_bubble.has_method("show_thought"):
		_may_thought_bubble.call("show_thought", text, 5.0, _emotion)


func _place_player_near_desktop() -> void:
	if not is_instance_valid(player_node):
		return
	var desk := _find_interact_object("computer")
	if desk:
		player_node.global_position = desk.global_position + Vector2(-29.0, 20.0)
	if "cardinal_direction" in player_node:
		player_node.cardinal_direction = Vector2.DOWN
	if "last_direction" in player_node:
		player_node.last_direction = "down"
	var anim := player_node.find_child("AnimatedSprite2D", true, false) as AnimatedSprite2D
	if anim and anim.sprite_frames:
		for anim_name in [&"Idle_Down", &"Idle_down", &"idle_down"]:
			if anim.sprite_frames.has_animation(anim_name):
				anim.play(anim_name)
				break


func _find_interact_object(target_id: String) -> InteractObject:
	for node in find_children("*", "InteractObject", true, false):
		var obj := node as InteractObject
		if obj and obj.object_id.to_lower() == target_id.to_lower():
			return obj
	return null


func _connect_all_interact_objects() -> void:
	var objects := find_children("*", "InteractObject", true, false)
	for node in objects:
		var child := node as InteractObject
		if not child:
			continue
		if child.object_id == "object" and child.name == "Desktop":
			child.object_id = "computer"
			child.prompt_message = "เปิดคอมพิวเตอร์"
		var oid: String = child.object_id.to_lower()
		var cname: String = String(child.name).to_lower()
		if oid == "ev_drive" or cname == "evdrive" or oid == "taodam" or oid == "notebook" or cname == "notebook":
			child.gives_item = false
			child.hide()
			child.collision_layer = 0
			if child.interaction_area:
				child.interaction_area.collision_layer = 0
				child.interaction_area.monitoring = false
				child.interaction_area.monitorable = false
			continue
		if not child.player_approached.is_connected(_on_interactable_approached):
			child.player_approached.connect(_on_interactable_approached)
		if not child.player_left.is_connected(_on_interactable_left):
			child.player_left.connect(_on_interactable_left)
		if not child.interaction_requested.is_connected(_on_interactable_requested):
			child.interaction_requested.connect(_on_interactable_requested)


func _unhandled_input(event: InputEvent) -> void:
	if _flashback_transitioning:
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused is LineEdit or focused is TextEdit:
		return

	if event.is_action_pressed("Exit") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Q):
		if _item_pickup_showcase and _item_pickup_showcase.visible and _item_pickup_showcase.has_method("close_showcase"):
			_item_pickup_showcase.call("close_showcase")
			get_viewport().set_input_as_handled()
			return
		if _universal_item_panel and _universal_item_panel.visible and _universal_item_panel.has_method("close_panel"):
			_universal_item_panel.call("close_panel")
			get_viewport().set_input_as_handled()
			return
		if note_board_ui and note_board_ui.visible:
			if note_board_ui.has_method("close_board"):
				note_board_ui.close_board()
			else:
				note_board_ui.hide()
			get_viewport().set_input_as_handled()
			return


func _on_player_interacted(_player: BasePlayer) -> void:
	if _flashback_transitioning or _is_any_modal_open():
		return
	var target: InteractObject = _pick_nearest_nearby_object()
	if target and _nearby_objects.has(target):
		_on_interactable_requested(target)


func _pick_nearest_nearby_object() -> InteractObject:
	var alive: Array[InteractObject] = []
	for obj: InteractObject in _nearby_objects:
		if is_instance_valid(obj) and obj.visible:
			alive.append(obj)
	_nearby_objects = alive
	if alive.is_empty():
		_nearby_object = null
		return null
	if not is_instance_valid(player_node):
		_nearby_object = alive[alive.size() - 1]
		return _nearby_object
	var ref_pos: Vector2 = player_node.global_position
	var ia := player_node.get_node_or_null("InteractionArea") as Node2D
	if ia:
		var cs := ia.get_node_or_null("CollisionShape2D") as Node2D
		ref_pos = cs.global_position if cs else ia.global_position
	var best: InteractObject = alive[0]
	var best_d: float = ref_pos.distance_squared_to(best.global_position)
	for i in range(1, alive.size()):
		var d: float = ref_pos.distance_squared_to(alive[i].global_position)
		if d < best_d:
			best_d = d
			best = alive[i]
	_nearby_object = best
	return best


func _on_interactable_approached(interact_object: InteractObject, _player: Node2D) -> void:
	if interact_object and not _nearby_objects.has(interact_object):
		_nearby_objects.append(interact_object)
	_nearby_object = _pick_nearest_nearby_object()
	if not _nearby_object:
		return
	if playground and not _is_any_modal_open():
		playground.set_inspect_tutorial_visible(true)
	if object_detail:
		object_detail.hide()


func _on_interactable_left(interact_object: InteractObject, _player: Node2D) -> void:
	_nearby_objects.erase(interact_object)
	if _nearby_object == interact_object:
		_nearby_object = _pick_nearest_nearby_object()
	if _nearby_object == null:
		if playground:
			playground.set_inspect_tutorial_visible(false)
		if object_detail:
			object_detail.hide()


func _on_interactable_requested(interact_object: InteractObject) -> void:
	if not interact_object or _flashback_transitioning or _is_any_modal_open():
		return
	var cur_frame: int = Engine.get_process_frames()
	if cur_frame == _last_interact_frame and _last_interact_obj == interact_object:
		return
	_last_interact_frame = cur_frame
	_last_interact_obj = interact_object

	var inv := get_node_or_null("/root/InventoryManager")
	var oid: String = interact_object.object_id.to_lower()
	match oid:
		"computer", "desktop":
			_set_story_flag("flashback_pc_visited", true)
			save_playground_state()
			_enter_pc_scene()
			return

		"note_board":
			open_note_board()

		"bookshelf":
			if not _has_march_card():
				var card_entry: Dictionary = {}
				if inv and inv.has_method("add_panel_item"):
					card_entry = inv.call("add_panel_item", "march_card")
				_open_item_showcase(card_entry, "march_card")
				save_playground_state()
			else:
				_show_may_thought("เก็บนามบัตรพี่มาร์ชไว้ในกระเป๋า [Tab] แล้ว!", "normal")

		"bed":
			_show_may_thought("ตอนนี้นอนต่อไม่ได้แล้ว... ไฟล์งานกลุ่มโดนล็อกหมดเลย!", "shout")

		"lamp", "speaker", "book", "plant_pot", "toy":
			if object_detail:
				object_detail.hide()
		_:
			pass

	_evaluate_call_march_unlock()


func _open_item_showcase(entry: Dictionary, fallback_id: String) -> void:
	if not _item_pickup_showcase or not _item_pickup_showcase.has_method("show_item"):
		return
	var item_id: String = str(entry.get("id", fallback_id))
	var title: String = str(entry.get("title", item_id))
	var category: String = str(entry.get("category", "ไอเทมหลักฐาน"))
	var body: String = str(entry.get("body", ""))
	var ability: String = str(entry.get("ability", ""))
	var icon_path: String = str(entry.get("icon_path", ""))
	_item_pickup_showcase.call("show_item", item_id, title, category, body, ability, icon_path)


func _on_showcase_closed(_item_id: String) -> void:
	_evaluate_call_march_unlock()


func _on_item_inspected_in_panel(item_id: String) -> void:
	if not item_id.is_empty():
		_set_story_flag("inspected_item_" + item_id, true)
	_evaluate_call_march_unlock()


func _on_item_panel_closed() -> void:
	_evaluate_call_march_unlock()


func _on_panel_item_added(_item_data: Dictionary) -> void:
	_evaluate_call_march_unlock()


func _on_call_march_requested() -> void:
	if not _has_march_card():
		return
	_finish_flashback_to_scene_04()


func _has_march_card() -> bool:
	if not is_inside_tree():
		return false
	var inv := get_node_or_null("/root/InventoryManager")
	if not inv or not inv.has_method("has_panel_item"):
		return false
	return bool(inv.call("has_panel_item", "march_card"))


func _evaluate_call_march_unlock() -> void:
	var can_call: bool = _get_story_flag("flashback_can_call_march")
	if not can_call and _has_march_card():
		var inspected_card: bool = _get_story_flag("inspected_item_march_card")
		var viewed_cnt: int = 0
		if _universal_item_panel and _universal_item_panel.has_method("get_viewed_item_ids"):
			var viewed: Array = _universal_item_panel.call("get_viewed_item_ids")
			viewed_cnt = viewed.size()
		if inspected_card or viewed_cnt >= 2:
			can_call = true
			_set_story_flag("flashback_can_call_march", true)

	if not _has_march_card():
		can_call = false

	if _universal_item_panel and _universal_item_panel.has_method("set_call_march_visible"):
		_universal_item_panel.call("set_call_march_visible", can_call, "โทรปรึกษาพี่มาร์ช (เล่าเหตุการณ์)")


func _count_self_actions(st: Object) -> int:
	if not st or not st.has_method("get_self_initiated_actions"):
		return 0
	var raw_actions: Variant = st.call("get_self_initiated_actions")
	var cnt: int = 0
	if raw_actions is Dictionary:
		for k in (raw_actions as Dictionary).keys():
			if (raw_actions as Dictionary)[k] == true:
				cnt += 1
	return cnt


func _ensure_baseline_telemetry_emitted(st: Object) -> void:
	if _get_story_flag("flashback_baseline_emitted"):
		return
	_set_story_flag("flashback_baseline_emitted", true)
	var actions: Array[String] = []
	var baseline: int = 0
	if st:
		if st.has_method("get_self_initiated_actions"):
			var raw_actions: Variant = st.call("get_self_initiated_actions")
			if raw_actions is Dictionary:
				for k in (raw_actions as Dictionary).keys():
					if (raw_actions as Dictionary)[k] == true:
						actions.append(str(k))
		if st.has_method("get_baseline_score"):
			baseline = int(st.call("get_baseline_score"))
	TelemetryManager.pretest_score = baseline
	TelemetryManager.track_event("Scene_02", "T02", "self_triage_pc", 0.0, true, 1, false, {"actions": actions, "baseline_score": baseline})
	TelemetryManager.track_event("Scene_02", "T03", "containment_triage", 0.0, not actions.is_empty(), 1, false, {
		"wifi_off": actions.has("wifi_off"),
		"autosync_paused": true,
		"event_checked": actions.has("event_checked"),
		"drive_checked": actions.has("drive_checked")
	})
	TelemetryManager.track_event("Scene_02", "T04", "puzzle_submitted", 0.0, true, 1, false, {
		"wpm": 0.0,
		"accuracy": float(baseline * 10),
		"pretest_score": baseline,
		"self_initiated_actions": actions
	})


func _enter_pc_scene() -> void:
	_set_story_flag("scene02_tutorial_shown_once", true)
	var result: Error = GlobalSettings.change_scene_preloaded(get_tree(), SCENE_03_PATH) if has_node("/root/GlobalSettings") else get_tree().change_scene_to_file(SCENE_03_PATH)
	if result != OK:
		push_error("Unable to load Scene 3: %s (error %d)" % [SCENE_03_PATH, result])


func _finish_flashback_to_scene_04() -> void:
	if _flashback_transitioning:
		return
	_flashback_transitioning = true

	if _universal_item_panel and _universal_item_panel.visible and _universal_item_panel.has_method("close_panel"):
		_universal_item_panel.call("close_panel")

	var st: Object = _get_story_state()
	if st and "flashback_completed" in st:
		st.flashback_completed = true
	_ensure_baseline_telemetry_emitted(st)
	save_playground_state()

	if player_node:
		player_node.set_movement_enabled(false)

	var exploration_sec: float = TelemetryManager.stop_task_timer("T01") if TelemetryManager.active_timers.has("T01") else 0.0
	TelemetryManager.track_event(
		"Scene_02",
		"T01",
		"flashback_completed",
		exploration_sec,
		true,
		1,
		false,
		{
			"self_action_count": _count_self_actions(st)
		}
	)

	_show_present_time_card_and_transition()


func _show_present_time_card_and_transition() -> void:
	if present_time_transition:
		present_time_transition.show()
		var dark_panel := present_time_transition.get_node_or_null("DarkPanel") as Control
		var center_box := present_time_transition.get_node_or_null("CenterBox") as Control
		if dark_panel:
			dark_panel.modulate.a = 0.0
		if center_box:
			center_box.modulate.a = 0.0
		var tw := create_tween()
		if dark_panel:
			tw.tween_property(dark_panel, "modulate:a", 1.0, 0.35)
		if center_box:
			tw.parallel().tween_property(center_box, "modulate:a", 1.0, 0.45)
		tw.tween_interval(3.0)
		tw.tween_callback(func() -> void:
			var result: Error = GlobalSettings.change_scene_preloaded(get_tree(), SCENE_04_PATH) if has_node("/root/GlobalSettings") else get_tree().change_scene_to_file(SCENE_04_PATH)
			if result != OK:
				push_error("Unable to load Scene 4: %s (error %d)" % [SCENE_04_PATH, result])
		)
		return
	var result_fallback: Error = GlobalSettings.change_scene_preloaded(get_tree(), SCENE_04_PATH) if has_node("/root/GlobalSettings") else get_tree().change_scene_to_file(SCENE_04_PATH)
	if result_fallback != OK:
		push_error("Unable to load Scene 4: %s (error %d)" % [SCENE_04_PATH, result_fallback])


func _commit_transition_to_scene_04() -> void:
	var result: Error = GlobalSettings.change_scene_preloaded(get_tree(), SCENE_04_PATH) if has_node("/root/GlobalSettings") else get_tree().change_scene_to_file(SCENE_04_PATH)
	if result != OK:
		push_error("Unable to load Scene 4: %s (error %d)" % [SCENE_04_PATH, result])


func _get_story_state() -> Object:
	if not is_inside_tree():
		return null
	var inv := get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state:
		return inv.playground_state
	return null


func _get_story_flag(flag_name: String) -> bool:
	var st: Object = _get_story_state()
	if st and st.has_method("get_story_flag"):
		return st.call("get_story_flag", flag_name, false) == true
	return false


func _set_story_flag(flag_name: String, val: bool) -> void:
	var st: Object = _get_story_state()
	if st and st.has_method("set_story_flag"):
		st.call("set_story_flag", flag_name, val)


func _toggle_pause_menu() -> void:
	if has_node("/root/FloatMenu"):
		FloatMenu.toggle_pause()
