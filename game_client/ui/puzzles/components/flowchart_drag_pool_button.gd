class_name FlowchartDragPoolButton
extends Button

var step_id: String = ""
var step_text: String = ""
var drag_type: String = "flowchart_step"
var preview_bg_color: Color = Color(0.12, 0.35, 0.65, 0.96)
var font_ref: FontFile
var puzzle_ref: Node
var click_callback_method: String = ""

var _is_dragging_self: bool = false
var _drag_overlay: CanvasLayer = null
var _floating_card: PanelContainer = null
var _drag_grab_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_DRAG


func _process(_delta: float) -> void:
	if not is_instance_valid(_floating_card):
		return
	var vp := get_viewport()
	if not vp or not vp.gui_is_dragging() or not is_visible_in_tree():
		_cleanup_drag_visuals()
		return
	_floating_card.position = vp.get_mouse_position() - _drag_grab_offset - Vector2(0.0, 6.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END or what == NOTIFICATION_EXIT_TREE:
		_cleanup_drag_visuals()


func _cleanup_drag_visuals() -> void:
	if _is_dragging_self:
		_is_dragging_self = false
		modulate.a = 1.0
	if is_instance_valid(_floating_card):
		_floating_card.queue_free()
	_floating_card = null
	if is_instance_valid(_drag_overlay):
		_drag_overlay.queue_free()
	_drag_overlay = null


func _get_drag_data(at_position: Vector2) -> Variant:
	if disabled or step_id.is_empty():
		return null
	_cleanup_drag_visuals()
	_is_dragging_self = true
	modulate.a = 0.35

	# Tiny transparent native preview while we render a true top-most lifted floating card
	# on a CanvasLayer (layer = 120) so OSWindowStack z_index NEVER hides the dragged card!
	var empty_preview := Control.new()
	empty_preview.custom_minimum_size = Vector2(1, 1)
	set_drag_preview(empty_preview)

	_spawn_floating_preview(at_position)
	return {
		"type": drag_type,
		"step_id": step_id,
		"from_slot": -1
	}


func _spawn_floating_preview(at_position: Vector2) -> void:
	var vp := get_viewport()
	if not vp:
		return
	_drag_overlay = CanvasLayer.new()
	_drag_overlay.name = "FlowchartDragOverlay"
	_drag_overlay.layer = 120
	vp.add_child(_drag_overlay)

	var w: float = maxf(size.x, 260.0)
	var h: float = maxf(size.y, 32.0)
	var preview := PanelContainer.new()
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.custom_minimum_size = Vector2(w, h)
	preview.size = Vector2(w, h)
	preview.pivot_offset = Vector2(w * 0.5, h * 0.5)
	preview.rotation_degrees = -1.2
	preview.scale = Vector2(1.03, 1.03)

	var sb := StyleBoxFlat.new()
	sb.bg_color = preview_bg_color
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(0.58, 0.90, 1.0, 1.0)
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 5.0
	sb.content_margin_bottom = 5.0
	sb.shadow_size = 16
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	sb.shadow_offset = Vector2(0, 8)
	preview.add_theme_stylebox_override("panel", sb)

	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = "::  " + step_text
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.clip_text = true
	lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if font_ref:
		lbl.add_theme_font_override("font", font_ref)
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	preview.add_child(lbl)

	_drag_grab_offset = Vector2(clampf(at_position.x, 24.0, w - 24.0), clampf(at_position.y, 10.0, h - 10.0))
	preview.position = vp.get_mouse_position() - _drag_grab_offset - Vector2(0.0, 6.0)
	_drag_overlay.add_child(preview)
	_floating_card = preview


func _pressed() -> void:
	if not click_callback_method.is_empty() and puzzle_ref and puzzle_ref.has_method(click_callback_method):
		puzzle_ref.call(click_callback_method, step_id)
