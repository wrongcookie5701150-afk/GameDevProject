class_name DiscordApp extends Control

signal minimize_requested
signal close_requested

@onready var hide_button: Button = find_child("Hide", true, false) as Button
@onready var exit_button: Button = find_child("Exit", true, false) as Button

func _ready() -> void:
	var win := get_node_or_null("ColorRect") as Control
	var head := get_node_or_null("ColorRect/VBoxContainer/TitleBar") as Control
	if not head:
		head = get_node_or_null("ColorRect/VBoxContainer/ColorRect") as Control
	var global_settings = get_node_or_null("/root/GlobalSettings")
	if win and head and global_settings and global_settings.has_method("make_window_draggable"):
		global_settings.make_window_draggable(win, head)

	_apply_win11_styling(win, head)

	if hide_button:
		hide_button.pressed.connect(_on_hide_pressed)
	if exit_button:
		exit_button.pressed.connect(_on_exit_pressed)

func _apply_win11_styling(win: Control, head: Control) -> void:
	if win:
		if win is ColorRect:
			(win as ColorRect).color = Color(0, 0, 0, 0)
		var bg_panel: Panel = win.get_node_or_null("WinBgPanel") as Panel
		if not bg_panel:
			bg_panel = Panel.new()
			bg_panel.name = "WinBgPanel"
			bg_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bg_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
			win.add_child(bg_panel)
			win.move_child(bg_panel, 0)
		var win_sb := StyleBoxFlat.new()
		win_sb.bg_color = Color(0.192, 0.20, 0.22, 1.0)
		win_sb.corner_radius_top_left = 8
		win_sb.corner_radius_top_right = 8
		win_sb.corner_radius_bottom_left = 8
		win_sb.corner_radius_bottom_right = 8
		win_sb.border_width_left = 1
		win_sb.border_width_top = 1
		win_sb.border_width_right = 1
		win_sb.border_width_bottom = 1
		win_sb.border_color = Color(0.32, 0.34, 0.40, 0.9)
		win_sb.shadow_size = 12
		win_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
		win_sb.shadow_offset = Vector2(0, 4)
		bg_panel.add_theme_stylebox_override("panel", win_sb)
	if head:
		if head is ColorRect:
			(head as ColorRect).color = Color(0, 0, 0, 0)
		var head_panel: Panel = head.get_node_or_null("HeadBgPanel") as Panel
		if not head_panel:
			head_panel = Panel.new()
			head_panel.name = "HeadBgPanel"
			head_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
			head_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
			head.add_child(head_panel)
			head.move_child(head_panel, 0)
		var head_sb := StyleBoxFlat.new()
		head_sb.bg_color = Color(0.118, 0.122, 0.133, 1.0)
		head_sb.corner_radius_top_left = 8
		head_sb.corner_radius_top_right = 8
		head_panel.add_theme_stylebox_override("panel", head_sb)

func _on_hide_pressed() -> void:
	hide()
	minimize_requested.emit()

func _on_exit_pressed() -> void:
	hide()
	close_requested.emit()
