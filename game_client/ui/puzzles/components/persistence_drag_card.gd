extends Button

## Draggable & click-to-swap content card for T12 Persistence 7-step ordering puzzle.
## - Order numbers (1..7) are locked OUTSIDE this card in the parent row.
## - Lifting a card shows a floating elevated preview under the cursor (Pretest style),
##   dims the source slot, glows the hovered drop target, and flashes on swap!

signal swap_requested(from_index: int, to_index: int)
signal card_clicked(slot_index: int)
signal drag_started(slot_index: int, display_text: String, grab_offset: Vector2, card_size: Vector2)
signal drag_ended()

const FONT_THAI: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")

var slot_index: int = 0
var step_id: String = ""
var _display_text: String = ""
var is_selected_for_swap: bool = false
var is_being_dragged: bool = false
var is_drop_hovered: bool = false
var _is_locked: bool = false

func configure(index: int, id: String, label_text: String, selected: bool = false, locked: bool = false) -> void:
	slot_index = index
	step_id = id
	_display_text = label_text
	is_selected_for_swap = selected
	_is_locked = locked
	is_being_dragged = false
	is_drop_hovered = false
	disabled = locked
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	clip_text = true
	text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	custom_minimum_size = Vector2(0, 34)
	mouse_default_cursor_shape = Control.CURSOR_ARROW if locked else Control.CURSOR_DRAG
	add_theme_font_override("font", FONT_THAI)
	add_theme_font_size_override("font_size", 11)
	text = "  ::   %s" % _display_text
	tooltip_text = "ลากกล่องนี้ไปวางสลับกับอีกช่อง (เลขลำดับด้านซ้ายจะถูกล็อกไว้)"
	modulate = Color(1, 1, 1, 1)
	_apply_style()

func flash_swapped() -> void:
	modulate = Color(1.35, 1.55, 1.75, 1.0)
	var tw := create_tween()
	tw.tween_property(self, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _apply_style() -> void:
	var sb := StyleBoxFlat.new()
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	sb.content_margin_left = 8.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 5.0
	sb.content_margin_bottom = 5.0

	var is_hi: bool = is_selected_for_swap or is_drop_hovered
	var bw: int = 2 if is_hi else 1
	sb.border_width_left = bw
	sb.border_width_top = bw
	sb.border_width_right = bw
	sb.border_width_bottom = bw

	if _is_locked:
		sb.bg_color = Color(0.11, 0.28, 0.20, 0.96)
		sb.border_color = Color(0.32, 0.88, 0.54, 0.95)
		text = "  ::   %s" % _display_text
	elif is_being_dragged:
		# Hollow recessed empty socket so the player unmistakably sees the block was lifted OUT!
		sb.bg_color = Color(0.04, 0.06, 0.11, 0.58)
		sb.border_color = Color(0.38, 0.62, 0.85, 0.48)
		text = "     [ ช่องว่าง — กำลังย้ายกล่องนี้ออกมา ]"
	elif is_drop_hovered:
		sb.bg_color = Color(0.16, 0.42, 0.68, 0.98)
		sb.border_color = Color(0.58, 0.94, 1.0, 1.0)
		text = "  ::   %s" % _display_text
	elif is_selected_for_swap:
		sb.bg_color = Color(0.14, 0.34, 0.56, 0.98)
		sb.border_color = Color(0.45, 0.85, 1.0, 1.0)
		text = "  ::   %s" % _display_text
	else:
		sb.bg_color = Color(0.13, 0.18, 0.27, 0.96)
		sb.border_color = Color(0.28, 0.42, 0.60, 0.88)
		text = "  ::   %s" % _display_text

	var sb_h := sb.duplicate() as StyleBoxFlat
	if not _is_locked and not is_being_dragged:
		sb_h.bg_color = Color(0.17, 0.27, 0.42, 0.98)
		sb_h.border_color = Color(0.45, 0.82, 1.0, 1.0)

	add_theme_stylebox_override("normal", sb)
	add_theme_stylebox_override("hover", sb_h)
	add_theme_stylebox_override("pressed", sb_h)
	add_theme_stylebox_override("focus", sb_h)
	add_theme_stylebox_override("disabled", sb)
	add_theme_color_override("font_color", Color(0.55, 0.72, 0.90, 0.42) if is_being_dragged else Color(0.95, 0.97, 1.0, 1.0))
	add_theme_color_override("font_hover_color", Color(0.55, 0.72, 0.90, 0.42) if is_being_dragged else Color(1.0, 1.0, 1.0, 1.0))
	add_theme_color_override("font_pressed_color", Color(0.55, 0.72, 0.90, 0.42) if is_being_dragged else Color(1.0, 1.0, 1.0, 1.0))
	add_theme_color_override("font_focus_color", Color(0.55, 0.72, 0.90, 0.42) if is_being_dragged else Color(1.0, 1.0, 1.0, 1.0))
	add_theme_color_override("font_disabled_color", Color(0.82, 0.98, 0.88, 1.0))

func _ready() -> void:
	pressed.connect(func() -> void:
		if not disabled:
			card_clicked.emit(slot_index)
	)
	mouse_exited.connect(func() -> void:
		if is_drop_hovered:
			is_drop_hovered = false
			_apply_style()
	)

func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END:
		if is_being_dragged or is_drop_hovered:
			is_being_dragged = false
			is_drop_hovered = false
			_apply_style()
		drag_ended.emit()

func _get_drag_data(at_position: Vector2) -> Variant:
	if disabled:
		return null
	is_being_dragged = true
	_apply_style()

	# Use a tiny invisible native preview while the parent renders a true top-most
	# lifted floating card on a dedicated CanvasLayer (above Scene 6's CanvasLayer & z_index 350).
	var empty_preview := Control.new()
	empty_preview.custom_minimum_size = Vector2(1, 1)
	set_drag_preview(empty_preview)
	drag_started.emit(slot_index, _display_text, at_position, size)
	return {"type": "persistence_swap", "slot_index": slot_index}

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if disabled:
		return false
	if data is Dictionary and str(data.get("type", "")) == "persistence_swap":
		var can_drop: bool = int(data.get("slot_index", -1)) != slot_index
		if can_drop and not is_drop_hovered:
			is_drop_hovered = true
			_apply_style()
		return can_drop
	return false

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	is_drop_hovered = false
	_apply_style()
	drag_ended.emit()
	if disabled:
		return
	if data is Dictionary and str(data.get("type", "")) == "persistence_swap":
		var from_idx: int = int(data.get("slot_index", -1))
		if from_idx >= 0 and from_idx != slot_index:
			swap_requested.emit(from_idx, slot_index)
