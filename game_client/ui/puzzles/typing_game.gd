class_name TypingGamePuzzle
extends BasePuzzleUI

signal scene_completion_requested

const TARGET_TEXT: String = "Cybersecurity protects people systems and information from malicious software and unsafe attachments."

const FONT_THAI_REG: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")
const FONT_THAI_BOLD: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Bold.ttf")
const FONT_MONO: FontFile = preload("res://assets/fonts/Share_Tech_Mono/ShareTechMono-Regular.ttf")

const WORD_ASSESSMENT_PAPER_SCROLL_SCENE: PackedScene = preload("res://ui/puzzles/components/word_assessment_paper_scroll.tscn")
const WORD_DOC_HEADER_SCENE: PackedScene = preload("res://ui/puzzles/components/word_doc_header.tscn")
const WORD_SUBMIT_FOOTER_SCENE: PackedScene = preload("res://ui/puzzles/components/word_submit_footer.tscn")
const WORD_DROPDOWN_ROW_SCENE: PackedScene = preload("res://ui/puzzles/components/word_dropdown_row.tscn")

const ICON_INFO: Texture2D = preload("res://assets/Icon32x32/information.png")
const ICON_WARN: Texture2D = preload("res://assets/Icon32x32/warning.png")
const ICON_DISK: Texture2D = preload("res://assets/Icon32x32/disk.png")
const ICON_TOOL: Texture2D = preload("res://assets/Icon32x32/tools.png")
const ICON_FOLDER: Texture2D = preload("res://assets/Icon32x32/folder.png")
const ICON_SEARCH: Texture2D = preload("res://assets/Icon32x32/folder_search.png")
const ICON_LOCK: Texture2D = preload("res://assets/Icon32x32/lock.png")
const ICON_CHECK: Texture2D = preload("res://assets/Icon32x32/checkmark.png")

# ---------------------------------------------------------------------------
# ส่วนที่ 1: ติ๊กเลือกสัญญาณของมัลแวร์ / ภัยคุกคามพื้นฐาน (เลือก 3 ข้อ = 3 คะแนน)
# ---------------------------------------------------------------------------
const PART1_MALWARE_OPTIONS: Array[Dictionary] = [
	{
		"id": "macro_prompt",
		"text": "ไฟล์แนบจากผู้ส่งที่ไม่คุ้นเคยเด้งเตือนให้กดเปิดสคริปต์อัตโนมัติ (Enable Macro / Content) ก่อนอ่านเนื้อหา",
		"is_correct": true
	},
	{
		"id": "spoof_domain",
		"text": "ได้รับอีเมลเร่งด่วนให้คลิกลิงก์ล็อกอิน แต่ชื่อโดเมนหลังเครื่องหมาย @ สะกดผิดเพี้ยนจากของจริงเล็กน้อย",
		"is_correct": true
	},
	{
		"id": "odd_behavior",
		"text": "คอมพิวเตอร์เปิดหน้าต่างแปลกปลอมเอง ไฟล์เอกสารเสียหายเปิดไม่ได้ และมีโปรเซสไม่รู้จักทำงานเบื้องหลัง",
		"is_correct": true
	},
	{
		"id": "normal_os_update",
		"text": "ระบบปฏิบัติการแจ้งเตือนให้อัปเดตแพตช์ความปลอดภัยตามรอบปกติผ่านเมนูการตั้งค่าของระบบ",
		"is_correct": false
	},
	{
		"id": "cloud_version_view",
		"text": "การเปิดดูประวัติการแก้ไขเอกสาร (Version History) บนพื้นที่คลาวด์ส่วนตัวที่ล็อกอินไว้",
		"is_correct": false
	},
	{
		"id": "verified_share",
		"text": "การส่งไฟล์รูปภาพและเอกสารให้เพื่อนร่วมงานผ่านช่องทางที่ยืนยันตัวตนผู้รับเรียบร้อยแล้ว",
		"is_correct": false
	}
]

# ---------------------------------------------------------------------------
# ส่วนที่ 2: ลากวางจับคู่คำศัพท์ภัยคุกคาม 3 ตัว กับความหมาย (3 คะแนน)
# (Typosquatting, Phishing, Ransomware)
# ---------------------------------------------------------------------------
const PART2_MATCH_SLOTS: Array[Dictionary] = [
	{
		"expected_id": "typosquatting",
		"definition": "การจดชื่อเว็บไซต์หรือโดเมนอีเมลให้สะกดคล้ายของจริง (เช่น สลับหรือเพิ่มตัวอักษร) เพื่อหลอกให้ผู้ใช้เข้าใจผิด"
	},
	{
		"expected_id": "phishing",
		"definition": "การปลอมแปลงอีเมลหรือข้อความเป็นบุคคล/หน่วยงานที่น่าเชื่อถือ เพื่อหลอกให้คลิกลิงก์ โหลดไฟล์ หรือกรอกข้อมูลสำคัญ"
	},
	{
		"expected_id": "ransomware",
		"definition": "มัลแวร์ที่เข้าล็อกหรือเข้ารหัสไฟล์ข้อมูลบนเครื่องของเหยื่อจนเปิดใช้งานไม่ได้ เพื่อข่มขู่หรือเรียกค่าไถ่"
	}
]

const PART2_TERM_POOL: Array[Dictionary] = [
	{"id": "typosquatting", "short": "Typosquatting (การเลียนแบบชื่อโดเมน)"},
	{"id": "phishing", "short": "Phishing (การหลอกลวงผ่านอีเมล/ข้อความ)"},
	{"id": "ransomware", "short": "Ransomware (มัลแวร์เรียกค่าไถ่)"}
]

# ---------------------------------------------------------------------------
# ส่วนที่ 3: ความรู้พื้นฐานด้านการสำรองข้อมูล (Backup - 4 คะแนน: 2 Dropdown + 2 CheckBox)
# ---------------------------------------------------------------------------
const PART3_DROPDOWN_QUESTIONS: Array[Dictionary] = [
	{
		"blank_id": 1,
		"label": "ข้อ 3.1 เป้าหมายหลักของการสำรองข้อมูล (Data Backup) คือข้อใด?",
		"correct_id": "restore_copy",
		"options": [
			["-- เลือกคำตอบ --", ""],
			["เก็บสำเนาไฟล์สำคัญไว้อีกแหล่งหนึ่ง เพื่อให้กู้คืนมาใช้งานได้เมื่อเครื่องพังหรือไฟล์เสียหาย", "restore_copy"],
			["ช่วยให้คอมพิวเตอร์ประมวลผลเกมและโปรแกรมกราฟิกได้เร็วขึ้นสองเท่า", "speed_boost"],
			["ช่วยลบประวัติการเข้าเว็บไซต์และคุกกี้ออกจากเบราว์เซอร์โดยอัตโนมัติ", "clear_history"],
			["ทำให้ไม่ต้องตั้งรหัสผ่านหรืออัปเดตโปรแกรมป้องกันไวรัสอีกต่อไป", "no_password"]
		]
	},
	{
		"blank_id": 2,
		"label": "ข้อ 3.2 หากสงสัยว่าเครื่องติดมัลแวร์ ควรทำอย่างไรกับอุปกรณ์สำรองข้อมูลหรือการซิงค์คลาวด์?",
		"correct_id": "pause_isolate",
		"options": [
			["-- เลือกคำตอบ --", ""],
			["หยุดการซิงค์และถอดอุปกรณ์สำรองออกก่อน เพื่อไม่ให้ไฟล์ที่เสียหายไปทับข้อมูลสำรองที่ดี", "pause_isolate"],
			["สั่งซิงค์ไฟล์ทั้งหมดขึ้นคลาวด์ทันทีเพื่อให้ไฟล์ที่เสียหายถูกอัปเดตครบทุกอุปกรณ์", "sync_all"],
			["เสียบแฟลชไดรฟ์สำรองข้อมูลทุกอันเข้ากับเครื่องที่มีปัญหาเพื่อคัดลอกไฟล์ออกพร้อมกัน", "plug_all_usb"],
			["ฟอร์แมตพื้นที่สำรองข้อมูลบนคลาวด์ทิ้งทั้งหมดก่อนเริ่มตรวจสอบเครื่อง", "format_cloud"]
		]
	}
]

const PART3_BACKUP_CHECKS: Array[Dictionary] = [
	{
		"id": "multi_place",
		"text": "เก็บสำเนาไฟล์สำคัญแยกไว้มากกว่า 1 แหล่ง (เช่น บนเครื่อง และแยกเก็บบน Flashdrive หรือ Cloud)",
		"is_correct": true
	},
	{
		"id": "regular_verify",
		"text": "สำรองข้อมูลสำคัญเป็นประจำ และทดสอบเป็นระยะว่าไฟล์สำรองสามารถนำกลับมาเปิดใช้งานได้จริง",
		"is_correct": true
	},
	{
		"id": "same_drive_only",
		"text": "คัดลอกไฟล์ซ้ำไว้หลายโฟลเดอร์บนฮาร์ดดิสก์ลูกเดิมเพียงเครื่องเดียวก็ปลอดภัยแล้ว",
		"is_correct": false
	},
	{
		"id": "always_plugged_overwrite",
		"text": "เสียบแฟลชไดรฟ์สำรองข้อมูลคาไว้ที่เครื่องและปล่อยให้เขียนทับอัตโนมัติตลอดเวลา",
		"is_correct": false
	}
]

# ---------------------------------------------------------------------------
# Node & State References
# ---------------------------------------------------------------------------
@onready var passage_label: RichTextLabel = get_node_or_null("PassageLabel") as RichTextLabel
@onready var feedback_label: Label = get_node_or_null("FeedbackLabel") as Label

var answer_input: TextEdit
var _started_at_msec: int = 0
var _first_interaction_msec: int = 0
var _last_accuracy: float = 0.0
var _last_wpm: float = 40.0
var _last_pretest_score: int = 0
var _last_dropdown_score: int = 0
var _last_checkbox_score: int = 0
var _last_dragdrop_score: int = 0

var _pretest_scroll: ScrollContainer
var _cutscene_scroll: ScrollContainer
var _cutscene_sections_ui: Array[Control] = []

var _part1_checks: Array[CheckBox] = []
var _part2_slots: Array[FlowchartDropSlotButton] = []
var _part2_pool_btns: Dictionary = {} # term_id -> FlowchartDragPoolButton
var _selected_pool_term_id: String = ""
var _part2_pool_title: Label = null
var _part2_pool_container: VBoxContainer = null
var _part3_dropdowns: Dictionary = {} # blank_id -> OptionButton
var _part3_checks: Array[CheckBox] = []

var _progress_label: Label
var _status_msg_label: Label
var _submit_btn: Button
var _is_cutscene_mode: bool = false

func _ready() -> void:
	randomize()
	if not passage_label:
		passage_label = find_child("PassageLabel", true, false) as RichTextLabel
	if not feedback_label:
		feedback_label = find_child("FeedbackLabel", true, false) as Label
	if feedback_label:
		feedback_label.hide()
	var te := find_child("TextEdit", true, false) as Control
	if te:
		te.hide()
	if passage_label:
		passage_label.bbcode_enabled = true
		passage_label.hide()

	if is_visible_in_tree():
		start_puzzle()

func configure_input(input: TextEdit) -> void:
	answer_input = input
	if answer_input:
		answer_input.hide()

func is_pretest_active() -> bool:
	return (_pretest_scroll != null and _pretest_scroll.visible) or (_cutscene_scroll != null and _cutscene_scroll.visible)

func get_pretest_scroll_container() -> ScrollContainer:
	if _is_cutscene_mode and _cutscene_scroll:
		return _cutscene_scroll
	return _pretest_scroll

func prepare_for_cutscene() -> void:
	_is_cutscene_mode = true
	if _pretest_scroll:
		_pretest_scroll.hide()
	if answer_input:
		answer_input.hide()
	if passage_label:
		passage_label.hide()
	if not _cutscene_scroll or not is_instance_valid(_cutscene_scroll):
		_build_cutscene_word_ui()
	if _cutscene_scroll:
		for sec: Control in _cutscene_sections_ui:
			if is_instance_valid(sec):
				sec.hide()
		_cutscene_scroll.show()
		_cutscene_scroll.scroll_vertical = 0

func reveal_cutscene_section(section_idx: int) -> void:
	if not _cutscene_scroll or not is_instance_valid(_cutscene_scroll):
		_build_cutscene_word_ui()
	if _passage_label_should_hide():
		passage_label.hide()
	if _cutscene_scroll:
		_cutscene_scroll.show()
	for i: int in range(_cutscene_sections_ui.size()):
		var sec: Control = _cutscene_sections_ui[i]
		if is_instance_valid(sec):
			sec.visible = (i <= section_idx)
	await get_tree().process_frame
	if is_instance_valid(self) and is_instance_valid(_cutscene_scroll):
		var vbar := _cutscene_scroll.get_v_scroll_bar()
		if vbar:
			var tw := create_tween()
			tw.tween_property(_cutscene_scroll, "scroll_vertical", int(vbar.max_value), 0.45)

func reveal_all_cutscene_sections() -> void:
	if not _cutscene_scroll or not is_instance_valid(_cutscene_scroll):
		_build_cutscene_word_ui()
	if _passage_label_should_hide():
		passage_label.hide()
	if _cutscene_scroll:
		_cutscene_scroll.show()
	for sec: Control in _cutscene_sections_ui:
		if is_instance_valid(sec):
			sec.show()
	await get_tree().process_frame
	if is_instance_valid(self) and is_instance_valid(_cutscene_scroll):
		var vbar := _cutscene_scroll.get_v_scroll_bar()
		if vbar:
			_cutscene_scroll.scroll_vertical = int(vbar.max_value)

func _passage_label_should_hide() -> bool:
	return passage_label != null and is_instance_valid(passage_label)

func start_puzzle() -> void:
	show()
	super.start_puzzle()
	_started_at_msec = Time.get_ticks_msec()
	_first_interaction_msec = 0
	_is_cutscene_mode = false
	if passage_label:
		passage_label.hide()
	if answer_input:
		answer_input.hide()
	if _cutscene_scroll:
		_cutscene_scroll.hide()
	if not _pretest_scroll or not is_instance_valid(_pretest_scroll):
		_build_pretest_word_ui()
	if _pretest_scroll:
		_pretest_scroll.show()
		_pretest_scroll.scroll_vertical = 0
	_refresh_part2_ui()
	_update_progress_status()

func _mark_first_interaction() -> void:
	if _first_interaction_msec == 0:
		_first_interaction_msec = Time.get_ticks_msec()

# ---------------------------------------------------------------------------
# สร้างแบบวัดความรู้พื้นฐานด้านความมั่นคงปลอดภัยไซเบอร์ (Pre-test 10 คะแนน)
# ---------------------------------------------------------------------------
func _build_pretest_word_ui() -> void:
	if _pretest_scroll and is_instance_valid(_pretest_scroll):
		return

	_pretest_scroll = WORD_ASSESSMENT_PAPER_SCROLL_SCENE.instantiate() as ScrollContainer
	if not _pretest_scroll:
		return
	_pretest_scroll.name = "PretestScroll"
	add_child(_pretest_scroll)

	var doc_vbox: VBoxContainer = _pretest_scroll.get_node_or_null("%DocVBox") as VBoxContainer
	if not doc_vbox:
		return

	_build_doc_header(doc_vbox)
	_build_part1_malware_check(doc_vbox)
	_build_part2_term_matching(doc_vbox)
	_build_part3_backup_basics(doc_vbox)
	_build_submit_footer(doc_vbox)

	_refresh_part2_ui()
	_update_progress_status()

func _build_doc_header(parent: VBoxContainer) -> void:
	var header: VBoxContainer = WORD_DOC_HEADER_SCENE.instantiate() as VBoxContainer
	if not header:
		return
	parent.add_child(header)
	if header.has_method("configure"):
		header.call(
			"configure",
			"แบบวัดความรู้พื้นฐานความมั่นคงปลอดภัยไซเบอร์ (Cybersecurity Baseline Pre-test)",
			"10 คะแนน | 3 ส่วน",
			"แบบประเมินความรู้พื้นฐานก่อนเริ่มเรียน (PRE-TEST)",
			"ความรู้เบื้องต้นเกี่ยวกับมัลแวร์ ภัยคุกคามทางไซเบอร์ และการสำรองข้อมูล",
			"คำชี้แจง: ทำแบบประเมินครบทั้ง 3 ส่วน (ติ๊กเลือกสัญญาณมัลแวร์, ลากวางจับคู่คำศัพท์ 3 คำ, และพื้นฐานการ Backup) เพื่อวัดระดับความรู้ตั้งต้น"
		)

func _build_section_title(text: String) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_override("font", FONT_THAI_BOLD)
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(0.08, 0.14, 0.24, 1.0))
	return lbl

func _build_part1_malware_check(parent: VBoxContainer) -> void:
	var frame := _create_academic_figure_frame()
	parent.add_child(frame)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	frame.add_child(vbox)

	vbox.add_child(_build_section_title("ส่วนที่ 1: สัญญาณของมัลแวร์และภัยคุกคามเบื้องต้น (3 คะแนน)"))

	var prompt := Label.new()
	prompt.text = "จากสถานการณ์ทั่วไปต่อไปนี้ ข้อใดบ่งชี้ว่าอาจเป็น \"มัลแวร์หรือภัยคุกคามทางไซเบอร์\"? (ติ๊กเลือก 3 ข้อ)"
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt.add_theme_font_override("font", FONT_THAI_REG)
	prompt.add_theme_font_size_override("font_size", 12)
	prompt.add_theme_color_override("font_color", Color(0.16, 0.22, 0.32, 1.0))
	vbox.add_child(prompt)

	_part1_checks.clear()
	var shuffled: Array[Dictionary] = PART1_MALWARE_OPTIONS.duplicate()
	shuffled.shuffle()
	for opt: Dictionary in shuffled:
		var cb := _create_word_checkbox(str(opt["text"]), str(opt["id"]), bool(opt["is_correct"]))
		cb.toggled.connect(func(pressed: bool) -> void:
			_on_limited_checkbox_toggled(_part1_checks, cb, pressed, 3)
		)
		vbox.add_child(cb)
		_part1_checks.append(cb)

func _build_part2_term_matching(parent: VBoxContainer) -> void:
	var frame := _create_academic_figure_frame()
	parent.add_child(frame)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	frame.add_child(vbox)

	var hdr_hbox := HBoxContainer.new()
	vbox.add_child(hdr_hbox)

	var sec_title := _build_section_title("ส่วนที่ 2: ลากวางจับคู่คำศัพท์ภัยคุกคามกับความหมาย (3 คะแนน)")
	sec_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_hbox.add_child(sec_title)

	var reset_btn := Button.new()
	reset_btn.text = "ล้างคำตอบ"
	reset_btn.custom_minimum_size = Vector2(76, 26)
	reset_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	reset_btn.add_theme_font_override("font", FONT_THAI_REG)
	reset_btn.add_theme_font_size_override("font_size", 11)
	var rst_sb := StyleBoxFlat.new()
	rst_sb.bg_color = Color(0.94, 0.96, 0.99, 1.0)
	rst_sb.border_width_left = 1
	rst_sb.border_width_top = 1
	rst_sb.border_width_right = 1
	rst_sb.border_width_bottom = 1
	rst_sb.border_color = Color(0.68, 0.74, 0.84, 1.0)
	rst_sb.corner_radius_top_left = 4
	rst_sb.corner_radius_top_right = 4
	rst_sb.corner_radius_bottom_left = 4
	rst_sb.corner_radius_bottom_right = 4
	var rst_sb_h := rst_sb.duplicate() as StyleBoxFlat
	rst_sb_h.bg_color = Color(0.86, 0.91, 0.98, 1.0)
	rst_sb_h.border_color = Color(0.24, 0.50, 0.84, 1.0)
	var rst_sb_p := rst_sb.duplicate() as StyleBoxFlat
	rst_sb_p.bg_color = Color(0.78, 0.86, 0.96, 1.0)
	reset_btn.add_theme_stylebox_override("normal", rst_sb)
	reset_btn.add_theme_stylebox_override("hover", rst_sb_h)
	reset_btn.add_theme_stylebox_override("pressed", rst_sb_p)
	reset_btn.add_theme_stylebox_override("focus", rst_sb_h)
	reset_btn.add_theme_color_override("font_color", Color(0.10, 0.16, 0.26, 1.0))
	reset_btn.add_theme_color_override("font_hover_color", Color(0.04, 0.18, 0.42, 1.0))
	reset_btn.add_theme_color_override("font_pressed_color", Color(0.04, 0.14, 0.34, 1.0))
	reset_btn.add_theme_color_override("font_focus_color", Color(0.04, 0.18, 0.42, 1.0))
	reset_btn.pressed.connect(_on_part2_reset_pressed)
	hdr_hbox.add_child(reset_btn)

	var desc := Label.new()
	desc.text = "ลากป้ายคำศัพท์จากด้านล่างไปวางในช่องความหมายที่ตรงกัน (หรือคลิกที่ป้ายคำศัพท์เพื่อวางทีละช่อง):"
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_override("font", FONT_THAI_REG)
	desc.add_theme_font_size_override("font_size", 12)
	desc.add_theme_color_override("font_color", Color(0.16, 0.22, 0.32, 1.0))
	vbox.add_child(desc)

	_part2_slots.clear()
	for i: int in range(PART2_MATCH_SLOTS.size()):
		var spec: Dictionary = PART2_MATCH_SLOTS[i]
		var card := _create_visual_subcard()
		vbox.add_child(card)
		var card_vb := VBoxContainer.new()
		card_vb.add_theme_constant_override("separation", 4)
		card.add_child(card_vb)

		var def_lbl := Label.new()
		def_lbl.text = "%d. %s" % [i + 1, str(spec["definition"])]
		def_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		def_lbl.add_theme_font_override("font", FONT_THAI_REG)
		def_lbl.add_theme_font_size_override("font_size", 12)
		def_lbl.add_theme_color_override("font_color", Color(0.08, 0.12, 0.20, 1.0))
		card_vb.add_child(def_lbl)

		var slot := FlowchartDropSlotButton.new()
		slot.slot_index = i
		slot.drag_type = "pretest_term_match"
		slot.puzzle_ref = self
		slot.font_ref = FONT_THAI_BOLD
		slot.custom_minimum_size = Vector2(0, 30)
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.alignment = HORIZONTAL_ALIGNMENT_LEFT
		slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		slot.add_theme_font_override("font", FONT_THAI_BOLD)
		slot.add_theme_font_size_override("font_size", 12)
		slot.pressed.connect(func() -> void: _on_term_slot_clicked(i))
		card_vb.add_child(slot)
		_part2_slots.append(slot)

	_part2_pool_title = Label.new()
	_part2_pool_title.text = "ป้ายคำศัพท์สำหรับลากวาง (Drag & Drop หรือคลิก):"
	_part2_pool_title.add_theme_font_override("font", FONT_THAI_BOLD)
	_part2_pool_title.add_theme_font_size_override("font_size", 12)
	_part2_pool_title.add_theme_color_override("font_color", Color(0.08, 0.30, 0.62, 1.0))
	vbox.add_child(_part2_pool_title)

	_part2_pool_container = VBoxContainer.new()
	_part2_pool_container.add_theme_constant_override("separation", 5)
	vbox.add_child(_part2_pool_container)

	_part2_pool_btns.clear()
	var pool_items: Array[Dictionary] = PART2_TERM_POOL.duplicate()
	pool_items.shuffle()
	for item: Dictionary in pool_items:
		var pbtn := FlowchartDragPoolButton.new()
		pbtn.step_id = str(item["id"])
		pbtn.step_text = str(item["short"])
		pbtn.drag_type = "pretest_term_match"
		pbtn.puzzle_ref = self
		pbtn.font_ref = FONT_THAI_BOLD
		pbtn.custom_minimum_size = Vector2(0, 30)
		pbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pbtn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		pbtn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		pbtn.add_theme_font_override("font", FONT_THAI_BOLD)
		pbtn.add_theme_font_size_override("font_size", 12)

		var psb := StyleBoxFlat.new()
		psb.bg_color = Color(0.92, 0.96, 1.0, 1.0)
		psb.border_width_left = 1
		psb.border_width_top = 1
		psb.border_width_right = 1
		psb.border_width_bottom = 1
		psb.border_color = Color(0.28, 0.56, 0.88, 1.0)
		psb.corner_radius_top_left = 5
		psb.corner_radius_top_right = 5
		psb.corner_radius_bottom_left = 5
		psb.corner_radius_bottom_right = 5
		psb.content_margin_left = 8.0
		psb.content_margin_right = 8.0
		pbtn.add_theme_stylebox_override("normal", psb)
		var psb_h := psb.duplicate() as StyleBoxFlat
		psb_h.bg_color = Color(0.82, 0.91, 1.0, 1.0)
		var psb_p := psb.duplicate() as StyleBoxFlat
		psb_p.bg_color = Color(0.74, 0.86, 0.98, 1.0)
		pbtn.add_theme_stylebox_override("hover", psb_h)
		pbtn.add_theme_stylebox_override("pressed", psb_p)
		pbtn.add_theme_stylebox_override("focus", psb_h)
		pbtn.add_theme_color_override("font_color", Color(0.06, 0.16, 0.34, 1.0))
		pbtn.add_theme_color_override("font_hover_color", Color(0.02, 0.12, 0.28, 1.0))
		pbtn.add_theme_color_override("font_pressed_color", Color(0.02, 0.10, 0.26, 1.0))
		pbtn.add_theme_color_override("font_focus_color", Color(0.02, 0.12, 0.28, 1.0))

		var tid: String = pbtn.step_id
		pbtn.pressed.connect(func() -> void: _on_pool_term_clicked(tid))
		_part2_pool_container.add_child(pbtn)
		_part2_pool_btns[tid] = pbtn

func _build_part3_backup_basics(parent: VBoxContainer) -> void:
	var frame := _create_academic_figure_frame()
	parent.add_child(frame)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	frame.add_child(vbox)

	vbox.add_child(_build_section_title("ส่วนที่ 3: พื้นฐานการสำรองข้อมูล (Data Backup - 4 คะแนน)"))

	# Dropdowns (3.1 & 3.2 = 2 คะแนน)
	var dd_box := _create_dropdown_group_panel()
	vbox.add_child(dd_box)
	var dd_vbox := VBoxContainer.new()
	dd_vbox.add_theme_constant_override("separation", 8)
	dd_box.add_child(dd_vbox)

	_part3_dropdowns.clear()
	for q: Dictionary in PART3_DROPDOWN_QUESTIONS:
		var q_vb := VBoxContainer.new()
		q_vb.add_theme_constant_override("separation", 4)
		dd_vbox.add_child(q_vb)

		var q_lbl := Label.new()
		q_lbl.text = str(q["label"])
		q_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		q_lbl.add_theme_font_override("font", FONT_THAI_BOLD)
		q_lbl.add_theme_font_size_override("font_size", 12)
		q_lbl.add_theme_color_override("font_color", Color(0.08, 0.16, 0.28, 1.0))
		q_vb.add_child(q_lbl)

		var opt_btn := OptionButton.new()
		opt_btn.custom_minimum_size = Vector2(0, 30)
		opt_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		opt_btn.clip_text = true
		opt_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		opt_btn.add_theme_font_override("font", FONT_THAI_REG)
		opt_btn.add_theme_font_size_override("font_size", 12)
		var ob_sb := StyleBoxFlat.new()
		ob_sb.bg_color = Color(1.0, 1.0, 1.0, 1.0)
		ob_sb.border_width_left = 1
		ob_sb.border_width_top = 1
		ob_sb.border_width_right = 1
		ob_sb.border_width_bottom = 1
		ob_sb.border_color = Color(0.62, 0.72, 0.86, 1.0)
		ob_sb.corner_radius_top_left = 4
		ob_sb.corner_radius_top_right = 4
		ob_sb.corner_radius_bottom_left = 4
		ob_sb.corner_radius_bottom_right = 4
		ob_sb.content_margin_left = 8.0
		ob_sb.content_margin_right = 8.0
		var ob_sb_h := ob_sb.duplicate() as StyleBoxFlat
		ob_sb_h.bg_color = Color(0.93, 0.96, 1.0, 1.0)
		ob_sb_h.border_color = Color(0.18, 0.48, 0.84, 1.0)
		var ob_sb_p := ob_sb.duplicate() as StyleBoxFlat
		ob_sb_p.bg_color = Color(0.87, 0.93, 1.0, 1.0)
		ob_sb_p.border_color = Color(0.12, 0.40, 0.78, 1.0)
		opt_btn.add_theme_stylebox_override("normal", ob_sb)
		opt_btn.add_theme_stylebox_override("hover", ob_sb_h)
		opt_btn.add_theme_stylebox_override("pressed", ob_sb_p)
		opt_btn.add_theme_stylebox_override("focus", ob_sb_h)
		opt_btn.add_theme_color_override("font_color", Color(0.08, 0.12, 0.18, 1.0))
		opt_btn.add_theme_color_override("font_hover_color", Color(0.04, 0.20, 0.48, 1.0))
		opt_btn.add_theme_color_override("font_pressed_color", Color(0.04, 0.16, 0.40, 1.0))
		opt_btn.add_theme_color_override("font_hover_pressed_color", Color(0.04, 0.16, 0.40, 1.0))
		opt_btn.add_theme_color_override("font_focus_color", Color(0.04, 0.20, 0.48, 1.0))
		var popup := opt_btn.get_popup()
		if popup:
			popup.add_theme_font_override("font", FONT_THAI_REG)
			popup.add_theme_font_size_override("font_size", 12)

		var opts: Array = q["options"]
		for idx: int in range(opts.size()):
			var pair: Array = opts[idx]
			opt_btn.add_item(str(pair[0]), idx)
			opt_btn.set_item_metadata(idx, str(pair[1]))
		opt_btn.select(0)
		opt_btn.item_selected.connect(func(_sel: int) -> void:
			_mark_first_interaction()
			_update_progress_status()
		)
		q_vb.add_child(opt_btn)
		_part3_dropdowns[int(q["blank_id"])] = opt_btn

	# CheckBoxes (3.3 = 2 คะแนน)
	var chk_prompt := Label.new()
	chk_prompt.text = "ข้อ 3.3 ข้อใดคือแนวทางการสำรองข้อมูลที่ดี? (ติ๊กเลือก 2 ข้อ)"
	chk_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chk_prompt.add_theme_font_override("font", FONT_THAI_BOLD)
	chk_prompt.add_theme_font_size_override("font_size", 12)
	chk_prompt.add_theme_color_override("font_color", Color(0.12, 0.16, 0.24, 1.0))
	vbox.add_child(chk_prompt)

	_part3_checks.clear()
	var shuffled_b: Array[Dictionary] = PART3_BACKUP_CHECKS.duplicate()
	shuffled_b.shuffle()
	for opt: Dictionary in shuffled_b:
		var cb := _create_word_checkbox(str(opt["text"]), str(opt["id"]), bool(opt["is_correct"]))
		cb.toggled.connect(func(pressed: bool) -> void:
			_on_limited_checkbox_toggled(_part3_checks, cb, pressed, 2)
		)
		vbox.add_child(cb)
		_part3_checks.append(cb)

func _build_submit_footer(parent: VBoxContainer) -> void:
	var footer: PanelContainer = WORD_SUBMIT_FOOTER_SCENE.instantiate() as PanelContainer
	if not footer:
		return
	parent.add_child(footer)
	if footer.has_method("configure"):
		footer.call("configure", "บันทึกและส่งแบบประเมิน Pre-test (ยืนยันคำตอบ)")
	if footer.has_signal("submit_pressed"):
		footer.connect("submit_pressed", _on_submit_pretest_pressed)
	_progress_label = footer.get_node_or_null("%ProgressLabel") as Label
	_status_msg_label = footer.get_node_or_null("%StatusMessageLabel") as Label
	_submit_btn = footer.get_node_or_null("%SubmitButton") as Button

# ---------------------------------------------------------------------------
# Helpers: Styling & Drag/Drop Interactions
# ---------------------------------------------------------------------------
func _create_word_checkbox(label_text: String, opt_id: String, is_correct: bool) -> CheckBox:
	var cb := CheckBox.new()
	cb.text = label_text
	cb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cb.add_theme_font_override("font", FONT_THAI_REG)
	cb.add_theme_font_size_override("font_size", 12)
	var cb_norm := StyleBoxFlat.new()
	cb_norm.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	cb_norm.content_margin_left = 4.0
	cb_norm.content_margin_right = 4.0
	cb_norm.content_margin_top = 3.0
	cb_norm.content_margin_bottom = 3.0
	var cb_hover := StyleBoxFlat.new()
	cb_hover.bg_color = Color(0.91, 0.95, 1.0, 1.0)
	cb_hover.corner_radius_top_left = 4
	cb_hover.corner_radius_top_right = 4
	cb_hover.corner_radius_bottom_left = 4
	cb_hover.corner_radius_bottom_right = 4
	cb_hover.content_margin_left = 4.0
	cb_hover.content_margin_right = 4.0
	cb_hover.content_margin_top = 3.0
	cb_hover.content_margin_bottom = 3.0
	var cb_pressed := cb_hover.duplicate() as StyleBoxFlat
	cb_pressed.bg_color = Color(0.86, 0.93, 1.0, 1.0)
	cb.add_theme_stylebox_override("normal", cb_norm)
	cb.add_theme_stylebox_override("hover", cb_hover)
	cb.add_theme_stylebox_override("pressed", cb_pressed)
	cb.add_theme_stylebox_override("hover_pressed", cb_pressed)
	cb.add_theme_stylebox_override("focus", cb_hover)
	cb.add_theme_color_override("font_color", Color(0.08, 0.12, 0.18, 1.0))
	cb.add_theme_color_override("font_hover_color", Color(0.04, 0.22, 0.52, 1.0))
	cb.add_theme_color_override("font_pressed_color", Color(0.04, 0.22, 0.52, 1.0))
	cb.add_theme_color_override("font_hover_pressed_color", Color(0.04, 0.18, 0.45, 1.0))
	cb.add_theme_color_override("font_focus_color", Color(0.08, 0.12, 0.18, 1.0))
	cb.set_meta("opt_id", opt_id)
	cb.set_meta("is_correct", is_correct)
	return cb

func _on_limited_checkbox_toggled(group: Array[CheckBox], changed_cb: CheckBox, pressed: bool, max_allowed: int) -> void:
	_mark_first_interaction()
	if pressed:
		var count: int = _count_checked(group)
		if count > max_allowed:
			changed_cb.set_pressed_no_signal(false)
			if _status_msg_label:
				_status_msg_label.text = "เลือกได้สูงสุด %d ข้อในส่วนนี้ (หากต้องการเปลี่ยนให้ติ๊กเอาข้อเดิมออกก่อน)" % max_allowed
			return
	_update_progress_status()

func _on_flowchart_item_dropped(target_slot_idx: int, payload: Dictionary) -> void:
	_on_term_dropped(target_slot_idx, payload)

func _on_term_dropped(target_slot_idx: int, payload: Dictionary) -> void:
	_mark_first_interaction()
	if target_slot_idx < 0 or target_slot_idx >= _part2_slots.size():
		return
	var term_id: String = str(payload.get("step_id", ""))
	if term_id.is_empty():
		return
	var from_slot: int = int(payload.get("from_slot", -1))
	var term_text: String = _get_term_short_text(term_id)
	var target_slot: FlowchartDropSlotButton = _part2_slots[target_slot_idx]

	if from_slot >= 0 and from_slot < _part2_slots.size():
		var src_slot: FlowchartDropSlotButton = _part2_slots[from_slot]
		var prev_id: String = target_slot.current_step_id
		var prev_text: String = target_slot.current_step_text
		target_slot.current_step_id = term_id
		target_slot.current_step_text = term_text
		src_slot.current_step_id = prev_id
		src_slot.current_step_text = prev_text
	else:
		for s: FlowchartDropSlotButton in _part2_slots:
			if s.current_step_id == term_id:
				s.current_step_id = ""
				s.current_step_text = ""
		target_slot.current_step_id = term_id
		target_slot.current_step_text = term_text

	_selected_pool_term_id = ""
	_refresh_part2_ui()
	_update_progress_status()

func _on_pool_term_clicked(term_id: String) -> void:
	_mark_first_interaction()
	for i: int in range(_part2_slots.size()):
		if _part2_slots[i].current_step_id.is_empty():
			_on_term_dropped(i, {"type": "pretest_flowchart_step", "step_id": term_id, "from_slot": -1})
			return
	_selected_pool_term_id = term_id
	_refresh_part2_ui()

func _on_term_slot_clicked(slot_idx: int) -> void:
	_mark_first_interaction()
	if slot_idx < 0 or slot_idx >= _part2_slots.size():
		return
	var slot: FlowchartDropSlotButton = _part2_slots[slot_idx]
	if not _selected_pool_term_id.is_empty():
		_on_term_dropped(slot_idx, {"type": "pretest_flowchart_step", "step_id": _selected_pool_term_id, "from_slot": -1})
		return
	if not slot.current_step_id.is_empty():
		slot.current_step_id = ""
		slot.current_step_text = ""
		_refresh_part2_ui()
		_update_progress_status()

func _on_part2_reset_pressed() -> void:
	_mark_first_interaction()
	for slot: FlowchartDropSlotButton in _part2_slots:
		slot.current_step_id = ""
		slot.current_step_text = ""
	_selected_pool_term_id = ""
	_refresh_part2_ui()
	_update_progress_status()

func _get_term_short_text(term_id: String) -> String:
	for item: Dictionary in PART2_TERM_POOL:
		if str(item["id"]) == term_id:
			return str(item["short"])
	return term_id

func _refresh_part2_ui() -> void:
	var used_ids: Dictionary = {}
	var filled_count: int = 0
	for slot: FlowchartDropSlotButton in _part2_slots:
		var sid: String = slot.current_step_id
		if sid.is_empty():
			slot.text = "[ ลากคำศัพท์จากด้านล่างมาวาง หรือคลิกคำศัพท์เพื่อเติม ]"
			var empty_sb := StyleBoxFlat.new()
			empty_sb.bg_color = Color(0.96, 0.98, 1.0, 1.0)
			empty_sb.border_width_left = 1
			empty_sb.border_width_top = 1
			empty_sb.border_width_right = 1
			empty_sb.border_width_bottom = 1
			empty_sb.border_color = Color(0.55, 0.65, 0.80, 1.0)
			empty_sb.corner_radius_top_left = 4
			empty_sb.corner_radius_top_right = 4
			empty_sb.corner_radius_bottom_left = 4
			empty_sb.corner_radius_bottom_right = 4
			empty_sb.content_margin_left = 8.0
			empty_sb.content_margin_right = 8.0
			var empty_sb_h := empty_sb.duplicate() as StyleBoxFlat
			empty_sb_h.bg_color = Color(0.90, 0.95, 1.0, 1.0)
			empty_sb_h.border_color = Color(0.22, 0.50, 0.85, 1.0)
			slot.add_theme_stylebox_override("normal", empty_sb)
			slot.add_theme_stylebox_override("hover", empty_sb_h)
			slot.add_theme_stylebox_override("pressed", empty_sb_h)
			slot.add_theme_stylebox_override("focus", empty_sb_h)
			slot.add_theme_color_override("font_color", Color(0.24, 0.34, 0.48, 1.0))
			slot.add_theme_color_override("font_hover_color", Color(0.04, 0.24, 0.56, 1.0))
			slot.add_theme_color_override("font_pressed_color", Color(0.04, 0.20, 0.48, 1.0))
			slot.add_theme_color_override("font_focus_color", Color(0.04, 0.24, 0.56, 1.0))
		else:
			used_ids[sid] = true
			filled_count += 1
			slot.text = "คำตอบที่เลือก: %s   (คลิกเพื่อนำออก)" % slot.current_step_text
			var filled_sb := StyleBoxFlat.new()
			filled_sb.bg_color = Color(0.89, 0.95, 1.0, 1.0)
			filled_sb.border_width_left = 1
			filled_sb.border_width_top = 1
			filled_sb.border_width_right = 1
			filled_sb.border_width_bottom = 1
			filled_sb.border_color = Color(0.16, 0.48, 0.84, 1.0)
			filled_sb.corner_radius_top_left = 4
			filled_sb.corner_radius_top_right = 4
			filled_sb.corner_radius_bottom_left = 4
			filled_sb.corner_radius_bottom_right = 4
			filled_sb.content_margin_left = 8.0
			filled_sb.content_margin_right = 8.0
			var filled_sb_h := filled_sb.duplicate() as StyleBoxFlat
			filled_sb_h.bg_color = Color(0.82, 0.91, 1.0, 1.0)
			slot.add_theme_stylebox_override("normal", filled_sb)
			slot.add_theme_stylebox_override("hover", filled_sb_h)
			slot.add_theme_stylebox_override("pressed", filled_sb_h)
			slot.add_theme_stylebox_override("focus", filled_sb_h)
			slot.add_theme_color_override("font_color", Color(0.05, 0.14, 0.28, 1.0))
			slot.add_theme_color_override("font_hover_color", Color(0.03, 0.12, 0.26, 1.0))
			slot.add_theme_color_override("font_pressed_color", Color(0.03, 0.10, 0.24, 1.0))
			slot.add_theme_color_override("font_focus_color", Color(0.03, 0.12, 0.26, 1.0))

	for tid: String in _part2_pool_btns.keys():
		var pbtn: FlowchartDragPoolButton = _part2_pool_btns[tid]
		var is_used: bool = used_ids.has(tid)
		pbtn.visible = not is_used
		pbtn.disabled = is_used
		pbtn.text = "::  " + pbtn.step_text

	var all_filled: bool = (filled_count >= _part2_slots.size()) and (_part2_slots.size() > 0)
	if _part2_pool_title and is_instance_valid(_part2_pool_title):
		_part2_pool_title.visible = not all_filled
	if _part2_pool_container and is_instance_valid(_part2_pool_container):
		_part2_pool_container.visible = not all_filled

# ---------------------------------------------------------------------------
# Shared Academic Box Builders (used by Pretest & Cutscene)
# ---------------------------------------------------------------------------
func _create_paragraph_rtl() -> RichTextLabel:
	var rtl := RichTextLabel.new()
	rtl.bbcode_enabled = true
	rtl.fit_content = true
	rtl.scroll_active = false
	rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rtl.add_theme_font_override("normal_font", FONT_THAI_REG)
	rtl.add_theme_font_override("bold_font", FONT_THAI_BOLD)
	rtl.add_theme_font_size_override("normal_font_size", 12)
	rtl.add_theme_font_size_override("bold_font_size", 12)
	rtl.add_theme_color_override("default_color", Color(0.1, 0.14, 0.2, 1.0))
	return rtl

func _create_dropdown_group_panel() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.955, 0.975, 0.995, 1.0)
	sb.border_width_left = 3
	sb.border_color = Color(0.094, 0.353, 0.741, 1.0)
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_right = 4
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	p.add_theme_stylebox_override("panel", sb)
	return p

func _create_visual_subcard() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 1.0, 1.0, 1.0)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color(0.80, 0.84, 0.90, 1.0)
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_left = 4
	sb.corner_radius_bottom_right = 4
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 7.0
	sb.content_margin_bottom = 7.0
	p.add_theme_stylebox_override("panel", sb)
	return p

func _create_academic_figure_frame() -> PanelContainer:
	var fig_panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.98, 0.985, 0.995, 1.0)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color(0.68, 0.74, 0.82, 1.0)
	sb.corner_radius_top_left = 5
	sb.corner_radius_top_right = 5
	sb.corner_radius_bottom_left = 5
	sb.corner_radius_bottom_right = 5
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	fig_panel.add_theme_stylebox_override("panel", sb)
	return fig_panel

func _create_pastel_diagram_box(title_txt: String, body_txt: String, bg_col: Color, border_col: Color, title_col: Color, icon_tex: Texture2D = null) -> PanelContainer:
	var box := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = border_col
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_left = 4
	sb.corner_radius_bottom_right = 4
	sb.content_margin_left = 6.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 5.0
	sb.content_margin_bottom = 5.0
	box.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	box.add_child(vb)

	var title_hbox := HBoxContainer.new()
	title_hbox.add_theme_constant_override("separation", 4)
	vb.add_child(title_hbox)

	if icon_tex != null:
		var icon_rect := TextureRect.new()
		icon_rect.texture = icon_tex
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.custom_minimum_size = Vector2(16, 16)
		title_hbox.add_child(icon_rect)

	var t_lbl := Label.new()
	t_lbl.text = title_txt
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_lbl.add_theme_font_override("font", FONT_THAI_BOLD)
	t_lbl.add_theme_font_size_override("font_size", 12)
	t_lbl.add_theme_color_override("font_color", title_col)
	t_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_hbox.add_child(t_lbl)

	var b_lbl := Label.new()
	b_lbl.text = body_txt
	b_lbl.add_theme_font_override("font", FONT_THAI_REG)
	b_lbl.add_theme_font_size_override("font_size", 11)
	b_lbl.add_theme_color_override("font_color", Color(0.05, 0.08, 0.14, 1.0))
	b_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(b_lbl)
	return box

func _create_diagram_arrow_label() -> Label:
	var arr := Label.new()
	arr.text = "->"
	arr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	arr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	arr.add_theme_font_override("font", FONT_THAI_BOLD)
	arr.add_theme_font_size_override("font_size", 13)
	arr.add_theme_color_override("font_color", Color(0.35, 0.42, 0.52, 1.0))
	return arr

func _create_academic_caption_label(caption_text: String) -> Label:
	var cap := Label.new()
	cap.text = caption_text
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cap.add_theme_font_override("font", FONT_THAI_BOLD)
	cap.add_theme_font_size_override("font_size", 11)
	cap.add_theme_color_override("font_color", Color(0.28, 0.34, 0.44, 1.0))
	return cap

# ---------------------------------------------------------------------------
# Cutscene Word Report View (Scene 03 - fictional domain, no .locked)
# ---------------------------------------------------------------------------
func _build_cutscene_word_ui() -> void:
	if _cutscene_scroll and is_instance_valid(_cutscene_scroll):
		return

	_cutscene_scroll = WORD_ASSESSMENT_PAPER_SCROLL_SCENE.instantiate() as ScrollContainer
	if not _cutscene_scroll:
		return
	_cutscene_scroll.name = "CutsceneScroll"
	_cutscene_scroll.hide()
	add_child(_cutscene_scroll)

	var doc_vbox: VBoxContainer = _cutscene_scroll.get_node_or_null("%DocVBox") as VBoxContainer
	if not doc_vbox:
		return

	var header: VBoxContainer = WORD_DOC_HEADER_SCENE.instantiate() as VBoxContainer
	if header:
		doc_vbox.add_child(header)
		if header.has_method("configure"):
			header.call(
				"configure",
				"รายวิชาความมั่นคงปลอดภัยไซเบอร์เบื้องต้น (ภาคการศึกษาต้น)",
				"กลุ่มที่ 8 | รายงานฉบับสมบูรณ์",
				"รายงานการศึกษาค้นคว้ากลุ่ม (ACADEMIC TERM REPORT)",
				"การวิเคราะห์กลไกการโจมตีด้วย Phishing และเอกสารแฝงสคริปต์\nพร้อมแนวทางการกู้คืนระบบอย่างปลอดภัย",
				"คณะผู้จัดทำ: นางสาวเมย์ และสมาชิกกลุ่มที่ 8"
			)

	_cutscene_sections_ui.clear()

	# Section 1
	var sec1 := VBoxContainer.new()
	sec1.add_theme_constant_override("separation", 4)
	doc_vbox.add_child(sec1)
	_cutscene_sections_ui.append(sec1)
	sec1.add_child(_build_section_title("1. กลไกการหลอกลวงด้วย Phishing และโดเมนเลียนแบบ (Typosquatting)"))
	var s1_rtl := _create_paragraph_rtl()
	s1_rtl.text = "      ผู้โจมตีมักใช้เทคนิคจดชื่อโดเมนเลียนแบบหน่วยงานจริง ([b][color=#0d5c9e]Domain Typosquatting[/color][/b] เช่น เปลี่ยนจาก [b]@university.example[/b] เป็น [b][color=#b91c1c]@universcity.example[/color][/b]) ร่วมกับอีเมลฟิชชิ่งเพื่อหลอกให้เปิดไฟล์แนบและกดอนุญาต [b]Enable Content[/b]"
	sec1.add_child(s1_rtl)

	var fig1_frame := _create_academic_figure_frame()
	sec1.add_child(fig1_frame)
	var fig1_hb := HBoxContainer.new()
	fig1_hb.add_theme_constant_override("separation", 4)
	fig1_frame.add_child(fig1_hb)
	var f1_b1 := _create_pastel_diagram_box("1. อีเมลโดเมนเลียนแบบ", "ของจริง: @university.example\nของปลอม: @universcity.example\n(หลอกให้ดาวน์โหลดไฟล์แนบ)", Color(1.0, 0.98, 0.92, 1.0), Color(0.95, 0.76, 0.4, 1.0), Color(0.55, 0.28, 0.05, 1.0))
	f1_b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fig1_hb.add_child(f1_b1)
	fig1_hb.add_child(_create_diagram_arrow_label())
	var f1_b2 := _create_pastel_diagram_box("2. เอกสารแฝงมาโคร", "ตรวจพบโมดูล: word/vbaProject.bin\nทำงานทันทีที่กด Enable Content", Color(1.0, 0.95, 0.95, 1.0), Color(0.94, 0.6, 0.6, 1.0), Color(0.6, 0.12, 0.12, 1.0))
	f1_b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fig1_hb.add_child(f1_b2)
	fig1_hb.add_child(_create_diagram_arrow_label())
	var f1_b3 := _create_pastel_diagram_box("3. คำสั่งทำลายไฟล์", "พรางโค้ดด้วย Base64 / Hex\nเขียนทับข้อมูลในโฟลเดอร์งาน", Color(0.96, 0.95, 1.0, 1.0), Color(0.75, 0.66, 0.96, 1.0), Color(0.28, 0.16, 0.55, 1.0))
	f1_b3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fig1_hb.add_child(f1_b3)

	# Section 2
	var sec2 := VBoxContainer.new()
	sec2.add_theme_constant_override("separation", 4)
	doc_vbox.add_child(sec2)
	_cutscene_sections_ui.append(sec2)
	sec2.add_child(_build_section_title("2. การจำกัดขอบเขตความเสียหาย (Containment) และการป้องกัน Cloud Sync"))
	var s2_rtl := _create_paragraph_rtl()
	s2_rtl.text = "      เมื่อพบความผิดปกติ มาตรการแรกคือ [b][color=#0d5c9e]การตัดการเชื่อมต่อเครือข่ายและระงับ Cloud Auto-Sync[/color][/b] ทันที เพื่อไม่ให้ระบบอัปโหลดไฟล์ที่เสียหายขึ้นไปเขียนทับสำเนาที่สมบูรณ์บนคลาวด์"
	sec2.add_child(s2_rtl)

	var fig2_frame := _create_academic_figure_frame()
	sec2.add_child(fig2_frame)
	var fig2_hb := HBoxContainer.new()
	fig2_hb.add_theme_constant_override("separation", 4)
	fig2_frame.add_child(fig2_hb)
	var f2_b1 := _create_pastel_diagram_box("เครื่องที่ได้รับผลกระทบ", "ไฟล์งานถูกเขียนทับจนเสียหาย\nสคริปต์แปลกปลอมทำงานเบื้องหลัง", Color(1.0, 0.95, 0.95, 1.0), Color(0.94, 0.6, 0.6, 1.0), Color(0.6, 0.12, 0.12, 1.0))
	f2_b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fig2_hb.add_child(f2_b1)
	fig2_hb.add_child(_create_diagram_arrow_label())
	var f2_b2 := _create_pastel_diagram_box("จุดสกัดกั้น (ตัดเน็ตทันที)", "ปิด Wi-Fi / ถอดสาย LAN\nและระงับ Cloud Auto-Sync", Color(1.0, 0.98, 0.92, 1.0), Color(0.95, 0.76, 0.4, 1.0), Color(0.55, 0.28, 0.05, 1.0))
	f2_b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fig2_hb.add_child(f2_b2)
	fig2_hb.add_child(_create_diagram_arrow_label())
	var f2_b3 := _create_pastel_diagram_box("สำเนาบนคลาวด์ (Version History)", "เวอร์ชันก่อนเกิดเหตุ = ปลอดภัย\nเวอร์ชันหลังเกิดเหตุ = ไฟล์เสียทับ!", Color(0.93, 0.99, 0.96, 1.0), Color(0.45, 0.84, 0.65, 1.0), Color(0.06, 0.38, 0.24, 1.0))
	f2_b3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fig2_hb.add_child(f2_b3)

	# Section 3
	var sec3 := VBoxContainer.new()
	sec3.add_theme_constant_override("separation", 4)
	doc_vbox.add_child(sec3)
	_cutscene_sections_ui.append(sec3)
	sec3.add_child(_build_section_title("3. การตรวจพิสูจน์หลักฐานดิจิทัลและการกู้คืนตามหลัก 3-2-1 Backup"))
	var s3_rtl := _create_paragraph_rtl()
	s3_rtl.text = "      คัดลอกหลักฐานเป็นสำเนาแบบอ่านอย่างเดียว (Read-Only Image) เพื่อตรวจสอบบนเครื่องแยกส่วน ถอดรหัสและตัดวงจร Persistence ใน Safe Mode จากนั้นกู้คืนไฟล์จากจุดเวลาก่อนเกิดเหตุลงสื่อสำรองที่แยกต่างหาก"
	sec3.add_child(s3_rtl)

# ---------------------------------------------------------------------------
# การตรวจสอบความครบถ้วนและการคำนวณคะแนน Pre-test (เต็ม 10 คะแนน)
# ---------------------------------------------------------------------------
func _count_checked(group: Array[CheckBox]) -> int:
	var c: int = 0
	for cb: CheckBox in group:
		if cb.button_pressed:
			c += 1
	return c

func _is_all_answered() -> bool:
	if _count_checked(_part1_checks) != 3:
		return false
	for slot: FlowchartDropSlotButton in _part2_slots:
		if slot.current_step_id.is_empty():
			return false
	for blank_id: int in _part3_dropdowns.keys():
		var opt_btn: OptionButton = _part3_dropdowns[blank_id]
		if not opt_btn or opt_btn.selected <= 0:
			return false
	if _count_checked(_part3_checks) != 2:
		return false
	return true

func _update_progress_status() -> void:
	if not _progress_label:
		return
	var p1_cnt: int = _count_checked(_part1_checks)
	var p2_cnt: int = 0
	for slot: FlowchartDropSlotButton in _part2_slots:
		if not slot.current_step_id.is_empty():
			p2_cnt += 1
	var p3_dd: int = 0
	for blank_id: int in _part3_dropdowns.keys():
		var opt_btn: OptionButton = _part3_dropdowns[blank_id]
		if opt_btn and opt_btn.selected > 0:
			p3_dd += 1
	var p3_cb: int = _count_checked(_part3_checks)

	_progress_label.text = (
		"ความคืบหน้า: ส่วนที่ 1 ติ๊กเลือก (%d/3) | ส่วนที่ 2 จับคู่ (%d/3) | ส่วนที่ 3 Backup (%d/2 ข้อ + %d/2 ติ๊ก)"
		% [p1_cnt, p2_cnt, p3_dd, p3_cb]
	)
	if _status_msg_label and _is_all_answered():
		_status_msg_label.text = ""

func _calculate_pretest_scores() -> void:
	# ส่วนที่ 1: CheckBox สัญญาณมัลแวร์ (3 คะแนน)
	var p1_score: int = 0
	for cb: CheckBox in _part1_checks:
		if cb.button_pressed and bool(cb.get_meta("is_correct", false)):
			p1_score += 1

	# ส่วนที่ 2: Drag & Drop จับคู่ 3 คำศัพท์ (3 คะแนน)
	_last_dragdrop_score = 0
	for i: int in range(mini(_part2_slots.size(), PART2_MATCH_SLOTS.size())):
		if _part2_slots[i].current_step_id == str(PART2_MATCH_SLOTS[i]["expected_id"]):
			_last_dragdrop_score += 1

	# ส่วนที่ 3: Backup Dropdown (2 คะแนน) + CheckBox (2 คะแนน)
	_last_dropdown_score = 0
	for q: Dictionary in PART3_DROPDOWN_QUESTIONS:
		var bid: int = int(q["blank_id"])
		var expected_id: String = str(q["correct_id"])
		var opt_btn: OptionButton = _part3_dropdowns.get(bid, null) as OptionButton
		if opt_btn and opt_btn.selected > 0:
			var chosen_id: String = str(opt_btn.get_item_metadata(opt_btn.selected))
			if chosen_id == expected_id:
				_last_dropdown_score += 1

	var p3_cb_score: int = 0
	for cb: CheckBox in _part3_checks:
		if cb.button_pressed and bool(cb.get_meta("is_correct", false)):
			p3_cb_score += 1

	_last_checkbox_score = p1_score + p3_cb_score
	_last_pretest_score = _last_checkbox_score + _last_dragdrop_score + _last_dropdown_score
	_last_accuracy = float(_last_pretest_score) * 10.0

	var elapsed_sec: float = maxf(1.0, float(Time.get_ticks_msec() - _started_at_msec) / 1000.0)
	_last_wpm = roundf((100.0 / elapsed_sec) * 60.0 * 10.0) / 10.0

func _on_submit_pretest_pressed() -> void:
	if is_resolved:
		return
	if not _is_all_answered():
		if _status_msg_label:
			_status_msg_label.text = "กรุณาตอบให้ครบทั้ง 3 ส่วน (ติ๊ก 3 ข้อ, จับคู่ 3 คำศัพท์, และ Backup 2 ตัวเลือก + 2 ติ๊ก) ก่อนส่ง"
		return

	_calculate_pretest_scores()
	submit_puzzle("PRETEST_COMPLETED")

func validate_answer(answer: Variant) -> bool:
	if answer is String and str(answer) == "PRETEST_COMPLETED":
		return _is_all_answered()
	return _is_all_answered()

func get_submission_metrics() -> Dictionary:
	_calculate_pretest_scores()
	var now_msec: int = Time.get_ticks_msec()
	var total_sec: float = maxf(0.1, float(now_msec - _started_at_msec) / 1000.0)
	var analysis_sec: float = 0.0
	if _first_interaction_msec > _started_at_msec:
		analysis_sec = float(_first_interaction_msec - _started_at_msec) / 1000.0
	var decision_sec: float = maxf(0.0, total_sec - analysis_sec)

	return {
		"puzzle_id": "P00",
		"assessment_type": "pretest",
		"wpm": _last_wpm,
		"accuracy": _last_accuracy,
		"pretest_score": _last_pretest_score,
		"max_score": 10,
		"dropdown_score": _last_dropdown_score,
		"checkbox_score": _last_checkbox_score,
		"dragdrop_score": _last_dragdrop_score,
		"analysis_duration_seconds": analysis_sec,
		"decision_duration_seconds": decision_sec
	}

func on_solve_success() -> void:
	if _submit_btn:
		_submit_btn.disabled = true
		_submit_btn.text = "[OK] บันทึกผล Pre-test เรียบร้อย (%d / 10 คะแนน)" % _last_pretest_score
	if _status_msg_label:
		_status_msg_label.add_theme_color_override("font_color", Color(0.1, 0.45, 0.22, 1.0))
		_status_msg_label.text = "บันทึกคำตอบเรียบร้อยแล้ว กำลังเข้าสู่เนื้อเรื่อง..."
	scene_completion_requested.emit()

func on_solve_failed() -> void:
	if _status_msg_label:
		_status_msg_label.text = "กรุณาตอบคำถามให้ครบทั้ง 3 ส่วนก่อนยืนยัน"
