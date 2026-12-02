extends HBoxContainer

const FONT_THAI_REG: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Regular.ttf")

@onready var blank_label: Label = %BlankLabel
@onready var option_button: OptionButton = %ChoiceOptionButton


func setup_question(q: Dictionary) -> OptionButton:
	var lbl: Label = blank_label if blank_label else get_node_or_null("%BlankLabel") as Label
	var opt_btn: OptionButton = option_button if option_button else get_node_or_null("%ChoiceOptionButton") as OptionButton
	if lbl:
		lbl.text = str(q.get("label", ""))
	if not opt_btn:
		return null

	opt_btn.clear()
	var popup: PopupMenu = opt_btn.get_popup()
	if popup:
		popup.add_theme_font_override("font", FONT_THAI_REG)
		popup.add_theme_font_size_override("font_size", 12)
		popup.add_theme_color_override("font_color", Color(0.06, 0.09, 0.16, 1.0))
		popup.add_theme_color_override("font_hover_color", Color(0.0, 0.35, 0.72, 1.0))
		popup.add_theme_color_override("font_accelerator_color", Color(0.06, 0.09, 0.16, 1.0))
		popup.add_theme_color_override("font_disabled_color", Color(0.55, 0.6, 0.68, 1.0))

		var pop_sb := StyleBoxFlat.new()
		pop_sb.bg_color = Color(1.0, 1.0, 1.0, 1.0)
		pop_sb.border_width_left = 1
		pop_sb.border_width_top = 1
		pop_sb.border_width_right = 1
		pop_sb.border_width_bottom = 1
		pop_sb.border_color = Color(0.65, 0.74, 0.86, 1.0)
		pop_sb.corner_radius_top_left = 6
		pop_sb.corner_radius_top_right = 6
		pop_sb.corner_radius_bottom_left = 6
		pop_sb.corner_radius_bottom_right = 6
		pop_sb.shadow_size = 8
		pop_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.2)
		pop_sb.content_margin_left = 6.0
		pop_sb.content_margin_right = 6.0
		pop_sb.content_margin_top = 4.0
		pop_sb.content_margin_bottom = 4.0
		popup.add_theme_stylebox_override("panel", pop_sb)

		var hover_item_sb := StyleBoxFlat.new()
		hover_item_sb.bg_color = Color(0.88, 0.94, 1.0, 1.0)
		hover_item_sb.border_width_left = 2
		hover_item_sb.border_color = Color(0.094, 0.353, 0.741, 1.0)
		hover_item_sb.corner_radius_top_left = 4
		hover_item_sb.corner_radius_top_right = 4
		hover_item_sb.corner_radius_bottom_right = 4
		hover_item_sb.corner_radius_bottom_left = 4
		hover_item_sb.content_margin_left = 6.0
		hover_item_sb.content_margin_right = 6.0
		hover_item_sb.content_margin_top = 3.0
		hover_item_sb.content_margin_bottom = 3.0
		popup.add_theme_stylebox_override("hover", hover_item_sb)

	var options: Array = q.get("options", [])
	if options.size() > 0:
		opt_btn.add_item(str(options[0][0]))
		opt_btn.set_item_metadata(0, str(options[0][1]))

	var choices: Array = options.slice(1).duplicate()
	choices.shuffle()
	for i: int in range(choices.size()):
		var pair: Array = choices[i]
		opt_btn.add_item(str(pair[0]))
		opt_btn.set_item_metadata(i + 1, str(pair[1]))

	opt_btn.select(0)
	return opt_btn
