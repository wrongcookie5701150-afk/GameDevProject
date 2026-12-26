extends BaseWorldScene

## Act 1B Flashback Bedroom Exploration & Self-Triage Hub (v2.1 UX Overhaul):
## - Editable .tscn TutorialPromptOverlay (%TutorialPromptOverlay: WASD / Spacebar / Tab).
## - NoteBoard holds May's planning schedule & emergency containment checklist ("board_checklist").
## - BookShelf holds March's realistic Cyber Club contact card ("march_card" — NO cheat sheet on back).
## - Picking up any item opens large %ItemPickupShowcase explaining its capability.
## - [Tab] opens %UniversalItemPanel anytime; "📞 โทรปรึกษาพี่มาร์ช" unlocks ONLY after finding March's card
##   AND inspecting collected items in [Tab] (or idling after collecting everything).
## - Free entry/exit with May's PC (Scene_03_Incident) at any time.

const SCENE_03_PATH: String = "res://scenes/scene_03_incident/Scene_03_Incident.tscn"
const SCENE_04_PATH: String = "res://scenes/world_scenes/scene_04_investigation_intro/Scene_04_Investigation_Intro.tscn"
const FONT_THAI_REG: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Regular.ttf")
const FONT_THAI_BOLD: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")

const WALK_DONE_THRESHOLD_SEC: float = 0.45
const IDLE_CALL_UNLOCK_SEC: float = 10.0
const IDLE_THOUGHT_HINT_SEC: float = 18.0

@onready var task_objective: Label = %TaskObjective
@onready var item_bag_button: Button = %ItemBagButton
@onready var inspect_hint: Button = %InspectHint
@onready var tutorial_overlay: Control = %TutorialPromptOverlay
@onready var may_thought_bubble: Control = %MayThoughtBubble
@onready var universal_item_panel: Control = %UniversalItemPanel
@onready var item_pickup_showcase: Control = %ItemPickupShowcase

var object_detail: Label
var playground: Node2D
var room_map: Node2D

var _nearby_object: InteractObject
var _nearby_objects: Array[InteractObject] = []
var _walk_accum: float = 0.0
var _idle_accum: float = 0.0
var _post_collect_idle_accum: float = 0.0
var _idle_hint_stage: int = 0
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

	if player_node:
		object_detail = player_node.get_node_or_null("ObjectDatail") as Label
	if not object_detail:
		object_detail = find_child("ObjectDatail", true, false) as Label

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

	if item_bag_button and not item_bag_button.pressed.is_connected(_on_item_bag_button_pressed):
		item_bag_button.pressed.connect(_on_item_bag_button_pressed)

	if inspect_hint:
		inspect_hint.hide()
		if not inspect_hint.pressed.is_connected(_on_inspect_hint_pressed):
			inspect_hint.pressed.connect(_on_inspect_hint_pressed)

	if object_detail:
		object_detail.set_anchors_preset(Control.PRESET_TOP_LEFT)
		object_detail.position = Vector2(-74.0, -49.0)
		object_detail.size = Vector2(160.0, 20.0)
		object_detail.hide()

	if item_pickup_showcase and item_pickup_showcase.has_signal("showcase_closed"):
		if not item_pickup_showcase.is_connected("showcase_closed", _on_showcase_closed):
			item_pickup_showcase.connect("showcase_closed", _on_showcase_closed)

	if universal_item_panel:
		if universal_item_panel.has_signal("item_inspected") and not universal_item_panel.is_connected("item_inspected", _on_item_inspected_in_panel):
			universal_item_panel.connect("item_inspected", _on_item_inspected_in_panel)
		if universal_item_panel.has_signal("panel_closed") and not universal_item_panel.is_connected("panel_closed", _on_item_panel_closed):
			universal_item_panel.connect("panel_closed", _on_item_panel_closed)
		if universal_item_panel.has_signal("call_march_requested") and not universal_item_panel.is_connected("call_march_requested", _on_call_march_requested):
			universal_item_panel.connect("call_march_requested", _on_call_march_requested)

	if inv and inv.has_signal("panel_item_added") and not inv.panel_item_added.is_connected(_on_panel_item_added):
		inv.panel_item_added.connect(_on_panel_item_added)

	if may_thought_bubble and may_thought_bubble.has_method("set_top_left_mode"):
		may_thought_bubble.call("set_top_left_mode", true)

	_evaluate_call_march_unlock()
	_refresh_hud_objective()
	_refresh_tutorial_overlay()

	if has_node("/root/GlobalSettings"):
		GlobalSettings.preload_scene_async(SCENE_03_PATH)
		GlobalSettings.preload_scene_async(SCENE_04_PATH)


func _exit_tree() -> void:
	super._exit_tree()
	var inv := get_node_or_null("/root/InventoryManager")
	if inv and inv.has_signal("panel_item_added") and inv.panel_item_added.is_connected(_on_panel_item_added):
		inv.panel_item_added.disconnect(_on_panel_item_added)


func _process(delta: float) -> void:
	super._process(delta)
	if _flashback_transitioning:
		return

	var modal_open: bool = _is_any_modal_open()
	if is_instance_valid(player_node):
		player_node.set_movement_enabled(not modal_open)

	if modal_open:
		if may_thought_bubble and may_thought_bubble.visible and may_thought_bubble.has_method("hide_thought"):
			may_thought_bubble.call("hide_thought")
		if universal_item_panel and universal_item_panel.visible:
			_mark_tab_tutorial_done()
		return

	var moving: bool = is_instance_valid(player_node) and player_node.velocity.length() > 12.0
	if moving:
		_idle_accum = 0.0
		if not _get_story_flag("tut_walk_done"):
			_walk_accum += delta
			if _walk_accum >= WALK_DONE_THRESHOLD_SEC:
				_set_story_flag("tut_walk_done", true)
				_refresh_tutorial_overlay()
	else:
		_idle_accum += delta

	# Unlock Call March if player already collected everything (including March's card) and idles for a bit
	if _has_march_card() and _has_board_checklist() and not _get_story_flag("flashback_can_call_march"):
		_post_collect_idle_accum += delta
		if _post_collect_idle_accum >= IDLE_CALL_UNLOCK_SEC:
			_set_story_flag("flashback_can_call_march", true)
			_evaluate_call_march_unlock()
			_refresh_hud_objective()
			_show_may_thought("เก็บข้อมูลในห้องครบแล้ว... ลองกด [Tab] เปิดดูนามบัตรพี่มาร์ชเพื่อโทรปรึกษาพี่เขาดีกว่า!", "normal")

	if _idle_accum >= IDLE_THOUGHT_HINT_SEC:
		_idle_accum = 0.0
		_emit_contextual_thought_hint()


func _is_any_modal_open() -> bool:
	if item_pickup_showcase and item_pickup_showcase.visible:
		return true
	if universal_item_panel and universal_item_panel.visible:
		return true
	if note_board_ui and note_board_ui.visible:
		return true
	return false


func _emit_contextual_thought_hint() -> void:
	if not _has_board_checklist():
		_show_may_thought("ตารางงานกับเช็กลิสต์ฉุกเฉินที่เราจดไว้... เหมือนจะแปะอยู่ที่กระดานโน้ตบอร์ดข้างผนังนะ", "confuse")
	elif not _has_march_card():
		_show_may_thought("เหมือนเราเคยเก็บนามบัตรรุ่นพี่ชมรม Cyber ไว้ที่ชั้นหนังสือ... ลองเดินไปค้นดูหน่อยดีกว่า", "confuse")
	elif not _has_visited_or_acted_on_pc() and _idle_hint_stage == 0:
		_idle_hint_stage = 1
		_show_may_thought("ก่อนโทรหาพี่มาร์ช ลองเดินไปกด [Spacebar] เช็กอาการที่หน้าจอคอมพ์ดูสักหน่อยมั้ยนะ?", "confuse")
	elif not _get_story_flag("flashback_can_call_march"):
		_show_may_thought("ได้นามบัตรพี่มาร์ชมาแล้ว ลองกด [Tab] เปิดเลื่อนอ่านไอเทมที่เก็บมาดูหน่อยดีกว่า", "normal")
	else:
		_show_may_thought("พร้อมเล่าให้พี่มาร์ชฟังเมื่อไหร่ กด [Tab] แล้วกดปุ่ม '📞 โทรปรึกษาพี่มาร์ช' ได้เลย!", "smile")


func _show_may_thought(text: String, emotion: String = "confuse") -> void:
	if may_thought_bubble and may_thought_bubble.has_method("show_thought"):
		may_thought_bubble.call("show_thought", text, 6.0, emotion)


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
			child.prompt_message = "เปิดคอมพิวเตอร์ [Spacebar]"
		var oid: String = child.object_id.to_lower()
		var cname: String = String(child.name).to_lower()
		# Keep Act 3 tools (EV-DRIVE & TaoDam Notebook) hidden during Act 1B Flashback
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
		if item_pickup_showcase and item_pickup_showcase.visible and item_pickup_showcase.has_method("close_showcase"):
			item_pickup_showcase.call("close_showcase")
			get_viewport().set_input_as_handled()
			return
		if universal_item_panel and universal_item_panel.visible and universal_item_panel.has_method("close_panel"):
			universal_item_panel.call("close_panel")
			get_viewport().set_input_as_handled()
			return
		if note_board_ui and note_board_ui.visible:
			if note_board_ui.has_method("close_board"):
				note_board_ui.close_board()
			else:
				note_board_ui.hide()
			get_viewport().set_input_as_handled()
			return


func _on_item_bag_button_pressed() -> void:
	if _flashback_transitioning:
		return
	if universal_item_panel and universal_item_panel.has_method("toggle_panel"):
		universal_item_panel.call("toggle_panel")
		if universal_item_panel.visible:
			_mark_tab_tutorial_done()


func _on_player_interacted(_player: BasePlayer) -> void:
	if _flashback_transitioning or _is_any_modal_open():
		return
	var target: InteractObject = _pick_nearest_nearby_object()
	if target:
		_on_interactable_requested(target)


func _on_inspect_hint_pressed() -> void:
	if _flashback_transitioning or _is_any_modal_open():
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
	var oid: String = shown_obj.object_id.to_lower()

	if inspect_hint:
		inspect_hint.text = "เปิดคอมพ์ [Spacebar]" if oid in ["computer", "desktop"] else "สำรวจ [Spacebar]"
		inspect_hint.show()

	if object_detail:
		match oid:
			"computer", "desktop":
				object_detail.text = "คอมพิวเตอร์ของเมย์ [Spacebar]"
			"note_board":
				if not _has_board_checklist():
					object_detail.text = "NoteBoard: มีตารางงาน & เช็กลิสต์แปะอยู่ [Spacebar]"
				else:
					object_detail.text = "NoteBoard: กระดานวางแผนงานของเมย์ [Spacebar]"
			"bookshelf":
				if not _has_march_card():
					object_detail.text = "Bookshelf: มีนามบัตรสอดไว้บนชั้นหนังสือ [Spacebar]"
				else:
					object_detail.text = "Bookshelf: ชั้นหนังสือเรียน Cybersecurity [Spacebar]"
			"bed":
				object_detail.text = "Bed: เตียงนอนของเมย์ [Spacebar]"
			"lamp":
				object_detail.text = "Lamp: โคมไฟข้างเตียง [Spacebar เปิด/ปิด]"
			"speaker":
				object_detail.text = "Speaker: ลำโพงตั้งโต๊ะ [Spacebar เปิด/ปิดเพลง]"
			"book":
				object_detail.text = "Book: หนังสือไซเบอร์เล่มโปรด [Spacebar]"
			"plant_pot":
				object_detail.text = "Plant: ต้นไม้มุมห้อง [Spacebar]"
			_:
				object_detail.text = shown_obj.name
		object_detail.show()

	_refresh_tutorial_overlay()


func _on_interactable_left(interact_object: InteractObject, _player: Node2D) -> void:
	_nearby_objects.erase(interact_object)
	if _nearby_object == interact_object:
		_nearby_object = _pick_nearest_nearby_object()
	if _nearby_object == null:
		if inspect_hint:
			inspect_hint.hide()
		if object_detail:
			object_detail.hide()
	_refresh_tutorial_overlay()


func _on_interactable_requested(interact_object: InteractObject) -> void:
	if not interact_object or _flashback_transitioning or _is_any_modal_open():
		return
	var cur_frame: int = Engine.get_process_frames()
	if cur_frame == _last_interact_frame and _last_interact_obj == interact_object:
		return
	_last_interact_frame = cur_frame
	_last_interact_obj = interact_object
	_idle_accum = 0.0

	if not _get_story_flag("tut_interact_done"):
		_set_story_flag("tut_interact_done", true)
		_refresh_tutorial_overlay()

	var inv := get_node_or_null("/root/InventoryManager")
	var oid: String = interact_object.object_id.to_lower()
	match oid:
		"computer", "desktop":
			_set_story_flag("flashback_pc_visited", true)
			save_playground_state()
			_enter_pc_scene()
			return

		"note_board":
			if not _has_board_checklist():
				var entry: Dictionary = {}
				if inv and inv.has_method("add_panel_item"):
					entry = inv.call("add_panel_item", "board_checklist")
				_open_item_showcase(entry, "board_checklist")
				_show_may_thought("กระดานวางตารางงานของเรา! มีโน้ตเช็กลิสต์ที่เคยจดจากคาบ Cyber แปะไว้ด้วยแฮะ", "normal")
				save_playground_state()
			else:
				open_note_board()

		"bookshelf":
			if not _has_march_card():
				var card_entry: Dictionary = {}
				if inv and inv.has_method("add_panel_item"):
					card_entry = inv.call("add_panel_item", "march_card")
				_open_item_showcase(card_entry, "march_card")
				_show_may_thought("เจอนามบัตรพี่มาร์ช รุ่นพี่ชมรม Cyber บนชั้นหนังสือแล้ว! เดี๋ยวลองสำรวจข้อมูลในกระเป๋า [Tab] ให้ครบก่อนโทรหาพี่เขา", "smile")
				save_playground_state()
			else:
				_show_may_thought("ชั้นหนังสือเรียนของเรา... เก็บนามบัตรพี่มาร์ชออกมาไว้ในกระเป๋า [Tab] แล้ว", "normal")

		"bed":
			_show_may_thought("ตอนนี้นอนต่อไม่ลงแล้ว... ไฟล์งานกลุ่มโดนล็อกหมดเลย ต้องรีบหาทางรับมือก่อน!", "shock")

		"lamp", "speaker", "book", "plant_pot", "toy":
			if object_detail:
				object_detail.hide()
		_:
			if object_detail:
				object_detail.show()

	_evaluate_call_march_unlock()
	_refresh_hud_objective()
	_refresh_tutorial_overlay()


func _open_item_showcase(entry: Dictionary, fallback_id: String) -> void:
	if may_thought_bubble and may_thought_bubble.has_method("hide_thought"):
		may_thought_bubble.call("hide_thought")
	if not item_pickup_showcase or not item_pickup_showcase.has_method("show_item"):
		return
	var item_id: String = str(entry.get("id", fallback_id))
	var title: String = str(entry.get("title", item_id))
	var category: String = str(entry.get("category", "ไอเทมหลักฐาน"))
	var body: String = str(entry.get("body", ""))
	var ability: String = str(entry.get("ability", ""))
	var icon_path: String = str(entry.get("icon_path", ""))
	item_pickup_showcase.call("show_item", item_id, title, category, body, ability, icon_path)


func _on_showcase_closed(_item_id: String) -> void:
	_evaluate_call_march_unlock()
	_refresh_hud_objective()
	_refresh_tutorial_overlay()


func _on_item_inspected_in_panel(item_id: String) -> void:
	_mark_tab_tutorial_done()
	if not item_id.is_empty():
		_set_story_flag("inspected_item_" + item_id, true)
	_evaluate_call_march_unlock()
	_refresh_hud_objective()


func _on_item_panel_closed() -> void:
	_mark_tab_tutorial_done()
	_evaluate_call_march_unlock()
	_refresh_hud_objective()


func _on_panel_item_added(_item_data: Dictionary) -> void:
	_evaluate_call_march_unlock()
	_refresh_hud_objective()
	_refresh_tutorial_overlay()


func _on_call_march_requested() -> void:
	if not _has_march_card():
		return
	_finish_flashback_to_scene_04()


func _mark_tab_tutorial_done() -> void:
	if not _get_story_flag("tut_tab_done"):
		_set_story_flag("tut_tab_done", true)
		_refresh_tutorial_overlay()


func _has_board_checklist() -> bool:
	var inv := get_node_or_null("/root/InventoryManager")
	if not inv or not inv.has_method("has_panel_item"):
		return false
	return bool(inv.call("has_panel_item", "board_checklist")) or bool(inv.call("has_panel_item", "room_note"))


func _has_march_card() -> bool:
	var inv := get_node_or_null("/root/InventoryManager")
	if not inv or not inv.has_method("has_panel_item"):
		return false
	return bool(inv.call("has_panel_item", "march_card"))


func _evaluate_call_march_unlock() -> void:
	var can_call: bool = _get_story_flag("flashback_can_call_march")
	if not can_call and _has_march_card() and _has_board_checklist():
		var inspected_card: bool = _get_story_flag("inspected_item_march_card")
		var inspected_board: bool = _get_story_flag("inspected_item_board_checklist") or _get_story_flag("inspected_item_field_manual")
		var viewed_cnt: int = 0
		if universal_item_panel and universal_item_panel.has_method("get_viewed_item_ids"):
			var viewed: Array = universal_item_panel.call("get_viewed_item_ids")
			viewed_cnt = viewed.size()
		if (inspected_card and inspected_board) or viewed_cnt >= 2:
			can_call = true
			_set_story_flag("flashback_can_call_march", true)

	# Never allow calling March before finding March's business card
	if not _has_march_card():
		can_call = false

	if universal_item_panel and universal_item_panel.has_method("set_call_march_visible"):
		universal_item_panel.call("set_call_march_visible", can_call, "📞 โทรปรึกษาพี่มาร์ช (เล่าเหตุการณ์)")


func _refresh_hud_objective() -> void:
	if not task_objective:
		return
	if _get_story_flag("flashback_can_call_march") and _has_march_card():
		task_objective.text = "19:08 น. (ย้อนเหตุการณ์) — สำรวจข้อมูลครบแล้ว!\nจัดการคอมพ์ต่อตามอิสระ หรือกด [Tab] -> '📞 โทรปรึกษาพี่มาร์ช'"
	elif _has_march_card() and _has_board_checklist():
		task_objective.text = "19:08 น. (ย้อนเหตุการณ์) — เก็บเช็กลิสต์ & นามบัตรพี่มาร์ชครบแล้ว\nกด [Tab] เลื่อนดูรายละเอียดไอเทม หรือแวะตรวจคอมพ์ก่อนโทรหาพี่มาร์ช"
	else:
		task_objective.text = "19:08 น. (ย้อนเหตุการณ์) — มัลแวร์เพิ่งล็อกไฟล์!\nสำรวจห้อง (บอร์ด / ชั้นหนังสือ) หรือตรวจหน้าจอคอมพ์ [Spacebar]"
	task_objective.show()


func _refresh_tutorial_overlay() -> void:
	if not tutorial_overlay or not tutorial_overlay.has_method("set_tutorial_state"):
		return
	var walk_done: bool = _get_story_flag("tut_walk_done")
	var interact_done: bool = _get_story_flag("tut_interact_done")
	var tab_done: bool = _get_story_flag("tut_tab_done")
	var near_obj: bool = (_nearby_object != null)
	var inv := get_node_or_null("/root/InventoryManager")
	var has_unread: bool = inv != null and inv.has_method("has_unread_panel_items") and bool(inv.call("has_unread_panel_items"))
	tutorial_overlay.call("set_tutorial_state", walk_done, interact_done, tab_done, near_obj, has_unread)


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
		"autosync_paused": actions.has("autosync_paused"),
		"event_checked": actions.has("event_checked"),
		"drive_checked": actions.has("drive_checked")
	})
	TelemetryManager.track_event("Scene_02", "T04", "puzzle_submitted", 0.0, true, 1, false, {
		"wpm": 0.0,
		"accuracy": float(baseline * 10),
		"pretest_score": baseline,
		"self_initiated_actions": actions
	})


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

	if universal_item_panel and universal_item_panel.visible and universal_item_panel.has_method("close_panel"):
		universal_item_panel.call("close_panel")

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
