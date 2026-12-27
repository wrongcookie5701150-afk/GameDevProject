extends BaseWorldScene

## Act 2 & Act 3A Present Bedroom Hub (21:30 น. - v2.2 Flow Update):
## - Uses Playground/Dialogue_Box for phone conversations when player is not at PC.
## - Controls Playground/InspectTutotial strictly when player is near an InteractObject.
## - Simplifies containment to Wi-Fi OFF only (removed confusing Auto-Sync toggle).
## - Cloning files to EV-DRIVE triggers MayThoughtBubble confirmation + gentle Wi-Fi containment hint
##   if Wi-Fi is still connected (if player never turns it off, May mentions forgetting it in dialogue).
## - Picking up TaoDam explains Isolation once via ItemPickupShowcase and routes directly to Scene_06.

const SCENE_06_PATH: String = "res://scenes/scene_06_taodam_investigation/Scene_06_TaoDam_Investigation.tscn"
const SCENE_07_PATH: String = "res://scenes/scene_07_recovery/Scene_07_Recovery.tscn"
const DESKTOP_SCREEN_SCENE: PackedScene = preload("res://ui/os_simulation/desktop_screen.tscn")
const UNIVERSAL_ITEM_PANEL_SCENE: PackedScene = preload("res://ui/overlays/universal_item_panel.tscn")
const ITEM_PICKUP_SHOWCASE_SCENE: PackedScene = preload("res://ui/overlays/item_pickup_showcase.tscn")
const MAY_THOUGHT_BUBBLE_SCENE: PackedScene = preload("res://ui/overlays/may_thought_bubble.tscn")
const FONT_THAI: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")

const IDLE_THOUGHT_SEC: float = 16.0

@onready var playground: Playground = get_node_or_null("Playground") as Playground
@onready var player: BasePlayer = $Playground/Player

var tao_dam_object: InteractObject
var bookshelf_object: InteractObject
var ev_drive_object: InteractObject
var computer_object: InteractObject
var object_detail: Label
var _nearby_object: InteractObject = null
var _nearby_objects: Array[InteractObject] = []

var _overlay_layer: CanvasLayer = null
var _may_thought_bubble: Control = null
var _universal_item_panel: Control = null
var _item_pickup_showcase: Control = null

var _chat_with_march_completed: bool = false
var _pc_wifi_cut: bool = false
var _taodam_ready_on_desk: bool = false
var _bookshelf_inspected: bool = false
var _ev_drive_collected: bool = false
var _forensic_image_created: bool = false
var _last_interact_frame: int = -1
var _last_interact_obj: InteractObject = null
var _idle_accum: float = 0.0

var _pc_overlay_layer: CanvasLayer = null
var _pc_desktop: Control = null
var _pc_status_banner: Label = null


func _ready() -> void:
	super._ready()
	player_node = player

	var inv = get_node_or_null("/root/InventoryManager")
	if inv and inv.has_method("hide_inventory"):
		inv.hide_inventory()

	if player:
		object_detail = player.get_node_or_null("ObjectDatail") as Label
	if object_detail:
		object_detail.hide()

	_setup_runtime_overlays()
	_connect_all_interact_objects()
	_sync_self_initiated_containment_from_state()

	if inv and "investigation_phase" in inv and inv.investigation_phase >= 2:
		_chat_with_march_completed = true
		_pc_wifi_cut = true
		_bookshelf_inspected = true
		_ev_drive_collected = true
		_forensic_image_created = true
		_taodam_ready_on_desk = true

	if restore_playground_state():
		_sync_self_initiated_containment_from_state()
		_sync_world_object_states()
	else:
		set_room_mood("night_tense", true)
		_sync_world_object_states()

	if playground:
		playground.set_inspect_tutorial_visible(false)

	if has_node("/root/GlobalSettings"):
		if GlobalSettings.has_method("unlock_story_scene"):
			GlobalSettings.unlock_story_scene(4)
		GlobalSettings.preload_scene_async(SCENE_06_PATH)
		GlobalSettings.preload_scene_async(SCENE_07_PATH)

	if not _chat_with_march_completed and not _get_story_flag("scene04_march_call_played"):
		_play_march_opening_phone_call()
	else:
		_chat_with_march_completed = true
		if _get_story_flag("scene06_debrief_pending") and not _get_story_flag("scene06_debrief_played"):
			_schedule_post_taodam_debrief_dialogue()


func _setup_runtime_overlays() -> void:
	if playground and playground.universal_item_panel:
		_universal_item_panel = playground.universal_item_panel
	if playground and playground.item_pickup_showcase:
		_item_pickup_showcase = playground.item_pickup_showcase

	_overlay_layer = CanvasLayer.new()
	_overlay_layer.name = "Scene04RuntimeOverlays"
	_overlay_layer.layer = 24
	add_child(_overlay_layer)

	if MAY_THOUGHT_BUBBLE_SCENE:
		_may_thought_bubble = MAY_THOUGHT_BUBBLE_SCENE.instantiate() as Control
		_overlay_layer.add_child(_may_thought_bubble)

	if not _universal_item_panel and UNIVERSAL_ITEM_PANEL_SCENE:
		_universal_item_panel = UNIVERSAL_ITEM_PANEL_SCENE.instantiate() as Control
		_overlay_layer.add_child(_universal_item_panel)
	if _universal_item_panel and _universal_item_panel.has_method("set_call_march_visible"):
		_universal_item_panel.call("set_call_march_visible", false)

	if not _item_pickup_showcase and ITEM_PICKUP_SHOWCASE_SCENE:
		_item_pickup_showcase = ITEM_PICKUP_SHOWCASE_SCENE.instantiate() as Control
		_overlay_layer.add_child(_item_pickup_showcase)


func _process(delta: float) -> void:
	super._process(delta)
	var blocking: bool = _is_modal_blocking()
	if is_instance_valid(player):
		player.set_movement_enabled(not blocking)

	if playground:
		playground.set_inspect_tutorial_visible((not blocking) and _nearby_object != null)

	if blocking:
		_idle_accum = 0.0
		return

	if is_instance_valid(player) and player.velocity.length() > 12.0:
		_idle_accum = 0.0
	else:
		_idle_accum += delta
		if _idle_accum >= IDLE_THOUGHT_SEC:
			_idle_accum = 0.0
			_emit_may_idle_thought()


func _is_modal_blocking() -> bool:
	if playground and playground.is_dialogue_active():
		return true
	if _item_pickup_showcase and _item_pickup_showcase.visible:
		return true
	if _universal_item_panel and _universal_item_panel.visible:
		return true
	if _pc_desktop and _pc_desktop.visible:
		return true
	if note_board_ui and note_board_ui.visible:
		return true
	return false


func _toggle_item_panel() -> void:
	if playground and playground.is_dialogue_active():
		return
	if _universal_item_panel and _universal_item_panel.has_method("toggle_panel"):
		_universal_item_panel.call("toggle_panel")


func _show_may_thought(text: String, emotion: String = "confuse") -> void:
	if playground and playground.has_method("show_player_bubble"):
		playground.call("show_player_bubble", text, 4.8)
	elif _may_thought_bubble and _may_thought_bubble.has_method("show_thought"):
		_may_thought_bubble.call("show_thought", text, 5.5, emotion)


func _emit_may_idle_thought() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and "investigation_phase" in inv and inv.investigation_phase >= 2:
		_show_may_thought("รู้ตัวการจากเต่าดำครบแล้ว! เดินไปที่คอมหลักเพื่อเข้า Safe Mode กำจัดมัลแวร์และกู้ไฟล์ได้เลย", "smile")
		return
	if not _bookshelf_inspected or not _ev_drive_collected:
		_show_may_thought("โน้ตบุ๊กชมรม 'เต่าดำ' กับแฟลชไดรฟ์เปล่า... เหมือนเราเก็บไว้ที่ชั้นหนังสือนะ", "confuse")
	elif not _forensic_image_created:
		_show_may_thought("ได้แฟลชไดรฟ์ EV-01 มาแล้ว เอาไปทำสำเนา Forensic Image ที่คอมหลักกันเถอะ!", "normal")
	elif not _pc_wifi_cut:
		_show_may_thought("เอ๊ะ! เวลาคอมติดไวรัสแบบนี้ เราควรปิด Wi-Fi ตัดเน็ตคอมหลักไว้ก่อนด้วยนะ เดี๋ยวมัลแวร์ส่งข้อมูลออกข้างนอก!", "shout")
	else:
		_show_may_thought("พร้อมแล้ว! เดินไปเปิดโน้ตบุ๊ก 'เต่าดำ' บนโต๊ะเพื่อสืบสวนหลักฐานได้เลย", "smile")


func _schedule_post_taodam_debrief_dialogue() -> void:
	_set_story_flag("scene06_debrief_pending", false)
	_set_story_flag("scene06_debrief_played", true)
	var scene_ref: WeakRef = weakref(self)
	get_tree().create_timer(0.65).timeout.connect(func() -> void:
		var s := scene_ref.get_ref() as Node
		if is_instance_valid(s) and s.has_method("_play_post_taodam_debrief_dialogue"):
			s.call("_play_post_taodam_debrief_dialogue")
	)


func _play_post_taodam_debrief_dialogue() -> void:
	var lines: Array[Dictionary] = [
		{
			"speaker": "เมย์",
			"character": "may",
			"emotion": "smile",
			"text": "พี่มาร์ชคะ! หนูแกะบนเต่าดำครบแล้วค่ะ ไฟล์ส่งมาจากโดเมนปลอม @universcity.example รันมาโครตอน 19:02:10 ฝังตัวชื่อ Office_Update_Helper โหมด FILE_WIPE ค่ะ!"
		},
		{
			"speaker": "พี่มาร์ช",
			"character": "march",
			"emotion": "smile",
			"text": "เก่งมากเมย์! รู้ชื่อทั้ง Task และไฟล์เพย์โหลดชัดเจนแล้ว ทีนี้เดินไปเปิดคอมหลักใน 'Safe Mode' ลบ Scheduled Task ลบไฟล์ใน AppData แล้วค่อยกู้ Backup เวอร์ชันก่อน 19:02 น. ได้เลย!"
		}
	]
	if playground and playground.has_method("play_dialogue_sequence"):
		playground.play_dialogue_sequence(lines, func() -> void:
			_show_may_thought("เดินไปเปิดคอมหลักเพื่อเข้า Safe Mode กำจัดมัลแวร์ได้เลย!", "smile")
		)


func _play_march_opening_phone_call() -> void:
	_set_story_flag("scene04_march_call_played", true)

	var may_report_line: String = ""
	var march_reply_line: String = ""

	if _pc_wifi_cut:
		may_report_line = "ก็เป็นอย่างที่เล่าไปแหละค่าพี่มาร์ช... แต่หนูรีบปิด Wi-Fi บนคอมไว้ก่อนแล้วนะคะ!"
		march_reply_line = "เก่งมากเลยเมย์! ตัด Wi-Fi ไว้ก่อนแบบนี้ปลอดภัยขึ้นเยอะเลย"
	else:
		may_report_line = "ก็เป็นอย่างที่เล่าไปแหละค่าพี่มาร์ช... แหะๆ หนูมัวแต่ตกใจจนลืมปิด Wi-Fi บนคอมเลยค่ะ!"
		march_reply_line = "ไม่เป็นไรๆ ใจเย็นก่อนนะเมย์ เดี๋ยววางสายแล้วแวะไปกดปิด Wi-Fi บนคอมหลักไว้ด้วยนะ จะได้ไม่เชื่อมต่อข้างนอก"

	var lines: Array[Dictionary] = [
		{
			"speaker": "เมย์",
			"character": "may",
			"emotion": "tire" if _pc_wifi_cut else "shout",
			"text": may_report_line
		},
		{
			"speaker": "พี่มาร์ช",
			"character": "march",
			"emotion": "smile",
			"text": march_reply_line
		},
		{
			"speaker": "พี่มาร์ช",
			"character": "march",
			"emotion": "normal",
			"text": "ว่าแต่ โน้ตบุ๊กชมรม 'เต่าดำ' ยังอยู่ที่ห้องเมย์มั้ย? แล้วพอมีแฟลชไดรฟ์เปล่าสักอันรึเปล่า?"
		},
		{
			"speaker": "เมย์",
			"character": "may",
			"emotion": "smile",
			"text": "ยังอยู่ค่ะพี่มาร์ช! เดี๋ยวหนูไปหยิบมาทำสำเนาไฟล์ลงแฟลชไดรฟ์แล้วเปิดตรวจบน 'เต่าดำ' เลยนะคะ"
		}
	]

	if playground and playground.has_method("play_dialogue_sequence"):
		playground.play_dialogue_sequence(lines, Callable(self, "_on_march_opening_call_finished"))
	else:
		_on_march_opening_call_finished()


func _on_march_opening_call_finished() -> void:
	_chat_with_march_completed = true
	_sync_self_initiated_containment_from_state()
	save_playground_state()


func _sync_self_initiated_containment_from_state() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if not inv or not ("playground_state" in inv) or not inv.playground_state:
		return
	var st: Object = inv.playground_state
	if st.has_method("has_self_initiated_action"):
		_pc_wifi_cut = _pc_wifi_cut or (st.call("has_self_initiated_action", "wifi_off") == true)
	if "guided_containment_actions" in st and st.guided_containment_actions is Dictionary:
		_pc_wifi_cut = _pc_wifi_cut or bool((st.guided_containment_actions as Dictionary).get("wifi_off", false))


func _capture_custom_world_state() -> Dictionary:
	return {
		"chat_with_march_completed": _chat_with_march_completed,
		"pc_wifi_cut": _pc_wifi_cut,
		"taodam_ready_on_desk": _taodam_ready_on_desk,
		"bookshelf_inspected": _bookshelf_inspected,
		"ev_drive_collected": _ev_drive_collected,
		"forensic_image_created": _forensic_image_created
	}


func _apply_custom_world_state(state: Dictionary) -> void:
	_chat_with_march_completed = bool(state.get("chat_with_march_completed", _chat_with_march_completed))
	_pc_wifi_cut = bool(state.get("pc_wifi_cut", _pc_wifi_cut))
	_taodam_ready_on_desk = bool(state.get("taodam_ready_on_desk", _taodam_ready_on_desk))
	_bookshelf_inspected = bool(state.get("bookshelf_inspected", _bookshelf_inspected))
	_ev_drive_collected = bool(state.get("ev_drive_collected", _ev_drive_collected))
	_forensic_image_created = bool(state.get("forensic_image_created", _forensic_image_created))


func _sync_world_object_states() -> void:
	if ev_drive_object:
		if _ev_drive_collected:
			ev_drive_object.hide()
			ev_drive_object.collision_layer = 0
			if ev_drive_object.interaction_area:
				ev_drive_object.interaction_area.collision_layer = 0
		else:
			ev_drive_object.show()
	if tao_dam_object:
		if _taodam_ready_on_desk or _bookshelf_inspected:
			tao_dam_object.show()
			tao_dam_object.collision_layer = 1
			if tao_dam_object.interaction_area:
				tao_dam_object.interaction_area.collision_layer = 2
				tao_dam_object.interaction_area.monitoring = true
				tao_dam_object.interaction_area.monitorable = true
		else:
			tao_dam_object.hide()
			tao_dam_object.collision_layer = 0
			if tao_dam_object.interaction_area:
				tao_dam_object.interaction_area.collision_layer = 0
				tao_dam_object.interaction_area.monitoring = false
				tao_dam_object.interaction_area.monitorable = false


func _connect_all_interact_objects() -> void:
	var objects = find_children("*", "InteractObject", true, false)
	for node in objects:
		var child: InteractObject = node as InteractObject
		if not child:
			continue
		if child.object_id == "object" and child.name == "Desktop":
			child.object_id = "computer"
		var oid: String = child.object_id.to_lower()
		if oid == "taodam" or oid == "notebook":
			tao_dam_object = child
		elif oid == "bookshelf":
			bookshelf_object = child
		elif oid == "ev_drive" or child.name.to_lower() == "evdrive":
			child.object_id = "ev_drive"
			child.gives_item = false
			ev_drive_object = child
		elif oid == "computer" or oid == "desktop":
			computer_object = child

		if not child.interaction_requested.is_connected(_on_interactable_requested):
			child.interaction_requested.connect(_on_interactable_requested)
		if not child.player_approached.is_connected(_on_interactable_approached):
			child.player_approached.connect(_on_interactable_approached)
		if not child.player_left.is_connected(_on_interactable_left):
			child.player_left.connect(_on_interactable_left)


func _unhandled_input(event: InputEvent) -> void:
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused is LineEdit or focused is TextEdit:
		return

	if event.is_action_pressed("Exit") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Q):
		if _close_active_overlay():
			get_viewport().set_input_as_handled()
			return


func _close_active_overlay() -> bool:
	if _item_pickup_showcase and _item_pickup_showcase.visible and _item_pickup_showcase.has_method("close_showcase"):
		_item_pickup_showcase.call("close_showcase")
		return true
	if _universal_item_panel and _universal_item_panel.visible and _universal_item_panel.has_method("close_panel"):
		_universal_item_panel.call("close_panel")
		return true
	if _pc_desktop and _pc_desktop.visible:
		_on_pc_containment_closed()
		return true
	if note_board_ui and note_board_ui.visible:
		if note_board_ui.has_method("close_board"):
			note_board_ui.close_board()
		else:
			note_board_ui.hide()
		return true
	return false


func _on_player_interacted(_p: BasePlayer) -> void:
	if _is_modal_blocking():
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
	if not is_instance_valid(player):
		_nearby_object = alive[alive.size() - 1]
		return _nearby_object
	var ref_pos: Vector2 = player.global_position
	var best: InteractObject = alive[0]
	var best_d: float = ref_pos.distance_squared_to(best.global_position)
	for i in range(1, alive.size()):
		var d: float = ref_pos.distance_squared_to(alive[i].global_position)
		if d < best_d:
			best_d = d
			best = alive[i]
	_nearby_object = best
	return best


func _on_interactable_approached(object: InteractObject, _p: Node2D) -> void:
	if object and not _nearby_objects.has(object):
		_nearby_objects.append(object)
	_nearby_object = _pick_nearest_nearby_object()
	if playground and not _is_modal_blocking() and _nearby_object != null:
		playground.set_inspect_tutorial_visible(true)
	if object_detail:
		object_detail.hide()


func _on_interactable_left(object: InteractObject, _p: Node2D) -> void:
	_nearby_objects.erase(object)
	if _nearby_object == object:
		_nearby_object = _pick_nearest_nearby_object()
	if _nearby_object == null and playground:
		playground.set_inspect_tutorial_visible(false)


func _on_interactable_requested(interact_object: InteractObject) -> void:
	if not interact_object or _is_modal_blocking():
		return
	var cur_frame: int = Engine.get_process_frames()
	if cur_frame == _last_interact_frame and _last_interact_obj == interact_object:
		return
	_last_interact_frame = cur_frame
	_last_interact_obj = interact_object
	_idle_accum = 0.0

	var obj_id: String = interact_object.object_id.to_lower()
	if obj_id == "object" and (interact_object.name.to_lower() == "evdrive" or interact_object.name.to_lower() == "ev_drive"):
		obj_id = "ev_drive"
	elif obj_id == "object" and interact_object.name.to_lower() == "desktop":
		obj_id = "computer"

	var inv_mgr = get_node_or_null("/root/InventoryManager")

	match obj_id:
		"note_board":
			if inv_mgr and inv_mgr.has_method("pin_all_inventory_notes_to_board"):
				inv_mgr.pin_all_inventory_notes_to_board()
			open_note_board()

		"bookshelf", "ev_drive":
			if not _bookshelf_inspected or not _ev_drive_collected:
				_inspect_bookshelf_and_pickup_taodam()
			else:
				_show_may_thought("หยิบโน้ตบุ๊ก 'เต่าดำ' มาวางที่โต๊ะ กับเก็บแฟลชไดรฟ์ EV-01 ไว้แล้ว!", "normal")

		"taodam", "notebook":
			if not _forensic_image_created:
				_show_may_thought("ต้องเอาแฟลชไดรฟ์ EV-01 ไปทำสำเนา Forensic Image ที่คอมหลักของเราก่อนนำมาตรวจในเต่าดำนะ!", "confuse")
				return
			_enter_taodam_investigation_directly()

		"computer", "desktop":
			if inv_mgr and "investigation_phase" in inv_mgr and inv_mgr.investigation_phase >= 2:
				if inv_mgr.has_method("pin_all_inventory_notes_to_board"):
					inv_mgr.pin_all_inventory_notes_to_board()
				inv_mgr.investigation_phase = 3
				save_playground_state()
				var result: Error = GlobalSettings.change_scene_preloaded(get_tree(), SCENE_07_PATH) if has_node("/root/GlobalSettings") else get_tree().change_scene_to_file(SCENE_07_PATH)
				if result != OK:
					push_error("Unable to load Scene 7 recovery: %s (error %d)" % [SCENE_07_PATH, result])
				return

			if _bookshelf_inspected and _ev_drive_collected and not _forensic_image_created:
				_create_forensic_image_on_pc()
				return

			_open_pc_containment_overlay()


# ---------------------------------------------------------------------------
# May's PC Overlay (Wi-Fi Containment Only - Light Theme)
# ---------------------------------------------------------------------------
func _open_pc_containment_overlay() -> void:
	if player:
		player.set_movement_enabled(false)
	if not _pc_overlay_layer:
		_pc_overlay_layer = CanvasLayer.new()
		_pc_overlay_layer.name = "PCContainmentLayer"
		_pc_overlay_layer.layer = 14
		add_child(_pc_overlay_layer)

		_pc_desktop = DESKTOP_SCREEN_SCENE.instantiate() as Control
		_pc_desktop.name = "ContainmentDesktop"
		_pc_overlay_layer.add_child(_pc_desktop)

		if _pc_desktop.has_method("set_wifi_connected"):
			_pc_desktop.call("set_wifi_connected", not _pc_wifi_cut)
		if _pc_desktop.has_signal("wifi_toggled"):
			_pc_desktop.connect("wifi_toggled", _on_pc_wifi_toggled)
		if _pc_desktop.has_signal("closed"):
			_pc_desktop.connect("closed", _on_pc_containment_closed)

		var clock_lbl := _pc_desktop.find_child("ClockLabel", true, false) as Label
		if clock_lbl:
			clock_lbl.text = "21:31"

		var tabs := _pc_desktop.find_child("TaskbarTabsContainer", true, false) as HBoxContainer
		if tabs and not tabs.has_node("PCItemBagTab"):
			var pbtn := Button.new()
			pbtn.name = "PCItemBagTab"
			pbtn.theme_type_variation = &"TaskbarButton"
			pbtn.text = "กระเป๋าไอเทม [Tab]"
			pbtn.icon = preload("res://assets/Icon32x32/item.png")
			pbtn.expand_icon = true
			pbtn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			pbtn.custom_minimum_size = Vector2(126, 24)
			pbtn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			pbtn.pressed.connect(_toggle_item_panel)
			tabs.add_child(pbtn)

		var strip := PanelContainer.new()
		strip.name = "ContainmentBanner"
		strip.anchor_left = 0.5
		strip.anchor_right = 0.5
		strip.anchor_top = 0.0
		strip.anchor_bottom = 0.0
		strip.offset_left = -260.0
		strip.offset_right = 260.0
		strip.offset_top = 6.0
		strip.offset_bottom = 34.0
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.975, 0.985, 0.998, 0.96)
		sb.border_color = Color(0.102, 0.451, 0.910, 0.9)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(6)
		sb.content_margin_left = 12.0
		sb.content_margin_right = 12.0
		sb.content_margin_top = 4.0
		sb.content_margin_bottom = 4.0
		strip.add_theme_stylebox_override("panel", sb)
		_pc_overlay_layer.add_child(strip)

		_pc_status_banner = Label.new()
		_pc_status_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_pc_status_banner.add_theme_font_override("font", FONT_THAI)
		_pc_status_banner.add_theme_font_size_override("font_size", 11)
		_pc_status_banner.add_theme_color_override("font_color", Color(0.08, 0.14, 0.24, 1.0))
		strip.add_child(_pc_status_banner)

	_pc_overlay_layer.show()
	if _pc_desktop:
		_pc_desktop.show()
	_refresh_pc_containment_banner()


func _on_pc_wifi_toggled(is_connected: bool) -> void:
	_pc_wifi_cut = not is_connected
	if _pc_wifi_cut:
		var inv = get_node_or_null("/root/InventoryManager")
		if inv and "playground_state" in inv and inv.playground_state and inv.playground_state.has_method("record_guided_containment_action"):
			inv.playground_state.call("record_guided_containment_action", "wifi_off", true)
	_refresh_pc_containment_banner()


func _refresh_pc_containment_banner() -> void:
	if not _pc_status_banner:
		return
	if _pc_wifi_cut:
		_pc_status_banner.text = "[[OK]] ตัด Wi-Fi เรียบร้อยแล้ว - กด 'ออก' มุมขวาล่างเพื่อกลับห้องนอนได้เลย"
		_pc_status_banner.add_theme_color_override("font_color", Color(0.082, 0.502, 0.239, 1.0))
	else:
		_pc_status_banner.text = "กักกันคอมหลัก: [ ] กดตัด Wi-Fi ที่ไอคอนมุมขวาล่าง"
		_pc_status_banner.add_theme_color_override("font_color", Color(0.11, 0.18, 0.30, 1.0))


func _on_pc_containment_closed() -> void:
	if _pc_desktop:
		_pc_desktop.hide()
	if _pc_overlay_layer:
		_pc_overlay_layer.hide()
	if player:
		player.set_movement_enabled(true)
	save_playground_state()


# ---------------------------------------------------------------------------
# TaoDam Pickup & EV-DRIVE Clone Bubble
# ---------------------------------------------------------------------------
func _inspect_bookshelf_and_pickup_taodam() -> void:
	_bookshelf_inspected = true
	_taodam_ready_on_desk = true
	_ev_drive_collected = true

	if tao_dam_object:
		tao_dam_object.show()
		tao_dam_object.collision_layer = 1
		if tao_dam_object.interaction_area:
			tao_dam_object.interaction_area.collision_layer = 2
			tao_dam_object.interaction_area.monitoring = true
			tao_dam_object.interaction_area.monitorable = true

	if ev_drive_object:
		ev_drive_object.hide()
		ev_drive_object.collision_layer = 0
		if ev_drive_object.interaction_area:
			ev_drive_object.interaction_area.collision_layer = 0

	var inv = get_node_or_null("/root/InventoryManager")
	var taodam_entry: Dictionary = {}
	if inv:
		if inv.has_method("add_panel_item"):
			taodam_entry = inv.call("add_panel_item", "taodam_notebook")
			inv.call("add_panel_item", "ev_drive")
		if inv.has_method("add_item"):
			inv.add_item("ev_drive", "EV-DRIVE", load("res://assets/Icon32x32/disk.png"), "EV-DRIVE (E:) - แฟลชไดรฟ์สำหรับเก็บ Forensic Image แบบ Read-Only")
		if "playground_state" in inv and inv.playground_state:
			inv.playground_state.save_taodam_scene05({
				"wifi_disconnected": true,
				"personal_accounts_unlinked": true,
				"no_important_files": true,
				"isolation_completed": true
			})

	save_playground_state()

	if _item_pickup_showcase and _item_pickup_showcase.has_method("show_item"):
		_item_pickup_showcase.call(
			"show_item",
			"taodam_notebook",
			str(taodam_entry.get("title", "โน้ตบุ๊กชมรม 'เต่าดำ' & แฟลชไดรฟ์ EV-01")),
			str(taodam_entry.get("category", "เครื่องมือสืบสวน")),
			str(taodam_entry.get("body", "")) + "\n\n(ได้แฟลชไดรฟ์หลักฐาน EV-01 มาพร้อมกันแล้ว - นำไปทำสำเนา Read-Only ที่คอมหลักได้เลย)",
			str(taodam_entry.get("ability", "")),
			str(taodam_entry.get("icon_path", "res://assets/Icon32x32/tools.png"))
		)


func _create_forensic_image_on_pc() -> void:
	_forensic_image_created = true
	_taodam_ready_on_desk = true

	var inv = get_node_or_null("/root/InventoryManager")
	if inv and inv.has_method("add_panel_item"):
		inv.call("add_panel_item", "ev_drive")
		inv.call("add_panel_item", "note_forensic_prep")

	save_playground_state()

	# Notify via MayThoughtBubble + gentle Wi-Fi containment nudge if still online!
	if not _pc_wifi_cut:
		_show_may_thought("ทำสำเนาหลักฐาน Read-Only ลง EV-DRIVE สำเร็จแล้ว! เอ๊ะ... คอมหลักยังเปิด Wi-Fi อยู่เลย เวลาเกิดเหตุแบบนี้ควรปิด Wi-Fi กักกันเครื่องไว้ก่อนด้วยนะ", "normal")
	else:
		_show_may_thought("ทำสำเนาหลักฐาน Read-Only ลง EV-DRIVE สำเร็จแล้ว! นำไปเปิดตรวจบนโน้ตบุ๊ก 'เต่าดำ' ได้เลย", "smile")


func _enter_taodam_investigation_directly() -> void:
	save_playground_state()
	var inv = get_node_or_null("/root/InventoryManager")
	if inv:
		if inv.has_method("remove_item"):
			inv.remove_item("ev_drive")
		if inv.investigation_phase < 1:
			inv.investigation_phase = 1
		if "playground_state" in inv and inv.playground_state:
			inv.playground_state.save_taodam_scene05({
				"wifi_disconnected": true,
				"personal_accounts_unlinked": true,
				"no_important_files": true,
				"isolation_completed": true
			})

	if not _get_story_flag("taodam_t05_auto_logged"):
		_set_story_flag("taodam_t05_auto_logged", true)
		TelemetryManager.track_event("Scene_05", "T05", "taodam_isolated_ready", 0.5, true, 1, false, {
			"isolated_environment": true,
			"direct_scene06_flow": true
		})

	var target_scene: String = SCENE_06_PATH
	var result: Error = GlobalSettings.change_scene_preloaded(get_tree(), target_scene) if has_node("/root/GlobalSettings") else get_tree().change_scene_to_file(target_scene)
	if result != OK:
		push_error("Unable to load TaoDam investigation scene: %s (error %d)" % [target_scene, result])


func _get_story_flag(flag_name: String) -> bool:
	var inv := get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state and inv.playground_state.has_method("get_story_flag"):
		return bool(inv.playground_state.call("get_story_flag", flag_name, false))
	return false


func _set_story_flag(flag_name: String, val: bool) -> void:
	var inv := get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state and inv.playground_state.has_method("set_story_flag"):
		inv.playground_state.call("set_story_flag", flag_name, val)
