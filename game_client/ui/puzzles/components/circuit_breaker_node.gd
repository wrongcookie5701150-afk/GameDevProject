extends Control

## Reusable node card representing 1 stage of the malware attack/defense circuit.
## Intentionally omits global class_name to avoid parallel class-cache conflicts.

signal action_pressed(node_id: String)

@export var node_id: String = ""
@export var step_number_text: String = "01"
@export var title_text: String = "ขั้นตอนวงจร"
@export_multiline var subtitle_text: String = ""
@export var action_button_text: String = "ตัดวงจรจุดนี้"

var is_isolated: bool = false

@onready var node_card_panel: PanelContainer = %NodeCardPanel
@onready var step_number_label: Label = %StepNumberLabel
@onready var status_badge_label: Label = %StatusBadgeLabel
@onready var step_title_label: Label = %StepTitleLabel
@onready var step_sub_label: Label = %StepSubLabel
@onready var btn_action: Button = %BtnAction

var _card_style_active: StyleBoxFlat = null
var _card_style_isolated: StyleBoxFlat = null
var _card_style_error: StyleBoxFlat = null

var _btn_style_active_normal: StyleBoxFlat = null
var _btn_style_active_hover: StyleBoxFlat = null
var _btn_style_active_pressed: StyleBoxFlat = null
var _btn_style_isolated: StyleBoxFlat = null

var _flash_tween: Tween = null
var _base_card_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	_init_styles()
	if node_card_panel:
		_base_card_pos = node_card_panel.position
	if btn_action and not btn_action.pressed.is_connected(_on_btn_action_pressed):
		btn_action.pressed.connect(_on_btn_action_pressed)
	_apply_texts()
	_apply_visual_state()


func configure(
	p_node_id: String,
	step_num: String,
	title: String,
	subtitle: String,
	action_text: String
) -> void:
	node_id = p_node_id
	step_number_text = step_num
	title_text = title
	subtitle_text = subtitle
	action_button_text = action_text
	if is_node_ready():
		_init_styles()
		_apply_texts()
		_apply_visual_state()


func set_isolated(isolated: bool) -> void:
	is_isolated = isolated
	if not is_node_ready():
		return
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
		_flash_tween = null
	if node_card_panel:
		node_card_panel.position = _base_card_pos
		node_card_panel.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_apply_visual_state()


func flash_error() -> void:
	if not is_node_ready() or not node_card_panel:
		return
	_init_styles()
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	node_card_panel.position = _base_card_pos
	node_card_panel.add_theme_stylebox_override("panel", _card_style_error)
	node_card_panel.modulate = Color(1.22, 0.86, 0.86, 1.0)

	_flash_tween = create_tween()
	_flash_tween.tween_property(node_card_panel, "position:x", _base_card_pos.x - 5.0, 0.045)
	_flash_tween.tween_property(node_card_panel, "position:x", _base_card_pos.x + 5.0, 0.055)
	_flash_tween.tween_property(node_card_panel, "position:x", _base_card_pos.x - 3.0, 0.045)
	_flash_tween.tween_property(node_card_panel, "position:x", _base_card_pos.x + 2.0, 0.04)
	_flash_tween.tween_property(node_card_panel, "position:x", _base_card_pos.x, 0.04)
	_flash_tween.parallel().tween_property(node_card_panel, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.16)
	_flash_tween.tween_callback(_apply_visual_state)


func _on_btn_action_pressed() -> void:
	if is_isolated:
		return
	action_pressed.emit(node_id)


func _apply_texts() -> void:
	if step_number_label:
		step_number_label.text = step_number_text
	if step_title_label:
		step_title_label.text = title_text
	if step_sub_label:
		step_sub_label.text = subtitle_text
	if btn_action:
		btn_action.text = ("✓ " + action_button_text) if is_isolated else action_button_text


func _apply_visual_state() -> void:
	_init_styles()
	if is_isolated:
		if node_card_panel:
			node_card_panel.add_theme_stylebox_override("panel", _card_style_isolated)
		if status_badge_label:
			status_badge_label.text = "✓ CUT / ปลอดภัย"
			status_badge_label.add_theme_color_override("font_color", Color(0.32, 0.96, 0.66, 1.0))
		if step_number_label:
			step_number_label.add_theme_color_override("font_color", Color(0.45, 0.96, 0.74, 1.0))
		if step_title_label:
			step_title_label.add_theme_color_override("font_color", Color(0.90, 1.0, 0.95, 1.0))
		if step_sub_label:
			step_sub_label.add_theme_color_override("font_color", Color(0.68, 0.88, 0.80, 1.0))
		if btn_action:
			btn_action.disabled = true
			btn_action.text = "✓ " + action_button_text
			btn_action.mouse_default_cursor_shape = Control.CURSOR_ARROW
			btn_action.add_theme_stylebox_override("normal", _btn_style_isolated)
			btn_action.add_theme_stylebox_override("hover", _btn_style_isolated)
			btn_action.add_theme_stylebox_override("pressed", _btn_style_isolated)
			btn_action.add_theme_stylebox_override("disabled", _btn_style_isolated)
			btn_action.add_theme_color_override("font_color", Color(0.72, 0.98, 0.84, 1.0))
			btn_action.add_theme_color_override("font_disabled_color", Color(0.72, 0.98, 0.84, 1.0))
	else:
		if node_card_panel:
			node_card_panel.add_theme_stylebox_override("panel", _card_style_active)
		if status_badge_label:
			status_badge_label.text = "● ACTIVE / อันตราย"
			status_badge_label.add_theme_color_override("font_color", Color(1.0, 0.44, 0.44, 1.0))
		if step_number_label:
			step_number_label.add_theme_color_override("font_color", Color(1.0, 0.62, 0.56, 1.0))
		if step_title_label:
			step_title_label.add_theme_color_override("font_color", Color(0.97, 0.98, 1.0, 1.0))
		if step_sub_label:
			step_sub_label.add_theme_color_override("font_color", Color(0.80, 0.86, 0.94, 1.0))
		if btn_action:
			btn_action.disabled = false
			btn_action.text = action_button_text
			btn_action.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			btn_action.add_theme_stylebox_override("normal", _btn_style_active_normal)
			btn_action.add_theme_stylebox_override("hover", _btn_style_active_hover)
			btn_action.add_theme_stylebox_override("pressed", _btn_style_active_pressed)
			btn_action.add_theme_stylebox_override("disabled", _btn_style_isolated)
			btn_action.add_theme_color_override("font_color", Color(1.0, 0.97, 0.96, 1.0))
			btn_action.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))


func _init_styles() -> void:
	if _card_style_active != null:
		return

	_card_style_active = _make_box(
		Color(0.11, 0.08, 0.12, 0.97),
		Color(0.92, 0.28, 0.30, 0.92),
		2,
		8,
		10.0,
		8.0
	)
	_card_style_isolated = _make_box(
		Color(0.06, 0.14, 0.13, 0.97),
		Color(0.18, 0.82, 0.56, 0.95),
		2,
		8,
		10.0,
		8.0
	)
	_card_style_error = _make_box(
		Color(0.28, 0.06, 0.08, 0.99),
		Color(1.0, 0.36, 0.36, 1.0),
		2,
		8,
		10.0,
		8.0
	)

	_btn_style_active_normal = _make_box(
		Color(0.68, 0.16, 0.20, 1.0),
		Color(1.0, 0.48, 0.48, 0.90),
		1,
		6,
		8.0,
		4.0
	)
	_btn_style_active_hover = _make_box(
		Color(0.84, 0.22, 0.25, 1.0),
		Color(1.0, 0.72, 0.72, 1.0),
		1,
		6,
		8.0,
		4.0
	)
	_btn_style_active_pressed = _make_box(
		Color(0.52, 0.11, 0.14, 1.0),
		Color(0.95, 0.42, 0.42, 0.95),
		1,
		6,
		8.0,
		4.0
	)
	_btn_style_isolated = _make_box(
		Color(0.08, 0.26, 0.20, 0.95),
		Color(0.24, 0.78, 0.54, 0.85),
		1,
		6,
		8.0,
		4.0
	)


static func _make_box(
	bg: Color,
	border: Color,
	border_w: int,
	radius: int,
	pad_x: float,
	pad_y: float
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = border_w
	sb.border_width_top = border_w
	sb.border_width_right = border_w
	sb.border_width_bottom = border_w
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_right = radius
	sb.corner_radius_bottom_left = radius
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.28)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 2)
	return sb
