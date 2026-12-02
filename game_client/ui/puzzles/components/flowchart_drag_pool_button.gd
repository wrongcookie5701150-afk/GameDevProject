class_name FlowchartDragPoolButton
extends Button

var step_id: String = ""
var step_text: String = ""
var drag_type: String = "flowchart_step"
var preview_bg_color: Color = Color(0.12, 0.35, 0.65, 0.95)
var font_ref: FontFile
var puzzle_ref: Node
var click_callback_method: String = ""


func _get_drag_data(_at_position: Vector2) -> Variant:
	if disabled or step_id.is_empty():
		return null
	var preview := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = preview_bg_color
	sb.border_width_left = 0
	sb.border_width_top = 0
	sb.border_width_right = 0
	sb.border_width_bottom = 0
	sb.border_color = Color(0.6, 0.85, 1.0, 1.0)
	sb.corner_radius_top_left = 0
	sb.corner_radius_top_right = 0
	sb.corner_radius_bottom_left = 0
	sb.corner_radius_bottom_right = 0
	sb.content_margin_left = 6.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 3.0
	sb.content_margin_bottom = 3.0
	preview.add_theme_stylebox_override("panel", sb)

	var lbl := Label.new()
	lbl.text = "📌 " + step_text
	if font_ref:
		lbl.add_theme_font_override("font", font_ref)
	lbl.add_theme_font_size_override("font_size", 8)
	lbl.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	preview.add_child(lbl)
	set_drag_preview(preview)
	return {
		"type": drag_type,
		"step_id": step_id,
		"from_slot": -1
	}


func _pressed() -> void:
	if not click_callback_method.is_empty() and puzzle_ref and puzzle_ref.has_method(click_callback_method):
		puzzle_ref.call(click_callback_method, step_id)
