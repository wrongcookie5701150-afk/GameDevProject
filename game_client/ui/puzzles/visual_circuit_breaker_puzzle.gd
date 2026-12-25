class_name VisualCircuitBreakerPuzzle
extends BasePuzzleUI

## Standalone Visual Circuit Breaker Post-Test Component (Issue #34 / V2-13, T14/P09).
## Visualizes 5 malware attack/recovery nodes connected by live power lines.
## Players sever the nodes in valid cause-and-effect sequence without March hints;
## wrong clicks bounce back with 1-line causal explanations and log misconceptions.

signal circuit_completed(posttest_score: int, metrics: Dictionary)

const FONT_THAI: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")
const FONT_THAI_REG: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Regular.ttf")

const CORRECT_ORDER: Array[String] = [
	"entry_vector",
	"safe_mode",
	"scheduled_task",
	"payload_autosync",
	"clean_restore"
]

const NODE_SPECS: Array[Dictionary] = [
	{
		"id": "entry_vector",
		"title": "Entry Vector",
		"subtitle": "อีเมล @universcity.example & ปุ่ม Enable Macro",
		"pos": Vector2(16, 16)
	},
	{
		"id": "safe_mode",
		"title": "OS Boot / Safe Mode",
		"subtitle": "ตัดเน็ต & รีบูตเข้า Safe Mode หยุดโปรเซสเบื้องหลัง",
		"pos": Vector2(164, 152)
	},
	{
		"id": "scheduled_task",
		"title": "Scheduled Task",
		"subtitle": "ปิดและลบงาน Office_Update_Helper ออกจากระบบ",
		"pos": Vector2(308, 16)
	},
	{
		"id": "payload_autosync",
		"title": "Payload & Auto-Sync",
		"subtitle": "กักกันไฟล์ FILE_WIPE (.dat) และคง Auto-Sync OFF",
		"pos": Vector2(456, 152)
	},
	{
		"id": "clean_restore",
		"title": "Clean Restore (< 19:02)",
		"subtitle": "กู้เวอร์ชันสะอาด v2 (18:55 น.) ลงไดรฟ์แยก 3-2-1",
		"pos": Vector2(600, 16)
	}
]

const NODE_SIZE: Vector2 = Vector2(182, 92)

var _panel: Panel = null
var _wire_canvas: Control = null
var _feedback_lbl: Label = null
var _progress_lbl: Label = null
var _continue_btn: Button = null
var _node_cards: Dictionary = {} # node_id -> Button
var _node_badges: Dictionary = {} # node_id -> Label

var _current_step: int = 0
var _wrong_clicks: int = 0
var _misconceptions: Array[String] = []
var _cut_order: Array[String] = []
var _computed_posttest_score: int = 0
var _pulse_phase: float = 0.0
var _node_tweens: Dictionary = {}


func _ready() -> void:
	task_id = &"T14"
	puzzle_id = &"P09"
	if scene_id.is_empty():
		scene_id = "Scene_06"
	hint_tier_1 = ""
	hint_tier_2 = ""
	hint_tier_3 = ""
	idle_highlight_seconds = 0.0
	_build_ui()
	super._ready()
	_reset_circuit_state()


func start_puzzle() -> void:
	super.start_puzzle()
	_reset_circuit_state()


func _process(delta: float) -> void:
	if not visible:
		return
	_pulse_phase = fmod(_pulse_phase + delta * 1.4, 1.0)
	if is_instance_valid(_wire_canvas):
		_wire_canvas.queue_redraw()


func _reset_circuit_state() -> void:
	_current_step = 0
	_wrong_clicks = 0
	_misconceptions.clear()
	_cut_order.clear()
	_computed_posttest_score = 0
	is_resolved = false
	if is_instance_valid(_continue_btn):
		_continue_btn.hide()
	if is_instance_valid(_feedback_lbl):
		_feedback_lbl.text = "คลิกตัดวงจรแต่ละจุดตามลำดับเหตุและผลจริง (ไม่มีคำใบ้ — วัดความเข้าใจหลังปฏิบัติ)"
		_feedback_lbl.add_theme_color_override("font_color", Color(0.78, 0.88, 0.98, 1.0))
	_refresh_nodes_visual()


func get_posttest_score() -> int:
	return _computed_posttest_score


func validate_answer(answer: Variant) -> bool:
	if answer is Dictionary:
		var order: Array = (answer as Dictionary).get("order", [])
		if order.size() != CORRECT_ORDER.size():
			return false
		for i in range(CORRECT_ORDER.size()):
			if str(order[i]) != CORRECT_ORDER[i]:
				return false
		return true
	return _cut_order == CORRECT_ORDER


func get_submission_metrics() -> Dictionary:
	var accuracy_pct: float = clampf(5.0 / float(5 + _wrong_clicks) * 100.0, 0.0, 100.0)
	var conclusions_val: int = clampi(_computed_posttest_score * 10, 0, 100)
	return {
		"posttest_score": _computed_posttest_score,
		"conclusions_score": conclusions_val,
		"first_try_accuracy": roundf(accuracy_pct * 10.0) / 10.0,
		"wrong_clicks": _wrong_clicks,
		"misconceptions": _misconceptions.duplicate(),
		"cut_order": _cut_order.duplicate()
	}


func _build_telemetry_param(
	is_correct: bool,
	duration_seconds: float,
	metrics: Dictionary
) -> BaseTelemetryParam:
	var param := AssessmentTelemetryParam.new()
	param.scene_id = scene_id
	param.task_id = String(task_id)
	param.event_type = "puzzle_submitted"
	param.duration_seconds = duration_seconds
	param.is_correct = is_correct
	param.attempt_count = attempt_count
	param.hint_used = false
	param.metrics = metrics.duplicate(true)
	param.assessment_type = "visual_circuit_breaker"
	param.sync_metrics()
	return param


func on_solve_success() -> void:
	if is_instance_valid(_feedback_lbl):
		_feedback_lbl.text = "✓ ตัดวงจรมัลแวร์ทั้ง 5 จุดสำเร็จ! ระบบกู้คืนได้อย่างปลอดภัยสมบูรณ์"
		_feedback_lbl.add_theme_color_override("font_color", Color(0.42, 0.96, 0.62, 1.0))
	if is_instance_valid(_continue_btn):
		_continue_btn.show()
		_continue_btn.move_to_front()


func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.05, 0.09, 0.80)
	add_child(dim)

	_panel = Panel.new()
	_panel.name = "Panel"
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -412.0
	_panel.offset_right = 412.0
	_panel.offset_top = -222.0
	_panel.offset_bottom = 222.0

	var p_sb := StyleBoxFlat.new()
	p_sb.bg_color = Color(0.07, 0.10, 0.16, 0.98)
	p_sb.border_width_left = 2
	p_sb.border_width_top = 2
	p_sb.border_width_right = 2
	p_sb.border_width_bottom = 2
	p_sb.border_color = Color(0.28, 0.56, 0.86, 0.92)
	p_sb.corner_radius_top_left = 10
	p_sb.corner_radius_top_right = 10
	p_sb.corner_radius_bottom_left = 10
	p_sb.corner_radius_bottom_right = 10
	p_sb.shadow_size = 16
	p_sb.shadow_color = Color(0, 0, 0, 0.5)
	_panel.add_theme_stylebox_override("panel", p_sb)
	add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 0)
	_panel.add_child(vbox)

	# Header
	var header := PanelContainer.new()
	header.name = "TopHeaderBar"
	header.custom_minimum_size = Vector2(0, 38)
	var h_sb := StyleBoxFlat.new()
	h_sb.bg_color = Color(0.11, 0.18, 0.30, 1.0)
	h_sb.corner_radius_top_left = 8
	h_sb.corner_radius_top_right = 8
	h_sb.content_margin_left = 14.0
	h_sb.content_margin_right = 14.0
	h_sb.content_margin_top = 6.0
	h_sb.content_margin_bottom = 6.0
	header.add_theme_stylebox_override("panel", h_sb)
	vbox.add_child(header)

	var hrow := HBoxContainer.new()
	header.add_child(hrow)

	var title_lbl := Label.new()
	title_lbl.name = "TitleLabel"
	title_lbl.text = "Visual Circuit Breaker — ตัดวงจรการโจมตีของมัลแวร์ทั้งระบบ"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_override("font", FONT_THAI)
	title_lbl.add_theme_font_size_override("font_size", 14)
	title_lbl.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0, 1.0))
	hrow.add_child(title_lbl)

	_progress_lbl = Label.new()
	_progress_lbl.name = "CircuitProgressLabel"
	_progress_lbl.text = "0 / 5 โหนด"
	_progress_lbl.add_theme_font_override("font", FONT_THAI)
	_progress_lbl.add_theme_font_size_override("font_size", 12)
	_progress_lbl.add_theme_color_override("font_color", Color(0.56, 0.86, 1.0, 1.0))
	hrow.add_child(_progress_lbl)

	# Circuit Board Container
	var board_wrap := PanelContainer.new()
	board_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var bw_sb := StyleBoxFlat.new()
	bw_sb.bg_color = Color(0.045, 0.065, 0.11, 1.0)
	bw_sb.content_margin_left = 12.0
	bw_sb.content_margin_right = 12.0
	bw_sb.content_margin_top = 12.0
	bw_sb.content_margin_bottom = 12.0
	board_wrap.add_theme_stylebox_override("panel", bw_sb)
	vbox.add_child(board_wrap)

	var board := Control.new()
	board.name = "CircuitBoard"
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board_wrap.add_child(board)

	_wire_canvas = Control.new()
	_wire_canvas.name = "WireCanvas"
	_wire_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wire_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wire_canvas.draw.connect(_draw_circuit_wires)
	board.add_child(_wire_canvas)

	for spec: Dictionary in NODE_SPECS:
		var nid: String = str(spec["id"])
		var card := Button.new()
		card.name = "NodeCard_" + nid
		card.position = spec["pos"]
		card.size = NODE_SIZE
		card.focus_mode = Control.FOCUS_NONE
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.text = ""

		var vb := VBoxContainer.new()
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_theme_constant_override("separation", 3)
		var m := MarginContainer.new()
		m.set_anchors_preset(Control.PRESET_FULL_RECT)
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.add_theme_constant_override("margin_left", 8)
		m.add_theme_constant_override("margin_right", 8)
		m.add_theme_constant_override("margin_top", 6)
		m.add_theme_constant_override("margin_bottom", 6)
		m.add_child(vb)
		card.add_child(m)

		var badge := Label.new()
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_theme_font_override("font", FONT_THAI)
		badge.add_theme_font_size_override("font_size", 10)
		vb.add_child(badge)

		var ntitle := Label.new()
		ntitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ntitle.text = str(spec["title"])
		ntitle.add_theme_font_override("font", FONT_THAI)
		ntitle.add_theme_font_size_override("font_size", 12)
		ntitle.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0, 1.0))
		vb.add_child(ntitle)

		var nsub := Label.new()
		nsub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nsub.text = str(spec["subtitle"])
		nsub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nsub.add_theme_font_override("font", FONT_THAI_REG)
		nsub.add_theme_font_size_override("font_size", 10)
		nsub.add_theme_color_override("font_color", Color(0.76, 0.82, 0.92, 0.95))
		vb.add_child(nsub)

		var captured_id: String = nid
		card.pressed.connect(func() -> void:
			_on_node_clicked(captured_id)
		)
		board.add_child(card)
		_node_cards[nid] = card
		_node_badges[nid] = badge

	# Bottom Feedback & Continue Footer
	var footer := PanelContainer.new()
	footer.custom_minimum_size = Vector2(0, 74)
	var f_sb := StyleBoxFlat.new()
	f_sb.bg_color = Color(0.09, 0.13, 0.21, 1.0)
	f_sb.border_width_top = 1
	f_sb.border_color = Color(0.24, 0.42, 0.66, 0.85)
	f_sb.corner_radius_bottom_left = 8
	f_sb.corner_radius_bottom_right = 8
	f_sb.content_margin_left = 14.0
	f_sb.content_margin_right = 14.0
	f_sb.content_margin_top = 8.0
	f_sb.content_margin_bottom = 8.0
	footer.add_theme_stylebox_override("panel", f_sb)
	vbox.add_child(footer)

	var frow := HBoxContainer.new()
	frow.add_theme_constant_override("separation", 12)
	footer.add_child(frow)

	_feedback_lbl = Label.new()
	_feedback_lbl.name = "FeedbackLabel"
	_feedback_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_feedback_lbl.add_theme_font_override("font", FONT_THAI)
	_feedback_lbl.add_theme_font_size_override("font_size", 12)
	frow.add_child(_feedback_lbl)

	_continue_btn = Button.new()
	_continue_btn.name = "CompleteContinueButton"
	_continue_btn.text = "เสร็จสิ้น — เข้าสู่เช้าวันถัดไป ›"
	_continue_btn.custom_minimum_size = Vector2(220, 38)
	_continue_btn.focus_mode = Control.FOCUS_NONE
	_continue_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_continue_btn.add_theme_font_override("font", FONT_THAI)
	_continue_btn.add_theme_font_size_override("font_size", 12)
	var c_sb := StyleBoxFlat.new()
	c_sb.bg_color = Color(0.12, 0.56, 0.32, 1.0)
	c_sb.border_width_left = 1
	c_sb.border_width_top = 1
	c_sb.border_width_right = 1
	c_sb.border_width_bottom = 1
	c_sb.border_color = Color(0.45, 0.96, 0.65, 1.0)
	c_sb.corner_radius_top_left = 6
	c_sb.corner_radius_top_right = 6
	c_sb.corner_radius_bottom_left = 6
	c_sb.corner_radius_bottom_right = 6
	var c_hov := c_sb.duplicate() as StyleBoxFlat
	c_hov.bg_color = Color(0.16, 0.68, 0.38, 1.0)
	_continue_btn.add_theme_stylebox_override("normal", c_sb)
	_continue_btn.add_theme_stylebox_override("hover", c_hov)
	_continue_btn.add_theme_stylebox_override("pressed", c_hov)
	_continue_btn.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	_continue_btn.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
	_continue_btn.pressed.connect(_on_continue_pressed)
	_continue_btn.hide()
	frow.add_child(_continue_btn)


func _draw_circuit_wires() -> void:
	if not is_instance_valid(_wire_canvas):
		return
	for i in range(CORRECT_ORDER.size() - 1):
		var a_id: String = CORRECT_ORDER[i]
		var b_id: String = CORRECT_ORDER[i + 1]
		var card_a := _node_cards.get(a_id, null) as Control
		var card_b := _node_cards.get(b_id, null) as Control
		if not card_a or not card_b:
			continue
		var p1: Vector2 = card_a.position + NODE_SIZE * 0.5
		var p2: Vector2 = card_b.position + NODE_SIZE * 0.5
		var is_severed: bool = _cut_order.has(a_id)
		var wire_col := Color(0.24, 0.88, 0.52, 0.85) if is_severed else Color(0.92, 0.24, 0.24, 0.85)
		_wire_canvas.draw_line(p1, p2, wire_col, 3.5, true)
		if not is_severed:
			var pulse_pos: Vector2 = p1.lerp(p2, _pulse_phase)
			_wire_canvas.draw_circle(pulse_pos, 5.5, Color(1.0, 0.55, 0.42, 0.95))
		else:
			var mid: Vector2 = (p1 + p2) * 0.5
			_wire_canvas.draw_circle(mid, 6.0, Color(0.18, 0.72, 0.42, 1.0))


func _refresh_nodes_visual() -> void:
	if is_instance_valid(_progress_lbl):
		_progress_lbl.text = "%d / %d โหนด" % [_cut_order.size(), CORRECT_ORDER.size()]
	for nid: String in _node_cards.keys():
		var card := _node_cards[nid] as Button
		var badge := _node_badges.get(nid, null) as Label
		var severed: bool = _cut_order.has(nid)
		var sb := StyleBoxFlat.new()
		sb.corner_radius_top_left = 7
		sb.corner_radius_top_right = 7
		sb.corner_radius_bottom_left = 7
		sb.corner_radius_bottom_right = 7
		sb.border_width_left = 2
		sb.border_width_top = 2
		sb.border_width_right = 2
		sb.border_width_bottom = 2
		if severed:
			sb.bg_color = Color(0.08, 0.24, 0.16, 0.96)
			sb.border_color = Color(0.32, 0.92, 0.56, 1.0)
			if badge:
				badge.text = "✓ SEVERED"
				badge.add_theme_color_override("font_color", Color(0.45, 0.96, 0.65, 1.0))
		else:
			sb.bg_color = Color(0.22, 0.10, 0.12, 0.96)
			sb.border_color = Color(0.92, 0.34, 0.34, 0.92)
			if badge:
				badge.text = "⚡ ACTIVE THREAT"
				badge.add_theme_color_override("font_color", Color(1.0, 0.55, 0.52, 1.0))
		card.add_theme_stylebox_override("normal", sb)
		var hov := sb.duplicate() as StyleBoxFlat
		if not severed:
			hov.bg_color = Color(0.30, 0.13, 0.16, 1.0)
			hov.border_color = Color(1.0, 0.65, 0.45, 1.0)
		card.add_theme_stylebox_override("hover", hov)
		card.add_theme_stylebox_override("pressed", hov)


func _on_node_clicked(node_id: String) -> void:
	if is_resolved:
		return
	mark_decision_started()
	if _cut_order.has(node_id):
		if is_instance_valid(_feedback_lbl):
			_feedback_lbl.text = "โหนดนี้ถูกตัดวงจรไปแล้ว"
			_feedback_lbl.add_theme_color_override("font_color", Color(0.65, 0.85, 0.95, 1.0))
		return

	var expected_id: String = CORRECT_ORDER[_current_step]
	if node_id == expected_id:
		_cut_order.append(node_id)
		_current_step += 1
		if has_node("/root/GlobalSettings"):
			GlobalSettings.play_sfx("notify_info", 0.04, -2.0)
		_refresh_nodes_visual()
		if _current_step >= CORRECT_ORDER.size():
			_finalize_circuit_success()
		else:
			if is_instance_valid(_feedback_lbl):
				_feedback_lbl.text = "✓ ตัดโหนด %s แล้ว! (%d/5) ดำเนินการจุดเชื่อมโยงถัดไป" % [node_id, _cut_order.size()]
				_feedback_lbl.add_theme_color_override("font_color", Color(0.45, 0.95, 0.65, 1.0))
		return

	# Out of causal sequence -> bounce back with 1-line misconception feedback
	_wrong_clicks += 1
	var mis_tag: String = "%s_before_%s" % [node_id, expected_id]
	if not _misconceptions.has(mis_tag):
		_misconceptions.append(mis_tag)
	if has_node("/root/GlobalSettings"):
		GlobalSettings.play_sfx("notify_alert", 0.04, -3.0)
	_bounce_node_card(node_id)
	if is_instance_valid(_feedback_lbl):
		_feedback_lbl.text = _causal_error_message(node_id, expected_id)
		_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.56, 0.46, 1.0))


func _bounce_node_card(node_id: String) -> void:
	var card := _node_cards.get(node_id, null) as Control
	if not card:
		return
	var orig_pos: Vector2 = card.position
	for spec: Dictionary in NODE_SPECS:
		if str(spec["id"]) == node_id:
			orig_pos = spec["pos"]
			break
	var prev_tw := _node_tweens.get(node_id, null) as Tween
	if prev_tw and prev_tw.is_valid():
		prev_tw.kill()
	var tw := create_tween()
	tw.tween_property(card, "position", orig_pos + Vector2(-7, 0), 0.05)
	tw.tween_property(card, "position", orig_pos + Vector2(7, 0), 0.06)
	tw.tween_property(card, "position", orig_pos + Vector2(-4, 0), 0.05)
	tw.tween_property(card, "position", orig_pos, 0.05)
	_node_tweens[node_id] = tw


func _causal_error_message(clicked_id: String, expected_id: String) -> String:
	match clicked_id:
		"clean_restore":
			return "✗ กู้คืนไฟล์ตอนนี้อันตราย! มัลแวร์ที่ยังไม่ถูกถอนจะสั่งเขียนทับไฟล์สะอาดซ้ำทันที"
		"payload_autosync":
			if not _cut_order.has("safe_mode") or not _cut_order.has("scheduled_task"):
				return "✗ ลบเพย์โหลดตอนนี้ยังไม่ได้ผล — โปรเซส/Scheduled Task จะปลุกมันขึ้นมาทำงานซ้ำ!"
			return "✗ ยังไม่ตัดจุดต้นทาง/ขบวนการก่อนหน้า ลองเรียงลำดับเหตุและผลใหม่"
		"scheduled_task":
			if not _cut_order.has("safe_mode"):
				return "✗ ใน Normal Mode โปรเซสยังทำงานล็อกอยู่ ต้องแยกระบบเข้า Safe Mode ก่อน!"
			return "✗ ยังไม่ได้ตัดต้นเหตุการติดเชื้อ (Entry Vector) ออกจากวงจร"
		"safe_mode":
			if expected_id == "entry_vector":
				return "✗ ต้องระบุและตัดต้นทางจุดเริ่มติดเชื้อ (Entry Vector) ก่อนเข้าขั้นตอนระบบ"
	return "✗ ลำดับเหตุและผลยังไม่ถูกต้อง ลองไล่จากต้นเหตุ -> แยก OS -> ปิดตัวปลุก -> กักกัน -> กู้คืน"


func _finalize_circuit_success() -> void:
	_computed_posttest_score = clampi(10 - _wrong_clicks * 2, 0, 10)
	var inv: Node = get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state:
		inv.playground_state.posttest_score = _computed_posttest_score
	TelemetryManager.posttest_score = _computed_posttest_score
	submit_puzzle({
		"order": _cut_order.duplicate(),
		"wrong_clicks": _wrong_clicks,
		"posttest_score": _computed_posttest_score
	})


func _on_continue_pressed() -> void:
	circuit_completed.emit(_computed_posttest_score, get_submission_metrics())
