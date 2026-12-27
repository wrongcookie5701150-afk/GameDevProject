extends Control

## ContinueModal Controller for Godot 4.x
## ควบคุมหน้าต่างเลือกฉากเข้าเล่น (Continue Modal / Chapter & Scene Selection)

signal closed()

@onready var continue_back_button: Button = %ContinueBackButton
@onready var continue_subtitle: Label = %ContinueSubtitle
@onready var continue_esc_hint: Label = %ContinueEscHint
@onready var scene_01_button: Button = %Scene01Button
@onready var scroll_container: ScrollContainer = %ScrollContainer

const SCENE_ROUTES: Dictionary = {
	1: {
		"btn_name": "Scene01Button",
		"scene": "res://scenes/scene_01_intro/Scene_01_Intro.tscn",
		"name_th": "01 Intro: สายเรียกเข้าจากเมษา (19:02)",
		"name_en": "01 Intro: Call from Mesa (19:02)"
	},
	2: {
		"btn_name": "Scene02Button",
		"scene": "res://scenes/scene_02_tutorial/Scene_02_Tutorial.tscn",
		"name_th": "02 ห้องนอน & มือถือ: Tutorial (T01-T02)",
		"name_en": "02 Bedroom & Phone: Tutorial (T01-T02)"
	},
	3: {
		"btn_name": "Scene03Button",
		"scene": "res://scenes/scene_03_incident/Scene_03_Incident.tscn",
		"name_th": "03 คอมเมย์: Typing & Incident (T03-T04)",
		"name_en": "03 May's PC: Typing & Incident (T03-T04)"
	},
	4: {
		"btn_name": "Scene04Button",
		"scene": "res://scenes/scene_04_investigation_intro/Scene_04_Investigation_Intro.tscn",
		"name_th": "04 ห้องนอน: เตรียมเต่าดำ & Forensic Image",
		"name_en": "04 Bedroom: Prep TaoDam & Forensic Image"
	},
	5: {
		"btn_name": "Scene05Button",
		"scene": "res://scenes/scene_06_taodam_investigation/Scene_06_TaoDam_Investigation.tscn",
		"name_th": "05 โน้ตบุ๊กเต่าดำ: สืบสวนหลักฐาน (T06-T12)",
		"name_en": "05 TaoDam Notebook: Forensic Investigation (T06-T12)"
	},
	6: {
		"btn_name": "Scene06Button",
		"scene": "res://scenes/scene_07_recovery/Scene_07_Recovery.tscn",
		"name_th": "06 คอมเมย์: กู้คืน 3-2-1 & สรุปผล KSA (T13-T15)",
		"name_en": "06 May's PC: 3-2-1 Recovery & KSA Report (T13-T15)"
	}
}

var _current_lang_idx: int = 1

func _ready() -> void:
	_setup_cyber_scrollbar()
	_connect_buttons()
	var s7_btn := find_child("Scene07Button", true, false) as Control
	if s7_btn:
		s7_btn.hide()
	_refresh_lock_states()

func _connect_buttons() -> void:
	if continue_back_button and not continue_back_button.pressed.is_connected(_on_back_pressed):
		continue_back_button.pressed.connect(_on_back_pressed)
	
	for idx: int in SCENE_ROUTES:
		var route: Dictionary = SCENE_ROUTES[idx]
		var btn: Button = find_child(route["btn_name"], true, false) as Button
		if btn and not btn.pressed.is_connected(_on_scene_button_pressed.bind(idx)):
			btn.pressed.connect(_on_scene_button_pressed.bind(idx))

func _setup_cyber_scrollbar() -> void:
	if not scroll_container:
		return
	var v_bar = scroll_container.get_v_scroll_bar()
	if v_bar:
		v_bar.custom_minimum_size.x = 4
		v_bar.custom_step = 22.0
		v_bar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("Exit") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Q):
		close()
		get_viewport().set_input_as_handled()

func open() -> void:
	_refresh_lock_states()
	show()
	if scene_01_button and not scene_01_button.disabled:
		scene_01_button.grab_focus()
	elif continue_back_button:
		continue_back_button.grab_focus()


func _get_highest_unlocked_scene() -> int:
	var gs = get_node_or_null("/root/GlobalSettings")
	if gs and "highest_unlocked_scene" in gs:
		return maxi(1, int(gs.highest_unlocked_scene))
	return 1


func _refresh_lock_states() -> void:
	var max_unlocked: int = _get_highest_unlocked_scene()
	for scene_idx: int in SCENE_ROUTES:
		var route: Dictionary = SCENE_ROUTES[scene_idx]
		var btn: Button = find_child(route["btn_name"], true, false) as Button
		if not btn:
			continue
		var locked: bool = scene_idx > max_unlocked
		btn.disabled = locked
		btn.modulate = Color(0.55, 0.58, 0.65, 0.65) if locked else Color(1, 1, 1, 1)
		btn.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN if locked else Control.CURSOR_POINTING_HAND
		var name_lbl: Label = btn.find_child("Name", true, false) as Label
		if name_lbl:
			var base_title: String = route["name_en"] if _current_lang_idx == 0 else route["name_th"]
			name_lbl.text = ("[LOCK] " + base_title) if locked else base_title
		btn.tooltip_text = ("ปลดล็อกเมื่อเล่นเนื้อเรื่องไปถึงฉากนี้" if _current_lang_idx != 0 else "Play story to unlock this chapter") if locked else ""

func close() -> void:
	hide()
	closed.emit()

func _on_back_pressed() -> void:
	print("ปิดหน้าต่าง ContinueModal (Back Button)")
	close()

func _on_scene_button_pressed(idx: int) -> void:
	if not SCENE_ROUTES.has(idx):
		return
	if idx > _get_highest_unlocked_scene():
		return
	var route: Dictionary = SCENE_ROUTES[idx]
	var scene_path: String = route["scene"]
	print("เลือกเล่นฉาก: %s (%s)" % [route["name_th"], scene_path])
	
	if not ResourceLoader.exists(scene_path):
		print("ไม่พบฉาก %s ในระบบ (กำลังเตรียมพร้อมสำหรับการพัฒนา)" % scene_path)
		return
	
	var err: Error = get_tree().change_scene_to_file(scene_path)
	if err != OK:
		push_error("ไม่สามารถเปลี่ยนฉากไปยัง %s ได้ (error %d)" % [scene_path, err])

func apply_language(idx: int) -> void:
	_current_lang_idx = idx
	if idx == 0:
		if continue_subtitle: continue_subtitle.text = "Select a chapter or scene to continue"
		if continue_back_button: continue_back_button.text = "<- Back"
		if continue_esc_hint: continue_esc_hint.text = "Press Q to close"
	else:
		if continue_subtitle: continue_subtitle.text = "เลือกฉากที่ต้องการเล่นต่อ"
		if continue_back_button: continue_back_button.text = "<- ย้อนกลับ"
		if continue_esc_hint: continue_esc_hint.text = "กด Q เพื่อปิด"
	
	_refresh_lock_states()
