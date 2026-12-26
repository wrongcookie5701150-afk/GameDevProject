extends BaseWorldScene

## Act 2 & Act 3A Present Bedroom Hub (21:30 น. — v2.1 Overhaul):
## - Realistic phone dialogue box (%StoryDialogueBox): May starts with "ก็เป็นอย่างที่เล่าไปแหละค่าพี่มาร์ช แต่หนู...",
##   March asks over the phone whether May still has the Cyber Club notebook ("เต่าดำ") without "seeing" her room.
## - Quiet gameplay after dialogue finishes; time-based location/action hints come from May via %MayThoughtBubble.
## - Picking up TaoDam & EV-01 opens %ItemPickupShowcase explaining TaoDam's Isolated offline forensic environment once,
##   and opening TaoDam routes directly to Scene_06_TaoDam_Investigation (bypassing redundant Scene_05 isolation checklist).
## - [Tab] opens %UniversalItemPanel anytime; both May's PC and TaoDam can be entered/exited freely anytime.

const LEGACY_SCENE_05_PATH: String = "res://scenes/scene_05_taodam_desktop/Scene_05_TaoDam_Desktop.tscn"
const SCENE_06_PATH: String = "res://scenes/scene_06_taodam_investigation/Scene_06_TaoDam_Investigation.tscn"
const SCENE_07_PATH: String = "res://scenes/scene_07_recovery/Scene_07_Recovery.tscn"
const DESKTOP_SCREEN_SCENE: PackedScene = preload("res://ui/os_simulation/desktop_screen.tscn")
const FONT_THAI: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")
const FONT_THAI_REG: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Regular.ttf")

const IDLE_THOUGHT_SEC: float = 16.0

@onready var player: BasePlayer = $Playground/Player
@onready var status_label: Label = %TaskObjective
@onready var item_bag_button: Button = %PhoneToggleButton
@onready var inspect_hint: Button = %InspectHint
@onready var legacy_phone_panel: Control = get_node_or_null("CanvasLayer/PhonePanel") as Control
@onready var playground: Node = $Playground
@onready var ev_drive_panel: Panel = %EVDrivePanel
@onready var ev_drive_label: Label = get_node_or_null("CanvasLayer/EVDrivePanel/Content/Label") as Label
@onready var may_thought_bubble: Control = %MayThoughtBubble
@onready var universal_item_panel: Control = %UniversalItemPanel
@onready var item_pickup_showcase: Control = %ItemPickupShowcase
@onready var story_dialogue_box: PanelContainer = %StoryDialogueBox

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
var _idle_accum: float = 0.0

var _pc_overlay_layer: CanvasLayer = null
var _pc_desktop: Control = null
var _pc_status_banner: Label = null
var _pc_sync_popup: PanelContainer = null
var _pc_sync_status_lbl: Label = null
var _pc_sync_pause_btn: Button = null


func _ready() -> void:
	super._ready()
	player_node = player

	var inv = get_node_or_null("/root/InventoryManager")
	if inv and inv.has_method("hide_inventory"):
		inv.hide_inventory()

	if legacy_phone_panel:
		legacy_phone_panel.hide()

	if player:
		object_detail = player.get_node_or_null("ObjectDatail")
	if not object_detail:
		object_detail = find_child("ObjectDatail", true, false) as Label
	if object_detail:
		object_detail.set_anchors_preset(Control.PRESET_TOP_LEFT)
		object_detail.position = Vector2(-74.0, -49.0)
		object_detail.size = Vector2(168.0, 20.0)
		object_detail.hide()

	if ev_drive_panel:
		ev_drive_panel.hide()

	if inspect_hint:
		inspect_hint.hide()
		inspect_hint.focus_mode = Control.FOCUS_NONE
		inspect_hint.pressed.connect(func() -> void:
			if _nearby_object and not _is_modal_blocking():
				_on_interactable_requested(_nearby_object)
		)

	if item_bag_button:
		item_bag_button.text = "กระเป๋าไอเทม [Tab]"
		item_bag_button.focus_mode = Control.FOCUS_NONE
		if not item_bag_button.pressed.is_connected(_toggle_item_panel):
			item_bag_button.pressed.connect(_toggle_item_panel)

	if universal_item_panel and universal_item_panel.has_method("set_call_march_visible"):
		universal_item_panel.call("set_call_march_visible", false)
	if may_thought_bubble and may_thought_bubble.has_method("set_top_left_mode"):
		may_thought_bubble.call("set_top_left_mode", true)

	var ev_close_btn: Button = get_node_or_null("CanvasLayer/EVDrivePanel/Content/CloseButton") as Button
	if ev_close_btn and not ev_close_btn.pressed.is_connected(_on_ev_panel_close_pressed):
		ev_close_btn.pressed.connect(_on_ev_panel_close_pressed)

	_connect_all_interact_objects()
	_sync_self_initiated_containment_from_state()

	if inv and "investigation_phase" in inv and inv.investigation_phase >= 2:
		_chat_with_march_completed = true
		_pc_wifi_cut = true
		_pc_backup_paused = true
		_pc_containment_done = true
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

	if has_node("/root/GlobalSettings"):
		GlobalSettings.preload_scene_async(SCENE_06_PATH)
		GlobalSettings.preload_scene_async(SCENE_07_PATH)

	_refresh_objective_text()

	# Play realistic 21:30 phone call with March once upon arriving from Flashback
	if not _chat_with_march_completed and not _get_story_flag("scene04_march_call_played"):
		_play_march_opening_phone_call()
	else:
		_chat_with_march_completed = true
		_refresh_objective_text()


func _process(delta: float) -> void:
	super._process(delta)
	var blocking: bool = _is_modal_blocking()
	if is_instance_valid(player):
		player.set_movement_enabled(not blocking)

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
	if story_dialogue_box and story_dialogue_box.visible:
		return true
	if item_pickup_showcase and item_pickup_showcase.visible:
		return true
	if universal_item_panel and universal_item_panel.visible:
		return true
	if ev_drive_panel and ev_drive_panel.visible:
		return true
	if _pc_desktop and _pc_desktop.visible:
		return true
	if note_board_ui and note_board_ui.visible:
		return true
	return false


func _toggle_item_panel() -> void:
	if story_dialogue_box and story_dialogue_box.visible:
		return
	if universal_item_panel and universal_item_panel.has_method("toggle_panel"):
		universal_item_panel.call("toggle_panel")


func _show_may_thought(text: String, emotion: String = "confuse") -> void:
	if may_thought_bubble and may_thought_bubble.has_method("show_thought"):
		may_thought_bubble.call("show_thought", text, 6.5, emotion)


func _emit_may_idle_thought() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and "investigation_phase" in inv and inv.investigation_phase >= 2:
		_show_may_thought("รู้ตัวการจากเต่าดำครบแล้ว! เดินไปกด [Spacebar] ที่คอมหลักเพื่อเข้า Safe Mode กำจัดมัลแวร์และกู้ไฟล์ได้เลย", "smile")
		return
	if not _pc_containment_done:
		_show_may_thought("ต้องรีบไปที่คอมหลัก ตัด Wi-Fi มุมขวาล่าง แล้วเปิด GG Disk กดรูปนาฬิกาเพื่อหยุด Auto-Sync ก่อน!", "shock")
	elif not _bookshelf_inspected or not _ev_drive_collected:
		_show_may_thought("โน้ตบุ๊กชมรม 'เต่าดำ' กับแฟลชไดรฟ์เปล่า... เหมือนเราเก็บไว้ที่ชั้นหนังสือนะ ลองเดินไปค้นดูดีกว่า", "confuse")
	elif not _forensic_image_created:
		_show_may_thought("ได้เต่าดำกับแฟลชไดรฟ์ EV-01 มาแล้ว! เดินไปกด [Spacebar] ที่คอมหลักเพื่อคัดลอก Forensic Image แบบ Read-Only ก่อน", "normal")
	else:
		_show_may_thought("ทำสำเนาหลักฐานลง EV-01 เสร็จแล้ว เดินไปเปิดโน้ตบุ๊ก 'เต่าดำ' บนโต๊ะเพื่อสืบสวนได้เลย!", "smile")


# ---------------------------------------------------------------------------
# #7 Realistic Phone Call with March (21:30 น.)
# ---------------------------------------------------------------------------
func _play_march_opening_phone_call() -> void:
	_set_story_flag("scene04_march_call_played", true)

	var may_report_line: String = ""
	var march_reply_line: String = ""

	if _pc_wifi_cut and _pc_backup_paused:
		may_report_line = "ก็เป็นอย่างที่เล่าไปแหละค่าพี่มาร์ช... แต่หนูรีบตัด Wi-Fi กับกดหยุด Auto-Sync ใน GG Disk บนคอมไว้ก่อนแล้วนะคะ!"
		march_reply_line = "ตั้งสติได้ดีมากเมย์! ตัดเน็ตกับหยุดซิงค์ทันเวลาแบบนี้ ช่วยกันไม่ให้ไฟล์พังอัปโหลดไปทับสำเนาบน Cloud ได้เยอะเลย"
	elif _pc_wifi_cut:
		may_report_line = "ก็เป็นอย่างที่เล่าไปแหละค่าพี่มาร์ช... แต่หนูเพิ่งรีบตัด Wi-Fi ไปอย่างเดียว ยังไม่ได้ไปกดหยุด Auto-Sync ใน GG Disk เลยค่ะ"
		march_reply_line = "ตัด Wi-Fi ไว้ก่อนถือว่าดีมากเมย์! เดี๋ยววางสายแล้วแวะไปกดหยุด Auto-Sync ในแอป GG Disk บนคอมไว้ด้วยนะ กันมันต่อเน็ตซิงค์ไฟล์พังซ้ำ"
	elif _pc_backup_paused:
		may_report_line = "ก็เป็นอย่างที่เล่าไปแหละค่าพี่มาร์ช... แต่หนูเพิ่งกดหยุด Auto-Sync ใน GG Disk ไปอย่างเดียว ยังไม่ได้ตัด Wi-Fi เครื่องหลักเลยค่ะ"
		march_reply_line = "หยุด Auto-Sync ไว้ทันถือว่าเยี่ยมเลยเมย์! เดี๋ยววางสายแล้วไปกดตัด Wi-Fi บนคอมหลักเพิ่มอีกนิดนะ มัลแวร์จะได้ไม่ติดต่อข้างนอก"
	else:
		may_report_line = "ก็เป็นอย่างที่เล่าไปแหละค่าพี่มาร์ช... พอเห็นไฟล์โดนล็อกกับข้อความขู่เด้งขึ้นมา หนูก็ตกใจจนยังไม่ได้กดปิดอะไรบนคอมเลยค่ะ!"
		march_reply_line = "ไม่เป็นไร ตั้งสติก่อนนะเมย์! เดี๋ยววางสายแล้วรีบไปตัด Wi-Fi กับกดหยุด Auto-Sync ใน GG Disk บนคอมหลักก่อนเลย ไฟล์พังจะได้ไม่ซิงค์ทับบนคลาวด์"

	var lines: Array[Dictionary] = [
		{
			"speaker": "เมย์ (คุยโทรศัพท์ 21:30 น.)",
			"character": "may",
			"emotion": "tire" if (_pc_wifi_cut or _pc_backup_paused) else "shock",
			"text": may_report_line
		},
		{
			"speaker": "พี่มาร์ช (สายโทรศัพท์)",
			"character": "march",
			"emotion": "smile" if (_pc_wifi_cut and _pc_backup_paused) else "normal",
			"text": march_reply_line
		},
		{
			"speaker": "พี่มาร์ช (สายโทรศัพท์)",
			"character": "march",
			"emotion": "normal",
			"text": "ว่าแต่... โน้ตบุ๊กเก่าของชมรมที่เราเรียกกันว่า 'เต่าดำ' ยังเก็บอยู่ที่ห้องเมย์มั้ย? แล้วพอมีแฟลชไดรฟ์เปล่าสักอันรึเปล่า?"
		},
		{
			"speaker": "เมย์ (คุยโทรศัพท์)",
			"character": "may",
			"emotion": "normal",
			"text": "น่าจะยังเก็บไว้ในห้องค่ะพี่มาร์ช! เดี๋ยวหนูกักกันคอมหลักให้เรียบร้อย แล้วทำสำเนาไฟล์แบบ Read-Only ใส่แฟลชไดรฟ์ไปตรวจใน 'เต่าดำ' ดูนะคะ"
		}
	]

	if story_dialogue_box and story_dialogue_box.has_method("play_sequence"):
		if item_bag_button:
			item_bag_button.hide()
		story_dialogue_box.call("play_sequence", lines, Callable(self, "_on_march_opening_call_finished"))
	else:
		_on_march_opening_call_finished()


func _on_march_opening_call_finished() -> void:
	_chat_with_march_completed = true
	if item_bag_button:
		item_bag_button.show()
	_sync_self_initiated_containment_from_state()
	save_playground_state()
	_refresh_objective_text()
	if _pc_containment_done and not _bookshelf_inspected:
		_show_may_thought("พี่มาร์ชถามถึงโน้ตบุ๊กชมรม 'เต่าดำ' กับแฟลชไดรฟ์... เหมือนเราเก็บไว้ที่ชั้นหนังสือนะ!", "normal")


func _sync_self_initiated_containment_from_state() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if not inv or not ("playground_state" in inv) or not inv.playground_state:
		return
	var st: Object = inv.playground_state
	if st.has_method("has_self_initiated_action"):
		_pc_wifi_cut = _pc_wifi_cut or (st.call("has_self_initiated_action", "wifi_off") == true)
		_pc_backup_paused = _pc_backup_paused or (st.call("has_self_initiated_action", "autosync_paused") == true)
	if "guided_containment_actions" in st and st.guided_containment_actions is Dictionary:
		var gdict: Dictionary = st.guided_containment_actions
		_pc_wifi_cut = _pc_wifi_cut or bool(gdict.get("wifi_off", false))
		_pc_backup_paused = _pc_backup_paused or bool(gdict.get("autosync_paused", false))
	if _pc_wifi_cut and _pc_backup_paused:
		_pc_containment_done = true
		if st.has_method("set_story_flag"):
			st.call("set_story_flag", "scene04_pc_contained_done", true)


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
			child.prompt_message = "ใช้คอมพิวเตอร์ [Spacebar]"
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


func _close_active_overlay() -> bool:
	if item_pickup_showcase and item_pickup_showcase.visible and item_pickup_showcase.has_method("close_showcase"):
		item_pickup_showcase.call("close_showcase")
		return true
	if universal_item_panel and universal_item_panel.visible and universal_item_panel.has_method("close_panel"):
		universal_item_panel.call("close_panel")
		return true
	if _pc_sync_popup and _pc_sync_popup.visible:
		_pc_sync_popup.hide()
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
		_on_ev_panel_close_pressed()
		return true
	return false


func _on_player_interacted(_p: BasePlayer) -> void:
	if _nearby_object and not _is_modal_blocking():
		_on_interactable_requested(_nearby_object)


func _on_interactable_approached(object: InteractObject, _p: Node2D) -> void:
	_nearby_object = object
	if inspect_hint:
		inspect_hint.text = object.prompt_message if (object and not object.prompt_message.is_empty()) else "สำรวจ [Spacebar]"
		inspect_hint.show()

	if object_detail and object:
		var inv_chk = get_node_or_null("/root/InventoryManager")
		match object.object_id.to_lower():
			"taodam", "notebook":
				if not _forensic_image_created:
					object_detail.text = "เต่าดำ: ไปทำสำเนาหลักฐานลงแฟลชไดรฟ์ที่ PC ก่อน [Spacebar]"
				else:
					object_detail.text = "เต่าดำ (Isolated Lab): เปิดสืบสวนหลักฐาน [Spacebar]"
			"bookshelf", "ev_drive":
				if not _bookshelf_inspected or not _ev_drive_collected:
					object_detail.text = "Bookshelf: ค้นหาโน้ตบุ๊ก 'เต่าดำ' & แฟลชไดรฟ์ [Spacebar]"
				else:
					object_detail.text = "Bookshelf: หยิบเต่าดำและแฟลชไดรฟ์ EV-01 ออกมาแล้ว"
			"computer", "desktop":
				if inv_chk and "investigation_phase" in inv_chk and inv_chk.investigation_phase >= 2:
					object_detail.text = "PC ของเมย์: เข้า Safe Mode กู้คืนระบบ [Spacebar]"
				elif not _pc_containment_done:
					object_detail.text = "PC ของเมย์: ตัด Wi-Fi & หยุด Auto-Sync [Spacebar]"
				elif _bookshelf_inspected and _ev_drive_collected and not _forensic_image_created:
					object_detail.text = "PC ของเมย์: ทำ Forensic Image ลง EV-01 [Spacebar]"
				else:
					object_detail.text = "PC ของเมย์: เปิดดูหน้าจอคอมพ์ [Spacebar]"
			"note_board":
				object_detail.text = "NoteBoard: กระดานสรุปเบาะแส & วางแผนงาน [Spacebar]"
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
			_refresh_objective_text()

		"bookshelf", "ev_drive":
			if not _bookshelf_inspected or not _ev_drive_collected:
				_inspect_bookshelf_and_pickup_taodam()
			else:
				_show_may_thought("หยิบโน้ตบุ๊ก 'เต่าดำ' ไปวางที่โต๊ะ กับเก็บแฟลชไดรฟ์ EV-01 เข้ากระเป๋า [Tab] เรียบร้อยแล้ว!", "normal")

		"taodam", "notebook":
			if not _pc_containment_done:
				_show_may_thought("เดี๋ยวไปตัด Wi-Fi กับหยุด Auto-Sync บนคอมหลักก่อนดีกว่า ไฟล์เสียจะได้ไม่ซิงค์ทับบนคลาวด์!", "shock")
				return
			if not _forensic_image_created:
				_show_may_thought("ต้องเอาแฟลชไดรฟ์ EV-01 ไปทำสำเนา Forensic Image ที่คอมหลักของเราก่อนนำมาตรวจในเต่าดำนะ!", "confuse")
				return
			_enter_taodam_investigation_directly()

		"computer", "desktop":
			# Total freedom: Once Case Board on TaoDam is solved (phase >= 2), PC enters Safe Mode Recovery (Scene 7) freely!
			if inv_mgr and "investigation_phase" in inv_mgr and inv_mgr.investigation_phase >= 2:
				if inv_mgr.has_method("pin_all_inventory_notes_to_board"):
					inv_mgr.pin_all_inventory_notes_to_board()
				inv_mgr.investigation_phase = 3
				save_playground_state()
				var result: Error = GlobalSettings.change_scene_preloaded(get_tree(), SCENE_07_PATH) if has_node("/root/GlobalSettings") else get_tree().change_scene_to_file(SCENE_07_PATH)
				if result != OK:
					push_error("Unable to load Scene 7 recovery: %s (error %d)" % [SCENE_07_PATH, result])
				return

			if not _pc_containment_done:
				_open_pc_containment_overlay()
				return

			if _bookshelf_inspected and _ev_drive_collected and not _forensic_image_created:
				_create_forensic_image_on_pc()
				return

			# Always allow opening May's PC freely at any time!
			_open_pc_containment_overlay()


# ---------------------------------------------------------------------------
# May's PC Containment Overlay (Light Theme + [Tab] UniversalItemPanel support)
# ---------------------------------------------------------------------------
func _open_pc_containment_overlay() -> void:
	if player:
		player.set_movement_enabled(false)
	if not _pc_overlay_layer:
		_pc_overlay_layer = CanvasLayer.new()
		_pc_overlay_layer.name = "PCContainmentLayer"
		_pc_overlay_layer.layer = 10
		add_child(_pc_overlay_layer)

		_pc_desktop = DESKTOP_SCREEN_SCENE.instantiate() as Control
		_pc_desktop.name = "ContainmentDesktop"
		_pc_overlay_layer.add_child(_pc_desktop)

		# Keep Scene 4's CanvasLayer (layer 16) above PC overlay so [Tab] UniversalItemPanel & ThoughtBubble appear on top!
		var hud_layer := get_node_or_null("CanvasLayer") as CanvasLayer
		if hud_layer:
			hud_layer.layer = 16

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

		# Light-themed top status strip matching May's main PC Light Theme
		var strip := PanelContainer.new()
		strip.name = "ContainmentBanner"
		strip.anchor_left = 0.5
		strip.anchor_right = 0.5
		strip.anchor_top = 0.0
		strip.anchor_bottom = 0.0
		strip.offset_left = -315.0
		strip.offset_right = 315.0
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

		_build_pc_sync_popup()

	_pc_overlay_layer.show()
	if _pc_desktop:
		_pc_desktop.show()
	if status_label:
		status_label.hide()
	if item_bag_button:
		item_bag_button.hide()
	_refresh_pc_containment_banner()


func _build_pc_sync_popup() -> void:
	_pc_sync_popup = PanelContainer.new()
	_pc_sync_popup.name = "GGDiskSyncPopup"
	_pc_sync_popup.anchor_left = 0.5
	_pc_sync_popup.anchor_right = 0.5
	_pc_sync_popup.anchor_top = 0.5
	_pc_sync_popup.anchor_bottom = 0.5
	_pc_sync_popup.offset_left = -224.0
	_pc_sync_popup.offset_right = 224.0
	_pc_sync_popup.offset_top = -106.0
	_pc_sync_popup.offset_bottom = 106.0
	_pc_sync_popup.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.985, 0.99, 1.0, 0.99)
	sb.border_color = Color(0.102, 0.451, 0.910, 0.95)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 16.0
	sb.content_margin_right = 16.0
	sb.content_margin_top = 12.0
	sb.content_margin_bottom = 12.0
	sb.shadow_size = 12
	sb.shadow_color = Color(0.05, 0.08, 0.16, 0.25)
	_pc_sync_popup.add_theme_stylebox_override("panel", sb)
	_pc_overlay_layer.add_child(_pc_sync_popup)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_pc_sync_popup.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	var ttl := Label.new()
	ttl.text = "☁ GG Disk — การตั้งค่า Cloud Auto-Sync"
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ttl.add_theme_font_override("font", FONT_THAI)
	ttl.add_theme_font_size_override("font_size", 13)
	ttl.add_theme_color_override("font_color", Color(0.082, 0.341, 0.690, 1.0))
	hdr.add_child(ttl)

	var xbtn := Button.new()
	xbtn.text = "✕"
	xbtn.flat = true
	xbtn.custom_minimum_size = Vector2(26, 24)
	xbtn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	xbtn.add_theme_color_override("font_color", Color(0.2, 0.25, 0.34, 1.0))
	xbtn.pressed.connect(func() -> void: _pc_sync_popup.hide())
	hdr.add_child(xbtn)

	_pc_sync_status_lbl = Label.new()
	_pc_sync_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pc_sync_status_lbl.add_theme_font_override("font", FONT_THAI)
	_pc_sync_status_lbl.add_theme_font_size_override("font_size", 12)
	vb.add_child(_pc_sync_status_lbl)

	var note_lbl := Label.new()
	note_lbl.text = "หมายเหตุ: จะกู้คืนเวอร์ชันย้อนหลังได้อย่างปลอดภัยหลังจากสืบสวนบน 'เต่าดำ' และถอนมัลแวร์ใน Safe Mode แล้ว"
	note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_lbl.add_theme_font_override("font", FONT_THAI_REG)
	note_lbl.add_theme_font_size_override("font_size", 11)
	note_lbl.add_theme_color_override("font_color", Color(0.28, 0.34, 0.43, 1.0))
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
	bsb.set_corner_radius_all(5)
	if _pc_backup_paused:
		_pc_sync_status_lbl.text = "สถานะ Cloud Auto-Sync: ระงับชั่วคราวแล้ว (PAUSED — ปลอดภัย)"
		_pc_sync_status_lbl.add_theme_color_override("font_color", Color(0.082, 0.502, 0.239, 1.0))
		_pc_sync_pause_btn.text = "✓ ระงับ Auto-Sync เรียบร้อยแล้ว"
		_pc_sync_pause_btn.disabled = true
		bsb.bg_color = Color(0.13, 0.54, 0.28, 1.0)
	else:
		_pc_sync_status_lbl.text = "สถานะ Cloud Auto-Sync: กำลังทำงาน (ACTIVE — เสี่ยงซิงค์ไฟล์เสียทับคลาวด์!)"
		_pc_sync_status_lbl.add_theme_color_override("font_color", Color(0.725, 0.11, 0.11, 1.0))
		_pc_sync_pause_btn.text = "ระงับ Auto-Sync ทันที"
		_pc_sync_pause_btn.disabled = false
		bsb.bg_color = Color(0.78, 0.16, 0.18, 1.0)
	_pc_sync_pause_btn.add_theme_stylebox_override("normal", bsb)
	_pc_sync_pause_btn.add_theme_stylebox_override("hover", bsb)
	_pc_sync_pause_btn.add_theme_stylebox_override("pressed", bsb)
	_pc_sync_pause_btn.add_theme_stylebox_override("disabled", bsb)
	_pc_sync_pause_btn.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	_pc_sync_pause_btn.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.96))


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
	var b_txt: String = "[✓] หยุด Auto-Sync แล้ว" if _pc_backup_paused else "[ ] หยุด Auto-Sync (GG Disk > รูปนาฬิกา)"
	if _pc_wifi_cut and _pc_backup_paused:
		_pc_status_banner.text = "%s  |  %s  — กดปุ่ม 'ออก' มุมขวาล่างเพื่อกลับห้องนอนได้เลย!" % [w_txt, b_txt]
		_pc_status_banner.add_theme_color_override("font_color", Color(0.082, 0.502, 0.239, 1.0))
	else:
		_pc_status_banner.text = "กักกันคอมหลัก: %s  |  %s" % [w_txt, b_txt]
		_pc_status_banner.add_theme_color_override("font_color", Color(0.11, 0.18, 0.30, 1.0))


func _on_pc_containment_closed() -> void:
	if _pc_sync_popup:
		_pc_sync_popup.hide()
	if _pc_desktop:
		_pc_desktop.hide()
	if _pc_overlay_layer:
		_pc_overlay_layer.hide()
	if status_label:
		status_label.show()
	if item_bag_button:
		item_bag_button.show()
	if player:
		player.set_movement_enabled(true)

	if _pc_wifi_cut and _pc_backup_paused and not _pc_containment_done:
		_pc_containment_done = true
		save_playground_state()
		_show_may_thought("ตัด Wi-Fi กับหยุด Auto-Sync เรียบร้อย! ทีนี้เดินไปค้นหาโน้ตบุ๊กชมรม 'เต่าดำ' กับแฟลชไดรฟ์ที่ชั้นหนังสือดีกว่า", "smile")
	_refresh_objective_text()


# ---------------------------------------------------------------------------
# #9 TaoDam Pickup Showcase (Explains Isolation Once — Bypasses Scene 5 Checklist)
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
	if inspect_hint:
		inspect_hint.hide()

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
	_refresh_objective_text()

	if item_pickup_showcase and item_pickup_showcase.has_method("show_item"):
		if may_thought_bubble and may_thought_bubble.has_method("hide_thought"):
			may_thought_bubble.call("hide_thought")
		item_pickup_showcase.call(
			"show_item",
			"taodam_notebook",
			str(taodam_entry.get("title", "โน้ตบุ๊กชมรม 'เต่าดำ' & แฟลชไดรฟ์ EV-01")),
			str(taodam_entry.get("category", "เครื่องมือสืบสวน")),
			str(taodam_entry.get("body", "")) + "\n\n(ได้แฟลชไดรฟ์หลักฐาน EV-01 มาพร้อมกันแล้ว — นำไปทำสำเนา Read-Only ที่คอมหลักได้เลย)",
			str(taodam_entry.get("ability", "")),
			str(taodam_entry.get("icon_path", "res://assets/Icon32x32/tools.png"))
		)


func _create_forensic_image_on_pc() -> void:
	_forensic_image_created = true
	_taodam_ready_on_desk = true
	_ev_panel_opened_frame = Engine.get_process_frames()
	if player:
		player.set_movement_enabled(false)

	var inv = get_node_or_null("/root/InventoryManager")
	if inv:
		if inv.has_method("add_panel_item"):
			inv.call("add_panel_item", "note_forensic_prep")
		if inv.has_method("pin_note_by_id"):
			inv.call("pin_note_by_id", "note_forensic_prep")

	if ev_drive_label:
		ev_drive_label.text = "สร้าง Forensic Image แบบ Read-Only ลงแฟลชไดรฟ์ EV-01 (E:) สำเร็จ!\nคัดลอก Report_Final.docx, Windows_Event_Log.txt, Drive_Activity.log และ Evidence_Manifest.txt\nพร้อมนำไปเปิดตรวจในสภาพแวดล้อม Isolated บนเครื่อง 'เต่าดำ' แล้ว!"
	if ev_drive_panel:
		ev_drive_panel.show()
	save_playground_state()
	_refresh_objective_text()


func _on_ev_panel_close_pressed() -> void:
	if ev_drive_panel:
		ev_drive_panel.hide()
	if player:
		player.set_movement_enabled(true)
	_refresh_objective_text()
	_show_may_thought("ได้สำเนาหลักฐาน Read-Only ในแฟลชไดรฟ์ EV-01 แล้ว! เดินไปเปิดโน้ตบุ๊ก 'เต่าดำ' บนโต๊ะได้เลย", "smile")


func _refresh_objective_text() -> void:
	if not status_label:
		return
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and "investigation_phase" in inv and inv.investigation_phase >= 2:
		status_label.text = "22:10 น. — สืบสวนบน 'เต่าดำ' ครบทั้ง 3 ประเด็นแล้ว!\nเดินไปที่คอมหลักของเมย์ [Spacebar] เพื่อเข้า Safe Mode กู้คืนระบบ"
		return

	if not _pc_containment_done:
		if not _pc_wifi_cut and not _pc_backup_paused:
			status_label.text = "21:30 น. — กักกันคอมหลักก่อนสืบสวน:\nไปที่คอมหลัก [Spacebar] ตัด Wi-Fi และกดรูปนาฬิกาใน GG Disk เพื่อหยุด Auto-Sync"
		elif not _pc_wifi_cut:
			status_label.text = "21:30 น. — ไปที่คอมหลัก [Spacebar]\nตัด Wi-Fi มุมขวาล่าง (หยุด Auto-Sync ไว้แล้ว)"
		else:
			status_label.text = "21:30 น. — ไปที่คอมหลัก [Spacebar]\nเปิด GG Disk กดรูปนาฬิกามุมขวาบนเพื่อหยุด Auto-Sync"
	elif not _bookshelf_inspected or not _ev_drive_collected:
		status_label.text = "21:32 น. — กักกันคอมหลักเรียบร้อย!\nลองสำรวจหาโน้ตบุ๊กชมรม 'เต่าดำ' และแฟลชไดรฟ์เปล่าในห้อง [Spacebar]"
	elif not _forensic_image_created:
		status_label.text = "21:35 น. — ได้ 'เต่าดำ' และแฟลชไดรฟ์ EV-01 แล้ว\nนำแฟลชไดรฟ์ไปที่คอมหลัก [Spacebar] เพื่อทำสำเนา Forensic Image (Read-Only)"
	else:
		status_label.text = "21:38 น. — พร้อมสืบสวน!\nเดินไปเปิดโน้ตบุ๊ก 'เต่าดำ' บนโต๊ะ [Spacebar] (สภาพแวดล้อม Isolated)"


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

	var target_scene: String = SCENE_06_PATH if ResourceLoader.exists(SCENE_06_PATH) else LEGACY_SCENE_05_PATH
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
