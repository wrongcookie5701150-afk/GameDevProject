class_name FlowchartDropSlotButton
extends Button

var slot_index: int = 0
var current_step_id: String = ""
var current_step_text: String = ""
var drag_type: String = "flowchart_step"
var preview_bg_color: Color = Color(0.12, 0.35, 0.65, 0.95)
var font_ref: FontFile
var puzzle_ref: Node


func _get_drag_data(_at_position: Vector2) -> Variant:
	if current_step_id.is_empty():
		return null
	var preview := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = preview_bg_color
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
	lbl.text = "📌 " + current_step_text
	if font_ref:
		lbl.add_theme_font_override("font", font_ref)
	lbl.add_theme_font_size_override("font_size", 8)
	lbl.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	preview.add_child(lbl)
	set_drag_preview(preview)
	return {
		"type": drag_type,
		"step_id": current_step_id,
		"from_slot": slot_index
	}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return data is Dictionary and str(data.get("type", "")) == drag_type


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if not data is Dictionary or not puzzle_ref:
		return
	var dict: Dictionary = data
	if puzzle_ref.has_method("_handle_flowchart_drop"):
		var incoming_id: String = str(dict.get("step_id", ""))
		var from_slot: int = int(dict.get("from_slot", -1))
		puzzle_ref.call("_handle_flowchart_drop", incoming_id, from_slot, slot_index)
	elif puzzle_ref.has_method("_on_flowchart_item_dropped"):
		puzzle_ref.call("_on_flowchart_item_dropped", slot_index, dict)
