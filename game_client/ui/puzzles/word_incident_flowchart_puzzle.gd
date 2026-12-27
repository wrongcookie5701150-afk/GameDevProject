extends BasePuzzleUI

## Light-theme MS Word Branching/Merging Incident Response Flowchart (Scene 7 Phase 7C - T14 / P09).
## Intentionally omits global class_name to avoid parallel class-cache conflicts.

signal flowchart_completed(posttest_score: int, metrics: Dictionary)

const FONT_THAI_REG: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")
const FONT_THAI_BOLD: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Bold.ttf")

const DRAG_DATA_TYPE: String = "word_incident_flowchart_card"

const STEP_CARDS: Array[Dictionary] = [
	{
		"id": "containment",
		"text": "ตัดการเชื่อมต่อ Wi-Fi กักกันคอมหลักทันที"
	},
	{
		"id": "triage_logs",
		"text": "ตรวจอาการเบื้องต้น (Event Viewer & ประวัติคลาวด์)"
	},
	{
		"id": "forensic_image",
		"text": "ทำสำเนา Read-Only ลงไดรฟ์แยก (EV-01)"
	},
	{
		"id": "isolated_analysis",
		"text": "สืบสวนบนเต่าดำ (เช็ก Hash, Log, Macro & ถอดรหัส)"
	},
	{
		"id": "safe_mode_cleanup",
		"text": "เข้า Safe Mode -> ลบ Scheduled Task -> กักกันไฟล์ร้าย"
	},
	{
		"id": "clean_restore_321",
		"text": "กู้ Snapshot สะอาด (18:55) ลงไดรฟ์แยกตามกฎ 3-2-1"
	}
]

const CORRECT_ORDER: Array[String] = [
	"containment",
	"triage_logs",
	"forensic_image",
	"isolated_analysis",
	"safe_mode_cleanup",
	"clean_restore_321"
]

const SLOT_PROMPTS: Array[String] = [
	"ขั้นที่ 1 (กักกันเบื้องต้น): [คลิกหรือวางการ์ดที่นี่]",
	"ขั้นที่ 2 (ตรวจสอบประวัติเบื้องต้น): [คลิกหรือวางการ์ดที่นี่]",
	"ขั้นที่ 3A (เตรียมหลักฐาน): [คลิกหรือวางการ์ดที่นี่]",
	"ขั้นที่ 3B (ตรวจในสภาพแวดล้อมปิด): [คลิกหรือวางการ์ดที่นี่]",
	"ขั้นที่ 4 (ถอนรากถอนโคนบนคอมหลัก): [คลิกหรือวางการ์ดที่นี่]",
	"ขั้นที่ 5 (กู้คืนข้อมูลปลอดภัย): [คลิกหรือวางการ์ดที่นี่]"
]

const SLOT_SHORT_NAMES: Array[String] = [
	"ขั้นที่ 1 (กักกันเบื้องต้น)",
	"ขั้นที่ 2 (ตรวจสอบประวัติเบื้องต้น)",
	"ขั้นที่ 3A (กิ่งสืบสวน: เตรียมหลักฐาน)",
	"ขั้นที่ 3B (กิ่งสืบสวน: ตรวจในสภาพแวดล้อมปิด)",
	"ขั้นที่ 4 (ถอนรากถอนโคนบนคอมหลัก)",
	"ขั้นที่ 5 (กู้คืนข้อมูลปลอดภัย)"
]

@onready var backdrop_dim: ColorRect = %BackdropDim
@onready var word_window_panel: Control = %WordWindowPanel
@onready var progress_badge_label: Label = %ProgressBadgeLabel
@onready var btn_close_word: Button = %BtnCloseWord
@onready var btn_reset_flow: Button = %BtnResetFlow
@onready var btn_save_report: Button = %BtnSaveReport
@onready var choice_pool_vbox: VBoxContainer = %ChoicePoolVBox
@onready var document_scroll: ScrollContainer = %DocumentScroll
@onready var flowchart_page_vbox: VBoxContainer = %FlowchartPageVBox
@onready var feedback_label: Label = %FeedbackLabel

@onready var slot_1_containment: Button = %Slot1Containment
@onready var slot_2_triage: Button = %Slot2Triage
@onready var slot_3a_forensic_image: Button = %Slot3AForensicImage
@onready var slot_3b_isolated_lab: Button = %Slot3BIsolatedLab
@onready var slot_4_safe_mode_cleanup: Button = %Slot4SafeModeCleanup
@onready var slot_5_restore_321: Button = %Slot5Restore321

var wrong_attempts: int = 0
var posttest_score: int = 0

var _slot_buttons: Array[Button] = []
var _slot_answers: Array[String] = ["", "", "", "", "", ""]
var _error_slots: Dictionary = {}
var _pool_buttons: Dictionary = {}
var _card_texts: Dictionary = {}
var _selected_card_id: String = ""
var _telemetry_dispatched: bool = false
var _last_metrics: Dictionary = {}

var _drag_overlay: CanvasLayer = null
var _floating_preview: PanelContainer = null
var _drag_grab_offset: Vector2 = Vector2.ZERO

var _style_chip_normal: StyleBoxFlat = null
var _style_chip_hover: StyleBoxFlat = null
var _style_chip_selected: StyleBoxFlat = null
var _style_slot_empty: StyleBoxFlat = null
var _style_slot_empty_hover: StyleBoxFlat = null
var _style_slot_filled: StyleBoxFlat = null
var _style_slot_filled_hover: StyleBoxFlat = null
var _style_slot_error: StyleBoxFlat = null
var _style_slot_ok: StyleBoxFlat = null


func _ready() -> void:
	if scene_id.is_empty():
		scene_id = "Scene_06"
	if String(task_id).is_empty():
		task_id = &"T14"
	if String(puzzle_id).is_empty():
		puzzle_id = &"P09"
	idle_highlight_seconds = 0.0

	_init_styles()
	_index_card_texts()
	_bind_slots()
	_build_choice_pool()
	_bind_toolbar_buttons()

	super._ready()
	_refresh_ui()


func _setup_draggable_window() -> void:
	# Keep centered 880x476 Word window locked inside 960x540 viewport.
	pass


func _process(_delta: float) -> void:
	super._process(_delta)
	if is_instance_valid(_floating_preview):
		var vp := get_viewport()
		if not vp or not vp.gui_is_dragging() or not is_visible_in_tree():
			_cleanup_drag_visuals()
		else:
			_floating_preview.position = vp.get_mouse_position() - _drag_grab_offset - Vector2(0.0, 6.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END or what == NOTIFICATION_EXIT_TREE:
		_cleanup_drag_visuals()


func _init_styles() -> void:
	_style_chip_normal = _make_box(Color(1.0, 1.0, 1.0, 1.0), Color(0.796, 0.835, 0.882, 1.0), 1)
	_style_chip_hover = _make_box(Color(0.937, 0.965, 1.0, 1.0), Color(0.231, 0.51, 0.965, 1.0), 1)
	_style_chip_selected = _make_box(Color(0.859, 0.918, 0.996, 1.0), Color(0.094, 0.353, 0.741, 1.0), 2)

	_style_slot_empty = _make_box(Color(0.969, 0.980, 0.996, 1.0), Color(0.580, 0.639, 0.722, 1.0), 1)
	_style_slot_empty_hover = _make_box(Color(0.910, 0.949, 1.0, 1.0), Color(0.145, 0.388, 0.922, 1.0), 2)
	_style_slot_filled = _make_box(Color(0.898, 0.945, 1.0, 1.0), Color(0.094, 0.353, 0.741, 1.0), 1)
	_style_slot_filled_hover = _make_box(Color(0.835, 0.906, 1.0, 1.0), Color(0.071, 0.275, 0.588, 1.0), 2)
	_style_slot_error = _make_box(Color(0.996, 0.949, 0.949, 1.0), Color(0.863, 0.149, 0.149, 1.0), 2)
	_style_slot_ok = _make_box(Color(0.941, 0.992, 0.957, 1.0), Color(0.082, 0.502, 0.239, 1.0), 2)


static func _make_box(bg: Color, border: Color, border_w: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	return sb


func _index_card_texts() -> void:
	_card_texts.clear()
	for card: Dictionary in STEP_CARDS:
		_card_texts[str(card["id"])] = str(card["text"])


func _bind_slots() -> void:
	_slot_buttons = [
		slot_1_containment,
		slot_2_triage,
		slot_3a_forensic_image,
		slot_3b_isolated_lab,
		slot_4_safe_mode_cleanup,
		slot_5_restore_321
	]
	for idx: int in range(_slot_buttons.size()):
		var slot_btn: Button = _slot_buttons[idx]
		if not slot_btn:
			continue
		slot_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		slot_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if not slot_btn.pressed.is_connected(_on_slot_pressed.bind(idx)):
			slot_btn.pressed.connect(_on_slot_pressed.bind(idx))
		slot_btn.set_drag_forwarding(
			_get_slot_drag_data.bind(idx),
			_can_drop_on_slot.bind(idx),
			_drop_on_slot.bind(idx)
		)


func _build_choice_pool() -> void:
	if not choice_pool_vbox:
		return
	for ch in choice_pool_vbox.get_children():
		ch.queue_free()
	_pool_buttons.clear()

	var cards: Array[Dictionary] = STEP_CARDS.duplicate(true)
	cards.shuffle()
	# Ensure cards do not start in exact 1..6 solution order.
	var matches_solution: bool = true
	for i: int in range(cards.size()):
		if str(cards[i]["id"]) != CORRECT_ORDER[i]:
			matches_solution = false
			break
	if matches_solution and cards.size() >= 2:
		var tmp: Dictionary = cards[0]
		cards[0] = cards[1]
		cards[1] = tmp

	for card: Dictionary in cards:
		var card_id: String = str(card["id"])
		var card_text: String = str(card["text"])
		var btn := Button.new()
		btn.name = "Chip_" + card_id
		btn.custom_minimum_size = Vector2(210, 44)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.text = ":: " + card_text
		btn.add_theme_font_override("font", FONT_THAI_REG)
		btn.add_theme_font_size_override("font_size", 11)
		btn.add_theme_color_override("font_color", Color(0.059, 0.090, 0.165, 1.0))
		btn.add_theme_color_override("font_hover_color", Color(0.094, 0.353, 0.741, 1.0))
		btn.add_theme_color_override("font_pressed_color", Color(0.071, 0.275, 0.588, 1.0))
		btn.add_theme_color_override("font_focus_color", Color(0.059, 0.090, 0.165, 1.0))
		btn.pressed.connect(_on_pool_chip_pressed.bind(card_id))
		btn.set_drag_forwarding(
			_get_pool_drag_data.bind(card_id),
			func(_at: Vector2, _data: Variant) -> bool: return false,
			func(_at: Vector2, _data: Variant) -> void: pass
		)
		choice_pool_vbox.add_child(btn)
		_pool_buttons[card_id] = btn


func _bind_toolbar_buttons() -> void:
	if btn_close_word and not btn_close_word.pressed.is_connected(hide):
		btn_close_word.pressed.connect(hide)
	if btn_reset_flow and not btn_reset_flow.pressed.is_connected(_on_reset_pressed):
		btn_reset_flow.pressed.connect(_on_reset_pressed)
	if btn_save_report and not btn_save_report.pressed.is_connected(_on_save_report_pressed):
		btn_save_report.pressed.connect(_on_save_report_pressed)


# ---------------------------------------------------------------------------
# Public / Headless Helper API
# ---------------------------------------------------------------------------
func place_card_in_slot(slot_index: int, card_id: String) -> void:
	if is_resolved:
		return
	if slot_index < 0 or slot_index >= _slot_answers.size():
		return
	if not card_id.is_empty() and not _card_texts.has(card_id):
		return

	mark_decision_started()
	_error_slots.clear()

	if not card_id.is_empty():
		for i: int in range(_slot_answers.size()):
			if i != slot_index and _slot_answers[i] == card_id:
				_slot_answers[i] = ""

	_slot_answers[slot_index] = card_id
	_selected_card_id = ""
	var gs = get_node_or_null("/root/GlobalSettings")
	if gs and gs.has_method("play_ui_click"):
		gs.call("play_ui_click")
	_refresh_ui()


func submit_flowchart() -> bool:
	return _evaluate_and_submit()


func reset_flowchart() -> void:
	_on_reset_pressed()


# ---------------------------------------------------------------------------
# Click & Drag-and-Drop Handlers
# ---------------------------------------------------------------------------
func _on_pool_chip_pressed(card_id: String) -> void:
	if is_resolved:
		return
	mark_decision_started()
	if _selected_card_id == card_id:
		_selected_card_id = ""
		_set_feedback("ยกเลิกการเลือกการ์ดแล้ว - คลิกตัวเลือกด้านซ้ายหรือลากไปวางใน Flowchart", "info")
	else:
		_selected_card_id = card_id
		_set_feedback("เลือกอยู่: \"%s\" - คลิกช่องว่างใน Flowchart เพื่อวาง" % str(_card_texts.get(card_id, card_id)), "info")
	_refresh_ui()


func _on_slot_pressed(slot_index: int) -> void:
	if is_resolved:
		return
	if slot_index < 0 or slot_index >= _slot_answers.size():
		return
	mark_decision_started()
	_error_slots.clear()

	if not _selected_card_id.is_empty():
		place_card_in_slot(slot_index, _selected_card_id)
		_set_feedback("วางขั้นตอนลงใน%sแล้ว" % SLOT_SHORT_NAMES[slot_index], "info")
	elif not _slot_answers[slot_index].is_empty():
		_slot_answers[slot_index] = ""
		_refresh_ui()
		_set_feedback("นำการ์ดออกจาก%sกลับไปยังแถบตัวเลือกแล้ว" % SLOT_SHORT_NAMES[slot_index], "info")
	else:
		_set_feedback("คลิกเลือกตัวเลือกจากแถบด้านซ้ายก่อน (หรือลากการ์ดมาวางในช่องนี้)", "info")


func _on_reset_pressed() -> void:
	if is_resolved:
		return
	mark_decision_started()
	for i: int in range(_slot_answers.size()):
		_slot_answers[i] = ""
	_error_slots.clear()
	_selected_card_id = ""
	_refresh_ui()
	_set_feedback("ล้างแผนผังทั้งหมดแล้ว - เริ่มจัดเรียงขั้นตอนใหม่ได้เลย", "info")


func _on_save_report_pressed() -> void:
	_evaluate_and_submit()


func _get_pool_drag_data(at_position: Vector2, card_id: String) -> Variant:
	if is_resolved or card_id.is_empty():
		return null
	var btn: Button = _pool_buttons.get(card_id, null) as Button
	if not btn or btn.disabled:
		return null
	_spawn_drag_preview(btn, at_position, str(_card_texts.get(card_id, card_id)))
	return {
		"type": DRAG_DATA_TYPE,
		"card_id": card_id,
		"from_slot": -1
	}


func _get_slot_drag_data(at_position: Vector2, slot_index: int) -> Variant:
	if is_resolved or slot_index < 0 or slot_index >= _slot_answers.size():
		return null
	var card_id: String = _slot_answers[slot_index]
	if card_id.is_empty():
		return null
	var slot_btn: Button = _slot_buttons[slot_index]
	if slot_btn:
		_spawn_drag_preview(slot_btn, at_position, str(_card_texts.get(card_id, card_id)))
	return {
		"type": DRAG_DATA_TYPE,
		"card_id": card_id,
		"from_slot": slot_index
	}


func _can_drop_on_slot(_at_position: Vector2, data: Variant, _slot_index: int) -> bool:
	if is_resolved:
		return false
	return data is Dictionary and str(data.get("type", "")) == DRAG_DATA_TYPE


func _drop_on_slot(_at_position: Vector2, data: Variant, to_slot: int) -> void:
	_cleanup_drag_visuals()
	if is_resolved or not (data is Dictionary):
		return
	var dict: Dictionary = data
	var incoming_id: String = str(dict.get("card_id", ""))
	var from_slot: int = int(dict.get("from_slot", -1))
	if incoming_id.is_empty() or to_slot < 0 or to_slot >= _slot_answers.size():
		return

	mark_decision_started()
	_error_slots.clear()
	_selected_card_id = ""

	var displaced_id: String = _slot_answers[to_slot]
	if from_slot >= 0 and from_slot < _slot_answers.size() and from_slot != to_slot:
		_slot_answers[from_slot] = displaced_id
	else:
		for i: int in range(_slot_answers.size()):
			if i != to_slot and _slot_answers[i] == incoming_id:
				_slot_answers[i] = ""

	_slot_answers[to_slot] = incoming_id
	_refresh_ui()
	_set_feedback("วางขั้นตอนลงใน%sแล้ว" % SLOT_SHORT_NAMES[to_slot], "info")


func _spawn_drag_preview(source_btn: Control, at_position: Vector2, label_text: String) -> void:
	_cleanup_drag_visuals()
	var empty_preview := Control.new()
	empty_preview.custom_minimum_size = Vector2(1, 1)
	source_btn.set_drag_preview(empty_preview)

	var vp := get_viewport()
	if not vp:
		return

	_drag_overlay = CanvasLayer.new()
	_drag_overlay.name = "WordFlowchartDragOverlay"
	_drag_overlay.layer = 120
	vp.add_child(_drag_overlay)

	var w: float = clampf(source_btn.size.x, 210.0, 290.0)
	var h: float = maxf(source_btn.size.y, 40.0)
	var preview := PanelContainer.new()
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.custom_minimum_size = Vector2(w, h)
	preview.size = Vector2(w, h)
	preview.pivot_offset = Vector2(w * 0.5, h * 0.5)
	preview.rotation_degrees = -1.0
	preview.scale = Vector2(1.02, 1.02)

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.094, 0.353, 0.741, 0.96)
	sb.border_color = Color(0.576, 0.773, 0.992, 1.0)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	sb.shadow_size = 12
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	sb.shadow_offset = Vector2(0, 6)
	preview.add_theme_stylebox_override("panel", sb)

	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = ":: " + label_text
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", FONT_THAI_REG)
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	preview.add_child(lbl)

	_drag_grab_offset = Vector2(clampf(at_position.x, 20.0, w - 20.0), clampf(at_position.y, 10.0, h - 10.0))
	preview.position = vp.get_mouse_position() - _drag_grab_offset - Vector2(0.0, 6.0)
	_drag_overlay.add_child(preview)
	_floating_preview = preview


func _cleanup_drag_visuals() -> void:
	if is_instance_valid(_floating_preview):
		_floating_preview.queue_free()
	_floating_preview = null
	if is_instance_valid(_drag_overlay):
		_drag_overlay.queue_free()
	_drag_overlay = null


# ---------------------------------------------------------------------------
# Validation & T14 Telemetry
# ---------------------------------------------------------------------------
func _evaluate_and_submit() -> bool:
	if is_resolved:
		return true

	mark_decision_started()
	attempt_count += 1
	_error_slots.clear()

	var empty_indices: Array[int] = []
	var wrong_indices: Array[int] = []
	for i: int in range(CORRECT_ORDER.size()):
		if _slot_answers[i].is_empty():
			empty_indices.append(i)
			_error_slots[i] = true
		elif _slot_answers[i] != CORRECT_ORDER[i]:
			wrong_indices.append(i)
			_error_slots[i] = true

	if not empty_indices.is_empty() or not wrong_indices.is_empty():
		wrong_attempts += 1
		_refresh_ui()
		if not empty_indices.is_empty():
			var first_empty: int = empty_indices[0]
			_set_feedback(
				"ยังเติมผังไม่ครบ (%d/6 ช่อง) - โปรดใส่ขั้นตอนใน%sให้ครบก่อนกด Save"
				% [6 - empty_indices.size(), SLOT_SHORT_NAMES[first_empty]],
				"error"
			)
		else:
			var first_wrong: int = wrong_indices[0]
			_set_feedback(
				"พบ %d จุดที่ยังไม่ตรงลำดับหรือสาขา (เช่น %s) - คลิกการ์ดกรอบแดงเพื่อนำออกหรือสลับแล้ว Save ใหม่"
				% [wrong_indices.size(), SLOT_SHORT_NAMES[first_wrong]],
				"error"
			)
		puzzle_submitted.emit(false, attempt_count)
		return false

	_finalize_t14_success()
	return true


func _finalize_t14_success() -> void:
	if _telemetry_dispatched:
		return
	_telemetry_dispatched = true

	posttest_score = maxi(4, 10 - wrong_attempts * 2)
	TelemetryManager.posttest_score = posttest_score

	var duration_seconds: float = 0.0
	if _task_started and not String(task_id).is_empty():
		duration_seconds = TelemetryManager.stop_task_timer(String(task_id))
		_task_started = false

	var now_msec: int = Time.get_ticks_msec()
	var analysis_seconds: float = 0.0
	var decision_seconds: float = duration_seconds
	if _analysis_start_msec > 0 and _first_decision_recorded:
		analysis_seconds = maxf(0.0, float(_decision_start_msec - _analysis_start_msec) / 1000.0)
		decision_seconds = maxf(0.0, float(now_msec - _decision_start_msec) / 1000.0)

	var report_answers: Dictionary = {
		"slot_1_containment": _slot_answers[0],
		"slot_2_triage": _slot_answers[1],
		"slot_3a_forensic_image": _slot_answers[2],
		"slot_3b_isolated_lab": _slot_answers[3],
		"slot_4_safe_mode_cleanup": _slot_answers[4],
		"slot_5_restore_321": _slot_answers[5]
	}
	var conclusions_pct: int = int(round(float(posttest_score) / 10.0 * 100.0))

	_last_metrics = {
		"puzzle_id": String(puzzle_id),
		"assessment_type": "posttest",
		"conclusions_score": conclusions_pct,
		"posttest_score": posttest_score,
		"max_score": 10,
		"correct_count": 6,
		"report_answers": report_answers,
		"attempts": maxi(1, attempt_count),
		"wrong_attempts": wrong_attempts,
		"analysis_time_seconds": analysis_seconds,
		"decision_time_seconds": decision_seconds,
		"scenario_id": TelemetryManager.get_scenario_for_task(String(task_id)),
		"hint_tier_reached": current_hint_tier
	}

	var param: BaseTelemetryParam = _build_telemetry_param(true, duration_seconds, _last_metrics)
	TelemetryManager.track_param(param)

	is_resolved = true
	_refresh_ui()
	_set_feedback("บันทึกรายงาน Report.docx สำเร็จ! คะแนนสรุปผังเหตุการณ์: %d / 10" % posttest_score, "ok")
	if btn_save_report:
		btn_save_report.disabled = true
		btn_save_report.text = "[OK] บันทึกสำเร็จแล้ว"
	if btn_reset_flow:
		btn_reset_flow.disabled = true

	puzzle_submitted.emit(true, maxi(1, attempt_count))
	flowchart_completed.emit(posttest_score, _last_metrics.duplicate(true))
	puzzle_resolved.emit()


func validate_answer(_answer: Variant) -> bool:
	for i: int in range(CORRECT_ORDER.size()):
		if _slot_answers[i] != CORRECT_ORDER[i]:
			return false
	return true


func get_submission_metrics() -> Dictionary:
	return _last_metrics.duplicate(true)


func _build_telemetry_param(
	p_is_correct: bool,
	duration_seconds: float,
	metrics: Dictionary
) -> BaseTelemetryParam:
	var param: AssessmentTelemetryParam = AssessmentTelemetryParam.new()
	param.scene_id = scene_id
	param.task_id = String(task_id)
	param.event_type = "puzzle_submitted"
	param.duration_seconds = duration_seconds
	param.is_correct = p_is_correct
	param.attempt_count = maxi(1, attempt_count)
	param.hint_used = hint_used
	param.metrics = metrics.duplicate(true)
	param.assessment_type = "posttest"
	param.sync_metrics()
	return param


# ---------------------------------------------------------------------------
# UI Refresh Helpers
# ---------------------------------------------------------------------------
func _refresh_ui() -> void:
	var placed_ids: Dictionary = {}
	var filled_count: int = 0

	for i: int in range(_slot_buttons.size()):
		var slot_btn: Button = _slot_buttons[i]
		if not slot_btn:
			continue
		var card_id: String = _slot_answers[i]
		var is_err: bool = _error_slots.has(i)

		if card_id.is_empty():
			slot_btn.text = SLOT_PROMPTS[i]
			slot_btn.add_theme_color_override(
				"font_color",
				Color(0.725, 0.110, 0.110, 1.0) if is_err else Color(0.278, 0.333, 0.412, 1.0)
			)
			slot_btn.add_theme_color_override("font_hover_color", Color(0.094, 0.353, 0.741, 1.0))
			slot_btn.add_theme_color_override("font_focus_color", Color(0.094, 0.353, 0.741, 1.0))
			slot_btn.add_theme_stylebox_override("normal", _style_slot_error if is_err else _style_slot_empty)
			slot_btn.add_theme_stylebox_override("hover", _style_slot_empty_hover)
			slot_btn.add_theme_stylebox_override("focus", _style_slot_empty_hover)
			slot_btn.add_theme_stylebox_override("pressed", _style_slot_empty_hover)
		else:
			placed_ids[card_id] = true
			filled_count += 1
			var prefix: String = SLOT_SHORT_NAMES[i]
			var card_text: String = str(_card_texts.get(card_id, card_id))
			slot_btn.text = "%s:\n%s  (คลิกเพื่อนำออก)" % [prefix, card_text] if not is_resolved else "%s:\n[OK] %s" % [prefix, card_text]

			if is_resolved:
				slot_btn.add_theme_color_override("font_color", Color(0.059, 0.349, 0.173, 1.0))
				slot_btn.add_theme_stylebox_override("normal", _style_slot_ok)
				slot_btn.add_theme_stylebox_override("hover", _style_slot_ok)
				slot_btn.add_theme_stylebox_override("disabled", _style_slot_ok)
				slot_btn.disabled = true
			elif is_err:
				slot_btn.add_theme_color_override("font_color", Color(0.600, 0.106, 0.106, 1.0))
				slot_btn.add_theme_stylebox_override("normal", _style_slot_error)
				slot_btn.add_theme_stylebox_override("hover", _style_slot_error)
				slot_btn.add_theme_stylebox_override("focus", _style_slot_error)
			else:
				slot_btn.add_theme_color_override("font_color", Color(0.059, 0.090, 0.165, 1.0))
				slot_btn.add_theme_color_override("font_hover_color", Color(0.071, 0.275, 0.588, 1.0))
				slot_btn.add_theme_color_override("font_focus_color", Color(0.071, 0.275, 0.588, 1.0))
				slot_btn.add_theme_stylebox_override("normal", _style_slot_filled)
				slot_btn.add_theme_stylebox_override("hover", _style_slot_filled_hover)
				slot_btn.add_theme_stylebox_override("focus", _style_slot_filled_hover)
				slot_btn.add_theme_stylebox_override("pressed", _style_slot_filled_hover)

	for card_id: String in _pool_buttons.keys():
		var chip: Button = _pool_buttons[card_id] as Button
		if not chip:
			continue
		var is_placed: bool = placed_ids.has(card_id)
		var is_selected: bool = (_selected_card_id == card_id)
		chip.visible = not is_placed
		chip.disabled = is_placed or is_resolved
		if is_selected:
			chip.add_theme_stylebox_override("normal", _style_chip_selected)
			chip.add_theme_stylebox_override("hover", _style_chip_selected)
			chip.add_theme_stylebox_override("focus", _style_chip_selected)
			chip.add_theme_color_override("font_color", Color(0.071, 0.275, 0.588, 1.0))
		else:
			chip.add_theme_stylebox_override("normal", _style_chip_normal)
			chip.add_theme_stylebox_override("hover", _style_chip_hover)
			chip.add_theme_stylebox_override("focus", _style_chip_hover)
			chip.add_theme_color_override("font_color", Color(0.059, 0.090, 0.165, 1.0))

	if progress_badge_label:
		progress_badge_label.text = "เติมผังแล้ว %d / 6" % filled_count


func _set_feedback(msg: String, mode: String) -> void:
	if not feedback_label:
		return
	feedback_label.text = msg
	match mode:
		"error":
			feedback_label.add_theme_color_override("font_color", Color(0.725, 0.110, 0.110, 1.0))
		"ok":
			feedback_label.add_theme_color_override("font_color", Color(0.082, 0.502, 0.239, 1.0))
		_:
			feedback_label.add_theme_color_override("font_color", Color(0.118, 0.227, 0.541, 1.0))
