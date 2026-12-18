extends Control

const MAIN_MENU_PATH: String = "res://ui/menus/MainMenu.tscn"
const PHONE_PANEL_SCENE: PackedScene = preload("res://ui/os_simulation/phone_panel.tscn")
const FONT_THAI: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")
const FONT_THAI_REG: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Regular.ttf")

const DEFAULT_PERSISTENCE_SUMMARY: String = "หนูสรุปแผนตัดวงจร Persistence 7 ขั้นตอนไว้กันลืมตอนกู้เครื่อง PC นะคะ:\n1. บูต Safe Mode\n2. ปิด Scheduled Task (Office_Update_Helper)\n3. กักกันไฟล์ Office_Update_Helper.dat\n4. ลบจุดฝังตัว (Persistence)\n5. ยืนยันว่าหยุดทำงานสนิท\n6. คง Auto-Sync ปิดไว้ก่อน\n7. กู้คืนไฟล์สะอาดก่อน 19:02 น. (v2: 18:55 น.) ตามกฎ 3-2-1"

@onready var desktop_screen: Control = $CanvasLayer/DesktopScreen
@onready var stage_banner: Control = get_node_or_null("CanvasLayer/StageBanner") as Control
@onready var stage_label: Label = $CanvasLayer/StageBanner/StageLabel
@onready var backup_puzzle: BackupRecoveryPuzzle = $CanvasLayer/Puzzle_321_Backup
@onready var report_puzzle: IncidentReportPuzzle = $CanvasLayer/Puzzle_Last_Boss_Summary
@onready var evaluation_ui: KsaEvaluation = $CanvasLayer/KSA_Evaluation_UI

var phone_panel: PhonePanelController = null
var _phone_taskbar_btn: Button = null
var _gg_disk_window: Control = null
var _gg_disk_icon_btn: Button = null
var _ms_word_icon_btn: Button = null
var _recovered_folder_win: PanelContainer = null
var _warning_toast: PanelContainer = null
var _warning_toast_label: Label = null
var _warning_toast_id: int = 0
var _backup_completed: bool = false
var _word_opened: bool = false

func _ready() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and inv.has_method("hide_inventory"):
		inv.hide_inventory()

	if desktop_screen:
		desktop_screen.set_process_unhandled_input(false)
		desktop_screen.set_process_input(false)
		if desktop_screen.has_method("set_wifi_connected"):
			desktop_screen.call("set_wifi_connected", false)
		var clock_lbl: Label = desktop_screen.find_child("ClockLabel", true, false) as Label
		if clock_lbl:
			clock_lbl.text = "22:15"
		var leave_btn: Button = desktop_screen.find_child("LeavePCButton", true, false) as Button
		if leave_btn:
			leave_btn.hide()
		var start_leave_btn: Button = desktop_screen.find_child("StartMenuLeaveBtn", true, false) as Button
		if start_leave_btn:
			start_leave_btn.hide()

		# Keep GG Disk clickable first; unlock MS Word after Backup completes!
		var icons_box: Control = desktop_screen.find_child("IconsContainer", true, false) as Control
		if icons_box:
			for child in icons_box.find_children("*", "Button", true, false):
				if child is Button:
					var btn := child as Button
					if btn.name == "GGdisk":
						_gg_disk_icon_btn = btn
						btn.disabled = false
						btn.mouse_filter = Control.MOUSE_FILTER_STOP
						btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
						_clear_pressed_connections(btn)
						btn.pressed.connect(_open_gg_disk_for_backup)
					elif btn.name == "MSword":
						_ms_word_icon_btn = btn
						btn.disabled = true
						btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
						btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
						_clear_pressed_connections(btn)
						btn.pressed.connect(_open_ms_word_posttest)
					else:
						btn.disabled = true
						btn.mouse_filter = Control.MOUSE_FILTER_IGNORE

		_gg_disk_window = desktop_screen.find_child("GgDisk", true, false) as Control
		if _gg_disk_window:
			_gg_disk_window.hide()
			if _gg_disk_window.has_method("set_recovery_mode"):
				_gg_disk_window.call("set_recovery_mode", true)
			if _gg_disk_window.has_signal("backup_requested") and not _gg_disk_window.is_connected("backup_requested", _on_gg_disk_backup_requested):
				_gg_disk_window.connect("backup_requested", _on_gg_disk_backup_requested)
			if _gg_disk_window.has_signal("wrong_recovery_action") and not _gg_disk_window.is_connected("wrong_recovery_action", _on_gg_disk_wrong_action):
				_gg_disk_window.connect("wrong_recovery_action", _on_gg_disk_wrong_action)

		var menu_gg := desktop_screen.find_child("MenuGGDisk", true, false) as Button
		if menu_gg:
			_clear_pressed_connections(menu_gg)
			menu_gg.pressed.connect(_open_gg_disk_for_backup)
		var menu_word := desktop_screen.find_child("MenuWord", true, false) as Button
		if menu_word:
			_clear_pressed_connections(menu_word)
			menu_word.pressed.connect(_open_ms_word_posttest)

	_setup_desktop_task_chat_pane()
	_build_recovered_folder_window()

	report_puzzle.hide()
	evaluation_ui.hide()
	backup_puzzle.hide()

	backup_puzzle.puzzle_resolved.connect(_on_backup_recovered)
	report_puzzle.puzzle_resolved.connect(_on_report_submitted)
	evaluation_ui.puzzle_resolved.connect(_on_evaluation_acknowledged)
	stage_label.text = "เครื่อง PC ของเมย์: ขั้นตอนที่ 1/2 - เปิดแอป 'GG Disk' แล้วกดปุ่มนาฬิกา (Backup) [กด C ดูแผน Persistence]"

func _unhandled_input(event: InputEvent) -> void:
	if evaluation_ui and evaluation_ui.visible:
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused is LineEdit or focused is TextEdit:
		return
	if event.is_action_pressed("Exit") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Q):
		if phone_panel and phone_panel.visible:
			phone_panel.close_phone()
			_refresh_phone_taskbar_style()
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("Chat") or (event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_C or event.keycode == KEY_P)):
		_toggle_phone("chat")
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("Task") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_T):
		_toggle_phone("task")
		get_viewport().set_input_as_handled()
		return

func _setup_desktop_task_chat_pane() -> void:
	var canvas: Node = get_node_or_null("CanvasLayer")
	if not canvas or not PHONE_PANEL_SCENE:
		return
	phone_panel = PHONE_PANEL_SCENE.instantiate() as PhonePanelController
	if not phone_panel:
		return
	phone_panel.name = "DesktopPhonePanel"
	phone_panel._show_contact_switcher = false
	phone_panel.current_contact = "march"
	canvas.add_child(phone_panel)
	phone_panel.set_bottom_inset(32.0)
	phone_panel.z_as_relative = false
	phone_panel.z_index = 260

	# Preserve full continuous May <-> March chat history; append Persistence summary if not already present
	var persisted_msgs: Array = []
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state:
		persisted_msgs = inv.playground_state.persistence_chat_summary

	if not persisted_msgs.is_empty():
		for entry in persisted_msgs:
			phone_panel.append_chat_entry(
				"march",
				str(entry.get("sender", "May")),
				str(entry.get("text", "")),
				str(entry.get("time", "22:08")),
				str(entry.get("emotion", "smile"))
			)
	elif phone_panel.march_chat_entries.is_empty():
		phone_panel.append_chat_entry("march", "May", DEFAULT_PERSISTENCE_SUMMARY, "22:08", "smile")
		phone_panel.append_chat_entry("march", "March", "แผนนี้รัดกุมมาก ตกลงตามนี้เลยน้องเมย์! เปิดดูแชทนี้ทวนได้ตลอดตอนกู้ไฟล์บนเครื่อง PC นะ ลุย!", "22:08", "smile")

	phone_panel.set_tasks([
		{
			"id": "s7_backup",
			"text": "เปิด GG Disk กดปุ่มรูปนาฬิกา (Backup) เลือกเวอร์ชันสะอาดก่อน 19:02 น. และกู้คืนตามกฎ 3-2-1",
			"completed": false
		}
	])
	phone_panel.hide()
	phone_panel.mark_chat_unread(false)
	phone_panel.mark_task_unread(true)
	if phone_panel.has_signal("closed"):
		phone_panel.connect("closed", func() -> void: _refresh_phone_taskbar_style())

	# Add Taskbar button on DesktopScreen
	if desktop_screen:
		var tabs := desktop_screen.find_child("TaskbarTabsContainer", true, false) as HBoxContainer
		if tabs and not tabs.has_node("DesktopPhonePaneTab"):
			var btn := Button.new()
			btn.name = "DesktopPhonePaneTab"
			btn.theme_type_variation = &"TaskbarButton"
			btn.text = "แชท / ภารกิจ"
			btn.tooltip_text = "เปิด/ปิด แผงแชทพี่มาร์ช (ดูแผน Persistence) และภารกิจ [C / T]"
			btn.icon = preload("res://assets/Icon32x32/dialogue_page.png")
			btn.expand_icon = true
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.custom_minimum_size = Vector2(114, 24)
			btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			btn.pressed.connect(func() -> void: _toggle_phone(""))
			tabs.add_child(btn)
			_phone_taskbar_btn = btn
			if phone_panel.has_method("attach_unread_dot_to_button"):
				phone_panel.attach_unread_dot_to_button(btn)
			_refresh_phone_taskbar_style()

func _toggle_phone(target_mode: String = "") -> void:
	if not phone_panel:
		return
	if target_mode.is_empty():
		if phone_panel.visible:
			phone_panel.close_phone()
		else:
			phone_panel.open_phone("chat")
	else:
		phone_panel.toggle_phone(target_mode)
	if phone_panel.visible:
		phone_panel.z_as_relative = false
		phone_panel.z_index = 260
		phone_panel.move_to_front()
	_refresh_phone_taskbar_style()

func _refresh_phone_taskbar_style() -> void:
	if not is_instance_valid(_phone_taskbar_btn) or not phone_panel:
		return
	var is_open: bool = phone_panel.visible
	var sb := StyleBoxFlat.new()
	sb.content_margin_left = 6.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	sb.bg_color = Color(0.18, 0.42, 0.74, 0.96) if is_open else Color(0.76, 0.79, 0.84, 0.95)
	_phone_taskbar_btn.add_theme_stylebox_override("normal", sb)
	_phone_taskbar_btn.add_theme_stylebox_override("hover", sb)
	_phone_taskbar_btn.add_theme_stylebox_override("pressed", sb)
	_phone_taskbar_btn.add_theme_color_override("font_color", Color(1, 1, 1, 1) if is_open else Color(0.12, 0.16, 0.22, 1))

func _build_recovered_folder_window() -> void:
	var canvas: Node = get_node_or_null("CanvasLayer")
	if not canvas:
		return
	_recovered_folder_win = PanelContainer.new()
	_recovered_folder_win.name = "RecoveredFolderWindow"
	_recovered_folder_win.anchor_left = 0.0
	_recovered_folder_win.anchor_right = 0.0
	_recovered_folder_win.anchor_top = 0.0
	_recovered_folder_win.anchor_bottom = 0.0
	_recovered_folder_win.offset_left = 96.0
	_recovered_folder_win.offset_right = 596.0
	_recovered_folder_win.offset_top = 152.0
	_recovered_folder_win.offset_bottom = 446.0
	_recovered_folder_win.visible = false
	var wsb := StyleBoxFlat.new()
	wsb.bg_color = Color(0.98, 0.985, 0.995, 1.0)
	wsb.border_width_left = 1
	wsb.border_width_top = 1
	wsb.border_width_right = 1
	wsb.border_width_bottom = 1
	wsb.border_color = Color(0.68, 0.75, 0.84, 1.0)
	wsb.corner_radius_top_left = 8
	wsb.corner_radius_top_right = 8
	wsb.corner_radius_bottom_left = 8
	wsb.corner_radius_bottom_right = 8
	wsb.shadow_size = 12
	wsb.shadow_color = Color(0, 0, 0, 0.28)
	_recovered_folder_win.add_theme_stylebox_override("panel", wsb)
	canvas.add_child(_recovered_folder_win)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 0)
	_recovered_folder_win.add_child(outer)

	# Windows-style blue header bar
	var hdr_panel := PanelContainer.new()
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color(0.0, 0.404, 0.753, 1.0)
	hsb.corner_radius_top_left = 7
	hsb.corner_radius_top_right = 7
	hsb.content_margin_left = 12.0
	hsb.content_margin_right = 8.0
	hsb.content_margin_top = 6.0
	hsb.content_margin_bottom = 6.0
	hdr_panel.add_theme_stylebox_override("panel", hsb)
	outer.add_child(hdr_panel)

	var hdr_hb := HBoxContainer.new()
	hdr_panel.add_child(hdr_hb)
	var title := Label.new()
	title.text = "D:\\External\\งานกลุ่ม (กู้คืนสำเร็จ — 2 ไฟล์)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", FONT_THAI)
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	hdr_hb.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.flat = true
	close_btn.custom_minimum_size = Vector2(24, 22)
	close_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close_btn.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	close_btn.pressed.connect(func() -> void: _recovered_folder_win.hide())
	hdr_hb.add_child(close_btn)

	# Body with the 2 recovered files (NO Report.docx!)
	var body_margin := MarginContainer.new()
	body_margin.add_theme_constant_override("margin_left", 14)
	body_margin.add_theme_constant_override("margin_right", 14)
	body_margin.add_theme_constant_override("margin_top", 12)
	body_margin.add_theme_constant_override("margin_bottom", 12)
	body_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(body_margin)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	body_margin.add_child(body)

	var files_grid := HBoxContainer.new()
	files_grid.add_theme_constant_override("separation", 12)
	body.add_child(files_grid)

	files_grid.add_child(_create_recovered_file_card("Presentation.pptx", "สไลด์นำเสนอ (สมบูรณ์)", preload("res://assets/Icon/Microsoft PowerPoint.png")))
	files_grid.add_child(_create_recovered_file_card("Network_Diagram.png", "แผนภาพเครือข่าย (สมบูรณ์)", preload("res://assets/Icon32x32/png_smooth_32x32.png")))

	var missing_box := PanelContainer.new()
	var msb := StyleBoxFlat.new()
	msb.bg_color = Color(1.0, 0.96, 0.88, 1.0)
	msb.border_width_left = 3
	msb.border_color = Color(0.88, 0.56, 0.12, 1.0)
	msb.corner_radius_top_left = 4
	msb.corner_radius_top_right = 4
	msb.corner_radius_bottom_left = 4
	msb.corner_radius_bottom_right = 4
	msb.content_margin_left = 10.0
	msb.content_margin_right = 10.0
	msb.content_margin_top = 8.0
	msb.content_margin_bottom = 8.0
	missing_box.add_theme_stylebox_override("panel", msb)
	body.add_child(missing_box)

	var missing_lbl := Label.new()
	missing_lbl.text = "ไฟล์สไลด์และแผนภาพของเมษากลับมาครบแล้ว แต่ยังไม่มีไฟล์ Report.docx ฉบับสมบูรณ์!\nเมย์ต้องเปิดแอป 'MS Word' บนหน้าจอ Desktop เพื่อเขียนสรุปรายงานด้วยตัวเอง (Post-test)"
	missing_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	missing_lbl.add_theme_font_override("font", FONT_THAI_REG)
	missing_lbl.add_theme_font_size_override("font_size", 11)
	missing_lbl.add_theme_color_override("font_color", Color(0.32, 0.20, 0.04, 1.0))
	missing_box.add_child(missing_lbl)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", 8)
	body.add_child(footer)

	var ok_btn := Button.new()
	ok_btn.text = "เข้าใจแล้ว (ไปเปิด MS Word บนหน้าจอ)"
	ok_btn.custom_minimum_size = Vector2(220, 30)
	ok_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	ok_btn.add_theme_font_override("font", FONT_THAI)
	ok_btn.add_theme_font_size_override("font_size", 11)
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.0, 0.404, 0.753, 1.0)
	bsb.corner_radius_top_left = 5
	bsb.corner_radius_top_right = 5
	bsb.corner_radius_bottom_left = 5
	bsb.corner_radius_bottom_right = 5
	ok_btn.add_theme_stylebox_override("normal", bsb)
	ok_btn.add_theme_stylebox_override("hover", bsb)
	ok_btn.add_theme_stylebox_override("pressed", bsb)
	ok_btn.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	ok_btn.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
	ok_btn.pressed.connect(func() -> void: _recovered_folder_win.hide())
	footer.add_child(ok_btn)

func _create_recovered_file_card(file_name: String, subtitle: String, icon_tex: Texture2D) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.93, 0.96, 0.99, 1.0)
	csb.border_width_left = 1
	csb.border_width_top = 1
	csb.border_width_right = 1
	csb.border_width_bottom = 1
	csb.border_color = Color(0.76, 0.84, 0.93, 1.0)
	csb.corner_radius_top_left = 6
	csb.corner_radius_top_right = 6
	csb.corner_radius_bottom_left = 6
	csb.corner_radius_bottom_right = 6
	csb.content_margin_left = 10.0
	csb.content_margin_right = 10.0
	csb.content_margin_top = 8.0
	csb.content_margin_bottom = 8.0
	card.add_theme_stylebox_override("panel", csb)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	card.add_child(hb)

	var ic := TextureRect.new()
	ic.texture = icon_tex
	ic.custom_minimum_size = Vector2(28, 28)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb.add_child(ic)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	hb.add_child(vb)

	var n_lbl := Label.new()
	n_lbl.text = file_name
	n_lbl.add_theme_font_override("font", FONT_THAI)
	n_lbl.add_theme_font_size_override("font_size", 11)
	n_lbl.add_theme_color_override("font_color", Color(0.08, 0.14, 0.22, 1.0))
	vb.add_child(n_lbl)

	var s_lbl := Label.new()
	s_lbl.text = subtitle
	s_lbl.add_theme_font_override("font", FONT_THAI_REG)
	s_lbl.add_theme_font_size_override("font_size", 10)
	s_lbl.add_theme_color_override("font_color", Color(0.10, 0.50, 0.26, 1.0))
	vb.add_child(s_lbl)

	return card

func _open_gg_disk_for_backup() -> void:
	if _backup_completed:
		if _recovered_folder_win:
			_recovered_folder_win.show()
			_recovered_folder_win.move_to_front()
		return
	if backup_puzzle and backup_puzzle.visible:
		return
	if report_puzzle and report_puzzle.visible:
		return
	if evaluation_ui and evaluation_ui.visible:
		return
	if _gg_disk_window:
		_gg_disk_window.show()
		_gg_disk_window.move_to_front()
		if _gg_disk_window.has_method("set_recovery_mode"):
			_gg_disk_window.call("set_recovery_mode", true)
	stage_label.text = "GG Disk: กดปุ่มรูปนาฬิกา (มุมขวาบน) เพื่อเปิด Backup & Version History"

func _on_gg_disk_wrong_action(message: String) -> void:
	if has_node("/root/GlobalSettings"):
		GlobalSettings.play_sfx("notify_alert", 0.03, -2.0)
	_show_warning_toast(message)

func _show_warning_toast(message: String) -> void:
	var canvas: Node = get_node_or_null("CanvasLayer")
	if not canvas:
		return
	if not _warning_toast:
		_warning_toast = PanelContainer.new()
		_warning_toast.name = "RecoveryWarningToast"
		_warning_toast.anchor_left = 0.5
		_warning_toast.anchor_right = 0.5
		_warning_toast.anchor_top = 1.0
		_warning_toast.anchor_bottom = 1.0
		_warning_toast.offset_left = -280.0
		_warning_toast.offset_right = 280.0
		_warning_toast.offset_top = -84.0
		_warning_toast.offset_bottom = -42.0
		_warning_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_warning_toast.z_as_relative = false
		_warning_toast.z_index = 280
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.58, 0.14, 0.16, 0.96)
		sb.border_width_left = 1
		sb.border_width_top = 1
		sb.border_width_right = 1
		sb.border_width_bottom = 1
		sb.border_color = Color(1.0, 0.55, 0.55, 0.95)
		sb.corner_radius_top_left = 6
		sb.corner_radius_top_right = 6
		sb.corner_radius_bottom_left = 6
		sb.corner_radius_bottom_right = 6
		sb.content_margin_left = 14.0
		sb.content_margin_right = 14.0
		sb.content_margin_top = 8.0
		sb.content_margin_bottom = 8.0
		sb.shadow_size = 8
		sb.shadow_color = Color(0, 0, 0, 0.4)
		_warning_toast.add_theme_stylebox_override("panel", sb)
		canvas.add_child(_warning_toast)

		_warning_toast_label = Label.new()
		_warning_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_warning_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_warning_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_warning_toast_label.add_theme_font_override("font", FONT_THAI)
		_warning_toast_label.add_theme_font_size_override("font_size", 11)
		_warning_toast_label.add_theme_color_override("font_color", Color(1, 1, 1, 1))
		_warning_toast.add_child(_warning_toast_label)

	if _warning_toast_label:
		_warning_toast_label.text = message
	_warning_toast.show()
	_warning_toast.move_to_front()
	_warning_toast_id += 1
	var cur_id: int = _warning_toast_id
	var scene_ref: WeakRef = weakref(self)
	var toast_ref: WeakRef = weakref(_warning_toast)
	get_tree().create_timer(3.2).timeout.connect(func() -> void:
		var s := scene_ref.get_ref() as Node
		var t := toast_ref.get_ref() as Control
		if is_instance_valid(s) and is_instance_valid(t) and s.get("_warning_toast_id") == cur_id:
			t.hide()
	)

func _on_gg_disk_backup_requested() -> void:
	if _backup_completed:
		return
	if _warning_toast:
		_warning_toast.hide()
	if _gg_disk_window:
		_gg_disk_window.hide()
	backup_puzzle.show()
	backup_puzzle.move_to_front()
	backup_puzzle.start_puzzle()
	stage_label.text = "เครื่อง PC ของเมย์: ขั้นตอนที่ 1/2 - เลือกเวอร์ชันที่ปลอดภัยและกู้คืนตามกฎ 3-2-1 [กด C ดูแผน Persistence]"

func _on_backup_recovered() -> void:
	_backup_completed = true
	backup_puzzle.hide()
	if _gg_disk_window:
		_gg_disk_window.hide()
	var inv = get_node_or_null("/root/InventoryManager")
	if inv:
		if inv.has_method("award_knowledge_note"):
			inv.call("award_knowledge_note", "note_backup_recovery", self)
		if inv.has_method("pin_all_inventory_notes_to_board"):
			inv.call("pin_all_inventory_notes_to_board")

	# Unlock MS Word icon on Desktop so player opens Word themselves to write Report.docx (Post-test)!
	if _ms_word_icon_btn:
		_ms_word_icon_btn.disabled = false
		_ms_word_icon_btn.mouse_filter = Control.MOUSE_FILTER_STOP
		_ms_word_icon_btn.tooltip_text = "เปิด Microsoft Word เพื่อเขียนรายงาน Report.docx (Post-test)"

	if phone_panel:
		phone_panel.set_task_completed("s7_backup", true)
		phone_panel.add_task("s7_write_word", "เปิดแอป MS Word บนหน้าจอ เพื่อเขียนรายงาน Report.docx ฉบับสมบูรณ์ด้วยตัวเอง (Post-test)", true)
		phone_panel.append_chat_entry("march", "May", "กู้คืนไฟล์สไลด์กับแผนภาพกลับมาได้ครบแล้วค่ะพี่มาร์ช! แต่ไม่มีไฟล์ Report.docx เดี๋ยวหนูเปิด MS Word เขียนสรุปรายงานเองใหม่เลยนะคะ", "22:22", "smile")

	if _recovered_folder_win:
		_recovered_folder_win.show()
		_recovered_folder_win.move_to_front()

	stage_label.text = "เครื่อง PC ของเมย์: ขั้นตอนที่ 2/2 - กู้คืนสไลด์สำเร็จ! เปิดแอป 'MS Word' เพื่อเขียนรายงาน (Post-test)"

func _open_ms_word_posttest() -> void:
	if not _backup_completed or _word_opened:
		return
	_word_opened = true
	if _recovered_folder_win:
		_recovered_folder_win.hide()
	if _gg_disk_window:
		_gg_disk_window.hide()
	if phone_panel and phone_panel.visible:
		phone_panel.close_phone()
		_refresh_phone_taskbar_style()
	report_puzzle.show()
	report_puzzle.move_to_front()
	report_puzzle.start_puzzle()
	stage_label.text = "Microsoft Word: จัดทำรายงานฉบับสมบูรณ์ (Post-test 10 คะแนน)"

func _on_report_submitted() -> void:
	report_puzzle.hide()
	if phone_panel:
		phone_panel.set_task_completed("s7_write_word", true)
		phone_panel.hide()
	if stage_banner:
		stage_banner.hide()
	if desktop_screen:
		desktop_screen.hide()
	for ch in get_children():
		if ch.name.begins_with("QuickNoteCard_"):
			ch.queue_free()
	evaluation_ui.z_as_relative = false
	evaluation_ui.z_index = 300
	evaluation_ui.show()
	evaluation_ui.move_to_front()
	evaluation_ui.start_puzzle()

func _clear_pressed_connections(btn: Button) -> void:
	if not btn:
		return
	for conn in btn.pressed.get_connections():
		var cb: Callable = conn.get("callable", Callable())
		if cb.is_valid() and btn.pressed.is_connected(cb):
			btn.pressed.disconnect(cb)

func _on_evaluation_acknowledged() -> void:
	TelemetryManager.active_timers.clear()
	var result: Error = get_tree().change_scene_to_file(MAIN_MENU_PATH)
	if result != OK:
		push_error("Unable to return to the main menu: %s" % result)
