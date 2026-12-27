extends Control

## Compact Forensic Case Board HUD for Scene 6 (Non-Linear Investigation).
## Displays live status of Q1 (MD5 Hash), Q2 (Timeline & Spoofed Domain), and Q3 (Macro & Decoded Payload)
## without blocking desktop application windows or the right-hand PhonePanelTaoDam.

signal collapse_toggled(is_collapsed: bool)
signal card_selected(question_id: String)

enum CardState {
	PENDING = 0,
	IN_PROGRESS = 1,
	SOLVED = 2
}

@onready var board_panel: PanelContainer = %BoardPanel
@onready var header_label: Label = %HeaderLabel
@onready var progress_label: Label = %ProgressLabel
@onready var btn_toggle_collapse: Button = %BtnToggleCollapse
@onready var cards_row: HBoxContainer = %CardsRow

@onready var card_q1_hash: PanelContainer = %CardQ1Hash
@onready var q1_title_label: Label = %Q1TitleLabel
@onready var q1_status_label: Label = %Q1StatusLabel

@onready var card_q2_timeline_phishing: PanelContainer = %CardQ2TimelinePhishing
@onready var q2_title_label: Label = %Q2TitleLabel
@onready var q2_status_label: Label = %Q2StatusLabel

@onready var card_q3_macro_payload: PanelContainer = %CardQ3MacroPayload
@onready var q3_title_label: Label = %Q3TitleLabel
@onready var q3_status_label: Label = %Q3StatusLabel

var _is_collapsed: bool = false
var _q1_state: int = CardState.PENDING
var _q2_state: int = CardState.PENDING
var _q3_state: int = CardState.PENDING

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if btn_toggle_collapse and not btn_toggle_collapse.pressed.is_connected(_on_toggle_collapse_pressed):
		btn_toggle_collapse.pressed.connect(_on_toggle_collapse_pressed)
	_wire_card_click(card_q1_hash, "Q1")
	_wire_card_click(card_q2_timeline_phishing, "Q2")
	_wire_card_click(card_q3_macro_payload, "Q3")
	_refresh_visuals()
	call_deferred("_snap_top_right")

func _wire_card_click(card: Control, question_id: String) -> void:
	if not card:
		return
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			card_selected.emit(question_id)
	)

func _on_toggle_collapse_pressed() -> void:
	set_collapsed(not _is_collapsed)

func set_collapsed(collapsed: bool) -> void:
	_is_collapsed = collapsed
	if cards_row:
		cards_row.visible = not _is_collapsed
	if btn_toggle_collapse:
		btn_toggle_collapse.text = "v ขยาย" if _is_collapsed else "^ ย่อ"
	_snap_top_right()
	collapse_toggled.emit(_is_collapsed)


func _snap_top_right() -> void:
	if not board_panel:
		return
	board_panel.reset_size()
	var w: float = maxf(board_panel.get_combined_minimum_size().x, board_panel.size.x)
	board_panel.anchor_left = 1.0
	board_panel.anchor_right = 1.0
	board_panel.anchor_top = 0.0
	board_panel.anchor_bottom = 0.0
	board_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	board_panel.offset_right = -8.0
	board_panel.offset_left = -8.0 - w
	board_panel.offset_top = 6.0

func is_collapsed() -> bool:
	return _is_collapsed

func get_card_state(question_id: String) -> int:
	match question_id.to_upper():
		"Q1":
			return _q1_state
		"Q2":
			return _q2_state
		"Q3":
			return _q3_state
	return CardState.PENDING

func update_case_progress(
	q1_hash_done: bool,
	q2a_event_done: bool,
	q2b_drive_done: bool,
	q3a_macro_done: bool,
	q3_helper_done: bool,
	q3_mode_done: bool
) -> void:
	_q1_state = CardState.SOLVED if q1_hash_done else CardState.PENDING

	if q2a_event_done and q2b_drive_done:
		_q2_state = CardState.SOLVED
	elif q2a_event_done or q2b_drive_done:
		_q2_state = CardState.IN_PROGRESS
	else:
		_q2_state = CardState.PENDING

	if q3a_macro_done and q3_helper_done and q3_mode_done:
		_q3_state = CardState.SOLVED
	elif q3a_macro_done or q3_helper_done or q3_mode_done:
		_q3_state = CardState.IN_PROGRESS
	else:
		_q3_state = CardState.PENDING

	_refresh_visuals()

func _refresh_visuals() -> void:
	_apply_card_visual(card_q1_hash, q1_status_label, _q1_state)
	_apply_card_visual(card_q2_timeline_phishing, q2_status_label, _q2_state)
	_apply_card_visual(card_q3_macro_payload, q3_status_label, _q3_state)

	var solved_count: int = 0
	for st: int in [_q1_state, _q2_state, _q3_state]:
		if st == CardState.SOLVED:
			solved_count += 1

	if progress_label:
		progress_label.text = "สรุปคดี %d / 3" % solved_count
		var done_all: bool = (solved_count == 3)
		progress_label.add_theme_color_override(
			"font_color",
			Color(0.42, 0.96, 0.60, 1.0) if done_all else Color(0.95, 0.86, 0.45, 1.0)
		)

func _apply_card_visual(card: PanelContainer, status_lbl: Label, state: int) -> void:
	if not card or not status_lbl:
		return
	var sb := StyleBoxFlat.new()
	sb.content_margin_left = 8.0
	sb.content_margin_top = 4.0
	sb.content_margin_right = 8.0
	sb.content_margin_bottom = 4.0
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_left = 4
	sb.corner_radius_bottom_right = 4

	match state:
		CardState.SOLVED:
			sb.bg_color = Color(0.08, 0.24, 0.16, 0.96)
			sb.border_color = Color(0.35, 0.90, 0.56, 0.95)
			status_lbl.text = "[OK] ไขแล้ว"
			status_lbl.add_theme_color_override("font_color", Color(0.45, 0.98, 0.64, 1.0))
		CardState.IN_PROGRESS:
			sb.bg_color = Color(0.18, 0.16, 0.08, 0.95)
			sb.border_color = Color(0.94, 0.76, 0.30, 0.92)
			status_lbl.text = "... กำลังตรวจ..."
			status_lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.42, 1.0))
		_:
			sb.bg_color = Color(0.11, 0.14, 0.20, 0.92)
			sb.border_color = Color(0.32, 0.40, 0.54, 0.72)
			status_lbl.text = "? รอตรวจสอบ"
			status_lbl.add_theme_color_override("font_color", Color(0.72, 0.78, 0.88, 1.0))

	card.add_theme_stylebox_override("panel", sb)
