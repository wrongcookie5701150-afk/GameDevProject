extends Control

const SCENE_07_RECOVERY_PATH: String = "res://scenes/scene_07_recovery/Scene_07_Recovery.tscn"
const SCENE_04_BEDROOM_PATH: String = "res://scenes/scene_04_investigation_intro/Scene_04_Investigation_Intro.tscn"
const SettingsAppClass = preload("res://ui/os_simulation/Application/taodam_settings_app.gd")

const INVESTIGATION_TASKS: Array[String] = [
	"1. ตรวจสอบ MD5 Hash ของ Report_Final.docx (T08)",
	"2. ตรวจสอบ Windows Event Log หาเวลาเกิดเหตุ (T06)",
	"3. ตรวจสอบ Drive Activity Log หาโดเมนปลอม (T07)",
	"4. ตรวจสอบ Macro ใน Report_Final.docx (T09)",
	"5. ถอดรหัสเพย์โหลด Helper & Mode (T10-11)",
	"6. วางแผนตัดวงจร Persistence 7 ขั้นตอน (T12)"
]

@onready var notebook_screen: Control = $CanvasLayer/NotebookScreen
@onready var phone_panel: PhonePanelTaoDam = get_node_or_null("CanvasLayer/PhonePanel") as PhonePanelTaoDam
@onready var terminal_app: TerminalApp = get_node_or_null("CanvasLayer/Terminal") as TerminalApp
@onready var checklist: BasePuzzleUI = get_node_or_null("CanvasLayer/Checklist_UI") as BasePuzzleUI

# Puzzles
@onready var hash_puzzle: BaseDecoderPuzzle = $CanvasLayer/Puzzle_Hash_Verify
@onready var event_log_puzzle: BaseClickSelectPuzzle = $CanvasLayer/Puzzle_Event_Log
@onready var drive_history_puzzle: BaseClickSelectPuzzle = $CanvasLayer/Puzzle_Drive_History
@onready var macro_puzzle: BaseClickSelectPuzzle = $CanvasLayer/Puzzle_File_Structure
@onready var decoder_puzzle: DecoderPuzzle = $CanvasLayer/Puzzle_Decoder
@onready var persistence_puzzle: BaseSequencePuzzle = $CanvasLayer/Puzzle_Persistence_Order

# Completion
@onready var completion_panel: Control = $CanvasLayer/CompletionPanel
@onready var recovery_button: Button = $CanvasLayer/CompletionPanel/VBox/RecoveryButton

# Toolbar Nodes (Hidden in realistic desktop exploration)
@onready var toolbar: PanelContainer = get_node_or_null("CanvasLayer/ForensicToolbar") as PanelContainer
@onready var hash_btn: Button = get_node_or_null("CanvasLayer/ForensicToolbar/Content/Tools/HashButton") as Button
@onready var event_log_btn: Button = get_node_or_null("CanvasLayer/ForensicToolbar/Content/Tools/EventLogButton") as Button
@onready var drive_history_btn: Button = get_node_or_null("CanvasLayer/ForensicToolbar/Content/Tools/DriveHistoryButton") as Button
@onready var macro_btn: Button = get_node_or_null("CanvasLayer/ForensicToolbar/Content/Tools/MacroButton") as Button
@onready var decoder_btn: Button = get_node_or_null("CanvasLayer/ForensicToolbar/Content/Tools/DecoderButton") as Button
@onready var persistence_btn: Button = get_node_or_null("CanvasLayer/ForensicToolbar/Content/Tools/PersistenceButton") as Button

@onready var status_label: Label = get_node_or_null("CanvasLayer/ForensicToolbar/Content/BottomRow/StatusLabel") as Label
@onready var cmd_btn: Button = get_node_or_null("CanvasLayer/ForensicToolbar/Content/BottomRow/CmdButton") as Button
@onready var inspector_btn: Button = get_node_or_null("CanvasLayer/ForensicToolbar/Content/BottomRow/InspectorButton") as Button
@onready var phone_btn: Button = get_node_or_null("CanvasLayer/ForensicToolbar/Content/BottomRow/PhoneButton") as Button
@onready var close_puzzle_btn: Button = get_node_or_null("CanvasLayer/ForensicToolbar/Content/BottomRow/ClosePuzzleButton") as Button

var inspector_app: Control = null
var decoder_app: Control = null
var ev_folder_app: Control = null
var settings_app: Control = null
var inspector_icon: Button = null
var decoder_icon: Button = null
var ev_file_icon: Button = null
var _cmd_desktop_icon: Button = null

var _hash_verified: bool = false
var _event_log_verified: bool = false
var _drive_history_verified: bool = false
var _macro_inspected: bool = false
var _helper_decoded: bool = false
var _mode_decoded: bool = false
var _early_helper_decoded: bool = false
var _early_mode_decoded: bool = false
var _decoding_complete: bool = false
var _persistence_stopped: bool = false

var _phone_taskbar_btn: Button = null

var _idle_seconds: float = 0.0
var _idle_tier1_sent: bool = false
var _idle_tier2_sent: bool = false
var _active_emphasis_tween: Tween = null
var _emphasized_node: Control = null

func _ready() -> void:
	if has_node("/root/GlobalSettings") and GlobalSettings.has_method("play_bgm"):
		GlobalSettings.play_bgm("investigation", -0.5, 0.85)
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and inv.has_method("hide_inventory"):
		inv.hide_inventory()

	_hide_puzzles()
	if completion_panel:
		completion_panel.hide()
	if notebook_screen:
		notebook_screen.show()

	# Free internal TaskObjective inside locked notebook_screen.tscn
	var old_task: Control = notebook_screen.get_node_or_null("TaskObjective") as Control
	if old_task:
		old_task.queue_free()

	# 1. Hide ForensicToolbar so player investigates authentically via Desktop apps
	if toolbar:
		toolbar.hide()

	# Hide Checklist_UI completely (replaced by right-side Gradient Task/Chat Pane)
	if checklist:
		checklist.hide()

	# Connect PhonePanelTaoDam — start with ONLY Task 1 so subsequent tasks pop progressively with the red unread dot!
	if phone_panel:
		phone_panel.set_tasks([
			{"id": PhonePanelTaoDam.TASK_T08_ID, "text": PhonePanelTaoDam.TASK_T08_TEXT, "completed": false}
		])
		phone_panel.open_phone("chat")
		phone_panel.move_to_front()
		if phone_panel.has_signal("evidence_requested") and not phone_panel.evidence_requested.is_connected(_on_phone_evidence_requested):
			phone_panel.evidence_requested.connect(_on_phone_evidence_requested)

	_setup_toolbar_buttons()
	_setup_isolated_notebook_state()
	_hide_unnecessary_personal_apps()
	_connect_app_icons()
	_setup_taskbar_phone_button()
	_setup_in_app_evidence_buttons()
	_setup_layer_hierarchy()
	_setup_exit_anytime_button()

	# Connect puzzle completion signals
	hash_puzzle.puzzle_resolved.connect(_on_hash_verified)
	event_log_puzzle.puzzle_resolved.connect(_on_event_log_verified)
	drive_history_puzzle.puzzle_resolved.connect(_on_drive_history_verified)
	macro_puzzle.puzzle_resolved.connect(_on_macro_inspected)
	decoder_puzzle.all_decoding_complete.connect(_on_decoding_complete)
	persistence_puzzle.puzzle_resolved.connect(_on_persistence_stopped)

	if recovery_button:
		recovery_button.pressed.connect(_on_recovery_pressed)

	_restore_investigation_state()
	_refresh_tool_availability()
	_refresh_phone_ui()

	# Open EV-01 Explorer immediately on left side
	_open_taodam_window(ev_folder_app, "EV-01 (E:)", preload("res://assets/Icon32x32/folder_search.png"), true)

func _update_checklist_progress() -> void:
	if not checklist or not checklist.has_method("set_task_index_completed"):
		return
	checklist.set_task_index_completed(0, _hash_verified)
	checklist.set_task_index_completed(1, _event_log_verified)
	checklist.set_task_index_completed(2, _drive_history_verified)
	checklist.set_task_index_completed(3, _macro_inspected)
	checklist.set_task_index_completed(4, _decoding_complete)
	checklist.set_task_index_completed(5, _persistence_stopped)

func _process(delta: float) -> void:
	if completion_panel and completion_panel.visible:
		return
	if _persistence_stopped:
		return

	_idle_seconds += delta
	if _idle_seconds >= 35.0 and not _idle_tier2_sent:
		_idle_tier2_sent = true
		_trigger_idle_tier2_emphasis()
	elif _idle_seconds >= 20.0 and not _idle_tier1_sent:
		_idle_tier1_sent = true
		_trigger_idle_tier1_hint()

func _reset_idle_timer() -> void:
	_idle_seconds = 0.0
	_idle_tier1_sent = false
	_idle_tier2_sent = false
	_clear_target_emphasis()

func _trigger_idle_tier1_hint() -> void:
	if not phone_panel:
		return
	var step: int = _get_current_step()
	var hint: String = ""
	match step:
		1:
			hint = "น้องเมย์ ติดตรงไหนมั้ย? ลองเปิด Evidence_Manifest.txt ดูค่า MD5 แล้วเปิด CMD พิมพ์ 'certutil -hashfile Report_Final.docx MD5' ดูนะน้อง!"
		2:
			hint = "ขั้นที่ 2 ให้เปิดไฟล์ Windows_Event_Log.txt ในโฟลเดอร์ Logs ของไดรฟ์ E: (หรือเปิดผ่าน Inspector) ดูเวลาที่เกิดเหตุก่อน 19:00 นะ!"
		3:
			hint = "ขั้นที่ 3 เปิด Drive_Activity.log ดูว่าใครแชร์ไฟล์มา สังเกตชื่อโดเมนอีเมลดีๆ ว่ามีตัวสะกดผิดมั้ย!"
		4:
			hint = "ขั้นที่ 4 ตรวจโครงสร้างไฟล์ Report_Final.docx ใน Inspector ดูว่ามี word/vbaProject.bin ซ่อนอยู่มั้ย!"
		5:
			hint = "ขั้นที่ 5 เปิดแอป Decoder บน Desktop แล้วเอาโค้ด Base64 / Hex จากไฟล์ macro ไปถอดรหัสหาชื่อ Helper และโหมดทำลาย!"
		6:
			hint = "ขั้นสุดท้าย กดปุ่มจัดลำดับแผนตัดวงจร Persistence ด้านล่างช่องแชทนี้แล้วเรียง 7 ขั้นตอนส่งให้พี่ได้เลย! เริ่มจากบูตเข้า Safe Mode ก่อนนะ"
	if not hint.is_empty():
		if phone_panel.has_method("send_march_hint"):
			phone_panel.send_march_hint(hint)
		if is_instance_valid(_phone_taskbar_btn):
			_phone_taskbar_btn.text = "แชทพี่มาร์ช (คำใบ้!)"

func _trigger_idle_tier2_emphasis() -> void:
	var step: int = _get_current_step()
	var hint: String = ""
	var target_control: Control = null
	
	match step:
		1:
			hint = "พี่ทำไฮไลท์กระพริบที่ไอคอน CMD บนหน้าจอให้แล้วนะน้อง! กดเปิด CMD หรือกดส่งผลตรวจค่า Hash ได้เลย"
			target_control = _cmd_desktop_icon if _cmd_desktop_icon else hash_btn
		2:
			hint = "พี่ไฮไลท์กระพริบที่แอป Inspector ให้แล้วน้อง รีบเปิดเข้าไปตรวจดูเวลาใน Event Log เลย!"
			target_control = inspector_icon if inspector_icon else event_log_btn
		3:
			hint = "พี่ไฮไลท์กระพริบที่แอป Inspector ให้แล้ว เข้าไปตรวจดูบันทึกโดเมนปลอมใน Drive Log ด่วนเลย!"
			target_control = inspector_icon if inspector_icon else drive_history_btn
		4:
			hint = "ลองเปิด Inspector ตรวจดูโฟลเดอร์ word ใน Report_Final.docx ด่วนเลยน้อง! (พี่ไฮไลท์ให้แล้ว)"
			target_control = inspector_icon if inspector_icon else macro_btn
		5:
			hint = "พี่ทำไฮไลท์ที่ไอคอนแอป Decoder บนหน้าจอให้แล้วนะ กดเปิดเข้าไปถอดรหัสได้เลย!"
			target_control = decoder_icon if decoder_icon else decoder_btn
		6:
			hint = "พี่ไฮไลท์ปุ่มจัดลำดับแผนตัดวงจร Persistence ด้านล่างช่องแชทให้แล้ว กดแล้วเรียง 7 ขั้นตอนส่งมาเลย!"
			var reply_btn: Button = phone_panel.call("get_persistence_reply_button") as Button if (phone_panel and phone_panel.has_method("get_persistence_reply_button")) else null
			target_control = reply_btn if (reply_btn and reply_btn.visible) else ev_file_icon
			
	if not hint.is_empty() and phone_panel and phone_panel.has_method("send_march_hint"):
		phone_panel.send_march_hint(hint)
		if is_instance_valid(_phone_taskbar_btn):
			_phone_taskbar_btn.text = "แชทพี่มาร์ช (ชี้เป้า!)"
			
	if target_control:
		_emphasize_target_control(target_control)

func _emphasize_target_control(target_node: Control) -> void:
	if not target_node:
		return
	_clear_target_emphasis()
	_emphasized_node = target_node
	_active_emphasis_tween = create_tween().set_loops()
	_active_emphasis_tween.tween_property(target_node, "modulate", Color(1.8, 1.8, 0.4, 1.0), 0.5)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_active_emphasis_tween.tween_property(target_node, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.5)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _clear_target_emphasis() -> void:
	if _active_emphasis_tween and _active_emphasis_tween.is_valid():
		_active_emphasis_tween.kill()
	_active_emphasis_tween = null
	if _emphasized_node and is_instance_valid(_emphasized_node):
		_emphasized_node.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_emphasized_node = null

func _on_phone_evidence_requested(task_id: String) -> void:
	_reset_idle_timer()
	# Strictly enforce sequential progression so players cannot skip ahead to later tasks
	var step: int = _get_current_step()
	match task_id:
		"t08_hash":
			if step == 1: _on_hash_pressed()
		"t06_event_log":
			if step == 2: _on_event_log_pressed()
		"t07_drive_log":
			if step == 3: _on_drive_history_pressed()
		"t09_macro":
			if step == 4: _on_macro_pressed()
		"t10_decoder":
			if step == 5: _on_decoder_pressed()
		"t12_persistence":
			if step == 6: _on_persistence_pressed()

func _hide_unnecessary_personal_apps() -> void:
	if not notebook_screen:
		return
	# Hide Discord, GGdisk, MSword on Desktop
	var discord_icon := notebook_screen.find_child("Discord", true, false) as Button
	if discord_icon:
		discord_icon.hide()
	var ggdisk_icon := notebook_screen.find_child("GGdisk", true, false) as Button
	if ggdisk_icon:
		ggdisk_icon.hide()
	var msword_icon := notebook_screen.find_child("MSword", true, false) as Button
	if msword_icon:
		msword_icon.hide()

	# Hide Discord, GGdisk, MSword in Start Menu
	var menu_discord := notebook_screen.find_child("MenuDiscord", true, false) as Button
	if menu_discord:
		menu_discord.hide()
	var menu_ggdisk := notebook_screen.find_child("MenuGGDisk", true, false) as Button
	if menu_ggdisk:
		menu_ggdisk.hide()
	var menu_word := notebook_screen.find_child("MenuWord", true, false) as Button
	if menu_word:
		menu_word.hide()

func _setup_taskbar_phone_button() -> void:
	# Phone panel is May's separate mobile phone overlay opened via [C] / [T] — do not show on offline notebook taskbar.
	pass

func _refresh_phone_taskbar_style() -> void:
	if not is_instance_valid(_phone_taskbar_btn) or not phone_panel:
		return
	var is_open: bool = phone_panel.visible
	var sb := StyleBoxFlat.new()
	sb.content_margin_left = 6.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	sb.bg_color = Color(0.18, 0.42, 0.74, 0.96) if is_open else Color(0.76, 0.79, 0.84, 0.95)
	_phone_taskbar_btn.add_theme_stylebox_override("normal", sb)
	_phone_taskbar_btn.add_theme_stylebox_override("hover", sb)
	_phone_taskbar_btn.add_theme_stylebox_override("pressed", sb)
	_phone_taskbar_btn.add_theme_color_override("font_color", Color(1, 1, 1, 1) if is_open else Color(0.12, 0.16, 0.22, 1))

func _setup_toolbar_buttons() -> void:
	if hash_btn and not hash_btn.pressed.is_connected(_on_hash_pressed):
		hash_btn.pressed.connect(_on_hash_pressed)
	if event_log_btn and not event_log_btn.pressed.is_connected(_on_event_log_pressed):
		event_log_btn.pressed.connect(_on_event_log_pressed)
	if drive_history_btn and not drive_history_btn.pressed.is_connected(_on_drive_history_pressed):
		drive_history_btn.pressed.connect(_on_drive_history_pressed)
	if macro_btn and not macro_btn.pressed.is_connected(_on_macro_pressed):
		macro_btn.pressed.connect(_on_macro_pressed)
	if decoder_btn and not decoder_btn.pressed.is_connected(_on_decoder_pressed):
		decoder_btn.pressed.connect(_on_decoder_pressed)
	if persistence_btn and not persistence_btn.pressed.is_connected(_on_persistence_pressed):
		persistence_btn.pressed.connect(_on_persistence_pressed)

	if cmd_btn and not cmd_btn.pressed.is_connected(_on_cmd_pressed):
		cmd_btn.pressed.connect(_on_cmd_pressed)
	if inspector_btn and not inspector_btn.pressed.is_connected(_on_inspector_pressed):
		inspector_btn.pressed.connect(_on_inspector_pressed)
	if phone_btn and not phone_btn.pressed.is_connected(func() -> void: _toggle_phone("")):
		phone_btn.pressed.connect(func() -> void: _toggle_phone(""))
	if close_puzzle_btn and not close_puzzle_btn.pressed.is_connected(_hide_puzzles):
		close_puzzle_btn.pressed.connect(_hide_puzzles)

func _refresh_tool_availability() -> void:
	if hash_btn:
		hash_btn.text = "✓ 1.Hash(T08)" if _hash_verified else "1.Hash(T08)"
		_apply_toolbar_btn_style(hash_btn, _hash_verified)
	if event_log_btn:
		event_log_btn.text = "✓ 2.EventLog(T06)" if _event_log_verified else "2.EventLog(T06)"
		_apply_toolbar_btn_style(event_log_btn, _event_log_verified)
	if drive_history_btn:
		drive_history_btn.text = "✓ 3.DriveLog(T07)" if _drive_history_verified else "3.DriveLog(T07)"
		_apply_toolbar_btn_style(drive_history_btn, _drive_history_verified)
	if macro_btn:
		macro_btn.text = "✓ 4.Macro(T09)" if _macro_inspected else "4.Macro(T09)"
		_apply_toolbar_btn_style(macro_btn, _macro_inspected)
	if decoder_btn:
		decoder_btn.text = "✓ 5.Decode(T10-11)" if _decoding_complete else "5.Decode(T10-11)"
		_apply_toolbar_btn_style(decoder_btn, _decoding_complete)
	if persistence_btn:
		persistence_btn.text = "✓ 6.StopTask(T12)" if _persistence_stopped else "6.StopTask(T12)"
		_apply_toolbar_btn_style(persistence_btn, _persistence_stopped)

	var done_count: int = _get_completed_steps_count()
	if status_label:
		if done_count == 6:
			status_label.text = "[6/6] สืบสวนหลักฐานครบทุกขั้นตอนแล้ว! นำโน้ตทั้ง 3 แผ่นกลับไปแปะที่บอร์ดห้องนอน"
			status_label.add_theme_color_override("font_color", Color(0.4, 1.0, 0.6, 1.0))
		else:
			status_label.text = "สืบสวนหลักฐาน (%d/6): เปิด EV-01 หรือ CMD / Inspector / Decoder ได้อย่างอิสระ [กด P ถามพี่มาร์ช]" % done_count
			status_label.add_theme_color_override("font_color", Color(0.85, 0.95, 1.0, 1.0))

func _get_completed_steps_count() -> int:
	var count: int = 0
	for v: bool in [_hash_verified, _event_log_verified, _drive_history_verified, _macro_inspected, _decoding_complete, _persistence_stopped]:
		if v: count += 1
	return count

func _get_current_step() -> int:
	if not _hash_verified: return 1
	if not _event_log_verified: return 2
	if not _drive_history_verified: return 3
	if not _macro_inspected: return 4
	if not _decoding_complete: return 5
	if not _persistence_stopped: return 6
	return 7

func _apply_toolbar_btn_style(btn: Button, is_done: bool) -> void:
	var sb := StyleBoxFlat.new()
	sb.corner_radius_top_left = 0
	sb.corner_radius_top_right = 0
	sb.corner_radius_bottom_right = 0
	sb.corner_radius_bottom_left = 0
	sb.content_margin_left = 4.0
	sb.content_margin_right = 4.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	sb.border_width_left = 0
	sb.border_width_top = 0
	sb.border_width_right = 0
	sb.border_width_bottom = 0

	if is_done:
		sb.bg_color = Color(0.08, 0.28, 0.16, 0.95)
		sb.border_color = Color(0.3, 0.9, 0.5, 0.9)
		btn.add_theme_color_override("font_color", Color(0.7, 1.0, 0.8, 1.0))
	else:
		sb.bg_color = Color(0.1, 0.15, 0.24, 0.9)
		sb.border_color = Color(0.3, 0.55, 0.8, 0.8)
		btn.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0, 1.0))

	btn.add_theme_stylebox_override("normal", sb)

func _setup_isolated_notebook_state() -> void:
	if not notebook_screen:
		return
	var nb_task_obj: Control = notebook_screen.get_node_or_null("TaskObjective") as Control
	if nb_task_obj:
		nb_task_obj.hide()
	var window_container: Control = notebook_screen.get_node_or_null("WindowContainer") as Control
	if window_container:
		window_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
		window_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		window_container.offset_bottom = -30.0
	var wifi_tray_btn: Button = notebook_screen.find_child("WifiTrayButton", true, false) as Button
	if wifi_tray_btn:
		wifi_tray_btn.icon = preload("res://assets/Icon32x32/world_disable.png")
		wifi_tray_btn.text = "No Net"
	var wifi_status_lbl: Label = notebook_screen.find_child("WifiStatusLabel", true, false) as Label
	if wifi_status_lbl:
		wifi_status_lbl.text = "สถานะ: ตัดการเชื่อมต่อแล้ว (Disconnected)"
		wifi_status_lbl.add_theme_color_override("font_color", Color(0.95, 0.35, 0.35, 1.0))
	var ssid_lbl: Label = notebook_screen.find_child("SSIDLabel", true, false) as Label
	if ssid_lbl:
		ssid_lbl.text = "เครือข่าย: ไม่ได้เชื่อมต่อ (Disconnected)"
	var wifi_toggle_btn: Button = notebook_screen.find_child("WifiToggleBtn", true, false) as Button
	if wifi_toggle_btn:
		wifi_toggle_btn.text = "ล็อกออฟไลน์แล้ว (ห้ามเปิด Wi-Fi)"
		wifi_toggle_btn.disabled = true
		wifi_toggle_btn.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN
	var wifi_sync_lbl: Label = notebook_screen.find_child("WifiCloudSyncLabel", true, false) as Label
	if wifi_sync_lbl:
		wifi_sync_lbl.text = "CloudSync: ปิดการทำงาน (Offline)"

func _unhandled_input(event: InputEvent) -> void:
	var focused: Control = get_viewport().gui_get_focus_owner()
	var is_typing: bool = focused and (focused is LineEdit or focused is TextEdit)
	if is_typing:
		return

	if event.is_action_pressed("Exit") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Q):
		if phone_panel and phone_panel.visible:
			phone_panel.close_phone()
			get_viewport().set_input_as_handled()
			return
		_hide_puzzles()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("Chat") or (event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_P or event.keycode == KEY_C)):
		_toggle_phone("chat")
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("Task") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_T):
		_toggle_phone("task")
		get_viewport().set_input_as_handled()
		return

func _toggle_phone(target_mode: String = "") -> void:
	if not phone_panel:
		return
	if target_mode.is_empty():
		if phone_panel.visible:
			phone_panel.close_phone()
		else:
			phone_panel.open_phone("chat")
	else:
		phone_panel.toggle_phone(target_mode)
	if phone_panel.visible:
		phone_panel.z_as_relative = false
		phone_panel.z_index = 310
		if is_instance_valid(_phone_taskbar_btn):
			_phone_taskbar_btn.text = "แชท / ภารกิจ"
	_refresh_phone_taskbar_style()

func _launch_puzzle(puzzle: BasePuzzleUI) -> void:
	_reset_idle_timer()
	_hide_puzzles()
	puzzle.show()
	puzzle.start_puzzle()
	puzzle.move_to_front()

func _on_hash_pressed() -> void:
	_launch_puzzle(hash_puzzle)

func _on_event_log_pressed() -> void:
	_launch_puzzle(event_log_puzzle)

func _on_drive_history_pressed() -> void:
	_launch_puzzle(drive_history_puzzle)

func _on_macro_pressed() -> void:
	_launch_puzzle(macro_puzzle)

func _on_decoder_pressed() -> void:
	_launch_puzzle(decoder_puzzle)

func _on_persistence_pressed() -> void:
	_launch_puzzle(persistence_puzzle)

func _launch_current_step_puzzle() -> void:
	var step: int = _get_current_step()
	match step:
		1: _on_hash_pressed()
		2: _on_event_log_pressed()
		3: _on_drive_history_pressed()
		4: _on_macro_pressed()
		5: _on_decoder_pressed()
		6: _on_persistence_pressed()
		_:
			if completion_panel:
				completion_panel.show()
				completion_panel.move_to_front()

func _on_hash_verified() -> void:
	_hash_verified = true
	_hide_puzzles()
	_reset_idle_timer()
	if phone_panel and phone_panel.has_method("on_hash_verified"):
		phone_panel.on_hash_verified()
	_update_checklist_progress()
	_notify_phone_message()
	_refresh_tool_availability()
	_refresh_phone_ui()
	_check_knowledge_notes_and_completion()
	# If player already decoded Helper or FILE_WIPE earlier before finishing Step 4, apply now!
	if _early_helper_decoded or _early_mode_decoded:
		call_deferred("_flush_early_decoded_findings")

func _on_event_log_verified() -> void:
	_event_log_verified = true
	_hide_puzzles()
	_reset_idle_timer()
	if phone_panel and phone_panel.has_method("on_event_log_verified"):
		phone_panel.on_event_log_verified()
	_update_checklist_progress()
	_notify_phone_message()
	_refresh_tool_availability()
	_refresh_phone_ui()
	_check_knowledge_notes_and_completion()
	# If player already decoded Helper or FILE_WIPE earlier before finishing Step 4, apply now!
	if _early_helper_decoded or _early_mode_decoded:
		call_deferred("_flush_early_decoded_findings")

func _on_drive_history_verified() -> void:
	_drive_history_verified = true
	_hide_puzzles()
	_reset_idle_timer()
	if phone_panel and phone_panel.has_method("on_drive_history_verified"):
		phone_panel.on_drive_history_verified()
	_update_checklist_progress()
	_notify_phone_message()
	_refresh_tool_availability()
	_refresh_phone_ui()
	_check_knowledge_notes_and_completion()
	# If player already decoded Helper or FILE_WIPE earlier before finishing Step 4, apply now!
	if _early_helper_decoded or _early_mode_decoded:
		call_deferred("_flush_early_decoded_findings")

func _on_macro_inspected() -> void:
	_macro_inspected = true
	_hide_puzzles()
	_reset_idle_timer()
	if phone_panel and phone_panel.has_method("on_macro_inspected"):
		phone_panel.on_macro_inspected()
	_update_checklist_progress()
	_notify_phone_message()
	_refresh_tool_availability()
	_refresh_phone_ui()
	_check_knowledge_notes_and_completion()
	# If player already decoded Helper or FILE_WIPE earlier before finishing Step 4, apply now!
	if _early_helper_decoded or _early_mode_decoded:
		call_deferred("_flush_early_decoded_findings")

func _on_decoding_complete() -> void:
	_decoding_complete = true
	_hide_puzzles()
	_reset_idle_timer()
	if phone_panel and phone_panel.has_method("on_decoding_complete"):
		phone_panel.on_decoding_complete()
	_update_checklist_progress()
	_notify_phone_message()
	_refresh_tool_availability()
	_refresh_phone_ui()
	_check_knowledge_notes_and_completion()
	# If player already decoded Helper or FILE_WIPE earlier before finishing Step 4, apply now!
	if _early_helper_decoded or _early_mode_decoded:
		call_deferred("_flush_early_decoded_findings")

func _on_persistence_stopped() -> void:
	_persistence_stopped = true
	_hide_puzzles()
	_reset_idle_timer()
	if phone_panel and phone_panel.has_method("on_persistence_stopped"):
		phone_panel.on_persistence_stopped()
	_update_checklist_progress()
	_notify_phone_message()
	_refresh_tool_availability()
	_refresh_phone_ui()
	_check_knowledge_notes_and_completion()
	# If player already decoded Helper or FILE_WIPE earlier before finishing Step 4, apply now!
	if _early_helper_decoded or _early_mode_decoded:
		call_deferred("_flush_early_decoded_findings")

func _notify_phone_message() -> void:
	if is_instance_valid(_phone_taskbar_btn):
		_phone_taskbar_btn.text = "แชทพี่มาร์ช (!)"

func _check_knowledge_notes_and_completion() -> void:
	_save_investigation_state()
	var inv = get_node_or_null("/root/InventoryManager")
	# Paced 1-by-1 Notes:
	# - Note #2 (note_isolation_logs) is already awarded at the end of Scene 5!
	# - Note #3 (note_malware_payload) is awarded mid-Scene 6 after completing Macro + Decode (or Logs + Macro)
	if _macro_inspected and _decoding_complete:
		if inv and inv.has_method("award_knowledge_note") and not inv.has_knowledge_note("note_malware_payload"):
			inv.award_knowledge_note("note_malware_payload", self)

	# - Note #4 (note_persistence_stop) is awarded when Persistence Stop completes
	if _persistence_stopped:
		if inv and inv.has_method("award_knowledge_note") and not inv.has_knowledge_note("note_persistence_stop"):
			inv.award_knowledge_note("note_persistence_stop", self)

	# เมื่อทำครบทั้ง 6 ภารกิจ
	if _hash_verified and _event_log_verified and _drive_history_verified and _macro_inspected and _decoding_complete and _persistence_stopped:
		if recovery_button:
			recovery_button.text = "ลุกจากเต่าดำกลับห้องนอน (ไปกู้คืนข้อมูลที่เครื่อง PC ของเมย์)"
		if completion_panel:
			completion_panel.show()
			completion_panel.move_to_front()

func _on_recovery_pressed() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv:
		inv.investigation_phase = 2
	var result: Error = get_tree().change_scene_to_file(SCENE_04_BEDROOM_PATH)
	if result != OK:
		push_error("Unable to load Scene 4 bedroom: %s" % result)

func _hide_puzzles() -> void:
	if hash_puzzle: hash_puzzle.hide()
	if event_log_puzzle: event_log_puzzle.hide()
	if drive_history_puzzle: drive_history_puzzle.hide()
	if macro_puzzle: macro_puzzle.hide()
	if decoder_puzzle: decoder_puzzle.hide()
	if persistence_puzzle: persistence_puzzle.hide()
	if notebook_screen:
		var start_popup := notebook_screen.find_child("StartMenuPopup", true, false) as Control
		if start_popup: start_popup.hide()
		var wifi_popup := notebook_screen.find_child("WifiPopup", true, false) as Control
		if wifi_popup: wifi_popup.hide()

func _get_taskbar_tabs() -> HBoxContainer:
	if not notebook_screen:
		return null
	return notebook_screen.find_child("TaskbarTabsContainer", true, false) as HBoxContainer

func _open_taodam_window(app_node: Control, title: String, icon_tex: Texture2D = null, force_open: bool = false) -> bool:
	if not app_node:
		return false
	if not app_node.has_meta("win_positioned"):
		_center_app_window(app_node)
		app_node.set_meta("win_positioned", true)
	var tabs := _get_taskbar_tabs()
	if has_node("/root/GlobalSettings"):
		if force_open:
			app_node.show()
			GlobalSettings.register_taskbar_tab(tabs, app_node, title, icon_tex)
			GlobalSettings.os_focus_window(app_node)
			return true
		return GlobalSettings.os_toggle_window(app_node, tabs, title, icon_tex)
	app_node.show()
	app_node.move_to_front()
	return true

func _on_cmd_pressed() -> void:
	_reset_idle_timer()
	if not terminal_app:
		return
	var opened: bool = _open_taodam_window(terminal_app, "CMD", preload("res://assets/Icon32x32/script_text.png"))
	if opened and terminal_app.has_method("open_terminal"):
		terminal_app.open_terminal()

func _on_terminal_hash_verified(file_name: String, hash_val: String) -> void:
	_reset_idle_timer()
	if _hash_verified:
		return
	var clean_hash: String = hash_val.strip_edges().to_lower()
	if clean_hash == "7d4a2b6e1f0c3a8e9d5b7a1c4e2f6a8b":
		# Direct Action Trigger for T08: no fill-in modal popup needed!
		if hash_puzzle and not hash_puzzle.is_resolved:
			hash_puzzle.start_puzzle()
			hash_puzzle.submit_puzzle(clean_hash)
		else:
			_on_hash_verified()

func _on_inspector_file_inspected(_file_key: String) -> void:
	_reset_idle_timer()

func _on_inspector_line_flagged(file_key: String, line_index: int, line_text: String) -> void:
	_reset_idle_timer()
	if not inspector_app:
		return
	var step: int = _get_current_step()
	match file_key:
		"event_log":
			if _event_log_verified:
				inspector_app.call("show_forensic_status", "บันทึกเวลาเกิดเหตุ (19:02:10) ส่งให้พี่มาร์ชแล้ว", true)
				return
			if step < 2:
				inspector_app.call("show_forensic_status", "กรุณาตรวจค่า MD5 Hash ใน CMD ให้เรียบร้อยก่อน", false)
				return
			if "19:02:10" in line_text or "WINWORD.EXE" in line_text:
				inspector_app.call("mark_line_flagged", file_key, line_index)
				inspector_app.call("show_forensic_status", "ปักหมุดเวลาเกิดเหตุ (19:02:10) สำเร็จ! ส่งรายงานลงแชทแล้ว", true)
				if event_log_puzzle and not event_log_puzzle.is_resolved:
					event_log_puzzle.start_puzzle()
					event_log_puzzle.submit_selection(&"19:02:10", {"selected_timestamp": "19:02:10"})
				else:
					_on_event_log_verified()
			else:
				inspector_app.call("show_forensic_status", "บรรทัดนี้ยังไม่ใช่จุดเริ่มต้นที่เปิดไฟล์ Word ลองสังเกตเวลาเริ่มรัน WINWORD.EXE", false)
		"drive_log":
			if _drive_history_verified:
				inspector_app.call("show_forensic_status", "บันทึกโดเมนปลอม (@universcity.example) ส่งให้พี่มาร์ชแล้ว", true)
				return
			if step < 3:
				inspector_app.call("show_forensic_status", "กรุณาปักหมุดเวลาเกิดเหตุใน Windows_Event_Log.txt ให้เสร็จก่อน", false)
				return
			if "universcity.example" in line_text or "mesasohot" in line_text:
				inspector_app.call("mark_line_flagged", file_key, line_index)
				inspector_app.call("show_forensic_status", "ปักหมุดโดเมนปลอม Typosquatting สำเร็จ! ส่งรายงานลงแชทแล้ว", true)
				if drive_history_puzzle and not drive_history_puzzle.is_resolved:
					drive_history_puzzle.start_puzzle()
					drive_history_puzzle.submit_selection(&"report_final", {
						"selected_email": "mesasohot.sukj@universcity.example",
						"domain_checked": "universcity.example",
						"file_name": "report_final"
					})
				else:
					_on_drive_history_verified()
			else:
				inspector_app.call("show_forensic_status", "บรรทัดนี้เป็นโดเมนปกติหรือการซิงค์ ลองสังเกตตัวสะกดอีเมลผู้ส่งดีๆ", false)
		"report_docx":
			if _macro_inspected:
				inspector_app.call("show_forensic_status", "บันทึกโครงสร้าง Macro (word/vbaProject.bin) ส่งให้พี่มาร์ชแล้ว", true)
				return
			if step < 4:
				inspector_app.call("show_forensic_status", "กรุณาปักหมุดโดเมนปลอมใน Drive_Activity.log ให้เสร็จก่อน", false)
				return
			if "vbaProject.bin" in line_text:
				inspector_app.call("mark_line_flagged", file_key, line_index)
				inspector_app.call("show_forensic_status", "ปักหมุด word/vbaProject.bin สำเร็จ! ส่งรายงานลงแชทแล้ว", true)
				if macro_puzzle and not macro_puzzle.is_resolved:
					macro_puzzle.start_puzzle()
					macro_puzzle.submit_selection(&"vba_project", {
						"inspected_component": "word/vbaProject.bin",
						"component_id": "vba_project",
						"file_name": "Report_Final.docx"
					})
				else:
					_on_macro_inspected()
			else:
				inspector_app.call("show_forensic_status", "ไฟล์ส่วนนี้เป็นโครงสร้างเอกสารปกติ ลองหาไฟล์ไบนารีที่ฝังสคริปต์มาโคร", false)

func _on_decoder_app_executed(_mode_name: String, _input_text: String, output_text: String) -> void:
	_reset_idle_timer()
	if _decoding_complete:
		return
	var out_clean: String = output_text.strip_edges().replace("\"", "").replace("'", "").to_lower()
	var is_helper: bool = (out_clean == "office_update_helper" or "office_update_helper" in out_clean)
	var is_mode: bool = (out_clean == "file_wipe" or "file_wipe" in out_clean)
	if not is_helper and not is_mode:
		return

	if _get_current_step() < 5:
		if is_helper:
			_early_helper_decoded = true
			if decoder_app and decoder_app.has_method("show_forensic_status"):
				decoder_app.call("show_forensic_status", "พบ Office_Update_Helper แล้ว! ปักหมุดหลักฐานก่อนหน้าใน Inspector ให้ครบแล้วระบบจะส่งแชทให้อัตโนมัติ", false)
		if is_mode:
			_early_mode_decoded = true
			if decoder_app and decoder_app.has_method("show_forensic_status"):
				decoder_app.call("show_forensic_status", "พบโหมด FILE_WIPE แล้ว! ปักหมุดหลักฐานก่อนหน้าใน Inspector ให้ครบแล้วระบบจะส่งแชทให้อัตโนมัติ", false)
		return

	_process_decoded_finding(is_helper, is_mode)

func _flush_early_decoded_findings() -> void:
	if _decoding_complete or _get_current_step() < 5:
		return
	var h: bool = _early_helper_decoded
	var m: bool = _early_mode_decoded
	_early_helper_decoded = false
	_early_mode_decoded = false
	if h or m:
		_process_decoded_finding(h, m)

func _process_decoded_finding(is_helper: bool, is_mode: bool) -> void:
	if is_helper:
		if _helper_decoded:
			if not _mode_decoded and decoder_app and decoder_app.has_method("show_forensic_status"):
				decoder_app.call("show_forensic_status", "ส่งชื่อ Office_Update_Helper แล้ว — เหลือถอด rawMode (Hex -> Base64) หาโหมดการทำงาน", true)
		else:
			_helper_decoded = true
			if decoder_puzzle and decoder_puzzle.decode_stage == 0:
				decoder_puzzle.start_puzzle()
				decoder_puzzle.submit_puzzle("Office_Update_Helper")
			_save_investigation_state()
			if _mode_decoded or is_mode:
				_mode_decoded = true
				_save_investigation_state()
				if decoder_app and decoder_app.has_method("show_forensic_status"):
					decoder_app.call("show_forensic_status", "✓ ถอดรหัสครบทั้ง Office_Update_Helper และ FILE_WIPE แล้ว! ส่งรายงานลงแชทพี่มาร์ชแล้ว", true)
				if phone_panel and phone_panel.has_method("open_phone"):
					phone_panel.open_phone("chat")
				_finish_direct_decoding()
				return
			if decoder_app and decoder_app.has_method("show_forensic_status"):
				decoder_app.call("show_forensic_status", "✓ พบ Office_Update_Helper! ส่งแชทแจ้งพี่มาร์ชแล้ว (เหลือถอด rawMode ด้วย Hex -> Base64)", true)
			if phone_panel:
				if phone_panel.has_method("open_phone"):
					phone_panel.open_phone("chat")
				if phone_panel.has_method("on_helper_name_decoded"):
					phone_panel.call("on_helper_name_decoded")
				_notify_phone_message()

	if is_mode:
		if _mode_decoded:
			if not _helper_decoded and decoder_app and decoder_app.has_method("show_forensic_status"):
				decoder_app.call("show_forensic_status", "ส่งโหมด FILE_WIPE แล้ว — เหลือถอด Base64 ของ rawTarget เพื่อหาชื่อตัวแฝง", true)
		else:
			_mode_decoded = true
			_save_investigation_state()
			if _helper_decoded:
				if decoder_app and decoder_app.has_method("show_forensic_status"):
					decoder_app.call("show_forensic_status", "✓ ถอดรหัสครบทั้ง Office_Update_Helper และ FILE_WIPE แล้ว! ส่งรายงานลงแชทพี่มาร์ชแล้ว", true)
				if phone_panel and phone_panel.has_method("open_phone"):
					phone_panel.open_phone("chat")
				_finish_direct_decoding()
			else:
				if decoder_app and decoder_app.has_method("show_forensic_status"):
					decoder_app.call("show_forensic_status", "✓ พบโหมด FILE_WIPE! ส่งแชทแจ้งพี่มาร์ชแล้ว (เหลือถอด rawTarget ด้วย Base64)", true)
				if phone_panel:
					if phone_panel.has_method("open_phone"):
						phone_panel.open_phone("chat")
					if phone_panel.has_method("on_mode_only_decoded"):
						phone_panel.call("on_mode_only_decoded")
					_notify_phone_message()

func _finish_direct_decoding() -> void:
	if _decoding_complete:
		return
	if decoder_puzzle and not decoder_puzzle.is_resolved:
		if decoder_puzzle.decode_stage == 0:
			decoder_puzzle.start_puzzle()
			decoder_puzzle.submit_puzzle("Office_Update_Helper")
		decoder_puzzle.submit_puzzle("FILE_WIPE")
	if not _decoding_complete:
		_on_decoding_complete()

func _on_inspector_pressed() -> void:
	_reset_idle_timer()
	if not inspector_app:
		return
	_open_taodam_window(inspector_app, "Inspector", preload("res://assets/Icon32x32/eye.png"))

func _on_decoder_app_icon_pressed() -> void:
	_reset_idle_timer()
	if not decoder_app:
		return
	_open_taodam_window(decoder_app, "Decoder", preload("res://assets/Icon32x32/tools.png"))

func _on_ev_file_icon_pressed() -> void:
	_reset_idle_timer()
	if not ev_folder_app:
		return
	_open_taodam_window(ev_folder_app, "EV-01 (E:)", preload("res://assets/Icon32x32/folder_search.png"))

func _on_ev_file_inspect_requested(file_id: String) -> void:
	if inspector_app:
		_open_taodam_window(inspector_app, "Inspector", preload("res://assets/Icon32x32/eye.png"), true)
		if inspector_app.has_method("select_file"):
			inspector_app.select_file(file_id)

func _on_puzzle_shortcut_requested(task_key: String) -> void:
	match task_key:
		"T08": _on_hash_pressed()
		"T06": _on_event_log_pressed()
		"T07": _on_drive_history_pressed()
		"T09": _on_macro_pressed()
		"T10", "T11": _on_decoder_pressed()
		"T12": _on_persistence_pressed()

func _center_app_window(app_node: Control) -> void:
	if not app_node:
		return
	# Distinct natural Windows-like size & fit-content minimum size per application
	# Sized cleanly between left Desktop Icons (x=8..74) and right Checklist/Phone (x=616..952)
	var target_size := Vector2(526, 350)
	var min_size := Vector2(460, 270)
	var target_pos := Vector2(84, 20)
	match app_node.name:
		"InspectorApp":
			target_size = Vector2(530, 385)
			min_size = Vector2(470, 295)
			target_pos = Vector2(82, 16)
		"DecoderApp":
			target_size = Vector2(526, 365)
			min_size = Vector2(460, 285)
			target_pos = Vector2(84, 32)
		"EvFolder":
			target_size = Vector2(526, 350)
			min_size = Vector2(475, 275)
			target_pos = Vector2(84, 20)
		"Terminal":
			target_size = Vector2(526, 308)
			min_size = Vector2(430, 230)
			target_pos = Vector2(86, 52)

	var vp_size: Vector2 = get_viewport_rect().size
	if vp_size.x < 400.0 or vp_size.y < 240.0:
		vp_size = Vector2(960, 540)
	target_size.x = minf(target_size.x, vp_size.x - 104.0)
	target_size.y = minf(target_size.y, vp_size.y - 46.0)
	target_pos.x = clampf(target_pos.x, 80.0, maxf(80.0, vp_size.x - target_size.x - 12.0))
	target_pos.y = clampf(target_pos.y, 12.0, maxf(12.0, vp_size.y - 30.0 - target_size.y - 8.0))

	app_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	app_node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box = app_node.get_node_or_null("ColorRect") as Control
	if not box:
		box = app_node.get_node_or_null("WindowPanel") as Control
	if box:
		box.mouse_filter = Control.MOUSE_FILTER_STOP
		box.grow_horizontal = Control.GROW_DIRECTION_END
		box.grow_vertical = Control.GROW_DIRECTION_END
		box.anchor_left = 0.0
		box.anchor_top = 0.0
		box.anchor_right = 0.0
		box.anchor_bottom = 0.0
		box.offset_left = target_pos.x
		box.offset_top = target_pos.y
		box.offset_right = target_pos.x + target_size.x
		box.offset_bottom = target_pos.y + target_size.y
		box.custom_minimum_size = min_size

func _wire_taodam_window_lifecycle(app_node: Control) -> void:
	if not app_node:
		return
	var tabs := _get_taskbar_tabs()
	if app_node.has_signal("minimized"):
		app_node.connect("minimized", func() -> void:
			if has_node("/root/GlobalSettings"):
				GlobalSettings.os_hide_window(app_node)
		)
	if app_node.has_signal("closed"):
		app_node.connect("closed", func() -> void:
			if tabs and has_node("/root/GlobalSettings"):
				GlobalSettings.remove_taskbar_tab(tabs, app_node)
		)

func _connect_app_icons() -> void:
	if not notebook_screen:
		return
	inspector_app = notebook_screen.find_child("InspectorApp", true, false) as Control
	decoder_app = notebook_screen.find_child("DecoderApp", true, false) as Control
	ev_folder_app = notebook_screen.find_child("EvFolder", true, false) as Control

	if inspector_app:
		_center_app_window(inspector_app)
		inspector_app.set_meta("win_positioned", true)
		_wire_taodam_window_lifecycle(inspector_app)
		if inspector_app.has_signal("file_inspected") and not inspector_app.is_connected("file_inspected", _on_inspector_file_inspected):
			inspector_app.connect("file_inspected", _on_inspector_file_inspected)
		if inspector_app.has_signal("evidence_line_flagged") and not inspector_app.is_connected("evidence_line_flagged", _on_inspector_line_flagged):
			inspector_app.connect("evidence_line_flagged", _on_inspector_line_flagged)
		inspector_app.hide()

	if decoder_app:
		_center_app_window(decoder_app)
		decoder_app.set_meta("win_positioned", true)
		_wire_taodam_window_lifecycle(decoder_app)
		if decoder_app.has_signal("mode_executed") and not decoder_app.is_connected("mode_executed", _on_decoder_app_executed):
			decoder_app.connect("mode_executed", _on_decoder_app_executed)
		decoder_app.hide()

	if ev_folder_app:
		_center_app_window(ev_folder_app)
		ev_folder_app.set_meta("win_positioned", true)
		_wire_taodam_window_lifecycle(ev_folder_app)
		ev_folder_app.hide()
		if ev_folder_app.has_signal("file_inspect_requested") and not ev_folder_app.file_inspect_requested.is_connected(_on_ev_file_inspect_requested):
			ev_folder_app.file_inspect_requested.connect(_on_ev_file_inspect_requested)

	var window_container: Control = notebook_screen.get_node_or_null("WindowContainer") as Control
	if window_container:
		window_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
		window_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		window_container.offset_bottom = -30.0
	var app_host: Node = window_container if window_container else get_node_or_null("CanvasLayer")

	# Unified Windows Dark Theme Settings App (in same WindowContainer so click hit-test == visual top!)
	if app_host and not settings_app:
		settings_app = SettingsAppClass.new() as Control
		app_host.add_child(settings_app)
		settings_app.call("sync_wifi_state", false)
		settings_app.call("sync_accounts_verified", true)
		settings_app.call("sync_storage_verified", true)
		settings_app.call("set_locked_mode", true)
		_wire_taodam_window_lifecycle(settings_app)
		settings_app.hide()

	# Reparent TerminalApp into WindowContainer so ALL 5 apps share one parent (fixes Z-order click-through!)
	if terminal_app:
		if app_host and terminal_app.get_parent() != app_host:
			terminal_app.reparent(app_host, false)
		_center_app_window(terminal_app)
		terminal_app.set_meta("win_positioned", true)
		_wire_taodam_window_lifecycle(terminal_app)
		terminal_app.hide()
		if terminal_app.has_signal("hash_verified_via_cmd") and not terminal_app.hash_verified_via_cmd.is_connected(_on_terminal_hash_verified):
			terminal_app.hash_verified_via_cmd.connect(_on_terminal_hash_verified)

	if phone_panel and phone_panel.has_signal("closed"):
		phone_panel.connect("closed", func() -> void:
			_refresh_phone_taskbar_style()
		)

	inspector_icon = notebook_screen.find_child("InspectorIcon", true, false) as Button
	if inspector_icon and not inspector_icon.pressed.is_connected(_on_inspector_pressed):
		inspector_icon.pressed.connect(_on_inspector_pressed)

	decoder_icon = notebook_screen.find_child("DecoderIcon", true, false) as Button
	if decoder_icon and not decoder_icon.pressed.is_connected(_on_decoder_app_icon_pressed):
		decoder_icon.pressed.connect(_on_decoder_app_icon_pressed)

	ev_file_icon = notebook_screen.find_child("EvfileIcon", true, false) as Button
	if ev_file_icon:
		ev_file_icon.visible = true
		if not ev_file_icon.pressed.is_connected(_on_ev_file_icon_pressed):
			ev_file_icon.pressed.connect(_on_ev_file_icon_pressed)

	# Add Desktop CMD Icon button matching DesktopIconButton Theme Variation
	var icon_vbox = notebook_screen.get_node_or_null("MarginContainer/VBoxContainer")
	if icon_vbox and not icon_vbox.has_node("CmdDesktopIcon"):
		var cmd_icon := Button.new()
		cmd_icon.name = "CmdDesktopIcon"
		cmd_icon.theme_type_variation = &"DesktopIconButton"
		cmd_icon.text = "CMD"
		cmd_icon.icon = preload("res://assets/Icon32x32/script_text.png")
		cmd_icon.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cmd_icon.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		cmd_icon.custom_minimum_size = Vector2(64, 54)
		cmd_icon.expand_icon = true
		cmd_icon.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		cmd_icon.pressed.connect(_on_cmd_pressed)
		icon_vbox.add_child(cmd_icon)
		_cmd_desktop_icon = cmd_icon

	# Add Desktop Settings Icon (unified with Scene 5)
	if icon_vbox and not icon_vbox.has_node("SettingsDesktopIcon"):
		var set_icon := Button.new()
		set_icon.name = "SettingsDesktopIcon"
		set_icon.theme_type_variation = &"DesktopIconButton"
		set_icon.text = "ตั้งค่าระบบ"
		set_icon.icon = preload("res://assets/Icon32x32/settings_gear.png")
		set_icon.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		set_icon.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		set_icon.custom_minimum_size = Vector2(64, 54)
		set_icon.expand_icon = true
		set_icon.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		set_icon.pressed.connect(func() -> void:
			if settings_app:
				_open_taodam_window(settings_app, "ตั้งค่าระบบ", preload("res://assets/Icon32x32/settings_gear.png"))
		)
		icon_vbox.add_child(set_icon)

	# Phone / Chat is May's mobile phone overlay opened via [C] / [T] — no Phone app icon on offline TaoDam desktop.

	var start_btn := notebook_screen.find_child("StartButton", true, false) as Button
	var start_popup := notebook_screen.find_child("StartMenuPopup", true, false) as Control
	var wifi_tray_btn := notebook_screen.find_child("WifiTrayButton", true, false) as Button
	var wifi_popup := notebook_screen.find_child("WifiPopup", true, false) as Control
	var wifi_close_btn := notebook_screen.find_child("WifiCloseBtn", true, false) as Button
	if start_btn and start_popup:
		start_btn.pressed.connect(func() -> void:
			start_popup.visible = !start_popup.visible
			if wifi_popup:
				wifi_popup.hide()
		)
	if wifi_tray_btn and wifi_popup:
		wifi_tray_btn.pressed.connect(func() -> void:
			wifi_popup.visible = !wifi_popup.visible
			if start_popup:
				start_popup.hide()
		)
	if wifi_close_btn and wifi_popup:
		wifi_close_btn.pressed.connect(func() -> void:
			wifi_popup.hide()
		)

	var menu_files := notebook_screen.find_child("MenuFiles", true, false) as Button
	var menu_notepad := notebook_screen.find_child("MenuNotepad", true, false) as Button
	var menu_recycle := notebook_screen.find_child("MenuRecycleBin", true, false) as Button
	for btn: Button in [menu_files, menu_notepad, menu_recycle]:
		if btn and not btn.pressed.is_connected(_on_ev_file_icon_pressed):
			btn.pressed.connect(_on_ev_file_icon_pressed)

	var start_leave_btn := notebook_screen.find_child("StartMenuLeaveBtn", true, false) as Button
	if start_leave_btn:
		start_leave_btn.text = "ลุกจากเครื่องเต่าดำ (กลับห้องนอน)"
		start_leave_btn.pressed.connect(func() -> void:
			if start_popup:
				start_popup.hide()
			_leave_taodam_to_bedroom()
		)

func _setup_in_app_evidence_buttons() -> void:
	# Removed in-app blue/green shortcut buttons so players cannot skip investigation steps out of order.
	pass

func _style_sub_evidence_btn(btn: Button, _font: FontFile, callback: Callable) -> void:
	btn.custom_minimum_size = Vector2(0, 26)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_evidence_btn_style(btn)
	btn.pressed.connect(callback)

func _apply_evidence_btn_style(btn: Button) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.14, 0.32, 0.25, 0.95)
	sb.border_width_left = 0
	sb.border_width_top = 0
	sb.border_width_right = 0
	sb.border_width_bottom = 0
	sb.border_color = Color(0.35, 0.85, 0.6, 0.95)
	sb.corner_radius_top_left = 0
	sb.corner_radius_top_right = 0
	sb.corner_radius_bottom_right = 0
	sb.corner_radius_bottom_left = 0
	sb.content_margin_left = 5.0
	sb.content_margin_right = 5.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	btn.add_theme_stylebox_override("normal", sb)

	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(0.2, 0.45, 0.35, 1.0)
	btn.add_theme_stylebox_override("hover", sb_h)

func _refresh_phone_ui() -> void:
	if phone_panel and phone_panel.has_method("update_evidence_ui"):
		phone_panel.update_evidence_ui()

func _show_march_chat_line(march_msg: String) -> void:
	if phone_panel and phone_panel.has_method("send_march_hint"):
		phone_panel.send_march_hint(march_msg)

func _setup_layer_hierarchy() -> void:
	if notebook_screen:
		var taskbar := notebook_screen.find_child("Taskbar", true, false) as Control
		if taskbar:
			taskbar.z_as_relative = false
			taskbar.z_index = 300
		var start_popup := notebook_screen.find_child("StartMenuPopup", true, false) as Control
		if start_popup:
			start_popup.z_as_relative = false
			start_popup.z_index = 320
		var wifi_popup := notebook_screen.find_child("WifiPopup", true, false) as Control
		if wifi_popup:
			wifi_popup.z_as_relative = false
			wifi_popup.z_index = 320
	if checklist:
		checklist.z_as_relative = false
		checklist.z_index = 280
	if phone_panel:
		phone_panel.z_as_relative = false
		phone_panel.z_index = 310
	for pz in [hash_puzzle, event_log_puzzle, drive_history_puzzle, macro_puzzle, decoder_puzzle, persistence_puzzle, completion_panel]:
		if pz is Control:
			(pz as Control).z_as_relative = false
			(pz as Control).z_index = 350

func _setup_exit_anytime_button() -> void:
	if not notebook_screen:
		return
	var taskbar_hbox: HBoxContainer = notebook_screen.find_child("TaskbarHBox", true, false) as HBoxContainer
	if not taskbar_hbox:
		var tabs := _get_taskbar_tabs()
		if tabs and tabs.get_parent() is HBoxContainer:
			taskbar_hbox = tabs.get_parent() as HBoxContainer
	if not taskbar_hbox or taskbar_hbox.has_node("ExitTaoDamBtn"):
		return
	var exit_btn := Button.new()
	exit_btn.name = "ExitTaoDamBtn"
	exit_btn.text = "Exit"
	exit_btn.tooltip_text = "ออกจากหน้าจอเต่าดำกลับห้องนอนได้ทุกเมื่อ (บันทึกความคืบหน้าอัตโนมัติ)"
	exit_btn.custom_minimum_size = Vector2(58, 24)
	exit_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var thai_font: FontFile = load("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")
	if thai_font:
		exit_btn.add_theme_font_override("font", thai_font)
	exit_btn.add_theme_font_size_override("font_size", 11)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.55, 0.16, 0.18, 0.95)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(0.78, 0.18, 0.20, 1.0)
	var sb_p := sb.duplicate() as StyleBoxFlat
	sb_p.bg_color = Color(0.48, 0.10, 0.12, 1.0)
	exit_btn.add_theme_stylebox_override("normal", sb)
	exit_btn.add_theme_stylebox_override("hover", sb_h)
	exit_btn.add_theme_stylebox_override("pressed", sb_p)
	exit_btn.add_theme_stylebox_override("focus", sb_h)
	exit_btn.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	exit_btn.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
	exit_btn.add_theme_color_override("font_pressed_color", Color(1, 1, 1, 1))
	exit_btn.add_theme_color_override("font_focus_color", Color(1, 1, 1, 1))
	exit_btn.pressed.connect(_leave_taodam_to_bedroom)
	taskbar_hbox.add_child(exit_btn)
	var wifi_btn := taskbar_hbox.find_child("WifiTrayButton", true, false)
	if wifi_btn and wifi_btn.get_parent() == taskbar_hbox:
		taskbar_hbox.move_child(exit_btn, wifi_btn.get_index())

func _save_investigation_state() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if not inv or not ("playground_state" in inv) or not inv.playground_state:
		return
	inv.playground_state.save_taodam_scene06({
		"hash_verified": _hash_verified,
		"event_log_verified": _event_log_verified,
		"drive_history_verified": _drive_history_verified,
		"macro_inspected": _macro_inspected,
		"helper_decoded": _helper_decoded,
		"mode_decoded": _mode_decoded,
		"decoding_complete": _decoding_complete,
		"persistence_stopped": _persistence_stopped
	})

func _restore_investigation_state() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if not inv or not ("playground_state" in inv) or not inv.playground_state:
		return
	var s6: Dictionary = inv.playground_state.get_taodam_scene06()
	_hash_verified = bool(s6.get("hash_verified", false))
	_event_log_verified = bool(s6.get("event_log_verified", false))
	_drive_history_verified = bool(s6.get("drive_history_verified", false))
	_macro_inspected = bool(s6.get("macro_inspected", false))
	_helper_decoded = bool(s6.get("helper_decoded", false))
	_mode_decoded = bool(s6.get("mode_decoded", false))
	_decoding_complete = bool(s6.get("decoding_complete", false))
	_persistence_stopped = bool(s6.get("persistence_stopped", false))
	if phone_panel:
		if _hash_verified:
			phone_panel.set_task_completed(PhonePanelTaoDam.TASK_T08_ID, true)
			phone_panel.add_task(PhonePanelTaoDam.TASK_T06_ID, PhonePanelTaoDam.TASK_T06_TEXT, false)
		if _event_log_verified:
			phone_panel.set_task_completed(PhonePanelTaoDam.TASK_T06_ID, true)
			phone_panel.add_task(PhonePanelTaoDam.TASK_T07_ID, PhonePanelTaoDam.TASK_T07_TEXT, false)
		if _drive_history_verified:
			phone_panel.set_task_completed(PhonePanelTaoDam.TASK_T07_ID, true)
			phone_panel.add_task(PhonePanelTaoDam.TASK_T09_ID, PhonePanelTaoDam.TASK_T09_TEXT, false)
		if _macro_inspected:
			phone_panel.set_task_completed(PhonePanelTaoDam.TASK_T09_ID, true)
			phone_panel.add_task(PhonePanelTaoDam.TASK_T10_ID, PhonePanelTaoDam.TASK_T10_TEXT, false)
		if _decoding_complete:
			phone_panel.set_task_completed(PhonePanelTaoDam.TASK_T10_ID, true)
			phone_panel.add_task(PhonePanelTaoDam.TASK_T12_ID, PhonePanelTaoDam.TASK_T12_TEXT, false, true)
		if _persistence_stopped:
			phone_panel.set_task_completed(PhonePanelTaoDam.TASK_T12_ID, true)
		if phone_panel.has_method("set_persistence_reply_ready"):
			phone_panel.call("set_persistence_reply_ready", _decoding_complete and not _persistence_stopped)
		phone_panel.mark_task_unread(false)
	_update_checklist_progress()

func _leave_taodam_to_bedroom() -> void:
	_save_investigation_state()
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and _hash_verified and _event_log_verified and _drive_history_verified and _macro_inspected and _decoding_complete and _persistence_stopped:
		inv.investigation_phase = 2
	var result: Error = GlobalSettings.change_scene_preloaded(get_tree(), SCENE_04_BEDROOM_PATH) if has_node("/root/GlobalSettings") else get_tree().change_scene_to_file(SCENE_04_BEDROOM_PATH)
	if result != OK:
		push_error("Unable to return to Scene 4 bedroom: %s (error %d)" % [SCENE_04_BEDROOM_PATH, result])
