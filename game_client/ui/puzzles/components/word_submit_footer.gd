extends PanelContainer

signal submit_pressed

@onready var progress_label: Label = %ProgressLabel
@onready var status_msg_label: Label = %StatusMsgLabel
@onready var submit_button: Button = %SubmitButton


func _ready() -> void:
	if submit_button:
		submit_button.pressed.connect(_on_submit_button_pressed)


func configure_theme(variant: String, button_text: String, initial_progress: String = "") -> void:
	var prog: Label = progress_label if progress_label else get_node_or_null("%ProgressLabel") as Label
	var status_lbl: Label = status_msg_label if status_msg_label else get_node_or_null("%StatusMsgLabel") as Label
	var btn: Button = submit_button if submit_button else get_node_or_null("%SubmitButton") as Button

	if prog and not initial_progress.is_empty():
		prog.text = initial_progress
	if btn:
		btn.text = button_text

	if variant == "pretest":
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.93, 0.97, 0.94, 1.0)
		sb.border_width_left = 1
		sb.border_width_top = 1
		sb.border_width_right = 1
		sb.border_width_bottom = 1
		sb.border_color = Color(0.25, 0.62, 0.38, 0.85)
		sb.corner_radius_top_left = 6
		sb.corner_radius_top_right = 6
		sb.corner_radius_bottom_left = 6
		sb.corner_radius_bottom_right = 6
		sb.content_margin_left = 12.0
		sb.content_margin_right = 12.0
		sb.content_margin_top = 10.0
		sb.content_margin_bottom = 10.0
		add_theme_stylebox_override("panel", sb)

		if prog:
			prog.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			prog.add_theme_color_override("font_color", Color(0.08, 0.36, 0.20, 1.0))
		if status_lbl:
			status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			status_lbl.add_theme_color_override("font_color", Color(0.76, 0.16, 0.12, 1.0))
		if btn:
			btn.custom_minimum_size = Vector2(0, 32)
			var btn_sb := StyleBoxFlat.new()
			btn_sb.bg_color = Color(0.10, 0.50, 0.27, 1.0)
			btn_sb.corner_radius_top_left = 5
			btn_sb.corner_radius_top_right = 5
			btn_sb.corner_radius_bottom_left = 5
			btn_sb.corner_radius_bottom_right = 5
			btn.add_theme_stylebox_override("normal", btn_sb)
			var btn_hover := btn_sb.duplicate() as StyleBoxFlat
			btn_hover.bg_color = Color(0.14, 0.60, 0.34, 1.0)
			btn.add_theme_stylebox_override("hover", btn_hover)


func _on_submit_button_pressed() -> void:
	submit_pressed.emit()
