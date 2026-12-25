extends BaseWorldScene

const SCENE_05_PATH: String = "res://scenes/scene_05_taodam_desktop/Scene_05_TaoDam_Desktop.tscn"
const SCENE_06_PATH: String = "res://scenes/scene_06_taodam_investigation/Scene_06_TaoDam_Investigation.tscn"
const DESKTOP_SCREEN_SCENE: PackedScene = preload("res://ui/os_simulation/desktop_screen.tscn")
const FONT_THAI: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")
const FONT_THAI_REG: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Regular.ttf")

@onready var player: BasePlayer = $Playground/Player
@onready var status_label: Label = find_child("TaskObjective", true, false) as Label
@onready var phone_toggle_button: Button = find_child("PhoneToggleButton", true, false) as Button
@onready var inspect_hint: Button = find_child("InspectHint", true, false) as Button
@onready var phone_panel: Control = find_child("PhonePanel", true, false) as Control
@onready var playground: Node = $Playground
@onready var ev_drive_panel: Panel = find_child("EVDrivePanel", true, false) as Panel
@onready var ev_drive_label: Label = get_node_or_null("CanvasLayer/EVDrivePanel/Content/Label") as Label

var tao_dam_object: InteractObject
var bookshelf_object: InteractObject
var ev_drive_object: InteractObject
var computer_object: InteractObject
var object_detail: Label
var _nearby_object: InteractObject

var _chat_with_march_completed: bool = false
var _pc_wifi_cut: bool = false
var _pc_backup_paused: bool = false
var _pc_containment_done: bool = false
var _taodam_ready_on_desk: bool = false
var _bookshelf_inspected: bool = false
var _ev_drive_collected: bool = false
var _forensic_image_created: bool = false
var _last_interact_frame: int = -1
var _last_interact_obj: InteractObject = null
var _ev_panel_opened_frame: int = -1

var _pc_overlay_layer: CanvasLayer = null
var _pc_desktop: Control = null
var _pc_status_banner: Label = null
var _pc_sync_popup: PanelContainer = null
var _pc_sync_status_lbl: Label = null
var _pc_sync_pause_btn: Button = null
var _pc_phone_tab_btn: Button = null
var _arrival_banner: PanelContainer = null
var _arrival_tween: Tween = null

func _ready() -> void:
	super._ready()
	player_node = player
	
	if player:
		object_detail = player.get_node_or_null("ObjectDatail")
	if not object_detail:
		object_detail = find_child("ObjectDatail", true, false) as Label
	if object_detail:
		object_detail.set_anchors_preset(Control.PRESET_TOP_LEFT)
		object_detail.position = Vector2(-70.0, -49.0)
		object_detail.size = Vector2(160.0, 20.0)
		object_detail.hide()

	if ev_drive_panel:
		ev_drive_panel.hide()
	if inspect_hint:
		inspect_hint.hide()
		inspect_hint.focus_mode = Control.FOCUS_NONE
		inspect_hint.pressed.connect(func() -> void:
			if _nearby_object:
				_on_interactable_requested(_nearby_object)
		)
	
	if status_label:
		status_label.text = "     ภารกิจ: กด [Tab] หรือ [C] เปิดมือถือ\n           - เล่าเหตุการณ์และปรึกษาพี่มาร์ช (March)"
	
	if phone_panel:
		phone_panel.hide()
		if phone_panel.has_method("switch_to_contact"):
			phone_panel.current_contact = "march"
		if phone_panel.has_signal("march_chat_completed"):
			phone_panel.march_chat_completed.connect(_on_march_chat_completed)
		if phone_panel.has_signal("taodam_phase_unlocked"):
			phone_panel.connect("taodam_phase_unlocked", _on_taodam_phase_unlocked)
		if phone_panel.has_signal("closed"):
			phone_panel.closed.connect(_on_phone_closed)
	if has_node("/root/GlobalSettings"):
		GlobalSettings.preload_scene_async(SCENE_05_PATH)
	
	if phone_toggle_button:
		phone_toggle_button.text = "- กด [Tab] แผงอุปกรณ์"
		phone_toggle_button.focus_mode = Control.FOCUS_NONE
		phone_toggle_button.pressed.connect(_toggle_phone)
		if phone_panel and phone_panel.has_method("attach_unread_dot_to_button"):
			phone_panel.attach_unread_dot_to_button(phone_toggle_button)
	
	var ev_close_btn: Button = get_node_or_null("CanvasLayer/EVDrivePanel/Content/CloseButton") as Button
	if ev_close_btn:
		ev_close_btn.pressed.connect(_on_ev_panel_close_pressed)
	
	_connect_all_interact_objects()
	
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and "investigation_phase" in inv and inv.investigation_phase == 2:
		# ผู้เล่นสืบสวนบนเต่าดำเสร็จแล้ว กลับมาห้องนอนเพื่อแปะโน้ตและไปเครื่อง PC
		_chat_with_march_completed = true
		_pc_wifi_cut = true
		_pc_backup_paused = true
		_pc_containment_done = true
		_bookshelf_inspected = true
		_ev_drive_collected = true
		_forensic_image_created = true
		_taodam_ready_on_desk = true
		if ev_drive_object:
			ev_drive_object.hide()
			ev_drive_object.collision_layer = 0
			if ev_drive_object.interaction_area:
				ev_drive_object.interaction_area.collision_layer = 0
		if tao_dam_object:
			tao_dam_object.show()
			tao_dam_object.collision_layer = 1
			if tao_dam_object.interaction_area:
				tao_dam_object.interaction_area.collision_layer = 2
				tao_dam_object.interaction_area.monitoring = true
				tao_dam_object.interaction_area.monitorable = true
		if phone_panel:
			if phone_panel.has_method("set_task_completed"):
				phone_panel.set_task_completed("isolate_network", true)
				phone_panel.set_task_completed("prepare_taodam", true)
				phone_panel.set_task_completed("make_image", true)
				phone_panel.set_task_completed("open_taodam", true)
			if phone_panel.has_method("add_task"):
				phone_panel.add_task("pin_notes", "นำโน้ตความรู้ทั้ง 3 แผ่นไปแปะที่ NoteBoard [Spacebar]", false)
				phone_panel.add_task("recover_pc", "เดินไปที่เครื่อง PC ของเมย์ [Spacebar] เพื่อกู้คืนข้อมูล", false)
		_refresh_objective_text()
	elif inv and inv.has_method("has_item") and inv.has_item("ev_drive"):
		_chat_with_march_completed = true
		_pc_wifi_cut = true
		_pc_backup_paused = true
		_pc_containment_done = true
		_ev_drive_collected = true
		_bookshelf_inspected = true
		_taodam_ready_on_desk = true
		if ev_drive_object:
			ev_drive_object.hide()
			ev_drive_object.collision_layer = 0
			if ev_drive_object.interaction_area:
				ev_drive_object.interaction_area.collision_layer = 0
		if tao_dam_object:
			tao_dam_object.show()
			tao_dam_object.collision_layer = 1
			if tao_dam_object.interaction_area:
				tao_dam_object.interaction_area.collision_layer = 2
				tao_dam_object.interaction_area.monitoring = true
				tao_dam_object.interaction_area.monitorable = true
	else:
		if ev_drive_object:
			ev_drive_object.show()
		# Hide tao_dam_object until bookshelf is inspected
		if tao_dam_object:
			tao_dam_object.hide()
			tao_dam_object.collision_layer = 0
			if tao_dam_object.interaction_area:
				tao_dam_object.interaction_area.collision_layer = 0
				tao_dam_object.interaction_area.monitoring = false
				tao_dam_object.interaction_area.monitorable = false

	if player:
		player.set_movement_enabled(true)

	# Restore saved Playground state (player position, facing, and interaction flags) if returning from TaoDam
	if restore_playground_state():
		_sync_world_object_states()
		_refresh_objective_text()
	else:
		_sync_self_initiated_containment_from_state()
		_refresh_objective_text()
		if inv and "investigation_phase" in inv and inv.investigation_phase < 2:
			_maybe_show_present_arrival_banner()


func _exit_tree() -> void:
	super._exit_tree()
	if _arrival_tween and _arrival_tween.is_valid():
		_arrival_tween.kill()


func _sync_self_initiated_containment_from_state() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if not inv or not ("playground_state" in inv) or not inv.playground_state:
		return
	var st: Object = inv.playground_state
	if st.has_method("has_self_initiated_action"):
		_pc_wifi_cut = _pc_wifi_cut or (st.call("has_self_initiated_action", "wifi_off") == true)
		_pc_backup_paused = _pc_backup_paused or (st.call("has_self_initiated_action", "autosync_paused") == true)
	if _pc_wifi_cut and _pc_backup_paused:
		_pc_containment_done = true
		if st.has_method("set_story_flag"):
			st.call("set_story_flag", "scene04_pc_contained_done", true)


func _maybe_show_present_arrival_banner() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if not inv or not ("playground_state" in inv) or not inv.playground_state:
		return
	var st: Object = inv.playground_state
	if st.has_method("get_story_flag") and st.call("get_story_flag", "scene04_arrival_banner_shown", false) == true:
		return
	if st.has_method("set_story_flag"):
		st.call("set_story_flag", "scene04_arrival_banner_shown", true)

	var canvas := get_node_or_null("CanvasLayer") as CanvasLayer
	var host: Node = canvas if canvas else self
	_arrival_banner = PanelContainer.new()
	_arrival_banner.name = "PresentArrivalBanner"
	_arrival_banner.anchor_left = 0.0
	_arrival_banner.anchor_right = 0.0
	_arrival_banner.anchor_top = 0.0
	_arrival_banner.anchor_bottom = 0.0
	_arrival_banner.offset_left = 14.0
	_arrival_banner.offset_right = 304.0
	_arrival_banner.offset_top = 12.0
	_arrival_banner.offset_bottom = 48.0
	_arrival_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.10, 0.18, 0.94)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color(0.45, 0.78, 1.0, 0.85)
	sb.corner_radius_top_left = 18
	sb.corner_radius_top_right = 18
	sb.corner_radius_bottom_left = 18
	sb.corner_radius_bottom_right = 18
	sb.content_margin_left = 18.0
	sb.content_margin_right = 18.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	_arrival_banner.add_theme_stylebox_override("panel", sb)
	host.add_child(_arrival_banner)

	var lbl := Label.new()
	lbl.text = "ปัจจุบัน — 21:30 | ห้องนอนของเมย์"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", FONT_THAI)
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(0.84, 0.94, 1.0, 1.0))
	_arrival_banner.add_child(lbl)

	if _arrival_tween and _arrival_tween.is_valid():
		_arrival_tween.kill()
	_arrival_tween = create_tween()
	_arrival_tween.tween_interval(2.0)
	_arrival_tween.tween_property(_arrival_banner, "modulate:a", 0.0, 0.45)
	var banner_ref: WeakRef = weakref(_arrival_banner)
	_arrival_tween.tween_callback(func() -> void:
		var b := banner_ref.get_ref() as Node
		if is_instance_valid(b):
			b.queue_free()
	)

func _capture_custom_world_state() -> Dictionary:
	return {
		"chat_with_march_completed": _chat_with_march_completed,
		"pc_wifi_cut": _pc_wifi_cut,
		"pc_backup_paused": _pc_backup_paused,
		"pc_containment_done": _pc_containment_done,
		"taodam_ready_on_desk": _taodam_ready_on_desk,
		"bookshelf_inspected": _bookshelf_inspected,
		"ev_drive_collected": _ev_drive_collected,
		"forensic_image_created": _forensic_image_created
	}

func _apply_custom_world_state(state: Dictionary) -> void:
	_chat_with_march_completed = bool(state.get("chat_with_march_completed", _chat_with_march_completed))
	_pc_wifi_cut = bool(state.get("pc_wifi_cut", _pc_wifi_cut))
	_pc_backup_paused = bool(state.get("pc_backup_paused", _pc_backup_paused))
	_pc_containment_done = bool(state.get("pc_containment_done", _pc_containment_done))
	_taodam_ready_on_desk = bool(state.get("taodam_ready_on_desk", _taodam_ready_on_desk))
	_bookshelf_inspected = bool(state.get("bookshelf_inspected", _bookshelf_inspected))
	_ev_drive_collected = bool(state.get("ev_drive_collected", _ev_drive_collected))
	_forensic_image_created = bool(state.get("forensic_image_created", _forensic_image_created))
	if phone_panel:
		if _chat_with_march_completed and phone_panel.has_method("finish_march_chat"):
			phone_panel.call("finish_march_chat")
		if _pc_containment_done and phone_panel.has_method("trigger_pc_contained_reply"):
			phone_panel.call("trigger_pc_contained_reply", true)
		if phone_panel.has_method("set_task_completed"):
			if _pc_containment_done:
				phone_panel.set_task_completed("isolate_network", true)
			if _bookshelf_inspected:
				phone_panel.set_task_completed("prepare_taodam", true)
			if _forensic_image_created:
				phone_panel.set_task_completed("make_image", true)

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
			child.prompt_message = "- กด [Spacebar] ใช้คอมพิวเตอร์"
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

	if ev_drive_panel and ev_drive_panel.visible and Engine.get_process_frames() != _ev_panel_opened_frame:
		if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER):
			_on_ev_panel_close_pressed()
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

func _close_active_overlay() -> bool:
	if _pc_sync_popup and _pc_sync_popup.visible:
		_pc_sync_popup.hide()
		return true
	if phone_panel and phone_panel.visible:
		_toggle_phone()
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
	if ev_drive_panel and ev_drive_panel.visible:
		ev_drive_panel.hide()
		if player:
			player.set_movement_enabled(true)
		return true
	return false

func _toggle_phone(target_mode: String = "") -> void:
	if not phone_panel:
		return
	if not phone_panel.visible:
		if phone_panel.has_method("open_phone"):
			phone_panel.open_phone(target_mode)
			phone_panel.switch_to_contact("march")
		else:
			phone_panel.show()
		
		if (target_mode == "" or target_mode == "chat") and not _chat_with_march_completed:
			if player:
				player.set_movement_enabled(false)
			if phone_panel.has_method("start_march_chat"):
				phone_panel.start_march_chat()
	else:
		if target_mode != "" and phone_panel.has_method("toggle_phone"):
			phone_panel.toggle_phone(target_mode)
		else:
			if phone_panel.has_method("close_phone"):
				phone_panel.close_phone()
			else:
				phone_panel.hide()

func _on_march_chat_completed() -> void:
	_chat_with_march_completed = true
	_sync_self_initiated_containment_from_state()
	if is_instance_valid(player) and not (_pc_desktop and _pc_desktop.visible):
		player.set_movement_enabled(true)
	_refresh_objective_text()

func _on_taodam_phase_unlocked() -> void:
	_pc_containment_done = true
	_refresh_objective_text()

func _on_phone_closed() -> void:
	if not _chat_with_march_completed:
		_on_march_chat_completed()
	if is_instance_valid(player) and not (_pc_desktop and _pc_desktop.visible):
		player.set_movement_enabled(true)

func _on_player_interacted(_p: BasePlayer) -> void:
	if _nearby_object:
		_on_interactable_requested(_nearby_object)

func _on_interactable_approached(object: InteractObject, _p: Node2D) -> void:
	_nearby_object = object
	if inspect_hint:
		if object and not object.prompt_message.is_empty():
			inspect_hint.text = object.prompt_message
		else:
			inspect_hint.text = "- กด [Spacebar] เพื่อสำรวจ"
		inspect_hint.show()
	
	if object_detail and object:
		var inv_chk = get_node_or_null("/root/InventoryManager")
		match object.object_id.to_lower():
			"taodam", "notebook":
				if inv_chk and "investigation_phase" in inv_chk and inv_chk.investigation_phase >= 2:
					object_detail.text = "TaoDam: สืบสวนครบทุกขั้นตอนแล้ว (ไปที่กระดาน NoteBoard และ PC)"
				elif not _forensic_image_created:
					object_detail.text = "TaoDam: วางพร้อมแล้ว! ไปทำ Image ใส่แฟลชไดรฟ์ที่ PC ก่อน"
				else:
					object_detail.text = "TaoDam: กด [Spacebar] เพื่อเปิดเครื่องเต่าดำ"
			"bookshelf":
				if not _pc_containment_done:
					object_detail.text = "Bookshelf: ไปที่เครื่อง PC ตัด Wi-Fi และหยุด Auto-Sync ก่อน!"
				elif not _bookshelf_inspected:
					object_detail.text = "Bookshelf: กด [Spacebar] เพื่อค้นหาเต่าดำและ Flashdrive"
				else:
					object_detail.text = "Bookshelf: หยิบเต่าดำและ Flashdrive (EV-DRIVE) มาแล้ว"
			"ev_drive":
				if not _pc_containment_done:
					object_detail.text = "Bookshelf: ไปที่เครื่อง PC ตัด Wi-Fi และหยุด Auto-Sync ก่อน!"
				elif not _ev_drive_collected:
					object_detail.text = "Flashdrive (EV-DRIVE): กด [Spacebar] เพื่อหยิบแฟลชไดรฟ์"
				else:
					object_detail.text = "Bookshelf: เก็บแฟลชไดรฟ์ EV-DRIVE มาแล้ว"
			"computer", "desktop":
				if inv_chk and "investigation_phase" in inv_chk and inv_chk.investigation_phase == 2:
					object_detail.text = "PC ของเมย์: กด [Spacebar] เพื่อเริ่มขั้นตอนกู้คืนข้อมูล (Scene 7)"
				elif not _pc_containment_done:
					object_detail.text = "PC ของเมย์: กด [Spacebar] เพื่อตัด Wi-Fi และหยุด Auto-Sync ใน GG Disk"
				elif not _bookshelf_inspected or not _ev_drive_collected:
					object_detail.text = "PC ของเมย์: ไปหยิบเต่าดำและแฟลชไดรฟ์จากชั้นหนังสือมาก่อน"
				elif not _forensic_image_created:
					object_detail.text = "PC ของเมย์: กด [Spacebar] เพื่อทำ Forensic Image ลงแฟลชไดรฟ์"
				else:
					object_detail.text = "PC ของเมย์: ทำ Forensic Image เสร็จแล้ว ไปที่เต่าดำได้เลย"
			"note_board":
				if inv_chk and "investigation_phase" in inv_chk and inv_chk.investigation_phase == 2:
					object_detail.text = "NoteBoard: กด [Spacebar] เพื่อแปะโน้ตทั้ง 3 แผ่นและทบทวนความรู้"
				else:
					object_detail.text = "NoteBoard: กระดานสรุปเบาะแส & องค์ความรู้"
			_:
				object_detail.text = object.name
		object_detail.show()

func _on_interactable_left(object: InteractObject, _p: Node2D) -> void:
	if _nearby_object == object:
		_nearby_object = null
		if inspect_hint:
			inspect_hint.hide()
		if object_detail:
			object_detail.hide()

func _on_interactable_requested(interact_object: InteractObject) -> void:
	if not interact_object:
		return
	var cur_frame: int = Engine.get_process_frames()
	if cur_frame == _last_interact_frame and _last_interact_obj == interact_object:
		return
	_last_interact_frame = cur_frame
	_last_interact_obj = interact_object
	var obj_id: String = interact_object.object_id.to_lower()
	if obj_id == "object" and (interact_object.name.to_lower() == "evdrive" or interact_object.name.to_lower() == "ev_drive"):
		obj_id = "ev_drive"
	elif obj_id == "object" and interact_object.name.to_lower() == "desktop":
		obj_id = "computer"

	if obj_id == "note_board":
		var inv_mgr = get_node_or_null("/root/InventoryManager")
		if inv_mgr and inv_mgr.has_method("pin_all_inventory_notes_to_board"):
			inv_mgr.pin_all_inventory_notes_to_board()
		if phone_panel and phone_panel.has_method("set_task_completed"):
			phone_panel.set_task_completed("pin_first_note", true)
			phone_panel.set_task_completed("pin_notes", true)
		open_note_board()
		_refresh_objective_text()
		return

	if not _chat_with_march_completed:
		if status_label:
			status_label.text = "     ภารกิจ: กด [Tab] หรือ [C] เปิดมือถือคุยกับพี่มาร์ชก่อน!"
		if object_detail:
			object_detail.text = "เมย์: ต้องกด [Tab] หรือ [C] เล่าเหตุการณ์ให้พี่มาร์ชฟังก่อนว่าควรทำยังไงต่อ!"
			object_detail.show()
		return

	match obj_id:
		"taodam", "notebook":
			var inv_mgr = get_node_or_null("/root/InventoryManager")
			if inv_mgr and "investigation_phase" in inv_mgr and inv_mgr.investigation_phase >= 2:
				if object_detail:
					object_detail.text = "เมย์: สืบสวนบนเต่าดำครบทุกขั้นตอนแล้ว! นำโน้ตไปแปะที่บอร์ดแล้วไปกู้คืนที่ PC"
					object_detail.show()
				return

			if not _forensic_image_created:
				if object_detail:
					object_detail.text = "เมย์: ต้องเอา Flashdrive ไปเสียบเครื่อง PC เพื่อทำ Forensic Image ก่อน!"
					object_detail.show()
			else:
				_enter_taodam_isolation_scene()

		"bookshelf", "ev_drive":
			if not _pc_containment_done:
				if object_detail:
					object_detail.text = "เมย์: ต้องรีบไปที่เครื่อง PC ตัด Wi-Fi และหยุด Auto-Sync ใน GG Disk ตามที่พี่มาร์ชบอกก่อน!"
					object_detail.show()
				return
			if not _bookshelf_inspected or not _ev_drive_collected:
				_inspect_bookshelf()
			else:
				if object_detail:
					object_detail.text = "เมย์: เก็บเต่าดำและ Flashdrive (EV-DRIVE) ออกมาเรียบร้อยแล้ว"
					object_detail.show()

		"computer", "desktop":
			var inv_mgr = get_node_or_null("/root/InventoryManager")
			if inv_mgr and "investigation_phase" in inv_mgr and inv_mgr.investigation_phase == 2:
				var has_unpinned: bool = false
				for slot in inv_mgr.slots:
					if not slot.is_empty() and String(slot.get("id", "")).begins_with("note_"):
						has_unpinned = true
						break
				if has_unpinned:
					if object_detail:
						object_detail.text = "เมย์: นำโน้ตความรู้ในกระเป๋าไปแปะที่กระดาน NoteBoard ก่อนดีกว่า!"
						object_detail.show()
					return
				
				# ปลดล็อกโน้ตครบแล้ว -> กู้คืน PC ใน Scene 7
				if phone_panel and phone_panel.has_method("set_task_completed"):
					phone_panel.set_task_completed("recover_pc", true)
				inv_mgr.investigation_phase = 3
				var result: Error = get_tree().change_scene_to_file("res://scenes/scene_07_recovery/Scene_07_Recovery.tscn")
				if result != OK:
					push_error("Unable to load Scene 7 recovery: %s (error %d)" % ["res://scenes/scene_07_recovery/Scene_07_Recovery.tscn", result])
				return

			if not _pc_containment_done:
				_open_pc_containment_overlay()
				return

			if not _bookshelf_inspected or not _ev_drive_collected:
				if object_detail:
					object_detail.text = "เมย์: ต้องไปหยิบเต่าดำและ Flashdrive จากชั้นหนังสือมาก่อน!"
					object_detail.show()
				_refresh_objective_text()
			elif not _forensic_image_created:
				_create_forensic_image_on_pc()
			else:
				if object_detail:
					object_detail.text = "เมย์: คัดลอก Forensic Image ลง Flashdrive แล้ว ไปเปิดเต่าดำได้เลย!"
					object_detail.show()

func _open_pc_containment_overlay() -> void:
	if player:
		player.set_movement_enabled(false)
	if not _pc_overlay_layer:
		_pc_overlay_layer = CanvasLayer.new()
		_pc_overlay_layer.name = "PCContainmentLayer"
		_pc_overlay_layer.layer = 8
		add_child(_pc_overlay_layer)

		_pc_desktop = DESKTOP_SCREEN_SCENE.instantiate() as Control
		_pc_desktop.name = "ContainmentDesktop"
		_pc_overlay_layer.add_child(_pc_desktop)

		# Keep PhonePanel's CanvasLayer above PC overlay so [C]/[T] works seamlessly on Desktop!
		if phone_panel and phone_panel.get_parent() is CanvasLayer:
			(phone_panel.get_parent() as CanvasLayer).layer = 12

		if _pc_desktop.has_method("set_wifi_connected"):
			_pc_desktop.call("set_wifi_connected", not _pc_wifi_cut)
		if _pc_desktop.has_signal("wifi_toggled"):
			_pc_desktop.connect("wifi_toggled", _on_pc_wifi_toggled)
		if _pc_desktop.has_signal("closed"):
			_pc_desktop.connect("closed", _on_pc_containment_closed)

		var clock_lbl := _pc_desktop.find_child("ClockLabel", true, false) as Label
		if clock_lbl:
			clock_lbl.text = "21:31"

		var gg_win := _pc_desktop.find_child("GgDisk", true, false) as Control
		if gg_win and gg_win.has_signal("backup_requested"):
			if not gg_win.is_connected("backup_requested", _open_gg_disk_sync_popup):
				gg_win.connect("backup_requested", _open_gg_disk_sync_popup)

		# Add Taskbar button for Task/Chat pane on DesktopScreen
		var tabs := _pc_desktop.find_child("TaskbarTabsContainer", true, false) as HBoxContainer
		if tabs and not tabs.has_node("PCPhonePaneTab"):
			var pbtn := Button.new()
			pbtn.name = "PCPhonePaneTab"
			pbtn.theme_type_variation = &"TaskbarButton"
			pbtn.text = "แชท / ภารกิจ"
			pbtn.icon = preload("res://assets/Icon32x32/dialogue_page.png")
			pbtn.expand_icon = true
			pbtn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			pbtn.custom_minimum_size = Vector2(114, 24)
			pbtn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			pbtn.pressed.connect(func() -> void: _toggle_phone(""))
			tabs.add_child(pbtn)
			_pc_phone_tab_btn = pbtn
			if phone_panel and phone_panel.has_method("attach_unread_dot_to_button"):
				phone_panel.attach_unread_dot_to_button(pbtn)

		# Compact top status strip
		var strip := PanelContainer.new()
		strip.name = "ContainmentBanner"
		strip.anchor_left = 0.5
		strip.anchor_right = 0.5
		strip.anchor_top = 0.0
		strip.anchor_bottom = 0.0
		strip.offset_left = -310.0
		strip.offset_right = 310.0
		strip.offset_top = 6.0
		strip.offset_bottom = 34.0
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.12, 0.19, 0.94)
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
		_pc_status_banner.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0, 1.0))
		strip.add_child(_pc_status_banner)

		_build_pc_sync_popup()

	_pc_overlay_layer.show()
	if _pc_desktop:
		_pc_desktop.show()
	if status_label:
		status_label.hide()
	if phone_toggle_button:
		phone_toggle_button.hide()
	if phone_panel and phone_panel.has_method("set_bottom_inset"):
		phone_panel.set_bottom_inset(32.0)
	_refresh_pc_containment_banner()

func _build_pc_sync_popup() -> void:
	_pc_sync_popup = PanelContainer.new()
	_pc_sync_popup.name = "GGDiskSyncPopup"
	_pc_sync_popup.anchor_left = 0.5
	_pc_sync_popup.anchor_right = 0.5
	_pc_sync_popup.anchor_top = 0.5
	_pc_sync_popup.anchor_bottom = 0.5
	_pc_sync_popup.offset_left = -220.0
	_pc_sync_popup.offset_right = 220.0
	_pc_sync_popup.offset_top = -105.0
	_pc_sync_popup.offset_bottom = 105.0
	_pc_sync_popup.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.13, 0.20, 0.98)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color(0.28, 0.62, 0.94, 0.95)
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	sb.content_margin_left = 16.0
	sb.content_margin_right = 16.0
	sb.content_margin_top = 12.0
	sb.content_margin_bottom = 12.0
	sb.shadow_size = 12
	sb.shadow_color = Color(0, 0, 0, 0.45)
	_pc_sync_popup.add_theme_stylebox_override("panel", sb)
	_pc_overlay_layer.add_child(_pc_sync_popup)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_pc_sync_popup.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	var ttl := Label.new()
	ttl.text = "GG Disk — Backup & Auto-Sync Control"
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ttl.add_theme_font_override("font", FONT_THAI)
	ttl.add_theme_font_size_override("font_size", 13)
	ttl.add_theme_color_override("font_color", Color(0.55, 0.85, 1.0, 1.0))
	hdr.add_child(ttl)

	var xbtn := Button.new()
	xbtn.text = "✕"
	xbtn.flat = true
	xbtn.custom_minimum_size = Vector2(26, 24)
	xbtn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	xbtn.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0, 1.0))
	xbtn.pressed.connect(func() -> void: _pc_sync_popup.hide())
	hdr.add_child(xbtn)

	_pc_sync_status_lbl = Label.new()
	_pc_sync_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pc_sync_status_lbl.add_theme_font_override("font", FONT_THAI)
	_pc_sync_status_lbl.add_theme_font_size_override("font_size", 12)
	vb.add_child(_pc_sync_status_lbl)

	var note_lbl := Label.new()
	note_lbl.text = "หมายเหตุ: สามารถกู้คืนเวอร์ชันไฟล์สำรองได้หลังจากตรวจสอบและกำจัดมัลแวร์บนเครื่องเต่าดำเรียบร้อยแล้ว"
	note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_lbl.add_theme_font_override("font", FONT_THAI_REG)
	note_lbl.add_theme_font_size_override("font_size", 11)
	note_lbl.add_theme_color_override("font_color", Color(0.74, 0.80, 0.88, 1.0))
	vb.add_child(note_lbl)

	_pc_sync_pause_btn = Button.new()
	_pc_sync_pause_btn.custom_minimum_size = Vector2(0, 32)
	_pc_sync_pause_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_pc_sync_pause_btn.add_theme_font_override("font", FONT_THAI)
	_pc_sync_pause_btn.add_theme_font_size_override("font_size", 12)
	_pc_sync_pause_btn.pressed.connect(_on_pc_pause_sync_pressed)
	vb.add_child(_pc_sync_pause_btn)
	_refresh_pc_sync_popup_ui()

func _open_gg_disk_sync_popup() -> void:
	if _pc_sync_popup:
		_refresh_pc_sync_popup_ui()
		_pc_sync_popup.show()
		_pc_sync_popup.move_to_front()

func _on_pc_pause_sync_pressed() -> void:
	_pc_backup_paused = true
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state and inv.playground_state.has_method("record_guided_containment_action"):
		inv.playground_state.call("record_guided_containment_action", "autosync_paused", true)
	if has_node("/root/GlobalSettings"):
		GlobalSettings.play_sfx("notify_info")
	_refresh_pc_sync_popup_ui()
	_refresh_pc_containment_banner()

func _refresh_pc_sync_popup_ui() -> void:
	if not _pc_sync_status_lbl or not _pc_sync_pause_btn:
		return
	var bsb := StyleBoxFlat.new()
	bsb.corner_radius_top_left = 5
	bsb.corner_radius_top_right = 5
	bsb.corner_radius_bottom_left = 5
	bsb.corner_radius_bottom_right = 5
	if _pc_backup_paused:
		_pc_sync_status_lbl.text = "สถานะ Cloud Auto-Sync: ระงับชั่วคราวแล้ว (PAUSED — ปลอดภัย)"
		_pc_sync_status_lbl.add_theme_color_override("font_color", Color(0.42, 0.95, 0.58, 1.0))
		_pc_sync_pause_btn.text = "✓ ระงับ Auto-Sync เรียบร้อยแล้ว"
		_pc_sync_pause_btn.disabled = true
		bsb.bg_color = Color(0.14, 0.45, 0.28, 1.0)
	else:
		_pc_sync_status_lbl.text = "สถานะ Cloud Auto-Sync: กำลังทำงาน (ACTIVE — เสี่ยงซิงค์ไฟล์เสียทับคลาวด์!)"
		_pc_sync_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45, 1.0))
		_pc_sync_pause_btn.text = "ระงับ Auto-Sync / หยุดการซิงค์อัตโนมัติ"
		_pc_sync_pause_btn.disabled = false
		bsb.bg_color = Color(0.78, 0.20, 0.22, 1.0)
	_pc_sync_pause_btn.add_theme_stylebox_override("normal", bsb)
	_pc_sync_pause_btn.add_theme_stylebox_override("hover", bsb)
	_pc_sync_pause_btn.add_theme_stylebox_override("pressed", bsb)
	_pc_sync_pause_btn.add_theme_stylebox_override("disabled", bsb)
	_pc_sync_pause_btn.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	_pc_sync_pause_btn.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.95))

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
	var w_txt: String = "[✓] ตัด Wi-Fi แล้ว" if _pc_wifi_cut else "[ ] ตัด Wi-Fi (มุมขวาล่าง)"
	var b_txt: String = "[✓] หยุด Auto-Sync แล้ว" if _pc_backup_paused else "[ ] หยุด Auto-Sync (GG Disk > นาฬิกา)"
	if _pc_wifi_cut and _pc_backup_paused:
		_pc_status_banner.text = "%s  |  %s  — กด 'ออก' มุมขวาล่างเพื่อทักบอกพี่มาร์ช!" % [w_txt, b_txt]
		_pc_status_banner.add_theme_color_override("font_color", Color(0.45, 0.96, 0.60, 1.0))
	else:
		_pc_status_banner.text = "ฉุกเฉิน: %s  |  %s" % [w_txt, b_txt]
		_pc_status_banner.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0, 1.0))

func _on_pc_containment_closed() -> void:
	if _pc_sync_popup:
		_pc_sync_popup.hide()
	if _pc_desktop:
		_pc_desktop.hide()
	if _pc_overlay_layer:
		_pc_overlay_layer.hide()
	if status_label:
		status_label.show()
	if phone_toggle_button:
		phone_toggle_button.show()
	if phone_panel and phone_panel.has_method("set_bottom_inset"):
		phone_panel.set_bottom_inset(0.0)
	if player:
		player.set_movement_enabled(true)

	if _pc_wifi_cut and _pc_backup_paused and not _pc_containment_done:
		_pc_containment_done = true
		save_playground_state()
		if phone_panel and phone_panel.has_method("trigger_pc_contained_reply"):
			phone_panel.call("trigger_pc_contained_reply")
		if object_detail:
			object_detail.text = "เมย์: ตัดเน็ตกับหยุด Auto-Sync เสร็จแล้ว! กำลังส่งแชทบอกพี่มาร์ช..."
			object_detail.show()
	_refresh_objective_text()

func _inspect_bookshelf() -> void:
	_bookshelf_inspected = true
	_taodam_ready_on_desk = true
	if tao_dam_object:
		tao_dam_object.show()
		tao_dam_object.collision_layer = 1
		if tao_dam_object.interaction_area:
			tao_dam_object.interaction_area.collision_layer = 2
			tao_dam_object.interaction_area.monitoring = true
			tao_dam_object.interaction_area.monitorable = true
	
	_collect_ev_drive()
	
	if phone_panel and phone_panel.has_method("set_task_completed"):
		phone_panel.set_task_completed("prepare_taodam", true)
		phone_panel.add_task("make_image", "นำ Flashdrive ไปทำ Forensic Image ที่เครื่อง PC", true)
	
	if object_detail:
		object_detail.text = "เมย์: พบโน้ตบุ๊ก 'เต่าดำ' และ Flashdrive ที่ชั้นหนังสือ! นำเต่าดำมาวางบนโต๊ะแล้ว"
		object_detail.show()
	_refresh_objective_text()

func _collect_ev_drive() -> void:
	_ev_drive_collected = true
	if ev_drive_object:
		ev_drive_object.hide()
		ev_drive_object.collision_layer = 0
		if ev_drive_object.interaction_area:
			ev_drive_object.interaction_area.collision_layer = 0
	if inspect_hint:
		inspect_hint.hide()
	
	var inv_manager = get_node_or_null("/root/InventoryManager")
	if inv_manager and inv_manager.has_method("add_item"):
		inv_manager.add_item("ev_drive", "EV-DRIVE", load("res://assets/Icon32x32/disk.png"), "EV-DRIVE (E:) - แฟลชไดรฟ์สำหรับเก็บ Forensic Image")
	
	_refresh_objective_text()

func _create_forensic_image_on_pc() -> void:
	_forensic_image_created = true
	_taodam_ready_on_desk = true
	_ev_panel_opened_frame = Engine.get_process_frames()
	if player:
		player.set_movement_enabled(false)
	
	# แจกโน้ตองค์ความรู้ #1 (Forensic Image & Chain of Custody)
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and inv.has_method("award_knowledge_note"):
		inv.award_knowledge_note("note_forensic_prep", self)

	if phone_panel and phone_panel.has_method("set_task_completed"):
		phone_panel.set_task_completed("make_image", true)
		phone_panel.add_task("pin_first_note", "นำโน้ตแผ่นแรกไปแปะที่ NoteBoard [Spacebar]", true)
		phone_panel.add_task("open_taodam", "ไปที่โน้ตบุ๊ก 'เต่าดำ' เพื่อตรวจสอบการ Isolate", false)
	
	if ev_drive_label:
		ev_drive_label.text = "สร้าง Forensic Image ลงแฟลชไดรฟ์ EV-DRIVE (E:) สำเร็จ!\nคัดลอก Report_Final.docx, Windows_Event_Log.txt, Drive_Activity.log\nและ Evidence_Manifest.txt (จดบันทึกโน้ตความรู้ #1 ลงกระเป๋าแล้ว)"
	if ev_drive_panel:
		ev_drive_panel.show()
	_refresh_objective_text()

func _on_ev_panel_close_pressed() -> void:
	if ev_drive_panel:
		ev_drive_panel.hide()
	if player:
		player.set_movement_enabled(true)
	_refresh_objective_text()

func _refresh_objective_text() -> void:
	if not status_label:
		return
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and "investigation_phase" in inv and inv.investigation_phase == 2:
		var has_notes: bool = false
		for slot in inv.slots:
			if not slot.is_empty() and String(slot.get("id", "")).begins_with("note_"):
				has_notes = true
				break
		if has_notes:
			status_label.text = "     ภารกิจ: นำโน้ตความรู้ทั้ง 3 แผ่นในกระเป๋าไปแปะที่ NoteBoard [Spacebar]\n           - จากนั้นไปที่เครื่อง PC ของเมย์ เพื่อทำการกู้คืนข้อมูล"
		else:
			status_label.text = "     ภารกิจ: เดินไปที่เครื่อง PC ของเมย์ [Spacebar]\n           - เพื่อทำการกู้คืนข้อมูลและจัดทำรายงาน (Scene 7)"
		return

	if not _chat_with_march_completed:
		status_label.text = "     ภารกิจ: กด [Tab] หรือ [C] เพื่อเปิดมือถือ\n           - เล่าเหตุการณ์และปรึกษาพี่มาร์ช (March)"
	elif not _pc_containment_done:
		if not _pc_wifi_cut and not _pc_backup_paused:
			status_label.text = "     ภารกิจ: ไปที่เครื่อง PC ของเมย์ [Spacebar]\n           - ตัด Wi-Fi และกดปุ่มนาฬิกาใน GG Disk เพื่อหยุด Auto-Sync"
		elif not _pc_wifi_cut:
			status_label.text = "     ภารกิจ: ไปที่เครื่อง PC ของเมย์ [Spacebar]\n           - ตัด Wi-Fi มุมขวาล่าง (Auto-Sync หยุดไว้แล้ว)"
		else:
			status_label.text = "     ภารกิจ: ไปที่เครื่อง PC ของเมย์ [Spacebar]\n           - กดปุ่มนาฬิกาใน GG Disk เพื่อหยุด Auto-Sync"
	elif not _bookshelf_inspected or not _ev_drive_collected:
		status_label.text = "     ภารกิจ: เดินไปที่ชั้นหนังสือ (Bookshelf)\n           - กด [Spacebar] หาเต่าดำและ Flashdrive"
	elif not _forensic_image_created:
		status_label.text = "     ภารกิจ: นำ Flashdrive ไปที่เครื่อง PC ของเมย์\n           - กด [Spacebar] เพื่อทำ Forensic Image"
	else:
		var has_forensic_note: bool = false
		if inv and "slots" in inv:
			for slot in inv.slots:
				if not slot.is_empty() and slot.get("id", "") == "note_forensic_prep":
					has_forensic_note = true
					break
		if has_forensic_note:
			status_label.text = "     ภารกิจ: เดินไปที่กระดาน NoteBoard [Spacebar]\n           - แปะโน้ตแผ่นแรกเพื่อทบทวน จากนั้นไปเปิดเครื่อง 'เต่าดำ'"
		else:
			status_label.text = "     ภารกิจ: ไปที่โน้ตบุ๊ก 'เต่าดำ' บนโต๊ะ\n           - กด [Spacebar] เพื่อตรวจเช็คการ Isolate"

func _enter_taodam_isolation_scene() -> void:
	save_playground_state()
	if phone_panel and phone_panel.has_method("set_task_completed"):
		phone_panel.set_task_completed("open_taodam", true)
	
	# นำ EV-DRIVE ออกจากกระเป๋า (เสียบคาไว้ที่เต่าดำแล้ว คืนช่องว่าง 3 ช่องให้พร้อมรับโน้ตใน Scene 6)
	var inv = get_node_or_null("/root/InventoryManager")
	var target_scene: String = SCENE_05_PATH
	if inv:
		if inv.has_method("remove_item"):
			inv.remove_item("ev_drive")
		inv.investigation_phase = 1
		if "playground_state" in inv and inv.playground_state:
			if inv.playground_state.get_taodam_resume_scene() == "scene_06":
				target_scene = SCENE_06_PATH

	var result: Error = GlobalSettings.change_scene_preloaded(get_tree(), target_scene) if has_node("/root/GlobalSettings") else get_tree().change_scene_to_file(target_scene)
	if result != OK:
		push_error("Unable to load TaoDam scene: %s (error %d)" % [target_scene, result])

