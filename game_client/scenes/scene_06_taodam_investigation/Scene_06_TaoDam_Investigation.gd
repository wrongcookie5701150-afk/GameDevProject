extends Control

## Scene 6 - TaoDam Dark-Theme Forensic Case Board (v2.1 Quiet Investigation Overhaul):
## - Preserves notebook_screen.tscn strictly intact per AGENTS.md guardrail #1.
## - Separates Talking Phases (%StoryDialogueBox opening & 3/3 summary phone call) from Quiet Investigation
##   (legacy right-side PhonePanel stays hidden so there is zero chat clutter while analyzing evidence).
## - [Tab] opens/closes %UniversalItemPanel (Forensic Field Manual & collected items) anytime!
## - Hints come from May's own reasoning via %MayThoughtBubble (either after ~24s quiet idle or via taskbar "นึกเบาะแส").
## - Free "Exit" on taskbar lets the player step back to Scene 4 bedroom and return anytime with state preserved.

const SCENE_07_RECOVERY_PATH: String = "res://scenes/scene_07_recovery/Scene_07_Recovery.tscn"
const SCENE_04_BEDROOM_PATH: String = "res://scenes/scene_04_investigation_intro/Scene_04_Investigation_Intro.tscn"
const EXPECTED_REPORT_MD5: String = "7d4a2b6e1f0c3a8e9d5b7a1c4e2f6a8b"
const SettingsAppClass = preload("res://ui/os_simulation/Application/taodam_settings_app.gd")

const IDLE_BUBBLE_SEC: float = 24.0

const HINT_TIERS: Dictionary = {
	"Q1": [
		"ก่อนเชื่อถือไฟล์หลักฐาน ต้องพิสูจน์ว่าค่า MD5 Hash ของไฟล์ตรงกับบัญชีคุมหลักฐานต้นฉบับนะ...",
		"ลองดูค่า MD5 ต้นฉบับในไฟล์ Evidence_Manifest.txt แล้วเปิดกระเป๋า [Tab] ดูรูปแบบคำสั่งตรวจ Hash ใน 'คู่มือภาคสนาม'",
		"เปิดแอป CMD แล้วพิมพ์คำสั่ง certutil -hashfile Report_Final.docx MD5 ดูเลย!"
	],
	"Q2A": [
		"เวลาที่มัลแวร์เริ่มทำงาน คือวินาทีที่เราเผลอเปิดรันเอกสารต้องสงสัย ไม่ใช่ตอนดาวน์โหลดนะ...",
		"ลองเปิดแอป Inspector เข้าโฟลเดอร์ Logs -> Windows_Event_Log.txt แล้วหาเวลาเริ่มโปรเซสโปรแกรมเอกสาร",
		"ใน Windows_Event_Log.txt คลิกบรรทัดเวลา 19:02:10 (WINWORD.EXE \"Report_Final.docx\") แล้วกด 'ปักหมุดเบาะแส' เลย!"
	],
	"Q2B": [
		"คนร้ายมักจดโดเมนอีเมลสะกดคล้ายของจริงหลอกตา (Typosquatting) ลองเทียบตัวสะกดอีเมลผู้ส่งทีละตัวดูสิ...",
		"เปิดแอป Inspector เข้าโฟลเดอร์ Logs -> Drive_Activity.log เพื่อเทียบตัวสะกดอีเมลคนที่แชร์ไฟล์มา",
		"ใน Drive_Activity.log คลิกบรรทัด 18:58 ที่ส่งจาก mesasohot.sukj@universcity.example แล้วกด 'ปักหมุดเบาะแส' เลย!"
	],
	"Q3A": [
		"เอกสาร .docx ปกติมีแค่ XML ถ้ามีโค้ดแฝงรันอัตโนมัติ ต้องมีไฟล์ไบนารีของมาโครซ่อนอยู่ในแพ็กเกจแน่ๆ...",
		"เปิดแอป Inspector เข้าโฟลเดอร์ Documents -> Report_Final.docx แล้วดูรายชื่อไฟล์ใต้หัวข้อ [PACKAGE CONTENTS]",
		"ใน Report_Final.docx คลิกบรรทัด word/vbaProject.bin แล้วกด 'ปักหมุดเบาะแส' เลย!"
	],
	"Q3B": [
		"สคริปต์มาโครมักพรางชื่อเพย์โหลดและโหมดทำลายด้วยรหัส Base64 หรือ Hex ซ้อนกัน...",
		"ลองดูค่า rawTarget กับ rawMode ใน Documents/vba_extracted_macro.vba แล้วนำมาใส่ในแอป Decoder ดูนะ",
		"ในแอป Decoder ถอด T2ZmaWNlX1VwZGF0ZV9IZWxwZXI= ด้วย Base64 และถอด 526B6c4D5256395853564246 ด้วย Hex -> ^ Use Output -> Base64!"
	]
}

@onready var notebook_screen: Control = $CanvasLayer/NotebookScreen
@onready var case_board: Control = %ForensicCaseBoard
@onready var deduction_modal: Control = %EvidenceDeductionModal
@onready var phone_panel: Control = get_node_or_null("%PhonePanel") as Control
@onready var terminal_app: TerminalApp = get_node_or_null("CanvasLayer/Terminal") as TerminalApp
@onready var may_thought_bubble: Control = notebook_screen.get_node_or_null("MayThoughtBubble") as Control if (notebook_screen and notebook_screen.get_node_or_null("MayThoughtBubble")) else %MayThoughtBubble
@onready var universal_item_panel: Control = %UniversalItemPanel
@onready var story_dialogue_box: PanelContainer = %StoryDialogueBox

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
var _pending_flagged_line: Dictionary = {}
var _local_hint_tiers: Dictionary = {}
var _idle_timer: float = 0.0
var _inspector_opened_once: bool = false
var _inspector_blink_timer: float = 0.0


func _ready() -> void:
	if has_node("/root/GlobalSettings") and GlobalSettings.has_method("unlock_story_scene"):
		GlobalSettings.unlock_story_scene(5)
	for tid: String in ["T06", "T07", "T08", "T09", "T10", "T11"]:
		if not TelemetryManager.active_timers.has(tid):
			TelemetryManager.start_task_timer(tid)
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
	if phone_panel:
		phone_panel.hide()
	if universal_item_panel and universal_item_panel.has_method("set_call_march_visible"):
		universal_item_panel.call("set_call_march_visible", false)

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

	_setup_isolated_notebook_state()
	_hide_unnecessary_personal_apps()
	_connect_app_icons()
	_setup_layer_hierarchy()
	_setup_taskbar_utility_buttons()

	hash_puzzle.puzzle_resolved.connect(_on_hash_puzzle_resolved)
	event_log_puzzle.puzzle_resolved.connect(_on_event_log_puzzle_resolved)
	drive_history_puzzle.puzzle_resolved.connect(_on_drive_history_puzzle_resolved)
	macro_puzzle.puzzle_resolved.connect(_on_macro_puzzle_resolved)
	decoder_puzzle.all_decoding_complete.connect(_on_decoder_puzzle_resolved)

	if recovery_button and not recovery_button.pressed.is_connected(_on_recovery_pressed):
		recovery_button.pressed.connect(_on_recovery_pressed)

	_restore_investigation_state()
	_refresh_case_board()

	# Open EV-01 Explorer cleanly below Case Board
	_open_taodam_window(ev_folder_app, "EV-01 (E:)", preload("res://assets/Icon32x32/folder_search.png"), true)

	if not _case_board_completed_sent and not _get_story_flag("scene06_intro_dialogue_done"):
		_set_story_flag("scene06_intro_dialogue_done", true)
		_play_opening_monologue()


func _process(delta: float) -> void:
	if not _inspector_opened_once and is_instance_valid(inspector_icon):
		_inspector_blink_timer += delta
		if _inspector_blink_timer >= 5.0:
			_inspector_blink_timer = 0.0
			_pulse_inspector_icon()

	if _case_board_completed_sent:
		return
	if (universal_item_panel and universal_item_panel.visible) or (deduction_modal and deduction_modal.visible):
		_idle_timer = 0.0
		return
	_idle_timer += delta
	if _idle_timer >= IDLE_BUBBLE_SEC:
		_idle_timer = 0.0
		_show_gentle_idle_thought()


func _pulse_inspector_icon() -> void:
	if not is_instance_valid(inspector_icon):
		return
	inspector_icon.pivot_offset = inspector_icon.size * 0.5
	var tw := create_tween()
	tw.tween_property(inspector_icon, "modulate", Color(1.0, 0.88, 0.38, 1.0), 0.16)
	tw.parallel().tween_property(inspector_icon, "scale", Vector2(1.14, 1.14), 0.16)
	tw.tween_property(inspector_icon, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.18)
	tw.parallel().tween_property(inspector_icon, "scale", Vector2.ONE, 0.18)
	tw.tween_property(inspector_icon, "modulate", Color(1.0, 0.88, 0.38, 1.0), 0.16)
	tw.parallel().tween_property(inspector_icon, "scale", Vector2(1.10, 1.10), 0.16)
	tw.tween_property(inspector_icon, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.18)
	tw.parallel().tween_property(inspector_icon, "scale", Vector2.ONE, 0.18)


func _input(event: InputEvent) -> void:
	if (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed):
		_idle_timer = 0.0


func _play_opening_monologue() -> void:
	if story_dialogue_box:
		story_dialogue_box.hide()
	_show_may_thought("เปิดเต่าดำพร้อม EV-01 แล้ว! ลองเปิด Inspector เริ่มตรวจไฟล์หลักฐานได้เลย", "normal")


func _show_may_thought(text: String, emotion: String = "confuse") -> void:
	if may_thought_bubble and may_thought_bubble.has_method("show_thought"):
		may_thought_bubble.call("show_thought", text, 7.0, emotion)


func _show_gentle_idle_thought() -> void:
	if not _inspector_opened_once:
		_show_may_thought("ลองกดเปิดแอป Inspector เพื่อเริ่มตรวจไฟล์หลักฐานใน EV-01 ได้เลยนะ!", "confuse")
		return
	var topic_id: String = _detect_target_hint_topic()
	if topic_id.is_empty():
		return
	var tiers: Array = HINT_TIERS.get(topic_id, [])
	if not tiers.is_empty():
		_show_may_thought(str(tiers[0]), "confuse")


func _disable_puzzle_auto_highlights() -> void:
	for pz in [hash_puzzle, event_log_puzzle, drive_history_puzzle, macro_puzzle, decoder_puzzle]:
		if pz and "idle_highlight_seconds" in pz:
			pz.idle_highlight_seconds = 0.0


func _unhandled_input(event: InputEvent) -> void:
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused and (focused is LineEdit or focused is TextEdit):
		return

	if event.is_action_pressed("Exit") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Q):
		if deduction_modal and deduction_modal.visible and deduction_modal.has_method("cancel_modal"):
			deduction_modal.call("cancel_modal")
			get_viewport().set_input_as_handled()
			return
		if universal_item_panel and universal_item_panel.visible and universal_item_panel.has_method("close_panel"):
			universal_item_panel.call("close_panel")
			get_viewport().set_input_as_handled()
			return
		_hide_puzzles()
		get_viewport().set_input_as_handled()
		return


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
# On-Demand 3-Tier Hints via May's Thought Bubble (Logs hint_tier_reached)
# ---------------------------------------------------------------------------
func _detect_target_hint_topic() -> String:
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
		_show_may_thought("เราไขครบทั้ง 3 ประเด็นแล้ว! กดปุ่ม Exit ออกจากโน้ตบุ๊กเต่าดำได้เลย", "smile")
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
	if not tiers.is_empty():
		var msg: String = str(tiers[clampi(next_tier - 1, 0, tiers.size() - 1)])
		_show_may_thought("%s" % msg, "confuse")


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
		if _get_recorded_hint_tier("Q1") > 0:
			_apply_hint_tier_to_puzzle("Q1", _get_recorded_hint_tier("Q1"))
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
				inspector_app.call("show_forensic_status", "พบเบาะแสเวลา 19:02:10 - ยืนยันเหตุผลในหน้าต่างข้อสันนิษฐาน", true)
				_open_deduction_or_confirm("Q2A", line_text)
			else:
				inspector_app.call("show_forensic_status", "บรรทัดนี้ยังไม่ใช่จุดเริ่มต้นที่ผู้ใช้เปิดไฟล์เอกสารต้องสงสัย ลองสังเกตเวลาเริ่มรันโปรแกรมเอกสาร", false)

		"drive_log":
			if _drive_history_verified:
				inspector_app.call("show_forensic_status", "ยืนยันโดเมนปลอม (@universcity.example) เรียบร้อยแล้ว", true)
				return
			if "universcity.example" in line_text or "mesasohot" in line_text:
				_pending_flagged_line["Q2B"] = {"file_key": file_key, "line_index": line_index, "line_text": line_text}
				inspector_app.call("show_forensic_status", "พบบัญชีต้องสงสัย - ยืนยันเหตุผลในหน้าต่างข้อสันนิษฐาน", true)
				_open_deduction_or_confirm("Q2B", line_text)
			else:
				inspector_app.call("show_forensic_status", "บรรทัดนี้เป็นบัญชีปกติหรือการซิงค์ในเครื่อง ลองเทียบตัวสะกดอีเมลผู้ส่งแต่ละบรรทัด", false)

		"report_docx":
			if _macro_inspected:
				inspector_app.call("show_forensic_status", "ยืนยันพาหะ Macro (word/vbaProject.bin) เรียบร้อยแล้ว", true)
				return
			if "vbaProject.bin" in line_text:
				_pending_flagged_line["Q3A"] = {"file_key": file_key, "line_index": line_index, "line_text": line_text}
				inspector_app.call("show_forensic_status", "พบไฟล์แฝงในโครงสร้างเอกสาร - ยืนยันเหตุผลในหน้าต่างข้อสันนิษฐาน", true)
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
				inspector_app.call("show_forensic_status", "[OK] ยืนยันเวลาเริ่มเกิดเหตุ (19:02:10) สำเร็จ!", true)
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
				inspector_app.call("show_forensic_status", "[OK] ยืนยันโดเมนปลอม (@universcity.example) สำเร็จ!", true)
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
				inspector_app.call("show_forensic_status", "[OK] ยืนยันพาหะ Macro (word/vbaProject.bin) สำเร็จ!", true)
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
			decoder_app.call("show_forensic_status", "[OK] ถอดรหัสชื่อ Office_Update_Helper สำเร็จ! (เหลือถอด rawMode ด้วย Hex -> ^ Use Output -> Base64)", true)

	if is_mode and not _mode_decoded:
		_mode_decoded = true
		if not _helper_decoded and decoder_app and decoder_app.has_method("show_forensic_status"):
			decoder_app.call("show_forensic_status", "[OK] ถอดรหัสโหมด FILE_WIPE สำเร็จ! (เหลือถอด rawTarget ด้วย Base64 เพื่อหาชื่อตัวแฝง)", true)

	_save_investigation_state()
	_refresh_case_board()

	if _helper_decoded and _mode_decoded and not _decoding_complete:
		if decoder_app and decoder_app.has_method("show_forensic_status"):
			decoder_app.call("show_forensic_status", "[OK] ถอดรหัสครบทั้ง Office_Update_Helper และโหมด FILE_WIPE แล้ว!", true)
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
	_show_may_thought("[OK] Q1 ผ่าน! ค่า MD5 ตรงกับ Manifest เป๊ะ หลักฐานในแฟลชไดรฟ์ไม่ถูกดัดแปลงแน่นอน", "smile")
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
		_show_may_thought("[OK] Q2 ครบแล้ว! อีเมลปลอม @universcity.example แชร์ไฟล์มา แล้วเราเปิดรันตอน 19:02:10 น.", "smile")

	if q3_done and not _q3_reported:
		_q3_reported = true
		_show_may_thought("[OK] Q3 ครบแล้ว! มาโคร word/vbaProject.bin ฝัง Task ชื่อ Office_Update_Helper โหมด FILE_WIPE!", "smile")

	var inv = get_node_or_null("/root/InventoryManager")
	if q3_done and inv and inv.has_method("add_panel_item") and not inv.has_panel_item("note_malware_payload"):
		inv.call("add_panel_item", "note_malware_payload")

	if q2_done and q3_done and not q1_done and not _chain_of_custody_reminded:
		_chain_of_custody_reminded = true
		_show_may_thought("เจอทั้งต้นตอกับเพย์โหลดแล้ว! แต่เหลือ Q1 - ต้องเปิด CMD ตรวจค่า MD5 Hash ยืนยันความสมบูรณ์ของหลักฐานก่อนสรุปคดีนะ", "confuse")
		return

	if q1_done and q2_done and q3_done:
		if inv:
			inv.investigation_phase = 2
			if "playground_state" in inv and inv.playground_state and inv.playground_state.has_method("set_story_flag"):
				inv.playground_state.call("set_story_flag", "scene06_debrief_pending", true)
		_save_investigation_state()
		if not _case_board_completed_sent:
			_case_board_completed_sent = true
			_show_may_thought("[OK] เก็บหลักฐานครบทั้ง 3 ประเด็นแล้ว! กดปุ่ม Exit ออกจากโน้ตบุ๊กเต่าดำไปคุยกับพี่มาร์ชได้เลย", "smile")


func _play_case_complete_dialogue_then_show_modal() -> void:
	if story_dialogue_box and story_dialogue_box.has_method("play_sequence"):
		story_dialogue_box.call("play_sequence", [
			{
				"speaker": "เมย์ (โทรอัปเดตพี่มาร์ช)",
				"character": "may",
				"emotion": "smile",
				"text": "พี่มาร์ชคะ! หนูแกะบนเต่าดำครบแล้วค่ะ ไฟล์ส่งมาจากโดเมนปลอม @universcity.example รันมาโครตอน 19:02:10 ฝังตัวชื่อ Office_Update_Helper โหมด FILE_WIPE ค่ะ!"
			},
			{
				"speaker": "พี่มาร์ช (สายโทรศัพท์)",
				"character": "march",
				"emotion": "smile",
				"text": "เก่งมากเมย์! รู้ชื่อทั้ง Task และไฟล์เพย์โหลดชัดเจนแล้ว ทีนี้กลับไปเปิดคอมหลักใน 'Safe Mode' ลบ Scheduled Task ลบไฟล์ใน AppData แล้วค่อยกู้ Backup เวอร์ชันก่อน 19:02 น. ได้เลย!"
			}
		], Callable(self, "_show_completion_modal"))
	else:
		_show_completion_modal()


func _show_completion_modal() -> void:
	if recovery_button:
		recovery_button.text = "กลับห้องนอนไปเข้า Safe Mode กู้เครื่อง PC ของเมย์ >"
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
		wifi_tray_btn.text = "Isolated"
	var wifi_status_lbl: Label = notebook_screen.find_child("WifiStatusLabel", true, false) as Label
	if wifi_status_lbl:
		wifi_status_lbl.text = "สถานะ: Isolated Lab (ตัดขาดเครือข่ายภายนอก)"
		wifi_status_lbl.add_theme_color_override("font_color", Color(0.95, 0.35, 0.35, 1.0))
	var ssid_lbl: Label = notebook_screen.find_child("SSIDLabel", true, false) as Label
	if ssid_lbl:
		ssid_lbl.text = "เครือข่าย: Offline Forensic Environment"
	var wifi_toggle_btn: Button = notebook_screen.find_child("WifiToggleBtn", true, false) as Button
	if wifi_toggle_btn:
		wifi_toggle_btn.text = "ล็อกโหมด Isolated ถาวร"
		wifi_toggle_btn.disabled = true
		wifi_toggle_btn.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN
	var wifi_sync_lbl: Label = notebook_screen.find_child("WifiCloudSyncLabel", true, false) as Label
	if wifi_sync_lbl:
		wifi_sync_lbl.text = "CloudSync: ปิดการทำงาน (Isolated)"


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
	_inspector_opened_once = true
	if is_instance_valid(inspector_icon):
		inspector_icon.modulate = Color(1, 1, 1, 1)
		inspector_icon.scale = Vector2.ONE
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
	# Spacious layout across 960x540 now that right-side PhonePanel is hidden!
	var target_size := Vector2(680, 386)
	var min_size := Vector2(520, 290)
	var target_pos := Vector2(106, 78)
	match app_node.name:
		"InspectorApp":
			target_size = Vector2(740, 410)
			min_size = Vector2(540, 300)
			target_pos = Vector2(96, 76)
		"DecoderApp":
			target_size = Vector2(690, 392)
			min_size = Vector2(520, 290)
			target_pos = Vector2(114, 80)
		"EvFolder":
			target_size = Vector2(640, 368)
			min_size = Vector2(500, 280)
			target_pos = Vector2(92, 78)
		"Terminal":
			target_size = Vector2(660, 336)
			min_size = Vector2(480, 240)
			target_pos = Vector2(120, 92)

	var vp_size: Vector2 = get_viewport_rect().size
	if vp_size.x < 400.0 or vp_size.y < 240.0:
		vp_size = Vector2(960, 540)
	target_size.x = minf(target_size.x, vp_size.x - 104.0)
	target_size.y = minf(target_size.y, vp_size.y - 114.0)
	target_pos.x = clampf(target_pos.x, 82.0, maxf(82.0, vp_size.x - target_size.x - 16.0))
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
	if may_thought_bubble:
		may_thought_bubble.z_as_relative = false
		may_thought_bubble.z_index = 330
	if universal_item_panel:
		universal_item_panel.z_as_relative = false
		universal_item_panel.z_index = 340
	if deduction_modal:
		deduction_modal.z_as_relative = false
		deduction_modal.z_index = 345
	if completion_panel:
		completion_panel.z_as_relative = false
		completion_panel.z_index = 350
	if story_dialogue_box:
		story_dialogue_box.z_as_relative = false
		story_dialogue_box.z_index = 365


func _setup_taskbar_utility_buttons() -> void:
	if not notebook_screen:
		return
	var taskbar_hbox: HBoxContainer = notebook_screen.find_child("TaskbarHBox", true, false) as HBoxContainer
	if not taskbar_hbox:
		var tabs := _get_taskbar_tabs()
		if tabs and tabs.get_parent() is HBoxContainer:
			taskbar_hbox = tabs.get_parent() as HBoxContainer
	if not taskbar_hbox:
		return

	var thai_font: FontFile = load("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")
	var wifi_btn := taskbar_hbox.find_child("WifiTrayButton", true, false)

	if not taskbar_hbox.has_node("ThinkHintBtn"):
		var hint_btn := Button.new()
		hint_btn.name = "ThinkHintBtn"
		hint_btn.text = "นึกเบาะแส"
		hint_btn.tooltip_text = "ให้เมย์ช่วยทบทวนแนวคิดของประเด็นที่กำลังสืบอยู่ (3 ระดับ)"
		hint_btn.custom_minimum_size = Vector2(88, 24)
		hint_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if thai_font:
			hint_btn.add_theme_font_override("font", thai_font)
		hint_btn.add_theme_font_size_override("font_size", 11)
		var h_sb := StyleBoxFlat.new()
		h_sb.bg_color = Color(0.16, 0.25, 0.38, 0.95)
		h_sb.border_color = Color(0.38, 0.72, 0.98, 0.85)
		h_sb.set_border_width_all(1)
		h_sb.set_corner_radius_all(4)
		h_sb.content_margin_left = 7.0
		h_sb.content_margin_right = 7.0
		hint_btn.add_theme_stylebox_override("normal", h_sb)
		hint_btn.add_theme_stylebox_override("hover", h_sb)
		hint_btn.add_theme_stylebox_override("pressed", h_sb)
		hint_btn.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0, 1.0))
		hint_btn.pressed.connect(_on_hint_requested)
		taskbar_hbox.add_child(hint_btn)
		if wifi_btn and wifi_btn.get_parent() == taskbar_hbox:
			taskbar_hbox.move_child(hint_btn, wifi_btn.get_index())

	if not taskbar_hbox.has_node("TaoDamItemsBtn"):
		var items_btn := Button.new()
		items_btn.name = "TaoDamItemsBtn"
		items_btn.text = "กระเป๋า [Tab]"
		items_btn.tooltip_text = "เปิด/ปิดกระเป๋าไอเทมและคู่มือภาคสนาม [Tab]"
		items_btn.custom_minimum_size = Vector2(90, 24)
		items_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if thai_font:
			items_btn.add_theme_font_override("font", thai_font)
		items_btn.add_theme_font_size_override("font_size", 11)
		var i_sb := StyleBoxFlat.new()
		i_sb.bg_color = Color(0.18, 0.22, 0.31, 0.95)
		i_sb.border_color = Color(0.45, 0.56, 0.72, 0.85)
		i_sb.set_border_width_all(1)
		i_sb.set_corner_radius_all(4)
		i_sb.content_margin_left = 7.0
		i_sb.content_margin_right = 7.0
		items_btn.add_theme_stylebox_override("normal", i_sb)
		items_btn.add_theme_stylebox_override("hover", i_sb)
		items_btn.add_theme_stylebox_override("pressed", i_sb)
		items_btn.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0, 1.0))
		items_btn.pressed.connect(func() -> void:
			if universal_item_panel and universal_item_panel.has_method("toggle_panel"):
				universal_item_panel.call("toggle_panel")
		)
		taskbar_hbox.add_child(items_btn)
		if wifi_btn and wifi_btn.get_parent() == taskbar_hbox:
			taskbar_hbox.move_child(items_btn, wifi_btn.get_index())

	if not taskbar_hbox.has_node("ExitTaoDamBtn"):
		var exit_btn := Button.new()
		exit_btn.name = "ExitTaoDamBtn"
		exit_btn.text = "Exit"
		exit_btn.tooltip_text = "ออกจากหน้าจอเต่าดำกลับห้องนอนได้ทุกเมื่อ (บันทึกความคืบหน้าอัตโนมัติ)"
		exit_btn.custom_minimum_size = Vector2(56, 24)
		exit_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if thai_font:
			exit_btn.add_theme_font_override("font", thai_font)
		exit_btn.add_theme_font_size_override("font_size", 11)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.55, 0.16, 0.18, 0.95)
		sb.set_corner_radius_all(4)
		sb.content_margin_left = 8.0
		sb.content_margin_right = 8.0
		var sb_h := sb.duplicate() as StyleBoxFlat
		sb_h.bg_color = Color(0.78, 0.18, 0.20, 1.0)
		exit_btn.add_theme_stylebox_override("normal", sb)
		exit_btn.add_theme_stylebox_override("hover", sb_h)
		exit_btn.add_theme_stylebox_override("pressed", sb)
		exit_btn.add_theme_color_override("font_color", Color(1, 1, 1, 1))
		exit_btn.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
		exit_btn.pressed.connect(_leave_taodam_to_bedroom)
		taskbar_hbox.add_child(exit_btn)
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


func _leave_taodam_to_bedroom() -> void:
	_save_investigation_state()
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and _hash_verified and _event_log_verified and _drive_history_verified and _macro_inspected and _decoding_complete:
		inv.investigation_phase = 2
	var result: Error = GlobalSettings.change_scene_preloaded(get_tree(), SCENE_04_BEDROOM_PATH) if has_node("/root/GlobalSettings") else get_tree().change_scene_to_file(SCENE_04_BEDROOM_PATH)
	if result != OK:
		push_error("Unable to return to Scene 4 bedroom: %s (error %d)" % [SCENE_04_BEDROOM_PATH, result])


func _get_story_flag(flag_name: String) -> bool:
	var inv := get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state and inv.playground_state.has_method("get_story_flag"):
		return bool(inv.playground_state.call("get_story_flag", flag_name, false))
	return false


func _set_story_flag(flag_name: String, val: bool) -> void:
	var inv := get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state and inv.playground_state.has_method("set_story_flag"):
		inv.playground_state.call("set_story_flag", flag_name, val)
