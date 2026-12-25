extends Control

## Act 3B TaoDam Investigation (Issue #32 / V2-09 & V2-10).
## - Non-Linear 3-Question Case Board (Q1 Hash | Q2 Event+Drive Logs | Q3 Macro+Decoder).
## - 1-click Reason Confirmation on Q2/Q3 Inspector line flags (reasoning feedback without spoiling).
## - Chain of Custody warning if Q2+Q3 finish while Q1 Hash is still unverified.
## - Zero idle auto-hints / blinking; On-Demand 3-Tier Hint button logging hint_tier_reached.
## - T12 Persistence moved out to Scene 7A Safe Mode Cleanup; ends with 2-3 line Case 3/3 summary.

const SCENE_07_RECOVERY_PATH: String = "res://scenes/scene_07_recovery/Scene_07_Recovery.tscn"
const SCENE_04_BEDROOM_PATH: String = "res://scenes/world_scenes/scene_04_investigation_intro/Scene_04_Investigation_Intro.tscn"
const SettingsAppClass = preload("res://ui/os_simulation/Application/taodam_settings_app.gd")

@onready var notebook_screen: Control = $CanvasLayer/NotebookScreen
@onready var phone_panel: PhonePanelTaoDam = get_node_or_null("CanvasLayer/PhonePanel") as PhonePanelTaoDam
@onready var terminal_app: TerminalApp = get_node_or_null("CanvasLayer/Terminal") as TerminalApp
@onready var checklist: BasePuzzleUI = get_node_or_null("CanvasLayer/Checklist_UI") as BasePuzzleUI

# Backend-integrated puzzle state trackers
@onready var hash_puzzle: BaseDecoderPuzzle = $CanvasLayer/Puzzle_Hash_Verify
@onready var event_log_puzzle: BaseClickSelectPuzzle = $CanvasLayer/Puzzle_Event_Log
@onready var drive_history_puzzle: BaseClickSelectPuzzle = $CanvasLayer/Puzzle_Drive_History
@onready var macro_puzzle: BaseClickSelectPuzzle = $CanvasLayer/Puzzle_File_Structure
@onready var decoder_puzzle: DecoderPuzzle = $CanvasLayer/Puzzle_Decoder
@onready var persistence_puzzle: BaseSequencePuzzle = $CanvasLayer/Puzzle_Persistence_Order

# Completion overlay
@onready var completion_panel: Control = $CanvasLayer/CompletionPanel
@onready var recovery_button: Button = $CanvasLayer/CompletionPanel/VBox/RecoveryButton

# Legacy toolbar nodes (hidden in realistic desktop exploration)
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
var _decoding_complete: bool = false
var _chain_warning_sent: bool = false
var _case_completion_triggered: bool = false
var _pending_flag_index: Dictionary = {}

var _phone_taskbar_btn: Button = null


func _ready() -> void:
	var inv: Node = get_node_or_null("/root/InventoryManager")
	if inv:
		if inv.has_method("hide_inventory"):
			inv.call("hide_inventory")
		if inv.has_method("has_panel_item") and not inv.call("has_panel_item", "field_manual"):
			if inv.has_method("add_panel_item"):
				inv.call("add_panel_item", "field_manual", "", "", "", "", false)

	_hide_puzzles()
	if completion_panel:
		completion_panel.hide()
	if notebook_screen:
		notebook_screen.show()

	# Free internal TaskObjective inside locked notebook_screen.tscn
	var old_task: Control = notebook_screen.get_node_or_null("TaskObjective") as Control
	if old_task:
		old_task.queue_free()

	if toolbar:
		toolbar.hide()
	if checklist:
		checklist.hide()

	if phone_panel:
		phone_panel.open_phone("chat")
		phone_panel.move_to_front()
		if phone_panel.has_signal("hint_requested") and not phone_panel.hint_requested.is_connected(_on_hint_requested):
			phone_panel.hint_requested.connect(_on_hint_requested)
		if phone_panel.has_signal("evidence_requested") and not phone_panel.evidence_requested.is_connected(_on_phone_evidence_requested):
			phone_panel.evidence_requested.connect(_on_phone_evidence_requested)

	_setup_toolbar_buttons()
	_setup_isolated_notebook_state()
	_hide_unnecessary_personal_apps()
	_connect_app_icons()
	_setup_layer_hierarchy()
	_setup_exit_anytime_button()

	hash_puzzle.puzzle_resolved.connect(_on_hash_verified)
	event_log_puzzle.puzzle_resolved.connect(_on_event_log_verified)
	drive_history_puzzle.puzzle_resolved.connect(_on_drive_history_verified)
	macro_puzzle.puzzle_resolved.connect(_on_macro_inspected)
	decoder_puzzle.all_decoding_complete.connect(_on_decoding_complete)

	if recovery_button:
		recovery_button.pressed.connect(_on_recovery_pressed)

	_restore_investigation_state()
	_refresh_case_board_ui()

	# Open EV-01 Explorer immediately on left side
	_open_taodam_window(ev_folder_app, "EV-01 (E:)", preload("res://assets/Icon32x32/folder_search.png"), true)


func _on_phone_evidence_requested(task_id: String) -> void:
	match task_id:
		PhonePanelTaoDam.TASK_Q1_ID:
			_on_cmd_pressed()
		PhonePanelTaoDam.TASK_Q2_ID:
			_on_inspector_pressed()
		PhonePanelTaoDam.TASK_Q3_ID:
			if not _macro_inspected:
				_on_inspector_pressed()
			else:
				_on_decoder_app_icon_pressed()
		PhonePanelTaoDam.TASK_RETURN_ID:
			if _is_case_board_complete():
				_on_recovery_pressed()


func _hide_unnecessary_personal_apps() -> void:
	if not notebook_screen:
		return
	for node_name: String in ["Discord", "GGdisk", "MSword", "MenuDiscord", "MenuGGDisk", "MenuWord"]:
		var btn := notebook_screen.find_child(node_name, true, false) as Button
		if btn:
			btn.hide()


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
	if persistence_btn:
		persistence_btn.hide()

	if cmd_btn and not cmd_btn.pressed.is_connected(_on_cmd_pressed):
		cmd_btn.pressed.connect(_on_cmd_pressed)
	if inspector_btn and not inspector_btn.pressed.is_connected(_on_inspector_pressed):
		inspector_btn.pressed.connect(_on_inspector_pressed)
	if phone_btn and not phone_btn.pressed.is_connected(func() -> void: _toggle_phone("")):
		phone_btn.pressed.connect(func() -> void: _toggle_phone(""))
	if close_puzzle_btn and not close_puzzle_btn.pressed.is_connected(_hide_puzzles):
		close_puzzle_btn.pressed.connect(_hide_puzzles)


func _refresh_case_board_ui() -> void:
	var q1_done: bool = _hash_verified
	var q2_done: bool = _event_log_verified and _drive_history_verified
	var q3_done: bool = _macro_inspected and _decoding_complete
	var done_q: int = int(q1_done) + int(q2_done) + int(q3_done)

	if phone_panel and phone_panel.has_method("update_case_board_progress"):
		phone_panel.update_case_board_progress(
			_hash_verified,
			_event_log_verified,
			_drive_history_verified,
			_macro_inspected,
			_helper_decoded,
			_mode_decoded
		)

	if status_label:
		if done_q == 3:
			status_label.text = "[Case 3/3] ปิดคดีครบทุกคำถามแล้ว! กลับห้องนอนไปกู้เครื่อง PC ของเมย์ (Scene 7)"
			status_label.add_theme_color_override("font_color", Color(0.4, 1.0, 0.6, 1.0))
		else:
			status_label.text = "Case Board (%d/3): ทำ Q1 (CMD Hash) | Q2 (Logs) | Q3 (Macro+Decoder) สลับลำดับได้อิสระ" % done_q
			status_label.add_theme_color_override("font_color", Color(0.85, 0.95, 1.0, 1.0))
	_refresh_hint_button_label()


func _is_case_board_complete() -> bool:
	return _hash_verified and _event_log_verified and _drive_history_verified and _macro_inspected and _decoding_complete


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


func _launch_puzzle(puzzle: BasePuzzleUI) -> void:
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


# ---------------------------------------------------------------------------
# Case Board Puzzle Resolution Callbacks (Non-Linear Q1-Q3)
# ---------------------------------------------------------------------------
func _on_hash_verified() -> void:
	_hash_verified = true
	_hide_puzzles()
	var all_done: bool = _is_case_board_complete()
	if phone_panel and phone_panel.has_method("on_hash_verified"):
		phone_panel.on_hash_verified(all_done)
	_on_case_progress_changed()


func _on_event_log_verified() -> void:
	_event_log_verified = true
	_hide_puzzles()
	var all_done: bool = _is_case_board_complete()
	if phone_panel:
		if _drive_history_verified and phone_panel.has_method("on_q2_completed"):
			phone_panel.on_q2_completed(all_done)
		elif phone_panel.has_method("on_q2_partial"):
			phone_panel.on_q2_partial("event")
	_on_case_progress_changed()


func _on_drive_history_verified() -> void:
	_drive_history_verified = true
	_hide_puzzles()
	var all_done: bool = _is_case_board_complete()
	if phone_panel:
		if _event_log_verified and phone_panel.has_method("on_q2_completed"):
			phone_panel.on_q2_completed(all_done)
		elif phone_panel.has_method("on_q2_partial"):
			phone_panel.on_q2_partial("drive")
	_on_case_progress_changed()


func _on_macro_inspected() -> void:
	_macro_inspected = true
	_hide_puzzles()
	var q3_done: bool = _macro_inspected and _decoding_complete
	var all_done: bool = _is_case_board_complete()
	if phone_panel and phone_panel.has_method("on_macro_inspected"):
		phone_panel.on_macro_inspected(q3_done, all_done)
	_on_case_progress_changed()


func _on_decoding_complete() -> void:
	_decoding_complete = true
	_hide_puzzles()
	var q3_done: bool = _macro_inspected and _decoding_complete
	var all_done: bool = _is_case_board_complete()
	if phone_panel and phone_panel.has_method("on_q3_completed") and q3_done:
		phone_panel.on_q3_completed(all_done)
	_on_case_progress_changed()


func _on_case_progress_changed() -> void:
	_save_investigation_state()
	_refresh_case_board_ui()

	var inv: Node = get_node_or_null("/root/InventoryManager")
	if _macro_inspected and _decoding_complete:
		if inv and inv.has_method("award_knowledge_note") and not inv.has_knowledge_note("note_malware_payload"):
			inv.call("award_knowledge_note", "note_malware_payload", self)

	# Chain of Custody Guard: Q2 & Q3 both complete while Q1 MD5 Hash is still pending!
	if not _hash_verified and _event_log_verified and _drive_history_verified and _macro_inspected and _decoding_complete:
		if not _chain_warning_sent:
			_chain_warning_sent = true
			if phone_panel:
				phone_panel.open_phone("chat")
				phone_panel.warn_chain_of_custody_missing()
		return

	if _is_case_board_complete() and not _case_completion_triggered:
		_case_completion_triggered = true
		_save_investigation_state()
		if phone_panel:
			phone_panel.on_case_board_completed()
		if recovery_button:
			recovery_button.text = "ลุกจากเต่าดำกลับห้องนอน (ไปกู้คืนข้อมูลที่เครื่อง PC ของเมย์)"
		_show_completion_panel()


func _on_recovery_pressed() -> void:
	var inv: Node = get_node_or_null("/root/InventoryManager")
	if inv:
		inv.investigation_phase = 2
	var result: Error = get_tree().change_scene_to_file(SCENE_04_BEDROOM_PATH)
	if result != OK:
		push_error("Unable to load Scene 4 bedroom: %s" % result)


func _hide_puzzles() -> void:
	for p: BasePuzzleUI in [hash_puzzle, event_log_puzzle, drive_history_puzzle, macro_puzzle, decoder_puzzle, persistence_puzzle]:
		if p:
			p.hide()
	if notebook_screen:
		var start_popup := notebook_screen.find_child("StartMenuPopup", true, false) as Control
		if start_popup:
			start_popup.hide()
		var wifi_popup := notebook_screen.find_child("WifiPopup", true, false) as Control
		if wifi_popup:
			wifi_popup.hide()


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
	var tabs: HBoxContainer = _get_taskbar_tabs()
	var result_opened: bool = false
	if has_node("/root/GlobalSettings"):
		if force_open:
			app_node.show()
			GlobalSettings.register_taskbar_tab(tabs, app_node, title, icon_tex)
			GlobalSettings.os_focus_window(app_node)
			result_opened = true
		else:
			result_opened = GlobalSettings.os_toggle_window(app_node, tabs, title, icon_tex)
	else:
		app_node.show()
		app_node.move_to_front()
		result_opened = true
	_refresh_hint_button_label()
	return result_opened


# ---------------------------------------------------------------------------
# In-App Forensic Triggers (Non-Linear Q1 CMD, Q2/Q3 Inspector, Q3 Decoder)
# ---------------------------------------------------------------------------
func _on_cmd_pressed() -> void:
	if not terminal_app:
		return
	var opened: bool = _open_taodam_window(terminal_app, "CMD", preload("res://assets/Icon32x32/script_text.png"))
	if opened and terminal_app.has_method("open_terminal"):
		terminal_app.open_terminal()


func _on_terminal_hash_verified(_file_name: String, hash_val: String) -> void:
	if _hash_verified:
		return
	var clean_hash: String = hash_val.strip_edges().to_lower()
	if clean_hash == "7d4a2b6e1f0c3a8e9d5b7a1c4e2f6a8b":
		if hash_puzzle and not hash_puzzle.is_resolved:
			hash_puzzle.start_puzzle()
			hash_puzzle.submit_puzzle(clean_hash)
		else:
			_on_hash_verified()


func _on_inspector_line_flagged(file_key: String, line_index: int, line_text: String) -> void:
	if not inspector_app:
		return
	match file_key:
		"event_log":
			if _event_log_verified:
				inspector_app.call("show_forensic_status", "✓ บันทึกเวลาเกิดเหตุ (19:02:10) เรียบร้อยแล้ว", true)
				return
			if "19:02:10" in line_text or "WINWORD.EXE" in line_text:
				_pending_flag_index["event_log"] = line_index
				inspector_app.call("show_forensic_status", "เจอจุดต้องสงสัยแล้ว — ยืนยันเหตุผลสั้นๆ ด้านบนเพื่อบันทึก Q2A", true)
				inspector_app.call("show_reason_choice", "event_log", "ยืนยันเหตุผล Q2A: บรรทัดนี้บอกอะไรเกี่ยวกับไทม์ไลน์?", [
					{"id": "start_exec", "label": "WINWORD.EXE เริ่มทำงานและเกิดเหตุที่ 19:02:10 น. (ต้องกู้จุดก่อน 19:02)"},
					{"id": "cloud_ok", "label": "Cloud Auto-Sync อัปโหลดไฟล์สมบูรณ์โดยไม่มีความผิดปกติ"},
					{"id": "safe_boot", "label": "ระบบรีบูตเข้า Safe Mode เพื่อซ่อมเอกสารอัตโนมัติ"}
				])
			else:
				if event_log_puzzle:
					event_log_puzzle.attempt_count += 1
				inspector_app.call("show_forensic_status", "บรรทัดนี้ยังไม่ใช่จุดเริ่มที่เปิด Word — ลองสังเกตเวลาที่โปรเซส WINWORD.EXE เริ่มรัน", false)

		"drive_log":
			if _drive_history_verified:
				inspector_app.call("show_forensic_status", "✓ บันทึกโดเมนปลอม (@universcity.example) เรียบร้อยแล้ว", true)
				return
			if "universcity.example" in line_text or "mesasohot" in line_text:
				_pending_flag_index["drive_log"] = line_index
				inspector_app.call("show_forensic_status", "เจอจุดต้องสงสัยแล้ว — ยืนยันเหตุผลสั้นๆ ด้านบนเพื่อบันทึก Q2B", true)
				inspector_app.call("show_reason_choice", "drive_log", "ยืนยันเหตุผล Q2B: บัญชีผู้ส่งนี้ใช้เทคนิคหลอกลวงแบบใด?", [
					{"id": "typosquatting", "label": "Domain Typosquatting — ปลอมชื่อผู้ส่งและสะกด @universcity.example เกินตัวอักษร"},
					{"id": "server_timeout", "label": "เซิร์ฟเวอร์ Google Drive ล่มทำให้เปลี่ยนชื่อผู้ส่งเอง"},
					{"id": "disk_full", "label": "พื้นที่เก็บข้อมูลเต็มจึงสร้างบัญชีสำรองอัตโนมัติ"}
				])
			else:
				if drive_history_puzzle:
					drive_history_puzzle.attempt_count += 1
				inspector_app.call("show_forensic_status", "บรรทัดนี้เป็นโดเมนปกติหรือการซิงค์ — ลองเทียบตัวสะกดอีเมลผู้ส่งทีละตัวอักษร", false)

		"report_docx":
			if _macro_inspected:
				inspector_app.call("show_forensic_status", "✓ บันทึกโครงสร้าง Macro (word/vbaProject.bin) เรียบร้อยแล้ว", true)
				return
			if "vbaProject.bin" in line_text:
				_pending_flag_index["report_docx"] = line_index
				inspector_app.call("show_forensic_status", "พบไฟล์ผิดปกติแล้ว — ยืนยันเหตุผลสั้นๆ ด้านบนเพื่อบันทึก Q3A", true)
				inspector_app.call("show_reason_choice", "report_docx", "ยืนยันเหตุผล Q3A: ไฟล์ word/vbaProject.bin คืออะไร?", [
					{"id": "hidden_macro", "label": "โมดูลมาโครแฝง (VBA Script) ที่ทำงานทันทีเมื่อผู้รับกด Enable Content"},
					{"id": "thai_font", "label": "ไฟล์ฟอนต์ภาษาไทยมาตรฐานสำหรับเปิดใน Microsoft Word"},
					{"id": "cloud_history", "label": "บันทึกประวัติ Cloud Auto-Sync ของเอกสาร"}
				])
			else:
				if macro_puzzle:
					macro_puzzle.attempt_count += 1
				inspector_app.call("show_forensic_status", "ส่วนนี้เป็นโครงสร้างเอกสาร .docx ปกติ — ลองมองหาไฟล์ไบนารีที่ซ่อนสคริปต์ Macro", false)


func _on_inspector_reason_selected(choice_key: String, selected_id: String) -> void:
	if not inspector_app:
		return
	match choice_key:
		"event_log":
			if selected_id == "start_exec":
				if _pending_flag_index.has("event_log"):
					inspector_app.call("mark_line_flagged", "event_log", int(_pending_flag_index["event_log"]))
				inspector_app.call("hide_reason_choice")
				inspector_app.call("show_forensic_status", "✓ ยืนยันเวลาเกิดเหตุ (19:02:10) สำเร็จ!", true)
				if event_log_puzzle and not event_log_puzzle.is_resolved:
					event_log_puzzle.start_puzzle()
					event_log_puzzle.submit_selection(&"19:02:10", {"selected_timestamp": "19:02:10"})
				else:
					_on_event_log_verified()
			else:
				if event_log_puzzle:
					event_log_puzzle.attempt_count += 1
				inspector_app.call("show_forensic_status", "ยังไม่ตรงครับ — ลองดูชื่อโปรเซส (WINWORD.EXE) และเวลาที่โปรแกรมเริ่มทำงาน", false)

		"drive_log":
			if selected_id == "typosquatting":
				if _pending_flag_index.has("drive_log"):
					inspector_app.call("mark_line_flagged", "drive_log", int(_pending_flag_index["drive_log"]))
				inspector_app.call("hide_reason_choice")
				inspector_app.call("show_forensic_status", "✓ ยืนยันโดเมนปลอม Typosquatting สำเร็จ!", true)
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
				if drive_history_puzzle:
					drive_history_puzzle.attempt_count += 1
				inspector_app.call("show_forensic_status", "ยังไม่ถูกครับ — สังเกตตัวสะกด mesasohot และ @universcity.example ที่คล้ายของจริงแต่สะกดเพี้ยน", false)

		"report_docx":
			if selected_id == "hidden_macro":
				if _pending_flag_index.has("report_docx"):
					inspector_app.call("mark_line_flagged", "report_docx", int(_pending_flag_index["report_docx"]))
				inspector_app.call("hide_reason_choice")
				inspector_app.call("show_forensic_status", "✓ ยืนยันโมดูลมาโคร (vbaProject.bin) สำเร็จ!", true)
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
				if macro_puzzle:
					macro_puzzle.attempt_count += 1
				inspector_app.call("show_forensic_status", "ยังไม่ตรงครับ — vba ย่อมาจาก Visual Basic for Applications ซึ่งเป็นระบบรันสคริปต์อัตโนมัติใน Word", false)


func _on_decoder_app_executed(_mode_name: String, _input_text: String, output_text: String) -> void:
	if _decoding_complete:
		return
	var out_clean: String = output_text.strip_edges().replace("\"", "").replace("'", "").to_lower()
	var is_helper: bool = (out_clean == "office_update_helper" or "office_update_helper" in out_clean)
	var is_mode: bool = (out_clean == "file_wipe" or "file_wipe" in out_clean)
	if not is_helper and not is_mode:
		return
	_process_decoded_finding(is_helper, is_mode)


func _process_decoded_finding(is_helper: bool, is_mode: bool) -> void:
	if is_helper and not _helper_decoded:
		_helper_decoded = true
		if decoder_puzzle and decoder_puzzle.decode_stage == 0:
			decoder_puzzle.start_puzzle()
			decoder_puzzle.submit_puzzle("Office_Update_Helper")
		_save_investigation_state()
		_refresh_case_board_ui()
		if _mode_decoded or is_mode:
			_mode_decoded = true
			if decoder_app and decoder_app.has_method("show_forensic_status"):
				decoder_app.call("show_forensic_status", "✓ ถอดรหัสครบ Office_Update_Helper & FILE_WIPE แล้ว!", true)
			_finish_direct_decoding()
			return
		if decoder_app and decoder_app.has_method("show_forensic_status"):
			decoder_app.call("show_forensic_status", "✓ พบ Office_Update_Helper — เหลือถอด rawMode (Hex -> Use Output -> Base64)", true)
		if phone_panel:
			phone_panel.on_helper_name_decoded(_macro_inspected and _helper_decoded and _mode_decoded, _is_case_board_complete())

	if is_mode and not _mode_decoded:
		_mode_decoded = true
		_save_investigation_state()
		_refresh_case_board_ui()
		if _helper_decoded:
			if decoder_app and decoder_app.has_method("show_forensic_status"):
				decoder_app.call("show_forensic_status", "✓ ถอดรหัสครบ Office_Update_Helper & FILE_WIPE แล้ว!", true)
			_finish_direct_decoding()
		else:
			if decoder_app and decoder_app.has_method("show_forensic_status"):
				decoder_app.call("show_forensic_status", "✓ พบโหมด FILE_WIPE — เหลือถอด rawTarget ด้วย Base64", true)
			if phone_panel:
				phone_panel.on_mode_only_decoded(_macro_inspected and _helper_decoded and _mode_decoded, _is_case_board_complete())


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


# ---------------------------------------------------------------------------
# On-Demand 3-Tier Hint System (Issue #32 / V2-10)
# ---------------------------------------------------------------------------
func _on_hint_requested() -> void:
	var topic_id: String = _pick_hint_topic()
	if topic_id.is_empty():
		if phone_panel:
			phone_panel.send_march_hint("ไข Case Board ครบทั้ง 3 ข้อแล้ว กดปุ่มกลับห้องนอนเพื่อไปกู้เครื่อง PC ใน Scene 7 ได้เลย!")
		return

	var next_tier: int = 1
	var inv: Node = get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state:
		var st: Object = inv.playground_state
		var cur: int = int(st.call("get_hint_tier", topic_id)) if st.has_method("get_hint_tier") else 0
		next_tier = mini(3, cur + 1)
		if st.has_method("record_hint_tier"):
			st.call("record_hint_tier", topic_id, next_tier)

	var mapped_task: String = _task_id_for_topic(topic_id)
	_mark_puzzle_hint_used(topic_id)
	TelemetryManager.track_event(
		"Scene_06",
		mapped_task,
		"hint_requested",
		0.0,
		null,
		1,
		true,
		{"hint_tier_reached": next_tier, "topic_id": topic_id}
	)

	var hint_msg: String = _get_hint_text(topic_id, next_tier)
	if phone_panel:
		phone_panel.send_march_hint("[คำใบ้ระดับ %d/3] %s" % [next_tier, hint_msg])
		_refresh_hint_button_label()


func _refresh_hint_button_label() -> void:
	if not phone_panel:
		return
	if _is_case_board_complete():
		phone_panel.set_hint_button_enabled(false)
		return
	var topic_id: String = _pick_hint_topic()
	var cur: int = 0
	var inv: Node = get_node_or_null("/root/InventoryManager")
	if not topic_id.is_empty() and inv and "playground_state" in inv and inv.playground_state:
		var st: Object = inv.playground_state
		if st.has_method("get_hint_tier"):
			cur = int(st.call("get_hint_tier", topic_id))
	if cur >= 3:
		phone_panel.set_hint_button_enabled(true, "ขอคำใบ้พี่มาร์ช (3/3)", "แสดงวิธีทำสำหรับหัวข้อนี้แล้ว")
	elif cur > 0:
		phone_panel.set_hint_button_enabled(true, "ขอคำใบ้เพิ่ม (%d/3)" % cur, "กดเพื่อดูคำใบ้ขั้นถัดไป")
	else:
		phone_panel.set_hint_button_enabled(true, "ขอคำใบ้พี่มาร์ช", "กดเมื่อติดขัดเพื่อรับคำใบ้แบบไล่ระดับ 3 ขั้น")


func _on_inspector_file_inspected(_file_key: String) -> void:
	_refresh_hint_button_label()


func _pick_hint_topic() -> String:
	# Contextual priority based on active window first
	if inspector_app and inspector_app.visible and inspector_app.has_method("get_active_file_key"):
		var fkey: String = str(inspector_app.call("get_active_file_key"))
		if fkey == "event_log" and not _event_log_verified:
			return "q2_event"
		if fkey == "drive_log" and not _drive_history_verified:
			return "q2_drive"
		if fkey == "report_docx" and not _macro_inspected:
			return "q3_macro"
	if decoder_app and decoder_app.visible and not _decoding_complete:
		return "q3_decode"
	if terminal_app and terminal_app.visible and not _hash_verified:
		return "q1_hash"

	if not _hash_verified:
		return "q1_hash"
	if not _event_log_verified:
		return "q2_event"
	if not _drive_history_verified:
		return "q2_drive"
	if not _macro_inspected:
		return "q3_macro"
	if not _decoding_complete:
		return "q3_decode"
	return ""


func _task_id_for_topic(topic_id: String) -> String:
	match topic_id:
		"q1_hash": return "T08"
		"q2_event": return "T06"
		"q2_drive": return "T07"
		"q3_macro": return "T09"
		"q3_decode": return "T10"
	return "T08"


func _mark_puzzle_hint_used(topic_id: String) -> void:
	match topic_id:
		"q1_hash":
			if hash_puzzle: hash_puzzle.hint_used = true
		"q2_event":
			if event_log_puzzle: event_log_puzzle.hint_used = true
		"q2_drive":
			if drive_history_puzzle: drive_history_puzzle.hint_used = true
		"q3_macro":
			if macro_puzzle: macro_puzzle.hint_used = true
		"q3_decode":
			if decoder_puzzle: decoder_puzzle.hint_used = true


func _get_hint_text(topic_id: String, tier: int) -> String:
	match topic_id:
		"q1_hash":
			match tier:
				1: return "แนวคิด: ต้องตรวจ Chain of Custody ด้วยลายนิ้วมือดิจิทัล MD5 ว่าไฟล์หลักฐานตรงกับ Manifest หรือไม่ (เปิดดูตัวอย่างคำสั่งได้ใน 'คู่มือภาคสนาม' แท็บ Items)"
				2: return "แหล่งข้อมูล: เปิด Evidence_Manifest.txt เพื่อดูค่า MD5 อ้างอิง แล้วเปิดแอป 'CMD' บน Desktop"
				_: return "วิธีทำ: พิมพ์คำสั่งใน CMD ว่า certutil -hashfile Report_Final.docx MD5"
		"q2_event":
			match tier:
				1: return "แนวคิด: หาช่วงเวลาแรกที่โปรแกรมเอกสารเริ่มเปิดไฟล์และเรียกใช้งานสคริปต์ผิดปกติ เพื่อกำหนดจุดก่อนเกิดเหตุ"
				2: return "แหล่งข้อมูล: เปิดแอป Inspector -> โฟลเดอร์ Logs -> Windows_Event_Log.txt"
				_: return "วิธีทำ: คลิกเลือกบรรทัดที่มีเวลา 19:02:10 และโปรเซส WINWORD.EXE แล้วกด 'ปักหมุดเบาะแส' จากนั้นยืนยันเหตุผล"
		"q2_drive":
			match tier:
				1: return "แนวคิด: เทียบชื่อบัญชีและโดเมนผู้ส่งไฟล์ทีละตัวอักษรเพื่อจับเทคนิค Typosquatting (โดเมนสะกดเพี้ยน)"
				2: return "แหล่งข้อมูล: เปิดแอป Inspector -> โฟลเดอร์ Logs -> Drive_Activity.log"
				_: return "วิธีทำ: ปักหมุดบรรทัดอีเมล mesasohot.sukj@universcity.example (สังเกตตัว c เกิน) แล้วเลือกเหตุผล Typosquatting"
		"q3_macro":
			match tier:
				1: return "แนวคิด: ไฟล์ .docx เป็นแพ็กเกจ ZIP — หากมีโค้ด Macro แฝง จะถูกเก็บแยกเป็นไฟล์ไบนารี VBA ภายในโฟลเดอร์ word/"
				2: return "แหล่งข้อมูล: เปิดแอป Inspector -> Report_Final.docx (โครงสร้างภายใน)"
				_: return "วิธีทำ: ปักหมุดบรรทัด word/vbaProject.bin แล้วเลือกคำตอบว่าเป็นโมดูลมาโครแฝง"
		"q3_decode":
			match tier:
				1: return "แนวคิด: มัลแวร์มักซ่อนชื่อไฟล์ด้วย Base64 และซ่อนโหมดทำลายด้วยรหัส Hex ซ้อน Base64 (เช็กวิธีสังเกตในแท็บ Items ได้)"
				2: return "แหล่งข้อมูล: ดูค่า rawTarget และ rawMode ในไฟล์ vba_extracted_macro.vba บน Inspector แล้วนำไปวางในแอป Decoder"
				_: return "วิธีทำ: ถอด T2ZmaWNlX1VwZGF0ZV9IZWxwZXI= ด้วย Base64 (ได้ Office_Update_Helper) ส่วน 526B6c4D5256395853564246 ให้เลือก HexCode ก่อน -> กด '↑ Use Output' -> ถอด Base64"
	return "ลองเปิดดูไฟล์หลักฐานใน EV-01 / Inspector และ 'คู่มือภาคสนาม' ในแท็บ Items"


func _on_inspector_pressed() -> void:
	if inspector_app:
		_open_taodam_window(inspector_app, "Inspector", preload("res://assets/Icon32x32/eye.png"))


func _on_decoder_app_icon_pressed() -> void:
	if decoder_app:
		_open_taodam_window(decoder_app, "Decoder", preload("res://assets/Icon32x32/tools.png"))


func _on_ev_file_icon_pressed() -> void:
	if ev_folder_app:
		_open_taodam_window(ev_folder_app, "EV-01 (E:)", preload("res://assets/Icon32x32/folder_search.png"))


func _on_ev_file_inspect_requested(file_id: String) -> void:
	if inspector_app:
		_open_taodam_window(inspector_app, "Inspector", preload("res://assets/Icon32x32/eye.png"), true)
		if inspector_app.has_method("select_file"):
			inspector_app.select_file(file_id)


func _center_app_window(app_node: Control) -> void:
	if not app_node:
		return
	var target_size := Vector2(526, 350)
	var min_size := Vector2(460, 270)
	var target_pos := Vector2(84, 20)
	match app_node.name:
		"InspectorApp":
			target_size = Vector2(530, 395)
			min_size = Vector2(470, 305)
			target_pos = Vector2(82, 14)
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
	var box := app_node.get_node_or_null("ColorRect") as Control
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
	var tabs: HBoxContainer = _get_taskbar_tabs()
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
		if inspector_app.has_signal("evidence_line_flagged") and not inspector_app.is_connected("evidence_line_flagged", _on_inspector_line_flagged):
			inspector_app.connect("evidence_line_flagged", _on_inspector_line_flagged)
		if inspector_app.has_signal("reason_choice_selected") and not inspector_app.is_connected("reason_choice_selected", _on_inspector_reason_selected):
			inspector_app.connect("reason_choice_selected", _on_inspector_reason_selected)
		if inspector_app.has_signal("file_inspected") and not inspector_app.is_connected("file_inspected", _on_inspector_file_inspected):
			inspector_app.connect("file_inspected", _on_inspector_file_inspected)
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

	if app_host and not settings_app:
		settings_app = SettingsAppClass.new() as Control
		app_host.add_child(settings_app)
		settings_app.call("sync_wifi_state", false)
		settings_app.call("sync_accounts_verified", true)
		settings_app.call("sync_storage_verified", true)
		settings_app.call("set_locked_mode", true)
		_wire_taodam_window_lifecycle(settings_app)
		settings_app.hide()

	if terminal_app:
		if app_host and terminal_app.get_parent() != app_host:
			terminal_app.reparent(app_host, false)
		_center_app_window(terminal_app)
		terminal_app.set_meta("win_positioned", true)
		_wire_taodam_window_lifecycle(terminal_app)
		terminal_app.hide()
		if terminal_app.has_signal("hash_verified_via_cmd") and not terminal_app.hash_verified_via_cmd.is_connected(_on_terminal_hash_verified):
			terminal_app.hash_verified_via_cmd.connect(_on_terminal_hash_verified)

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

	var icon_vbox := notebook_screen.get_node_or_null("MarginContainer/VBoxContainer")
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
	var taskbar_hbox := notebook_screen.find_child("TaskbarHBox", true, false) as HBoxContainer
	if not taskbar_hbox:
		var tabs: HBoxContainer = _get_taskbar_tabs()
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
	var inv: Node = get_node_or_null("/root/InventoryManager")
	if not inv or not ("playground_state" in inv) or not inv.playground_state:
		return
	inv.playground_state.save_taodam_scene06({
		"hash_verified": _hash_verified,
		"event_log_verified": _event_log_verified,
		"drive_history_verified": _drive_history_verified,
		"macro_inspected": _macro_inspected,
		"helper_decoded": _helper_decoded,
		"mode_decoded": _mode_decoded,
		"decoding_complete": _decoding_complete
	})


func _restore_investigation_state() -> void:
	var inv: Node = get_node_or_null("/root/InventoryManager")
	if not inv or not ("playground_state" in inv) or not inv.playground_state:
		return
	var s6: Dictionary = inv.playground_state.get_taodam_scene06()
	_hash_verified = s6.get("hash_verified", false) == true
	_event_log_verified = s6.get("event_log_verified", false) == true
	_drive_history_verified = s6.get("drive_history_verified", false) == true
	_macro_inspected = s6.get("macro_inspected", false) == true
	_helper_decoded = s6.get("helper_decoded", false) == true
	_mode_decoded = s6.get("mode_decoded", false) == true
	_decoding_complete = s6.get("decoding_complete", false) == true
	if _is_case_board_complete():
		_case_completion_triggered = true
		if recovery_button:
			recovery_button.text = "ลุกจากเต่าดำกลับห้องนอน (ไปกู้คืนข้อมูลที่เครื่อง PC ของเมย์)"
		_show_completion_panel()


func _show_completion_panel() -> void:
	if completion_panel:
		var comp_lbl := completion_panel.find_child("CompletionLabel", true, false) as Label
		if comp_lbl:
			comp_lbl.text = "สืบสวนหลักฐานบนเต่าดำครบถ้วนแล้ว!\n• เวลาเกิดเหตุ: 19:02:10 (ก่อนเกิดเหตุคือ 18:55)\n• ต้นตอ: อีเมลปลอม (@universcity.example) แนบไฟล์ Macro (vbaProject.bin)\n• มัลแวร์: Office_Update_Helper โหมด FILE_WIPE (เตรียมกลับไปตัด Persistence บน PC)"
		completion_panel.show()
		completion_panel.move_to_front()


func _leave_taodam_to_bedroom() -> void:
	_save_investigation_state()
	var inv: Node = get_node_or_null("/root/InventoryManager")
	if inv and _is_case_board_complete():
		inv.investigation_phase = 2
	var result: Error = GlobalSettings.change_scene_preloaded(get_tree(), SCENE_04_BEDROOM_PATH) if has_node("/root/GlobalSettings") else get_tree().change_scene_to_file(SCENE_04_BEDROOM_PATH)
	if result != OK:
		push_error("Unable to return to Scene 4 bedroom: %s (error %d)" % [SCENE_04_BEDROOM_PATH, result])
