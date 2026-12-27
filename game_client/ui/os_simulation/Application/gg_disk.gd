class_name GGDiskApp extends Control

signal folder_downloaded
signal backup_requested
signal wrong_recovery_action(message: String)
signal triage_activity_opened
signal autosync_paused_toggled(is_paused: bool)
signal minimize_requested
signal close_requested

const FONT_MONO: FontFile = preload("res://assets/fonts/Share_Tech_Mono/ShareTechMono-Regular.ttf")
const FONT_THAI: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")
const ICON_CLOCK: Texture2D = preload("res://assets/Icon32x32/clock.png")

@onready var hide_button: Button = $ColorRect/VBoxContainer/ColorRect/space/HBoxContainer2/HBoxContainer/Hide
@onready var exit_button: Button = $ColorRect/VBoxContainer/ColorRect/space/HBoxContainer2/HBoxContainer/Exit
var maximize_button: Button = null

@onready var download_button: Button = $ColorRect/VBoxContainer/Utility/IconBar/Download
@onready var history_button: Button = get_node_or_null("ColorRect/VBoxContainer/Utility/IconBar/History") as Button
@onready var report_item: PanelContainer = $ColorRect/VBoxContainer/MarginContainer/GridContainer/PanelContainer
@onready var title_label: Label = $ColorRect/VBoxContainer/ColorRect/space/HBoxContainer2/Label

var _is_downloaded: bool = false
var _is_recovery_mode: bool = false
var _is_flashback_triage_mode: bool = false
var _autosync_paused: bool = false
var _triage_bar: PanelContainer = null
var _triage_activity_btn: Button = null
var _autosync_btn: Button = null
var _autosync_status_lbl: Label = null
var _triage_activity_drawer: PanelContainer = null
var _is_maximized: bool = false
var _pre_maximize_pos: Vector2 = Vector2(90, 45)
var _pre_maximize_size: Vector2 = Vector2(300, 180)

func _ready() -> void:
	var win := get_node_or_null("ColorRect") as Control
	var head := get_node_or_null("ColorRect/VBoxContainer/ColorRect") as Control
	var global_settings = get_node_or_null("/root/GlobalSettings")
	if win and head and global_settings and global_settings.has_method("make_window_draggable"):
		global_settings.make_window_draggable(win, head)

	_apply_modern_styling()

	_setup_window_buttons()
	_setup_utility_icon_buttons()
	
	# Wire all file cards inside GridContainer (normal mode -> download on report; recovery mode -> warn wrong click!)
	var grid_box := find_child("GridContainer", true, false) as GridContainer
	if grid_box:
		for child in grid_box.get_children():
			if child is PanelContainer:
				var card := child as PanelContainer
				_set_mouse_filter_recursive(card, Control.MOUSE_FILTER_IGNORE)
				card.mouse_filter = Control.MOUSE_FILTER_STOP
				card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
				var is_rep: bool = (card == report_item)
				if not card.has_meta("_gg_card_wired"):
					card.set_meta("_gg_card_wired", true)
					card.gui_input.connect(func(event: InputEvent) -> void:
						_on_file_card_gui_input(event, is_rep)
					)
	elif report_item:
		_set_mouse_filter_recursive(report_item, Control.MOUSE_FILTER_IGNORE)
		report_item.mouse_filter = Control.MOUSE_FILTER_STOP
		report_item.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if not report_item.gui_input.is_connected(_on_report_item_gui_input):
			report_item.gui_input.connect(_on_report_item_gui_input)

func _setup_utility_icon_buttons() -> void:
	var icon_sb_norm := StyleBoxFlat.new()
	icon_sb_norm.bg_color = Color(0.92, 0.95, 0.99, 1.0)
	icon_sb_norm.border_width_left = 1
	icon_sb_norm.border_width_top = 1
	icon_sb_norm.border_width_right = 1
	icon_sb_norm.border_width_bottom = 1
	icon_sb_norm.border_color = Color(0.76, 0.82, 0.90, 1.0)
	icon_sb_norm.corner_radius_top_left = 5
	icon_sb_norm.corner_radius_top_right = 5
	icon_sb_norm.corner_radius_bottom_left = 5
	icon_sb_norm.corner_radius_bottom_right = 5
	icon_sb_norm.content_margin_left = 4.0
	icon_sb_norm.content_margin_right = 4.0
	icon_sb_norm.content_margin_top = 4.0
	icon_sb_norm.content_margin_bottom = 4.0

	var icon_sb_hover := icon_sb_norm.duplicate() as StyleBoxFlat
	icon_sb_hover.bg_color = Color(0.82, 0.90, 0.99, 1.0)
	icon_sb_hover.border_color = Color(0.16, 0.48, 0.85, 1.0)

	var icon_sb_press := icon_sb_norm.duplicate() as StyleBoxFlat
	icon_sb_press.bg_color = Color(0.72, 0.84, 0.98, 1.0)
	icon_sb_press.border_color = Color(0.08, 0.36, 0.72, 1.0)

	if download_button:
		download_button.show()
		download_button.text = ""
		download_button.expand_icon = true
		download_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		download_button.custom_minimum_size = Vector2(28, 28)
		download_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		download_button.tooltip_text = "ดาวน์โหลดโฟลเดอร์งานกลุ่ม (Download Folder)"
		download_button.add_theme_stylebox_override("normal", icon_sb_norm)
		download_button.add_theme_stylebox_override("hover", icon_sb_hover)
		download_button.add_theme_stylebox_override("pressed", icon_sb_press)
		download_button.add_theme_stylebox_override("focus", icon_sb_hover)
		if not download_button.pressed.is_connected(_on_download_pressed):
			download_button.pressed.connect(_on_download_pressed)

	if not history_button:
		history_button = find_child("History", true, false) as Button
	if history_button:
		history_button.show()
		history_button.text = ""
		history_button.icon = ICON_CLOCK
		history_button.expand_icon = true
		history_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		history_button.custom_minimum_size = Vector2(28, 28)
		history_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		history_button.tooltip_text = "ประวัติเวอร์ชันและการสำรองข้อมูล (Backup & Version History)"
		history_button.add_theme_stylebox_override("normal", icon_sb_norm)
		history_button.add_theme_stylebox_override("hover", icon_sb_hover)
		history_button.add_theme_stylebox_override("pressed", icon_sb_press)
		history_button.add_theme_stylebox_override("focus", icon_sb_hover)
		if not history_button.pressed.is_connected(_on_backup_button_pressed):
			history_button.pressed.connect(_on_backup_button_pressed)

func _apply_modern_styling() -> void:
	var win := get_node_or_null("ColorRect") as Control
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
		win_sb.bg_color = Color(0.98, 0.985, 0.995, 1.0)
		win_sb.corner_radius_top_left = 8
		win_sb.corner_radius_top_right = 8
		win_sb.corner_radius_bottom_left = 8
		win_sb.corner_radius_bottom_right = 8
		win_sb.shadow_size = 12
		win_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.24)
		win_sb.shadow_offset = Vector2(0, 4)
		win_sb.border_width_left = 1
		win_sb.border_width_top = 1
		win_sb.border_width_right = 1
		win_sb.border_width_bottom = 1
		win_sb.border_color = Color(0.72, 0.77, 0.85, 0.9)
		bg_panel.add_theme_stylebox_override("panel", win_sb)

	var head := get_node_or_null("ColorRect/VBoxContainer/ColorRect") as Control
	if head:
		var head_panel: Panel = head.get_node_or_null("HeadBgPanel") as Panel
		if not head_panel:
			head_panel = Panel.new()
			head_panel.name = "HeadBgPanel"
			head_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
			head_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
			head.add_child(head_panel)
			head.move_child(head_panel, 0)
		if head is ColorRect:
			(head as ColorRect).color = Color(0, 0, 0, 0)
		
		var head_sb := StyleBoxFlat.new()
		head_sb.bg_color = Color(0.0, 0.404, 0.753, 1.0)
		head_sb.corner_radius_top_left = 8
		head_sb.corner_radius_top_right = 8
		head_sb.corner_radius_bottom_left = 0
		head_sb.corner_radius_bottom_right = 0
		head_panel.add_theme_stylebox_override("panel", head_sb)

	if title_label:
		title_label.theme_type_variation = &"WindowTitleLabel"

	var grid := find_child("GridContainer", true, false) as GridContainer
	if grid:
		var card_sb := StyleBoxFlat.new()
		card_sb.bg_color = Color(0.94, 0.96, 0.99, 1.0)
		card_sb.corner_radius_top_left = 6
		card_sb.corner_radius_top_right = 6
		card_sb.corner_radius_bottom_left = 6
		card_sb.corner_radius_bottom_right = 6
		card_sb.shadow_size = 4
		card_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.08)
		card_sb.shadow_offset = Vector2(0, 2)
		card_sb.border_width_left = 1
		card_sb.border_width_top = 1
		card_sb.border_width_right = 1
		card_sb.border_width_bottom = 1
		card_sb.border_color = Color(0.80, 0.85, 0.92, 1.0)
		card_sb.content_margin_left = 6.0
		card_sb.content_margin_right = 6.0
		card_sb.content_margin_top = 6.0
		card_sb.content_margin_bottom = 6.0
		for child in grid.get_children():
			if child is PanelContainer:
				(child as PanelContainer).add_theme_stylebox_override("panel", card_sb)

func _set_mouse_filter_recursive(node: Node, filter_mode: Control.MouseFilter) -> void:
	for child in node.get_children():
		if child is Control:
			child.mouse_filter = filter_mode
			_set_mouse_filter_recursive(child, filter_mode)

func set_recovery_mode(enabled: bool) -> void:
	_is_recovery_mode = enabled
	_is_flashback_triage_mode = false
	if is_instance_valid(_triage_bar):
		_triage_bar.hide()
	if is_instance_valid(_triage_activity_drawer):
		_triage_activity_drawer.hide()
	_setup_utility_icon_buttons()
	if not enabled:
		return
	if title_label:
		title_label.text = "(GG Disk) Project/CyberSecurity - Cloud Drive"
	if download_button:
		download_button.show()
		download_button.disabled = false
		download_button.tooltip_text = "ดาวน์โหลดโฟลเดอร์งานกลุ่ม (Download Folder)"
	if history_button:
		history_button.show()
		history_button.tooltip_text = "ประวัติเวอร์ชันและการสำรองข้อมูล (Backup & Version History)"


func set_flashback_triage_mode(enabled: bool, initial_autosync_paused: bool = false) -> void:
	_is_flashback_triage_mode = enabled
	_is_recovery_mode = false
	_autosync_paused = initial_autosync_paused
	_setup_utility_icon_buttons()
	if not enabled:
		if is_instance_valid(_triage_bar):
			_triage_bar.hide()
		if is_instance_valid(_triage_activity_drawer):
			_triage_activity_drawer.hide()
		return
	_is_downloaded = true
	if title_label:
		title_label.text = "(GG Disk) งานกลุ่ม - Drive Activity & Sync"
	if download_button:
		download_button.disabled = true
		download_button.tooltip_text = "ดาวน์โหลดโฟลเดอร์งานกลุ่มแล้วเมื่อ 18:55 น."
	if history_button:
		history_button.show()
		history_button.tooltip_text = "ดู Activity การซิงค์และผู้ส่งไฟล์ (Drive Activity)"
	_ensure_flashback_triage_controls()
	_update_triage_autosync_ui()


func _ensure_flashback_triage_controls() -> void:
	var vbox := get_node_or_null("ColorRect/VBoxContainer") as VBoxContainer
	if not vbox:
		return
	if not is_instance_valid(_triage_bar):
		_triage_bar = PanelContainer.new()
		_triage_bar.name = "FlashbackTriageBar"
		var bar_sb := StyleBoxFlat.new()
		bar_sb.bg_color = Color(0.92, 0.95, 0.99, 1.0)
		bar_sb.border_width_bottom = 1
		bar_sb.border_color = Color(0.76, 0.82, 0.92, 1.0)
		bar_sb.content_margin_left = 8.0
		bar_sb.content_margin_right = 8.0
		bar_sb.content_margin_top = 5.0
		bar_sb.content_margin_bottom = 5.0
		_triage_bar.add_theme_stylebox_override("panel", bar_sb)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		_triage_bar.add_child(row)

		_triage_activity_btn = Button.new()
		_triage_activity_btn.name = "DriveActivityBtn"
		_triage_activity_btn.text = "ดู Activity (18:58)"
		_triage_activity_btn.focus_mode = Control.FOCUS_NONE
		_triage_activity_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_triage_activity_btn.add_theme_font_override("font", FONT_THAI)
		_triage_activity_btn.add_theme_font_size_override("font_size", 11)
		var act_sb := StyleBoxFlat.new()
		act_sb.bg_color = Color(0.86, 0.92, 0.99, 1.0)
		act_sb.border_width_left = 1
		act_sb.border_width_top = 1
		act_sb.border_width_right = 1
		act_sb.border_width_bottom = 1
		act_sb.border_color = Color(0.45, 0.68, 0.92, 1.0)
		act_sb.corner_radius_top_left = 4
		act_sb.corner_radius_top_right = 4
		act_sb.corner_radius_bottom_left = 4
		act_sb.corner_radius_bottom_right = 4
		act_sb.content_margin_left = 8.0
		act_sb.content_margin_right = 8.0
		act_sb.content_margin_top = 3.0
		act_sb.content_margin_bottom = 3.0
		var act_hov := act_sb.duplicate() as StyleBoxFlat
		act_hov.bg_color = Color(0.76, 0.87, 0.98, 1.0)
		_triage_activity_btn.add_theme_stylebox_override("normal", act_sb)
		_triage_activity_btn.add_theme_stylebox_override("hover", act_hov)
		_triage_activity_btn.add_theme_stylebox_override("pressed", act_hov)
		_triage_activity_btn.add_theme_color_override("font_color", Color(0.06, 0.32, 0.68, 1.0))
		_triage_activity_btn.add_theme_color_override("font_hover_color", Color(0.04, 0.24, 0.56, 1.0))
		_triage_activity_btn.pressed.connect(_open_triage_activity_drawer)
		row.add_child(_triage_activity_btn)

		_autosync_status_lbl = Label.new()
		_autosync_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_autosync_status_lbl.add_theme_font_override("font", FONT_THAI)
		_autosync_status_lbl.add_theme_font_size_override("font_size", 10)
		row.add_child(_autosync_status_lbl)

		_autosync_btn = Button.new()
		_autosync_btn.name = "PauseAutoSyncBtn"
		_autosync_btn.focus_mode = Control.FOCUS_NONE
		_autosync_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_autosync_btn.add_theme_font_override("font", FONT_THAI)
		_autosync_btn.add_theme_font_size_override("font_size", 11)
		_autosync_btn.pressed.connect(_on_triage_autosync_toggled)
		row.add_child(_autosync_btn)

		vbox.add_child(_triage_bar)
		var util_node := get_node_or_null("ColorRect/VBoxContainer/Utility")
		if util_node:
			vbox.move_child(_triage_bar, util_node.get_index() + 1)

		_triage_activity_drawer = PanelContainer.new()
		_triage_activity_drawer.name = "FlashbackActivityDrawer"
		var draw_sb := StyleBoxFlat.new()
		draw_sb.bg_color = Color(0.99, 0.96, 0.90, 1.0)
		draw_sb.border_width_left = 1
		draw_sb.border_width_top = 1
		draw_sb.border_width_right = 1
		draw_sb.border_width_bottom = 1
		draw_sb.border_color = Color(0.86, 0.68, 0.34, 1.0)
		draw_sb.content_margin_left = 8.0
		draw_sb.content_margin_right = 8.0
		draw_sb.content_margin_top = 6.0
		draw_sb.content_margin_bottom = 6.0
		_triage_activity_drawer.add_theme_stylebox_override("panel", draw_sb)
		_triage_activity_drawer.hide()

		var draw_lbl := Label.new()
		draw_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		draw_lbl.add_theme_font_override("font", FONT_THAI)
		draw_lbl.add_theme_font_size_override("font_size", 10)
		draw_lbl.add_theme_color_override("font_color", Color(0.24, 0.16, 0.04, 1.0))
		draw_lbl.text = "Drive Activity Log:\n| 18:58 น. รับไฟล์ 'Report_Final.docx' จากผู้ส่ง: mesasohot.sukj@universcity.example\n| 19:03 น. Cloud Auto-Sync เตรียมอัปโหลดเวอร์ชันล่าสุดในเครื่องทับไฟล์บนคลาวด์!"
		_triage_activity_drawer.add_child(draw_lbl)

		vbox.add_child(_triage_activity_drawer)
		vbox.move_child(_triage_activity_drawer, _triage_bar.get_index() + 1)

		var win := get_node_or_null("ColorRect") as Control
		if win and win.size.y < 290.0:
			win.size.y = 300.0

	_triage_bar.show()


func _open_triage_activity_drawer() -> void:
	if is_instance_valid(_triage_activity_drawer):
		_triage_activity_drawer.visible = true
	var win := get_node_or_null("ColorRect") as Control
	if win and win.size.y < 360.0:
		win.size.y = 360.0
	triage_activity_opened.emit()


func _on_triage_autosync_toggled() -> void:
	_autosync_paused = not _autosync_paused
	_update_triage_autosync_ui()
	autosync_paused_toggled.emit(_autosync_paused)


func _update_triage_autosync_ui() -> void:
	if is_instance_valid(_autosync_status_lbl):
		if _autosync_paused:
			_autosync_status_lbl.text = "Auto-Sync: หยุดชั่วคราวแล้ว"
			_autosync_status_lbl.add_theme_color_override("font_color", Color(0.06, 0.48, 0.24, 1.0))
		else:
			_autosync_status_lbl.text = "Auto-Sync: กำลังทำงาน"
			_autosync_status_lbl.add_theme_color_override("font_color", Color(0.75, 0.18, 0.14, 1.0))
	if is_instance_valid(_autosync_btn):
		var sb := StyleBoxFlat.new()
		sb.corner_radius_top_left = 4
		sb.corner_radius_top_right = 4
		sb.corner_radius_bottom_left = 4
		sb.corner_radius_bottom_right = 4
		sb.content_margin_left = 8.0
		sb.content_margin_right = 8.0
		sb.content_margin_top = 3.0
		sb.content_margin_bottom = 3.0
		if _autosync_paused:
			_autosync_btn.text = "เปิด Auto-Sync คืน"
			sb.bg_color = Color(0.84, 0.94, 0.88, 1.0)
			_autosync_btn.add_theme_color_override("font_color", Color(0.06, 0.42, 0.20, 1.0))
		else:
			_autosync_btn.text = "หยุด Auto-Sync ชั่วคราว"
			sb.bg_color = Color(0.96, 0.82, 0.82, 1.0)
			_autosync_btn.add_theme_color_override("font_color", Color(0.66, 0.10, 0.10, 1.0))
		_autosync_btn.add_theme_stylebox_override("normal", sb)
		var hov := sb.duplicate() as StyleBoxFlat
		hov.bg_color = sb.bg_color.darkened(0.08)
		_autosync_btn.add_theme_stylebox_override("hover", hov)
		_autosync_btn.add_theme_stylebox_override("pressed", hov)


func _on_backup_button_pressed() -> void:
	if _is_flashback_triage_mode:
		_open_triage_activity_drawer()
		return
	backup_requested.emit()


func _on_file_card_gui_input(event: InputEvent, is_report: bool) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _is_recovery_mode:
			wrong_recovery_action.emit("ไม่ถูกต้อง! กดที่ตัวไฟล์โดยตรงจะไม่ได้เวอร์ชันสำรอง กรุณากดปุ่มไอคอนที่ถูกต้องด้านบนของ GG Disk")
		elif _is_flashback_triage_mode:
			_open_triage_activity_drawer()
		elif is_report:
			_trigger_download()


func _on_report_item_gui_input(event: InputEvent) -> void:
	_on_file_card_gui_input(event, true)


func _on_download_pressed() -> void:
	if _is_recovery_mode:
		wrong_recovery_action.emit("ไม่ถูกต้อง! ปุ่มนี้คือดาวน์โหลดไฟล์ล่าสุด (ซึ่งเป็นไฟล์ที่เสียหาย) กรุณาเลือกปุ่มประวัติเวอร์ชันสำรองแทน")
		return
	if _is_flashback_triage_mode:
		_open_triage_activity_drawer()
		return
	_trigger_download()

func _trigger_download() -> void:
	if _is_downloaded:
		return
	_is_downloaded = true
	if download_button:
		download_button.disabled = true
	folder_downloaded.emit()

func _on_hide_pressed() -> void:
	hide()
	minimize_requested.emit()

func _on_exit_pressed() -> void:
	hide()
	close_requested.emit()

func _setup_window_buttons() -> void:
	var win := get_node_or_null("ColorRect") as Control
	var head := get_node_or_null("ColorRect/VBoxContainer/ColorRect") as Control

	if not hide_button:
		hide_button = find_child("Hide", true, false) as Button
	if not exit_button:
		exit_button = find_child("Exit", true, false) as Button

	var btn_container: HBoxContainer = null
	if hide_button and hide_button.get_parent() is HBoxContainer:
		btn_container = hide_button.get_parent() as HBoxContainer
	elif exit_button and exit_button.get_parent() is HBoxContainer:
		btn_container = exit_button.get_parent() as HBoxContainer

	if btn_container:
		btn_container.add_theme_constant_override("separation", 0)

	if not maximize_button:
		maximize_button = find_child("Maximize", true, false) as Button
		if not maximize_button:
			maximize_button = find_child("MaximizeButton", true, false) as Button
		if not maximize_button and btn_container:
			maximize_button = Button.new()
			maximize_button.name = "Maximize"
			btn_container.add_child(maximize_button)
			if hide_button:
				btn_container.move_child(maximize_button, hide_button.get_index() + 1)

	var btn_normal := StyleBoxEmpty.new()
	var btn_hover := StyleBoxFlat.new()
	btn_hover.bg_color = Color(1.0, 1.0, 1.0, 0.15)
	var btn_pressed := StyleBoxFlat.new()
	btn_pressed.bg_color = Color(1.0, 1.0, 1.0, 0.25)
	
	var close_hover := StyleBoxFlat.new()
	close_hover.bg_color = Color(0.91, 0.08, 0.14, 1.0)
	var close_pressed := StyleBoxFlat.new()
	close_pressed.bg_color = Color(0.75, 0.05, 0.1, 1.0)

	if hide_button:
		hide_button.theme_type_variation = &"WindowControlButton"
		hide_button.icon = null
		hide_button.text = "-"
		hide_button.custom_minimum_size = Vector2(24, 22)
		hide_button.size = Vector2(24, 22)
		hide_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		hide_button.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85, 1.0))
		hide_button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
		hide_button.add_theme_stylebox_override("normal", btn_normal)
		hide_button.add_theme_stylebox_override("hover", btn_hover)
		hide_button.add_theme_stylebox_override("pressed", btn_pressed)
		if not hide_button.pressed.is_connected(_on_hide_pressed):
			hide_button.pressed.connect(_on_hide_pressed)

	if maximize_button:
		maximize_button.theme_type_variation = &"WindowControlButton"
		maximize_button.icon = null
		maximize_button.text = "=" if _is_maximized else "[ ]"
		maximize_button.custom_minimum_size = Vector2(24, 22)
		maximize_button.size = Vector2(24, 22)
		maximize_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		maximize_button.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85, 1.0))
		maximize_button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
		maximize_button.add_theme_stylebox_override("normal", btn_normal)
		maximize_button.add_theme_stylebox_override("hover", btn_hover)
		maximize_button.add_theme_stylebox_override("pressed", btn_pressed)
		if not maximize_button.pressed.is_connected(_toggle_maximize):
			maximize_button.pressed.connect(_toggle_maximize)

	if exit_button:
		exit_button.theme_type_variation = &"WindowControlButton"
		exit_button.icon = null
		exit_button.text = "X"
		exit_button.custom_minimum_size = Vector2(26, 22)
		exit_button.size = Vector2(26, 22)
		exit_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		exit_button.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85, 1.0))
		exit_button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
		exit_button.add_theme_stylebox_override("normal", btn_normal)
		exit_button.add_theme_stylebox_override("hover", close_hover)
		exit_button.add_theme_stylebox_override("pressed", close_pressed)
		if not exit_button.pressed.is_connected(_on_exit_pressed):
			exit_button.pressed.connect(_on_exit_pressed)

	if head and not head.gui_input.is_connected(_on_header_gui_input):
		head.gui_input.connect(_on_header_gui_input)

func _on_header_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if event.double_click:
			_toggle_maximize()

func _toggle_maximize() -> void:
	var win := get_node_or_null("ColorRect") as Control
	if not win:
		return
	
	_is_maximized = !_is_maximized
	var vp: Vector2 = get_viewport_rect().size
	if vp == Vector2.ZERO:
		vp = Vector2(960, 540)
	if _is_maximized:
		_pre_maximize_pos = win.position
		_pre_maximize_size = win.size
		win.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		win.position = Vector2(2, 2)
		win.size = Vector2(vp.x - 4.0, vp.y - 28.0)
		if maximize_button:
			maximize_button.text = "="
	else:
		win.position = _pre_maximize_pos
		win.size = _pre_maximize_size
		win.custom_minimum_size = _pre_maximize_size
		if maximize_button:
			maximize_button.text = "[ ]"
