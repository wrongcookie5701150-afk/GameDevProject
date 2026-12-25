extends BaseWorldScene

const SCENE_03_PATH: String = "res://scenes/scene_03_incident/Scene_03_Incident.tscn"
const SCENE_04_PATH: String = "res://scenes/world_scenes/scene_04_investigation_intro/Scene_04_Investigation_Intro.tscn"
const FONT_THAI_REG: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Regular.ttf")
const FONT_THAI_BOLD: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")

const WALK_DONE_THRESHOLD_SEC: float = 0.45

var phone_panel: Control
var message_status_label: Label
var task_objective: Label
var inspect_hint: Button
var object_detail: Label
var playground: Node2D
var room_map: Node2D

var _nearby_object: InteractObject
var _nearby_objects: Array[InteractObject] = []
var _phone_toggle_btn: Button
var _diegetic_layer: CanvasLayer
var _diegetic_pill: PanelContainer
var _diegetic_label: Label
var _diegetic_tween: Tween
var _current_diegetic_key: String = ""
var _walk_accum: float = 0.0
var _flashback_transitioning: bool = false
var _transition_layer: CanvasLayer

var _last_interact_frame: int = -1
var _last_interact_obj: InteractObject = null


func _ready() -> void:
	super._ready()

	playground = get_node_or_null("Playground")
	room_map = get_node_or_null("Playground/Room")
	if not room_map:
		room_map = get_node_or_null("Playground/Map")
	player_node = get_node_or_null("Playground/Player") as BasePlayer
	if not player_node:
		player_node = find_child("Player", true, false) as BasePlayer

	phone_panel = get_node_or_null("CanvasLayer/PhonePanel") as Control
	message_status_label = get_node_or_null("CanvasLayer/PhonePanel/Content/MessageStatusLabel") as Label
	task_objective = get_node_or_null("CanvasLayer/TaskObjective") as Label
	inspect_hint = get_node_or_null("CanvasLayer/InspectHint") as Button
	_phone_toggle_btn = get_node_or_null("CanvasLayer/PhoneToggleButton") as Button

	if player_node:
		object_detail = player_node.get_node_or_null("ObjectDatail") as Label
	if not object_detail:
		object_detail = get_node_or_null("Playground/Player/ObjectDatail") as Label
	if not object_detail:
		object_detail = find_child("ObjectDatail", true, false) as Label

	process_mode = Node.PROCESS_MODE_PAUSABLE

	var st: Object = _get_story_state()
	if st and "flashback_started" in st:
		st.flashback_started = true

	var restored: bool = restore_playground_state()
	if not restored:
		set_room_mood("night_tense", true)

	_connect_all_interact_objects()

	if not restored:
		_place_player_near_desktop()

	if phone_panel:
		phone_panel.hide()
		if phone_panel.has_signal("opened") and not phone_panel.opened.is_connected(_on_phone_opened):
			phone_panel.opened.connect(_on_phone_opened)
		if phone_panel.has_signal("closed") and not phone_panel.closed.is_connected(_on_phone_closed):
			phone_panel.closed.connect(_on_phone_closed)
		if phone_panel.has_signal("footer_action_pressed") and not phone_panel.footer_action_pressed.is_connected(_on_phone_footer_action):
			phone_panel.footer_action_pressed.connect(_on_phone_footer_action)
		if phone_panel.has_method("set_footer_action_button"):
			phone_panel.call("set_footer_action_button", true, "เล่าต่อให้พี่มาร์ชฟัง (ไปเวลา 21:30)", "finish_flashback")
		if phone_panel.has_method("mark_chat_unread"):
			phone_panel.call("mark_chat_unread", false)
		if phone_panel.has_method("mark_task_unread"):
			phone_panel.call("mark_task_unread", false)
		if _phone_toggle_btn and phone_panel.has_method("attach_unread_dot_to_button"):
			phone_panel.call("attach_unread_dot_to_button", _phone_toggle_btn)

	if _phone_toggle_btn:
		_phone_toggle_btn.text = "- กด [Tab] แผงอุปกรณ์"
		_phone_toggle_btn.focus_mode = Control.FOCUS_NONE
		if not _phone_toggle_btn.pressed.is_connected(_toggle_phone):
			_phone_toggle_btn.pressed.connect(_toggle_phone)

	if inspect_hint:
		inspect_hint.text = "- กด [Spacebar] โต้ตอบ"
		inspect_hint.hide()
		inspect_hint.focus_mode = Control.FOCUS_NONE
		if not inspect_hint.pressed.is_connected(_on_inspect_hint_pressed):
			inspect_hint.pressed.connect(_on_inspect_hint_pressed)

	if object_detail:
		object_detail.set_anchors_preset(Control.PRESET_TOP_LEFT)
		object_detail.position = Vector2(-70.0, -49.0)
		object_detail.size = Vector2(150.0, 20.0)
		object_detail.hide()

	var read_msg_btn := get_node_or_null("CanvasLayer/PhonePanel/Content/ReadMessagesButton") as Button
	if read_msg_btn and not read_msg_btn.pressed.is_connected(_on_read_messages_pressed):
		read_msg_btn.pressed.connect(_on_read_messages_pressed)

	var inv := get_node_or_null("/root/InventoryManager")
	if inv and inv.has_signal("panel_item_added") and not inv.panel_item_added.is_connected(_on_panel_item_added):
		inv.panel_item_added.connect(_on_panel_item_added)

	_setup_diegetic_hint_ui()
	_refresh_flashback_tasks()
	_refresh_hud_objective()
	_refresh_diegetic_tutorial_state()

	if has_node("/root/GlobalSettings"):
		GlobalSettings.preload_scene_async(SCENE_03_PATH)


func _exit_tree() -> void:
	super._exit_tree()
	if _diegetic_tween and _diegetic_tween.is_valid():
		_diegetic_tween.kill()
	var inv := get_node_or_null("/root/InventoryManager")
	if inv and inv.has_signal("panel_item_added") and inv.panel_item_added.is_connected(_on_panel_item_added):
		inv.panel_item_added.disconnect(_on_panel_item_added)


func _process(delta: float) -> void:
	super._process(delta)
	if _flashback_transitioning:
		return
	if not _get_story_flag("tut_walk_done") and is_instance_valid(player_node):
		if player_node.velocity.length() > 12.0:
			_walk_accum += delta
			if _walk_accum >= WALK_DONE_THRESHOLD_SEC:
				_set_story_flag("tut_walk_done", true)
				_refresh_diegetic_tutorial_state()


func _place_player_near_desktop() -> void:
	if not is_instance_valid(player_node):
		return
	var desk := _find_interact_object("computer")
	if desk:
		player_node.global_position = desk.global_position + Vector2(-29.0, 20.0)
	if "last_direction" in player_node:
		player_node.last_direction = "up"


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
			child.prompt_message = "Press Space to use the computer"
		# Keep Act 3 tools (EV-DRIVE & TaoDam Notebook) hidden during Act 1B Flashback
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
		if phone_panel and phone_panel.visible:
			_toggle_phone()
			get_viewport().set_input_as_handled()
			return
		if note_board_ui and note_board_ui.visible:
			if note_board_ui.has_method("close_board"):
				note_board_ui.close_board()
			else:
				note_board_ui.hide()
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("Chat"):
		_toggle_phone("chat")
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("Task"):
		_toggle_phone("task")
		get_viewport().set_input_as_handled()
		return


func _on_player_interacted(_player: BasePlayer) -> void:
	if _flashback_transitioning:
		return
	var target: InteractObject = _pick_nearest_nearby_object()
	if target:
		_on_interactable_requested(target)


func _on_inspect_hint_pressed() -> void:
	if _flashback_transitioning:
		return
	var target: InteractObject = _pick_nearest_nearby_object()
	if target:
		_on_interactable_requested(target)


func _pick_nearest_nearby_object() -> InteractObject:
	var alive: Array[InteractObject] = []
	for obj: InteractObject in _nearby_objects:
		if is_instance_valid(obj) and obj.visible:
			alive.append(obj)
	_nearby_objects = alive
	if alive.is_empty():
		return _nearby_object if is_instance_valid(_nearby_object) and _nearby_object.visible else null
	if not is_instance_valid(player_node):
		return alive[alive.size() - 1]
	var ref_pos: Vector2 = player_node.global_position
	var ia := player_node.get_node_or_null("InteractionArea") as Node2D
	if ia:
		ref_pos = ia.global_position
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
	var shown_obj: InteractObject = _nearby_object
	var object_name: String = shown_obj.name if shown_obj.name else "Unknown Object"

	if inspect_hint:
		var oid_hint: String = shown_obj.object_id.to_lower()
		inspect_hint.text = "- กด [Spacebar] เปิดคอมพ์" if oid_hint in ["computer", "desktop"] else "- กด [Spacebar] สำรวจ"
		inspect_hint.show()

	if object_detail:
		match shown_obj.object_id.to_lower():
			"computer", "desktop":
				object_detail.text = "Computer: กด [Spacebar] เพื่อตรวจสอบหน้าจอคอมพิวเตอร์"
			"note_board":
				object_detail.text = "NoteBoard: กระดานบันทึกในห้อง [Spacebar]"
			"lamp":
				object_detail.text = "Lamp: โคมไฟข้างเตียง [Spacebar เปิด/ปิด]"
			"bookshelf":
				var inv := get_node_or_null("/root/InventoryManager")
				if inv and inv.has_method("has_panel_item") and not inv.call("has_panel_item", "room_note"):
					object_detail.text = "Bookshelf: มีโน้ตวางอยู่บนชั้นหนังสือ [Spacebar]"
				else:
					object_detail.text = "Bookshelf: ชั้นหนังสือเรียน Cybersecurity [Spacebar]"
			"bed":
				var inv2 := get_node_or_null("/root/InventoryManager")
				if inv2 and inv2.has_method("has_panel_item") and not inv2.call("has_panel_item", "march_card"):
					object_detail.text = "Bed: มีนามบัตรวางไว้ข้างหัวเตียง [Spacebar]"
				else:
					object_detail.text = "Bed: เตียงนอนของเมย์ [Spacebar]"
			"speaker":
				object_detail.text = "Speaker: ลำโพงตั้งโต๊ะ [Spacebar เปิด/ปิดเพลง]"
			"book":
				object_detail.text = "Book: หนังสือไซเบอร์เล่มโปรด [Spacebar]"
			"plant_pot":
				object_detail.text = "Plant: ต้นไม้มุมห้อง [Spacebar]"
			_:
				object_detail.text = object_name
		object_detail.show()

	_refresh_diegetic_tutorial_state()


func _on_interactable_left(interact_object: InteractObject, _player: Node2D) -> void:
	_nearby_objects.erase(interact_object)
	if _nearby_object == interact_object:
		_nearby_object = _pick_nearest_nearby_object()
	if _nearby_object == null:
		if inspect_hint:
			inspect_hint.hide()
		if object_detail:
			object_detail.hide()
	_refresh_diegetic_tutorial_state()


func _on_interactable_requested(interact_object: InteractObject) -> void:
	if not interact_object or _flashback_transitioning:
		return
	var cur_frame: int = Engine.get_process_frames()
	if cur_frame == _last_interact_frame and _last_interact_obj == interact_object:
		return
	_last_interact_frame = cur_frame
	_last_interact_obj = interact_object

	if not _get_story_flag("tut_interact_done"):
		_set_story_flag("tut_interact_done", true)
		_refresh_diegetic_tutorial_state()

	var inv := get_node_or_null("/root/InventoryManager")
	var oid: String = interact_object.object_id.to_lower()
	match oid:
		"computer", "desktop":
			_set_story_flag("flashback_pc_visited", true)
			_refresh_flashback_tasks()
			save_playground_state()
			_enter_pc_scene()
		"bookshelf":
			if inv and inv.has_method("has_panel_item") and not inv.call("has_panel_item", "room_note"):
				if inv.has_method("add_panel_item"):
					inv.call("add_panel_item", "room_note")
				show_floating_bark("เจอ 'โน้ตเตือนความจำข้างโต๊ะ' บนชั้นหนังสือ — เก็บลงแท็บ Items แล้ว!", 3.2)
				_refresh_flashback_tasks()
				save_playground_state()
			else:
				show_floating_bark("โน้ตเตือนความจำเขียนไว้ว่า: ถ้าคอมรวน ให้ลองเช็ก Event Viewer กับ GG Disk")
		"bed":
			if inv and inv.has_method("has_panel_item") and not inv.call("has_panel_item", "march_card"):
				if inv.has_method("add_panel_item"):
					inv.call("add_panel_item", "march_card")
				show_floating_bark("เจอ 'นามบัตรพี่มาร์ช (IR)' ข้างหัวเตียง — เก็บลงแท็บ Items แล้ว!", 3.2)
				_refresh_flashback_tasks()
				save_playground_state()
			else:
				show_floating_bark("หลังนามบัตรพี่มาร์ชเขียนไว้ว่า: สงสัยติดมัลแวร์ -> ตัด Wi-Fi & หยุด Auto-Sync ทันที")
		"note_board":
			open_note_board()
		"lamp", "speaker", "book", "plant_pot", "toy":
			if object_detail:
				object_detail.hide()
		_:
			if object_detail:
				object_detail.show()


func _toggle_phone(target_mode: String = "") -> void:
	if not phone_panel or _flashback_transitioning:
		return
	var desired_mode: String = target_mode
	if desired_mode.is_empty():
		var inv := get_node_or_null("/root/InventoryManager")
		if inv and inv.has_method("has_unread_panel_items") and inv.call("has_unread_panel_items"):
			desired_mode = "items"
	if phone_panel.has_method("toggle_phone"):
		phone_panel.toggle_phone(desired_mode)
	else:
		phone_panel.visible = not phone_panel.visible
	if phone_panel.visible:
		_mark_tab_tutorial_done()


func _on_phone_opened() -> void:
	_mark_tab_tutorial_done()


func _on_phone_closed() -> void:
	if player_node:
		player_node.set_movement_enabled(true)


func _on_read_messages_pressed() -> void:
	if message_status_label:
		message_status_label.text = "Messages read"
	if phone_panel:
		if phone_panel.has_method("close_phone"):
			phone_panel.close_phone()
		else:
			phone_panel.hide()


func _on_panel_item_added(_item_data: Dictionary) -> void:
	_refresh_flashback_tasks()
	_refresh_diegetic_tutorial_state()


func _on_phone_footer_action(action_id: String) -> void:
	if action_id == "finish_flashback":
		_finish_flashback_to_scene_04()


func _mark_tab_tutorial_done() -> void:
	if not _get_story_flag("tut_tab_done"):
		_set_story_flag("tut_tab_done", true)
		_refresh_diegetic_tutorial_state()


func _refresh_flashback_tasks() -> void:
	if not phone_panel or not phone_panel.has_method("set_tasks"):
		return
	var pc_visited: bool = _has_visited_or_acted_on_pc()
	var inv := get_node_or_null("/root/InventoryManager")
	var has_room_item: bool = false
	if inv and inv.has_method("has_panel_item"):
		has_room_item = bool(inv.call("has_panel_item", "room_note")) or bool(inv.call("has_panel_item", "march_card"))

	var st: Object = _get_story_state()
	var flashback_done: bool = st != null and "flashback_completed" in st and st.flashback_completed == true

	phone_panel.set_tasks([
		{
			"id": "check_pc",
			"text": "เช็กอาการผิดปกติที่คอมพิวเตอร์ [Spacebar] (เปิดดูหรือลองรับมือเบื้องต้น)",
			"completed": pc_visited
		},
		{
			"id": "explore_room",
			"text": "สำรวจห้อง & เก็บโน้ต/นามบัตรในห้อง (ชั้นหนังสือ / เตียง) ดูในแท็บ Items",
			"completed": has_room_item
		},
		{
			"id": "finish_flashback",
			"text": "พร้อมแล้วกดปุ่ม 'เล่าต่อให้พี่มาร์ชฟัง' ด้านล่างเพื่อกลับสู่เวลา 21:30",
			"completed": flashback_done
		}
	])


func _refresh_hud_objective() -> void:
	if not task_objective:
		return
	if _has_visited_or_acted_on_pc():
		task_objective.text = "  19:08 น. (ย้อนเหตุการณ์) — กลับจากหน้าคอมพ์แล้ว\n  สำรวจห้องต่อ หรือกด [Tab] -> 'เล่าต่อให้พี่มาร์ชฟัง (21:30)'"
	else:
		task_objective.text = "  19:08 น. (ย้อนเหตุการณ์) — มัลแวร์เพิ่งล็อกไฟล์!\n  กด [Spacebar] ที่คอมพ์เพื่อลองตรวจ/รับมือ | [Tab] เปิดแผงอุปกรณ์"
	task_objective.show()


func _has_visited_or_acted_on_pc() -> bool:
	if _get_story_flag("flashback_pc_visited"):
		return true
	var st: Object = _get_story_state()
	if st and st.has_method("get_self_initiated_actions"):
		var raw_actions: Variant = st.call("get_self_initiated_actions")
		if raw_actions is Dictionary:
			for k in (raw_actions as Dictionary).keys():
				if (raw_actions as Dictionary)[k] == true:
					return true
		elif raw_actions is Array:
			return not (raw_actions as Array).is_empty()
	return false


func _count_self_actions(st: Object) -> int:
	if not st or not st.has_method("get_self_initiated_actions"):
		return 0
	var raw_actions: Variant = st.call("get_self_initiated_actions")
	var cnt: int = 0
	if raw_actions is Dictionary:
		for k in (raw_actions as Dictionary).keys():
			if (raw_actions as Dictionary)[k] == true:
				cnt += 1
	elif raw_actions is Array:
		cnt = (raw_actions as Array).size()
	return cnt


# ---------------------------------------------------------------------------
# Diegetic Micro-Tutorial (auto-fading non-blocking pill)
# ---------------------------------------------------------------------------
func _setup_diegetic_hint_ui() -> void:
	_diegetic_layer = CanvasLayer.new()
	_diegetic_layer.name = "DiegeticTutorialLayer"
	_diegetic_layer.layer = 18
	add_child(_diegetic_layer)

	var anchor := Control.new()
	anchor.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	anchor.offset_top = -62.0
	anchor.offset_bottom = -18.0
	anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_diegetic_layer.add_child(anchor)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor.add_child(center)

	_diegetic_pill = PanelContainer.new()
	_diegetic_pill.name = "DiegeticHintPill"
	_diegetic_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.09, 0.14, 0.88)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color(0.45, 0.78, 1.0, 0.75)
	sb.corner_radius_top_left = 16
	sb.corner_radius_top_right = 16
	sb.corner_radius_bottom_left = 16
	sb.corner_radius_bottom_right = 16
	sb.content_margin_left = 18.0
	sb.content_margin_right = 18.0
	sb.content_margin_top = 7.0
	sb.content_margin_bottom = 7.0
	_diegetic_pill.add_theme_stylebox_override("panel", sb)
	center.add_child(_diegetic_pill)

	_diegetic_label = Label.new()
	_diegetic_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_diegetic_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_diegetic_label.add_theme_font_override("font", FONT_THAI_REG)
	_diegetic_label.add_theme_font_size_override("font_size", 14)
	_diegetic_label.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0, 1.0))
	_diegetic_pill.add_child(_diegetic_label)
	_diegetic_pill.hide()
	_diegetic_pill.modulate = Color(1, 1, 1, 0)


func _refresh_diegetic_tutorial_state() -> void:
	if not is_instance_valid(_diegetic_pill) or not is_instance_valid(_diegetic_label):
		return

	var walk_done: bool = _get_story_flag("tut_walk_done")
	var interact_done: bool = _get_story_flag("tut_interact_done")
	var tab_done: bool = _get_story_flag("tut_tab_done")

	var inv := get_node_or_null("/root/InventoryManager")
	var has_unread_item: bool = inv != null and inv.has_method("has_unread_panel_items") and bool(inv.call("has_unread_panel_items"))

	if walk_done and interact_done and tab_done:
		_hide_diegetic_pill()
		return

	var walk_mark: String = "✓" if walk_done else "○"
	var space_mark: String = "✓" if interact_done else "○"
	var tab_mark: String = "✓" if tab_done else "○"

	var next_key: String = "%s%s%s%s" % [walk_mark, space_mark, tab_mark, "!" if has_unread_item else ""]
	var next_text: String = "%s [W A S D] เดินสำรวจ   •   %s [Spacebar] โต้ตอบ/เปิดคอมพ์   •   %s [Tab] แผงอุปกรณ์" % [
		walk_mark, space_mark, tab_mark
	]
	if has_unread_item and not tab_done:
		next_text = "ได้ไอเทมใหม่! กด [Tab] เพื่อเปิดดูในแท็บ Items   •   %s [W A S D]   •   %s [Spacebar]" % [
			walk_mark, space_mark
		]

	if _current_diegetic_key == next_key and _diegetic_pill.visible and _diegetic_pill.modulate.a > 0.5:
		return

	_current_diegetic_key = next_key
	_diegetic_label.text = next_text
	if _diegetic_tween and _diegetic_tween.is_valid():
		_diegetic_tween.kill()
	_diegetic_pill.show()
	_diegetic_tween = create_tween()
	_diegetic_tween.tween_property(_diegetic_pill, "modulate:a", 1.0, 0.25)


func _hide_diegetic_pill() -> void:
	_current_diegetic_key = ""
	if not is_instance_valid(_diegetic_pill) or not _diegetic_pill.visible:
		return
	if _diegetic_tween and _diegetic_tween.is_valid():
		_diegetic_tween.kill()
	_diegetic_tween = create_tween()
	_diegetic_tween.tween_property(_diegetic_pill, "modulate:a", 0.0, 0.30)
	_diegetic_tween.tween_callback(func() -> void:
		if is_instance_valid(_diegetic_pill) and _current_diegetic_key.is_empty():
			_diegetic_pill.hide()
	)


# ---------------------------------------------------------------------------
# Scene Transitions (Scene 3 Flashback PC & Scene 4 Present Convergence)
# ---------------------------------------------------------------------------
func _enter_pc_scene() -> void:
	var result: Error = GlobalSettings.change_scene_preloaded(get_tree(), SCENE_03_PATH) if has_node("/root/GlobalSettings") else get_tree().change_scene_to_file(SCENE_03_PATH)
	if result != OK:
		push_error("Unable to load Scene 3: %s (error %d)" % [SCENE_03_PATH, result])


func _finish_flashback_to_scene_04() -> void:
	if _flashback_transitioning:
		return
	_flashback_transitioning = true

	var st: Object = _get_story_state()
	if st and "flashback_completed" in st:
		st.flashback_completed = true
	save_playground_state()

	if phone_panel and phone_panel.visible:
		if phone_panel.has_method("close_phone"):
			phone_panel.close_phone()
		else:
			phone_panel.hide()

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
	_transition_layer.layer = 45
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
	title.text = "ปัจจุบัน — 21:30"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", FONT_THAI_BOLD)
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(0.55, 0.85, 1.0, 1.0))
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = "กลับมาที่ช่วงเวลาปัจจุบัน — เล่าทุกอย่างให้พี่มาร์ชฟัง"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_override("font", FONT_THAI_REG)
	sub.add_theme_font_size_override("font_size", 18)
	sub.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96, 1.0))
	vbox.add_child(sub)

	var tw := create_tween()
	tw.tween_property(bg, "color:a", 0.96, 0.35)
	tw.tween_interval(0.75)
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


# ---------------------------------------------------------------------------
# Story Flag Helpers & Pause Menu
# ---------------------------------------------------------------------------
func _get_story_state() -> Object:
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
