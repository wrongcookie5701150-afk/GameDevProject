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
@onready var tutorial_close_btn: Button = get_node_or_null("TutorialUI/Button") as Button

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
		GlobalSettings.preload_scene_async(SCENE_03_PATH)
		GlobalSettings.preload_scene_async(SCENE_04_PATH)


func _exit_tree() -> void:
	super._exit_tree()
	var inv := get_node_or_null("/root/InventoryManager")
	if inv and inv.has_signal("panel_item_added") and inv.panel_item_added.is_connected(_on_panel_item_added):
		inv.panel_item_added.disconnect(_on_panel_item_added)


func _setup_runtime_overlays() -> void:
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.name = "Scene02RuntimeOverlays"
	_overlay_layer.layer = 24
	add_child(_overlay_layer)

	if MAY_THOUGHT_BUBBLE_SCENE:
		_may_thought_bubble = MAY_THOUGHT_BUBBLE_SCENE.instantiate() as Control
		_overlay_layer.add_child(_may_thought_bubble)

	if UNIVERSAL_ITEM_PANEL_SCENE:
		_universal_item_panel = UNIVERSAL_ITEM_PANEL_SCENE.instantiate() as Control
		_overlay_layer.add_child(_universal_item_panel)
		if _universal_item_panel.has_signal("item_inspected"):
			_universal_item_panel.connect("item_inspected", _on_item_inspected_in_panel)
		if _universal_item_panel.has_signal("panel_closed"):
			_universal_item_panel.connect("panel_closed", _on_item_panel_closed)
		if _universal_item_panel.has_signal("call_march_requested"):
			_universal_item_panel.connect("call_march_requested", _on_call_march_requested)

	if ITEM_PICKUP_SHOWCASE_SCENE:
		_item_pickup_showcase = ITEM_PICKUP_SHOWCASE_SCENE.instantiate() as Control
		_overlay_layer.add_child(_item_pickup_showcase)
		if _item_pickup_showcase.has_signal("showcase_closed"):
			_item_pickup_showcase.connect("showcase_closed", _on_showcase_closed)


func _setup_tutorial_ui() -> void:
	if not tutorial_ui:
		return
	tutorial_ui.layer = 30
	if tutorial_close_btn and not tutorial_close_btn.pressed.is_connected(_close_tutorial_ui):
		tutorial_close_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tutorial_close_btn.pressed.connect(_close_tutorial_ui)
	# First entry: show May's shocked bubble facing Idle_Down, then open TutorialUI
	if _get_story_flag("scene02_tutorial_dismissed"):
		tutorial_ui.hide()
	else:
		tutorial_ui.hide()
		_show_may_thought("ดะ... เดี๋ยวนะ!? ไฟล์งานกลุ่มโดนล็อกหมดเลยเหรอ... ต้องรีบสำรวจรอบห้องหาทางแก้แล้ว!", "shout")
		var scene_ref: WeakRef = weakref(self)
		get_tree().create_timer(1.4).timeout.connect(func() -> void:
			var s := scene_ref.get_ref() as Node
			if is_instance_valid(s) and s.get("tutorial_ui") and not bool(s.call("_get_story_flag", "scene02_tutorial_dismissed")):
				(s.get("tutorial_ui") as CanvasLayer).show()
		)


func _close_tutorial_ui() -> void:
	_set_story_flag("scene02_tutorial_dismissed", true)
	if tutorial_ui:
		tutorial_ui.hide()


func _process(delta: float) -> void:
	super._process(delta)
	if _flashback_transitioning:
		return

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
	if tutorial_ui and tutorial_ui.visible:
		return true
	if playground and playground.is_dialogue_active():
		return true
	if _item_pickup_showcase and _item_pickup_showcase.visible:
		return true
	if _universal_item_panel and _universal_item_panel.visible:
		return true
	if note_board_ui and note_board_ui.visible:
		return true
	return false


func _show_may_thought(text: String, emotion: String = "confuse") -> void:
	if _may_thought_bubble and _may_thought_bubble.has_method("show_thought"):
		_may_thought_bubble.call("show_thought", text, 6.0, emotion)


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

	if tutorial_ui and tutorial_ui.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_Q, KEY_ENTER]:
			_close_tutorial_ui()
			get_viewport().set_input_as_handled()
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
		_universal_item_panel.call("set_call_march_visible", can_call, "📞 โทรปรึกษาพี่มาร์ช (เล่าเหตุการณ์)")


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

	TelemetryManager.track_event(
		"Scene_02",
		"T01",
		"flashback_completed",
		0.0,
		true,
		1,
		false,
		{
			"self_action_count": _count_self_actions(st)
		}
	)

	_show_present_time_card_and_transition()


func _show_present_time_card_and_transition() -> void:
	_transition_layer = CanvasLayer.new()
	_transition_layer.name = "PresentTransitionLayer"
	_transition_layer.layer = 80
	add_child(_transition_layer)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.03, 0.06, 0.0)
	_transition_layer.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_transition_layer.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 10)
	center.add_child(vbox)

	var title := Label.new()
	title.text = "ปัจจุบัน — 21:30 น."
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", FONT_THAI_BOLD)
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(0.55, 0.85, 1.0, 1.0))
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = "สายสนทนากับพี่มาร์ช — เล่าเหตุการณ์ที่เกิดขึ้นจบลงพอดี"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_override("font", FONT_THAI_REG)
	sub.add_theme_font_size_override("font_size", 17)
	sub.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96, 1.0))
	vbox.add_child(sub)

	var tw := create_tween()
	tw.tween_property(bg, "color:a", 0.96, 0.35)
	tw.tween_interval(0.70)
	var self_ref: WeakRef = weakref(self)
	tw.tween_callback(func() -> void:
		var inst := self_ref.get_ref() as Node
		if is_instance_valid(inst):
			inst.call("_commit_transition_to_scene_04")
	)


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
