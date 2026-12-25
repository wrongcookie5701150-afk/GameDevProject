extends Control

## Scene 6 — TaoDam Active Non-Linear Forensic Case Board (Act 3B / Issues #32 & #35).
## - Non-linear 3-question Case Board (Q1 Hash, Q2 Timeline & Phishing, Q3 Macro & Decoded Payload).
## - 1-click comprehension confirmation via EvidenceDeductionModal (Q2A, Q2B, Q3A).
## - Zero idle auto-hints / zero auto-blinking icons; On-Demand 3-Tier Hints via PhonePanelTaoDam.
## - T12 Persistence Cleanup moved to Scene 7A (hands-on Safe Mode).

const SCENE_07_RECOVERY_PATH: String = "res://scenes/scene_07_recovery/Scene_07_Recovery.tscn"
const SCENE_04_BEDROOM_PATH: String = "res://scenes/world_scenes/scene_04_investigation_intro/Scene_04_Investigation_Intro.tscn"
const EXPECTED_REPORT_MD5: String = "7d4a2b6e1f0c3a8e9d5b7a1c4e2f6a8b"
const SettingsAppClass = preload("res://ui/os_simulation/Application/taodam_settings_app.gd")

const HINT_TIERS: Dictionary = {
	"Q1": [
		"คำใบ้ Q1 (ระดับ 1 - แนวคิด): ก่อนเชื่อถือไฟล์หลักฐาน ต้องพิสูจน์ว่าค่าลายนิ้วมือดิจิทัล (MD5 Hash) ของไฟล์ตรงกับบัญชีคุมหลักฐานต้นฉบับ",
		"คำใบ้ Q1 (ระดับ 2 - แหล่งข้อมูล): เปิดอ่านค่า MD5 ต้นฉบับในไฟล์ Evidence_Manifest.txt แล้วดูรูปแบบคำสั่งตรวจ Hash ใน 'คู่มือภาคสนาม' แท็บ Items",
		"คำใบ้ Q1 (ระดับ 3 - วิธีทำ): เปิดแอป CMD แล้วพิมพ์คำสั่ง certutil -hashfile Report_Final.docx MD5"
	],
	"Q2A": [
		"คำใบ้ Q2A (ระดับ 1 - แนวคิด): เวลาที่มัลแวร์เริ่มทำงาน คือวินาทีที่ผู้ใช้เปิดรันเอกสารต้องสงสัย ไม่ใช่ตอนดาวน์โหลดหรือตอนไฟล์ถูกทำลายปลายทาง",
		"คำใบ้ Q2A (ระดับ 2 - แหล่งข้อมูล): เปิดแอป Inspector เข้าโฟลเดอร์ Logs -> Windows_Event_Log.txt แล้วมองหาเหตุการณ์เริ่มโปรเซสโปรแกรมเอกสาร",
		"คำใบ้ Q2A (ระดับ 3 - วิธีทำ): ใน Windows_Event_Log.txt คลิกบรรทัดเวลา 19:02:10 (WINWORD.EXE \"Report_Final.docx\") แล้วกด 'ปักหมุดเบาะแส'"
	],
	"Q2B": [
		"คำใบ้ Q2B (ระดับ 1 - แนวคิด): ผู้โจมตีมักจดโดเมนอีเมลสะกดคล้ายของจริงให้หลอกตา (Typosquatting) ลองเทียบตัวสะกดบัญชีผู้ส่งทีละตัวอักษร",
		"คำใบ้ Q2B (ระดับ 2 - แหล่งข้อมูล): เปิดแอป Inspector เข้าโฟลเดอร์ Logs -> Drive_Activity.log (เทียบตัวอย่าง Typosquatting ได้ในคู่มือภาคสนาม แท็บ Items)",
		"คำใบ้ Q2B (ระดับ 3 - วิธีทำ): ใน Drive_Activity.log คลิกบรรทัด 18:58 ที่ส่งจาก mesasohot.sukj@universcity.example แล้วกด 'ปักหมุดเบาะแส'"
	],
	"Q3A": [
		"คำใบ้ Q3A (ระดับ 1 - แนวคิด): เอกสาร .docx มาตรฐานเก็บเฉพาะ XML หากมีโค้ดแฝงทำงานอัตโนมัติ มักมีไฟล์ไบนารีของโปรเจกต์มาโครซ่อนอยู่ในโครงสร้างแพ็กเกจ",
		"คำใบ้ Q3A (ระดับ 2 - แหล่งข้อมูล): เปิดแอป Inspector เข้าโฟลเดอร์ Documents -> Report_Final.docx แล้วตรวจดูรายชื่อไฟล์ใต้หัวข้อ [PACKAGE CONTENTS]",
		"คำใบ้ Q3A (ระดับ 3 - วิธีทำ): ใน Report_Final.docx คลิกบรรทัด word/vbaProject.bin แล้วกด 'ปักหมุดเบาะแส'"
	],
	"Q3B": [
		"คำใบ้ Q3B (ระดับ 1 - แนวคิด): สคริปต์มาโครมักอำพรางชื่อไฟล์เพย์โหลดและโหมดทำลายไว้ด้วยรหัส Base64 หรือ Hex ซ้อนกัน 2 ชั้น",
		"คำใบ้ Q3B (ระดับ 2 - แหล่งข้อมูล): ดูค่า rawTarget และ rawMode ในไฟล์ Documents/vba_extracted_macro.vba (หรือ Malware_Artifacts/Office_Update_Helper.dat) แล้วเปิดแอป Decoder",
		"คำใบ้ Q3B (ระดับ 3 - วิธีทำ): ในแอป Decoder นำ T2ZmaWNlX1VwZGF0ZV9IZWxwZXI= ถอดด้วย Base64 (ได้ Office_Update_Helper) และนำ 526B6c4D5256395853564246 ถอดด้วย Hex กด '↑ Use Output' แล้วถอด Base64 ซ้ำ (ได้ FILE_WIPE)"
	]
}

@onready var notebook_screen: Control = $CanvasLayer/NotebookScreen
@onready var case_board: Control = %ForensicCaseBoard
@onready var deduction_modal: Control = %EvidenceDeductionModal
@onready var phone_panel: PhonePanelTaoDam = %PhonePanel
@onready var terminal_app: TerminalApp = get_node_or_null("CanvasLayer/Terminal") as TerminalApp

# Telemetry Puzzle Nodes (headless telemetry dispatchers for T06..T11)
@onready var hash_puzzle: BaseDecoderPuzzle = $CanvasLayer/Puzzle_Hash_Verify
@onready var event_log_puzzle: BaseClickSelectPuzzle = $CanvasLayer/Puzzle_Event_Log
@onready var drive_history_puzzle: BaseClickSelectPuzzle = $CanvasLayer/Puzzle_Drive_History
@onready var macro_puzzle: BaseClickSelectPuzzle = $CanvasLayer/Puzzle_File_Structure
@onready var decoder_puzzle: DecoderPuzzle = $CanvasLayer/Puzzle_Decoder

# Completion Modal
@onready var completion_panel: Control = %CompletionPanel
@onready var recovery_button: Button = %RecoveryButton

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

var _q2_reported: bool = false
var _q3_reported: bool = false
var _chain_of_custody_reminded: bool = false
var _case_board_completed_sent: bool = false
var _focused_question_hint: String = ""
var _pending_flagged_line: Dictionary = {} # topic_id -> {file_key, line_index, line_text}
var _local_hint_tiers: Dictionary = {} # topic_id -> int (1..3)

func _ready() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv:
		if inv.has_method("hide_inventory"):
			inv.hide_inventory()
		if inv.has_method("ensure_field_manual"):
			inv.ensure_field_manual()

	_disable_puzzle_auto_highlights()
	_hide_puzzles()
	if completion_panel:
		completion_panel.hide()
	if deduction_modal:
		deduction_modal.hide()
		if deduction_modal.has_signal("deduction_confirmed") and not deduction_modal.is_connected("deduction_confirmed", _on_deduction_confirmed):
			deduction_modal.connect("deduction_confirmed", _on_deduction_confirmed)
	if case_board and case_board.has_signal("card_selected") and not case_board.is_connected("card_selected", _on_case_board_card_selected):
		case_board.connect("card_selected", _on_case_board_card_selected)
	if notebook_screen:
		notebook_screen.show()

	var old_task: Control = notebook_screen.get_node_or_null("TaskObjective") as Control
	if old_task:
		old_task.queue_free()

	if phone_panel:
		phone_panel.set_tasks(phone_panel.get_default_case_tasks())
		phone_panel.open_phone("chat")
		phone_panel.move_to_front()
		if phone_panel.has_signal("hint_requested") and not phone_panel.hint_requested.is_connected(_on_hint_requested):
			phone_panel.hint_requested.connect(_on_hint_requested)

	_setup_isolated_notebook_state()
	_hide_unnecessary_personal_apps()
	_connect_app_icons()
	_setup_layer_hierarchy()
	_setup_exit_anytime_button()

	hash_puzzle.puzzle_resolved.connect(_on_hash_puzzle_resolved)
	event_log_puzzle.puzzle_resolved.connect(_on_event_log_puzzle_resolved)
	drive_history_puzzle.puzzle_resolved.connect(_on_drive_history_puzzle_resolved)
	macro_puzzle.puzzle_resolved.connect(_on_macro_puzzle_resolved)
	decoder_puzzle.all_decoding_complete.connect(_on_decoder_puzzle_resolved)

	if recovery_button and not recovery_button.pressed.is_connected(_on_recovery_pressed):
		recovery_button.pressed.connect(_on_recovery_pressed)

	_restore_investigation_state()
	_refresh_case_board()

	# Open EV-01 Explorer on the left below Case Board
	_open_taodam_window(ev_folder_app, "EV-01 (E:)", preload("res://assets/Icon32x32/folder_search.png"), true)

func _disable_puzzle_auto_highlights() -> void:
	for pz in [hash_puzzle, event_log_puzzle, drive_history_puzzle, macro_puzzle, decoder_puzzle]:
		if pz and "idle_highlight_seconds" in pz:
			pz.idle_highlight_seconds = 0.0

func _unhandled_input(event: InputEvent) -> void:
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused and (focused is LineEdit or focused is TextEdit):
		return

	if event.is_action_pressed("toggle_panel") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_TAB):
		_toggle_phone("")
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("Exit") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Q):
		if deduction_modal and deduction_modal.visible and deduction_modal.has_method("cancel_modal"):
			deduction_modal.call("cancel_modal")
			get_viewport().set_input_as_handled()
			return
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

func _on_case_board_card_selected(question_id: String) -> void:
	_focused_question_hint = question_id.to_upper()
	match _focused_question_hint:
		"Q1":
			if not _hash_verified:
				_on_cmd_pressed()
		"Q2":
			_open_taodam_window(inspector_app, "Inspector", preload("res://assets/Icon32x32/eye.png"), true)
			if inspector_app and inspector_app.has_method("select_file"):
				inspector_app.call("select_file", "event_log" if not _event_log_verified else "drive_log")
		"Q3":
			if not _macro_inspected:
				_open_taodam_window(inspector_app, "Inspector", preload("res://assets/Icon32x32/eye.png"), true)
				if inspector_app and inspector_app.has_method("select_file"):
					inspector_app.call("select_file", "report_docx")
			else:
				_open_taodam_window(decoder_app, "Decoder", preload("res://assets/Icon32x32/tools.png"), true)

# ---------------------------------------------------------------------------
# On-Demand 3-Tier Hints (Zero Auto-Hint / Zero Auto-Blinking)
# ---------------------------------------------------------------------------
func _detect_target_hint_topic() -> String:
	# Respect player's current tool / selected Case Board card if that topic is still unsolved
	if terminal_app and terminal_app.visible and not _hash_verified:
		return "Q1"
	if decoder_app and decoder_app.visible and not _decoding_complete:
		return "Q3B"
	if inspector_app and inspector_app.visible and inspector_app.has_method("get_current_file_key"):
		var cur_file: String = str(inspector_app.call("get_current_file_key"))
		if cur_file == "event_log" and not _event_log_verified:
			return "Q2A"
		if cur_file == "drive_log" and not _drive_history_verified:
			return "Q2B"
		if cur_file == "report_docx" and not _macro_inspected:
			return "Q3A"
		if cur_file in ["vba_macro", "helper_dat"] and not _decoding_complete:
			return "Q3B"

	match _focused_question_hint:
		"Q1":
			if not _hash_verified: return "Q1"
		"Q2":
			if not _event_log_verified: return "Q2A"
			if not _drive_history_verified: return "Q2B"
		"Q3":
			if not _macro_inspected: return "Q3A"
			if not _decoding_complete: return "Q3B"

	if not _hash_verified:
		return "Q1"
	if not _event_log_verified:
		return "Q2A"
	if not _drive_history_verified:
		return "Q2B"
	if not _macro_inspected:
		return "Q3A"
	if not _decoding_complete:
		return "Q3B"
	return ""

func _on_hint_requested() -> void:
	var topic_id: String = _detect_target_hint_topic()
	if topic_id.is_empty():
		if phone_panel:
			phone_panel.open_phone("chat")
			phone_panel.send_march_hint("เราไขครบทั้ง 3 ประเด็นบน Case Board แล้ว! กดปุ่มกลับห้องนอนไปจัดการเครื่อง PC ได้เลยน้องเมย์")
		return

	var prev_tier: int = int(_local_hint_tiers.get(topic_id, 0))
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state:
		prev_tier = maxi(prev_tier, int(inv.playground_state.get_hint_tier(topic_id)))
	var next_tier: int = mini(3, prev_tier + 1)
	_local_hint_tiers[topic_id] = next_tier

	if inv and "playground_state" in inv and inv.playground_state:
		inv.playground_state.record_hint_tier(topic_id, next_tier)

	_apply_hint_tier_to_puzzle(topic_id, next_tier)

	var tiers: Array = HINT_TIERS.get(topic_id, [])
	if not tiers.is_empty() and phone_panel:
		var msg: String = str(tiers[clampi(next_tier - 1, 0, tiers.size() - 1)])
		phone_panel.open_phone("chat")
		phone_panel.send_march_hint(msg)

func _apply_hint_tier_to_puzzle(topic_id: String, tier: int) -> void:
	var target_pz: BasePuzzleUI = null
	match topic_id:
		"Q1": target_pz = hash_puzzle
		"Q2A": target_pz = event_log_puzzle
		"Q2B": target_pz = drive_history_puzzle
		"Q3A": target_pz = macro_puzzle
		"Q3B": target_pz = decoder_puzzle
	if target_pz:
		target_pz.hint_used = true
		target_pz.current_hint_tier = maxi(target_pz.current_hint_tier, tier)

func _get_recorded_hint_tier(topic_id: String) -> int:
	var tier: int = int(_local_hint_tiers.get(topic_id, 0))
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state:
		tier = maxi(tier, int(inv.playground_state.get_hint_tier(topic_id)))
	return tier

# ---------------------------------------------------------------------------
# Non-Linear Evidence Triggers (Q1, Q2A, Q2B, Q3A, Q3B)
# ---------------------------------------------------------------------------
func _on_terminal_hash_verified(_file_name: String, hash_val: String) -> void:
	if _hash_verified:
		return
	var clean_hash: String = hash_val.strip_edges().to_lower()
	if clean_hash == EXPECTED_REPORT_MD5:
		_apply_hint_tier_to_puzzle("Q1", _get_recorded_hint_tier("Q1")) if _get_recorded_hint_tier("Q1") > 0 else null
		if hash_puzzle and not hash_puzzle.is_resolved:
			hash_puzzle.start_puzzle()
			hash_puzzle.submit_puzzle(clean_hash)
		else:
			_on_hash_puzzle_resolved()

func _on_inspector_file_inspected(_file_key: String) -> void:
	pass

func _on_inspector_line_flagged(file_key: String, line_index: int, line_text: String) -> void:
	if not inspector_app:
		return
	match file_key:
		"event_log":
			if _event_log_verified:
				inspector_app.call("show_forensic_status", "ยืนยันเวลาเริ่มเกิดเหตุ (19:02:10) เรียบร้อยแล้ว", true)
				return
			if "19:02:10" in line_text or "WINWORD.EXE" in line_text:
				_pending_flagged_line["Q2A"] = {"file_key": file_key, "line_index": line_index, "line_text": line_text}
				inspector_app.call("show_forensic_status", "พบเบาะแสเวลา 19:02:10 — ยืนยันเหตุผลในหน้าต่างข้อสันนิษฐาน", true)
				_open_deduction_or_confirm("Q2A", line_text)
			else:
				inspector_app.call("show_forensic_status", "บรรทัดนี้ยังไม่ใช่จุดเริ่มต้นที่ผู้ใช้เปิดไฟล์เอกสารต้องสงสัย ลองสังเกตเวลาเริ่มรันโปรแกรมเอกสาร", false)

		"drive_log":
			if _drive_history_verified:
				inspector_app.call("show_forensic_status", "ยืนยันโดเมนปลอม (@universcity.example) เรียบร้อยแล้ว", true)
				return
			if "universcity.example" in line_text or "mesasohot" in line_text:
				_pending_flagged_line["Q2B"] = {"file_key": file_key, "line_index": line_index, "line_text": line_text}
				inspector_app.call("show_forensic_status", "พบบัญชีต้องสงสัย — ยืนยันเหตุผลในหน้าต่างข้อสันนิษฐาน", true)
				_open_deduction_or_confirm("Q2B", line_text)
			else:
				inspector_app.call("show_forensic_status", "บรรทัดนี้เป็นบัญชีปกติหรือการซิงค์ในเครื่อง ลองเทียบตัวสะกดอีเมลผู้ส่งแต่ละบรรทัด", false)

		"report_docx":
			if _macro_inspected:
				inspector_app.call("show_forensic_status", "ยืนยันพาหะ Macro (word/vbaProject.bin) เรียบร้อยแล้ว", true)
				return
			if "vbaProject.bin" in line_text:
				_pending_flagged_line["Q3A"] = {"file_key": file_key, "line_index": line_index, "line_text": line_text}
				inspector_app.call("show_forensic_status", "พบไฟล์แฝงในโครงสร้างเอกสาร — ยืนยันเหตุผลในหน้าต่างข้อสันนิษฐาน", true)
				_open_deduction_or_confirm("Q3A", line_text)
			else:
				inspector_app.call("show_forensic_status", "ไฟล์ส่วนนี้เป็น XML โครงสร้างเอกสารมาตรฐาน ลองหาไฟล์ไบนารีที่ฝังสคริปต์ทำงานอัตโนมัติ", false)

func _open_deduction_or_confirm(topic_id: String, quote_text: String) -> void:
	if deduction_modal and deduction_modal.has_method("open_for_topic"):
		deduction_modal.z_as_relative = false
		deduction_modal.z_index = 345
		if bool(deduction_modal.call("open_for_topic", topic_id, quote_text)):
			return
	_on_deduction_confirmed(topic_id, 0)

func _on_deduction_confirmed(topic_id: String, wrong_attempts: int) -> void:
	var info: Dictionary = _pending_flagged_line.get(topic_id, {})
	var f_key: String = str(info.get("file_key", ""))
	var l_idx: int = int(info.get("line_index", -1))
	if inspector_app and not f_key.is_empty() and l_idx >= 0:
		inspector_app.call("mark_line_flagged", f_key, l_idx)

	var h_tier: int = _get_recorded_hint_tier(topic_id)
	match topic_id:
		"Q2A":
			if inspector_app:
				inspector_app.call("show_forensic_status", "✓ ยืนยันเวลาเริ่มเกิดเหตุ (19:02:10) สำเร็จ!", true)
			if h_tier > 0:
				_apply_hint_tier_to_puzzle("Q2A", h_tier)
			if event_log_puzzle and not event_log_puzzle.is_resolved:
				event_log_puzzle.start_puzzle()
				event_log_puzzle.attempt_count = wrong_attempts
				event_log_puzzle.submit_selection(&"19:02:10", {
					"selected_timestamp": "19:02:10",
					"hint_tier_reached": h_tier,
					"deduction_wrong_attempts": wrong_attempts
				})
			else:
				_on_event_log_puzzle_resolved()

		"Q2B":
			if inspector_app:
				inspector_app.call("show_forensic_status", "✓ ยืนยันโดเมนปลอม (@universcity.example) สำเร็จ!", true)
			if h_tier > 0:
				_apply_hint_tier_to_puzzle("Q2B", h_tier)
			if drive_history_puzzle and not drive_history_puzzle.is_resolved:
				drive_history_puzzle.start_puzzle()
				drive_history_puzzle.attempt_count = wrong_attempts
				drive_history_puzzle.submit_selection(&"report_final", {
					"selected_email": "mesasohot.sukj@universcity.example",
					"domain_checked": "universcity.example",
					"file_name": "report_final",
					"hint_tier_reached": h_tier,
					"deduction_wrong_attempts": wrong_attempts
				})
			else:
				_on_drive_history_puzzle_resolved()

		"Q3A":
			if inspector_app:
				inspector_app.call("show_forensic_status", "✓ ยืนยันพาหะ Macro (word/vbaProject.bin) สำเร็จ!", true)
			if h_tier > 0:
				_apply_hint_tier_to_puzzle("Q3A", h_tier)
			if macro_puzzle and not macro_puzzle.is_resolved:
				macro_puzzle.start_puzzle()
				macro_puzzle.attempt_count = wrong_attempts
				macro_puzzle.submit_selection(&"vba_project", {
					"inspected_component": "word/vbaProject.bin",
					"component_id": "vba_project",
					"file_name": "Report_Final.docx",
					"hint_tier_reached": h_tier,
					"deduction_wrong_attempts": wrong_attempts
				})
			else:
				_on_macro_puzzle_resolved()

func _on_decoder_app_executed(_mode_name: String, _input_text: String, output_text: String) -> void:
	if _decoding_complete:
		return
	var out_clean: String = output_text.strip_edges().replace("\"", "").replace("'", "").to_lower()
	var is_helper: bool = (out_clean == "office_update_helper" or "office_update_helper" in out_clean)
	var is_mode: bool = (out_clean == "file_wipe" or "file_wipe" in out_clean)
	if not is_helper and not is_mode:
		return

	var h_tier: int = _get_recorded_hint_tier("Q3B")
	if h_tier > 0:
		_apply_hint_tier_to_puzzle("Q3B", h_tier)

	if is_helper and not _helper_decoded:
		_helper_decoded = true
		if decoder_puzzle and decoder_puzzle.decode_stage == 0:
			decoder_puzzle.start_puzzle()
			decoder_puzzle.submit_puzzle("Office_Update_Helper")
		if not _mode_decoded and decoder_app and decoder_app.has_method("show_forensic_status"):
			decoder_app.call("show_forensic_status", "✓ ถอดรหัสชื่อ Office_Update_Helper สำเร็จ! (เหลือถอด rawMode ด้วย Hex -> ↑ Use Output -> Base64)", true)

	if is_mode and not _mode_decoded:
		_mode_decoded = true
		if not _helper_decoded and decoder_app and decoder_app.has_method("show_forensic_status"):
			decoder_app.call("show_forensic_status", "✓ ถอดรหัสโหมด FILE_WIPE สำเร็จ! (เหลือถอด rawTarget ด้วย Base64 เพื่อหาชื่อตัวแฝง)", true)

	_save_investigation_state()
	_refresh_case_board()

	if _helper_decoded and _mode_decoded and not _decoding_complete:
		if decoder_app and decoder_app.has_method("show_forensic_status"):
			decoder_app.call("show_forensic_status", "✓ ถอดรหัสครบทั้ง Office_Update_Helper และโหมด FILE_WIPE แล้ว!", true)
		_finish_direct_decoding()

func _finish_direct_decoding() -> void:
	if _decoding_complete:
		return
	if decoder_puzzle and not decoder_puzzle.is_resolved:
		if decoder_puzzle.decode_stage == 0:
			decoder_puzzle.start_puzzle()
			decoder_puzzle.submit_puzzle("Office_Update_Helper")
		decoder_puzzle.submit_puzzle("FILE_WIPE")
	if not _decoding_complete:
		_on_decoder_puzzle_resolved()

# ---------------------------------------------------------------------------
# Puzzle Resolution Callbacks & Case Board Progress Evaluation
# ---------------------------------------------------------------------------
func _on_hash_puzzle_resolved() -> void:
	if _hash_verified:
		return
	_hash_verified = true
	_hide_puzzles()
	if phone_panel:
		phone_panel.on_q1_hash_solved()
	_evaluate_case_progress()

func _on_event_log_puzzle_resolved() -> void:
	_event_log_verified = true
	_hide_puzzles()
	_evaluate_case_progress()

func _on_drive_history_puzzle_resolved() -> void:
	_drive_history_verified = true
	_hide_puzzles()
	_evaluate_case_progress()

func _on_macro_puzzle_resolved() -> void:
	_macro_inspected = true
	_hide_puzzles()
	_evaluate_case_progress()

func _on_decoder_puzzle_resolved() -> void:
	_helper_decoded = true
	_mode_decoded = true
	_decoding_complete = true
	_hide_puzzles()
	_evaluate_case_progress()

func _refresh_case_board() -> void:
	if case_board and case_board.has_method("update_case_progress"):
		case_board.call(
			"update_case_progress",
			_hash_verified,
			_event_log_verified,
			_drive_history_verified,
			_macro_inspected,
			_helper_decoded,
			_mode_decoded
		)

func _evaluate_case_progress() -> void:
	_save_investigation_state()
	_refresh_case_board()

	var q1_done: bool = _hash_verified
	var q2_done: bool = _event_log_verified and _drive_history_verified
	var q3_done: bool = _macro_inspected and _decoding_complete

	if q2_done and not _q2_reported:
		_q2_reported = true
		if phone_panel:
			phone_panel.on_q2_timeline_phishing_solved()

	if q3_done and not _q3_reported:
		_q3_reported = true
		if phone_panel:
			phone_panel.on_q3_macro_payload_solved()

	var inv = get_node_or_null("/root/InventoryManager")
	if q3_done and inv and inv.has_method("award_knowledge_note") and not inv.has_knowledge_note("note_malware_payload"):
		inv.award_knowledge_note("note_malware_payload", self)

	# Chain-of-Custody reminder if Q2 & Q3 are solved before Q1 (MD5 Hash)
	if q2_done and q3_done and not q1_done and not _chain_of_custody_reminded:
		_chain_of_custody_reminded = true
		if phone_panel:
			phone_panel.open_phone("chat")
			phone_panel.on_chain_of_custody_reminder()
		return

	# Full 3/3 Case Board Completion -> Breather dialogue + unlock return to PC (Scene 7A)
	if q1_done and q2_done and q3_done:
		if inv:
			inv.investigation_phase = 2
		if not _case_board_completed_sent:
			_case_board_completed_sent = true
			if phone_panel:
				phone_panel.open_phone("chat")
				phone_panel.on_case_board_completed_breather()
		if recovery_button:
			recovery_button.text = "กลับห้องนอนไปเข้า Safe Mode กู้เครื่อง PC ของเมย์ ➔"
		if completion_panel:
			completion_panel.show()
			completion_panel.move_to_front()

func _on_recovery_pressed() -> void:
	_save_investigation_state()
	var inv = get_node_or_null("/root/InventoryManager")
	if inv:
		inv.investigation_phase = 2
	var result: Error = get_tree().change_scene_to_file(SCENE_04_BEDROOM_PATH)
	if result != OK:
		push_error("Unable to load Scene 4 bedroom: %s" % result)

# ---------------------------------------------------------------------------
# Notebook Desktop & Window Management (Preserves notebook_screen.tscn intact)
# ---------------------------------------------------------------------------
func _hide_unnecessary_personal_apps() -> void:
	if not notebook_screen:
		return
	for node_name: String in ["Discord", "GGdisk", "MSword", "MenuDiscord", "MenuGGDisk", "MenuWord"]:
		var btn := notebook_screen.find_child(node_name, true, false) as Control
		if btn:
			btn.hide()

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

func _hide_puzzles() -> void:
	for pz in [hash_puzzle, event_log_puzzle, drive_history_puzzle, macro_puzzle, decoder_puzzle]:
		if pz:
			pz.hide()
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
	if not terminal_app:
		return
	var opened: bool = _open_taodam_window(terminal_app, "CMD", preload("res://assets/Icon32x32/script_text.png"))
	if opened and terminal_app.has_method("open_terminal"):
		terminal_app.open_terminal()

func _on_inspector_pressed() -> void:
	if not inspector_app:
		return
	_open_taodam_window(inspector_app, "Inspector", preload("res://assets/Icon32x32/eye.png"))

func _on_decoder_app_icon_pressed() -> void:
	if not decoder_app:
		return
	_open_taodam_window(decoder_app, "Decoder", preload("res://assets/Icon32x32/tools.png"))

func _on_ev_file_icon_pressed() -> void:
	if not ev_folder_app:
		return
	_open_taodam_window(ev_folder_app, "EV-01 (E:)", preload("res://assets/Icon32x32/folder_search.png"))

func _on_ev_file_inspect_requested(file_id: String) -> void:
	if inspector_app:
		_open_taodam_window(inspector_app, "Inspector", preload("res://assets/Icon32x32/eye.png"), true)
		if inspector_app.has_method("select_file"):
			inspector_app.select_file(file_id)

func _center_app_window(app_node: Control) -> void:
	if not app_node:
		return
	# Positioned cleanly below ForensicCaseBoard (y >= 76) and left of PhonePanel (x = 84..614)
	var target_size := Vector2(526, 350)
	var min_size := Vector2(460, 270)
	var target_pos := Vector2(84, 78)
	match app_node.name:
		"InspectorApp":
			target_size = Vector2(530, 392)
			min_size = Vector2(470, 295)
			target_pos = Vector2(82, 76)
		"DecoderApp":
			target_size = Vector2(526, 372)
			min_size = Vector2(460, 285)
			target_pos = Vector2(84, 82)
		"EvFolder":
			target_size = Vector2(526, 358)
			min_size = Vector2(475, 275)
			target_pos = Vector2(84, 78)
		"Terminal":
			target_size = Vector2(526, 316)
			min_size = Vector2(430, 230)
			target_pos = Vector2(86, 92)

	var vp_size: Vector2 = get_viewport_rect().size
	if vp_size.x < 400.0 or vp_size.y < 240.0:
		vp_size = Vector2(960, 540)
	target_size.x = minf(target_size.x, vp_size.x - 104.0)
	target_size.y = minf(target_size.y, vp_size.y - 114.0)
	target_pos.x = clampf(target_pos.x, 80.0, maxf(80.0, vp_size.x - target_size.x - 12.0))
	target_pos.y = clampf(target_pos.y, 74.0, maxf(74.0, vp_size.y - 30.0 - target_size.y - 6.0))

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
	if case_board:
		case_board.z_as_relative = false
		case_board.z_index = 18
	if phone_panel:
		phone_panel.z_as_relative = false
		phone_panel.z_index = 310
	if deduction_modal:
		deduction_modal.z_as_relative = false
		deduction_modal.z_index = 345
	if completion_panel:
		completion_panel.z_as_relative = false
		completion_panel.z_index = 350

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
	var all_3_done: bool = _hash_verified and _event_log_verified and _drive_history_verified and _macro_inspected and _decoding_complete
	inv.playground_state.save_taodam_scene06({
		"hash_verified": _hash_verified,
		"event_log_verified": _event_log_verified,
		"drive_history_verified": _drive_history_verified,
		"macro_inspected": _macro_inspected,
		"helper_decoded": _helper_decoded,
		"mode_decoded": _mode_decoded,
		"decoding_complete": _decoding_complete,
		"case_board_completed": all_3_done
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
	_decoding_complete = bool(s6.get("decoding_complete", false)) or (_helper_decoded and _mode_decoded)

	_q2_reported = _event_log_verified and _drive_history_verified
	_q3_reported = _macro_inspected and _decoding_complete
	_case_board_completed_sent = _hash_verified and _q2_reported and _q3_reported

	if inspector_app:
		if _event_log_verified and inspector_app.has_method("mark_line_flagged_by_pattern"):
			inspector_app.call("mark_line_flagged_by_pattern", "event_log", "19:02:10")
		if _drive_history_verified and inspector_app.has_method("mark_line_flagged_by_pattern"):
			inspector_app.call("mark_line_flagged_by_pattern", "drive_log", "universcity.example")
		if _macro_inspected and inspector_app.has_method("mark_line_flagged_by_pattern"):
			inspector_app.call("mark_line_flagged_by_pattern", "report_docx", "vbaProject.bin")

	if phone_panel:
		if _hash_verified:
			phone_panel.set_task_completed(PhonePanelTaoDam.TASK_Q1_ID, true)
		if _q2_reported:
			phone_panel.set_task_completed(PhonePanelTaoDam.TASK_Q2_ID, true)
		if _q3_reported:
			phone_panel.set_task_completed(PhonePanelTaoDam.TASK_Q3_ID, true)
		phone_panel.mark_task_unread(false)

func _leave_taodam_to_bedroom() -> void:
	_save_investigation_state()
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and _hash_verified and _event_log_verified and _drive_history_verified and _macro_inspected and _decoding_complete:
		inv.investigation_phase = 2
	var result: Error = GlobalSettings.change_scene_preloaded(get_tree(), SCENE_04_BEDROOM_PATH) if has_node("/root/GlobalSettings") else get_tree().change_scene_to_file(SCENE_04_BEDROOM_PATH)
	if result != OK:
		push_error("Unable to return to Scene 4 bedroom: %s (error %d)" % [SCENE_04_BEDROOM_PATH, result])
