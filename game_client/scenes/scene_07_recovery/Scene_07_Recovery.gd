extends Control

const MAIN_MENU_PATH: String = "res://ui/menus/MainMenu.tscn"
const PHONE_PANEL_SCENE: PackedScene = preload("res://ui/os_simulation/phone_panel.tscn")
const TASK_SCHEDULER_SCRIPT = preload("res://ui/os_simulation/Application/task_scheduler_app.gd")
const CIRCUIT_BREAKER_SCENE: PackedScene = preload("res://ui/puzzles/visual_circuit_breaker_puzzle.tscn")
const ICON_TASK_SCHEDULER: Texture2D = preload("res://assets/Icon32x32/settings_gear.png")
const ICON_QUARANTINE_DAT: Texture2D = preload("res://assets/Icon32x32/warning.png")
const ICON_SAFE_REBOOT: Texture2D = preload("res://assets/Icon32x32/arrow_refresh.png")
const FONT_THAI: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")
const FONT_THAI_REG: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Regular.ttf")
const FONT_MONO: FontFile = preload("res://assets/fonts/Share_Tech_Mono/ShareTechMono-Regular.ttf")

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
var _task_scheduler_icon_btn: Button = null
var _quarantine_icon_btn: Button = null
var _safe_mode_reboot_btn: Button = null
var _menu_task_scheduler_btn: Button = null
var _menu_quarantine_btn: Button = null
var _menu_safe_mode_btn: Button = null
var _task_scheduler_app: TaskSchedulerApp = null
var _quarantine_win: PanelContainer = null
var _quarantine_status_lbl: Label = null
var _quarantine_feedback_lbl: Label = null
var _quarantine_btn: Button = null
var _quarantine_hint_lbl: Label = null
var _circuit_breaker_puzzle: VisualCircuitBreakerPuzzle = null
var _recovered_folder_win: PanelContainer = null
var _warning_toast: PanelContainer = null
var _warning_toast_label: Label = null
var _warning_toast_id: int = 0
var _safe_mode_active: bool = false
var _task_disabled: bool = false
var _task_deleted: bool = false
var _file_quarantined: bool = false
var _persistence_cleaned: bool = false
var _backup_completed: bool = false
var _word_opened: bool = false
var _t12_start_ms: int = 0
var _sequence_steps: Array[String] = []
var _error_patterns: Array[String] = []
var _hint_count: int = 0

func _ready() -> void:
	_t12_start_ms = Time.get_ticks_msec()
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and inv.has_method("hide_inventory"):
		inv.hide_inventory()
	if inv and "playground_state" in inv and inv.playground_state:
		inv.playground_state.safe_mode_active = false
		inv.playground_state.persistence_cleaned = false

	if desktop_screen:
		desktop_screen.set_process_unhandled_input(false)
		desktop_screen.set_process_input(false)
		if desktop_screen.has_method("set_wifi_connected"):
			desktop_screen.call("set_wifi_connected", false)
		if desktop_screen.has_method("set_safe_mode"):
			desktop_screen.call("set_safe_mode", false)
		var clock_lbl: Label = desktop_screen.find_child("ClockLabel", true, false) as Label
		if clock_lbl:
			clock_lbl.text = "22:15"
		var leave_btn: Button = desktop_screen.find_child("LeavePCButton", true, false) as Button
		if leave_btn:
			leave_btn.hide()
		var start_leave_btn: Button = desktop_screen.find_child("StartMenuLeaveBtn", true, false) as Button
		if start_leave_btn:
			start_leave_btn.hide()

		# Keep GG Disk & MS Word refs; mount Task Scheduler + AppData (.dat) for 7A Safe Mode Cleanup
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
						btn.hide()
			_setup_scene_7a_desktop_icons(icons_box)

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
		_setup_scene_7a_start_menu(start_leave_btn)

	_setup_stage_banner_safe_mode_button()
	_setup_task_scheduler_app()
	_build_quarantine_window()
	_setup_circuit_breaker_puzzle()
	_setup_desktop_task_chat_pane()
	_build_recovered_folder_window()

	report_puzzle.hide()
	evaluation_ui.hide()
	backup_puzzle.hide()
	backup_puzzle.z_as_relative = false
	backup_puzzle.z_index = 250

	backup_puzzle.puzzle_resolved.connect(_on_backup_recovered)
	report_puzzle.puzzle_resolved.connect(_on_report_submitted)
	evaluation_ui.puzzle_resolved.connect(_on_evaluation_acknowledged)
	stage_label.text = "7A ตัดวงจรมัลแวร์: รีบูตเข้า Safe Mode ก่อน แล้วลบ Task + กักกันไฟล์ .dat"

func _unhandled_input(event: InputEvent) -> void:
	if (evaluation_ui and evaluation_ui.visible) or (_circuit_breaker_puzzle and _circuit_breaker_puzzle.visible) or _word_opened:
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
			"id": "s7_cleanup",
			"text": "7A: รีบูต Safe Mode -> ปิดและลบ Task (Office_Update_Helper) -> กักกันไฟล์ .dat",
			"completed": false
		}
	])
	phone_panel.hide()
	phone_panel.mark_chat_unread(false)
	phone_panel.mark_task_unread(true)
	phone_panel.set_hint_button_enabled(true, "ขอคำใบ้พี่มาร์ช", "กดเพื่อรับคำใบ้ตามสถานการณ์ปัจจุบัน")
	if phone_panel.has_signal("hint_requested") and not phone_panel.hint_requested.is_connected(_on_hint_requested):
		phone_panel.hint_requested.connect(_on_hint_requested)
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
	if not phone_panel or _word_opened or (evaluation_ui and evaluation_ui.visible) or (_circuit_breaker_puzzle and _circuit_breaker_puzzle.visible):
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

func _hide_start_menu_if_open() -> void:
	if desktop_screen:
		var popup := desktop_screen.find_child("StartMenuPopup", true, false) as Control
		if popup:
			popup.hide()

func _open_gg_disk_for_backup() -> void:
	_hide_start_menu_if_open()
	if _backup_completed:
		if _recovered_folder_win:
			_recovered_folder_win.show()
			_recovered_folder_win.move_to_front()
		return
	if not _persistence_cleaned:
		_record_error_pattern("tried_backup_before_7a_cleanup")
		if has_node("/root/GlobalSettings"):
			GlobalSettings.play_sfx("notify_alert", 0.04, -2.0)
		_show_warning_toast("⚠ อันตราย! FILE_WIPE (Office_Update_Helper.dat) ยังฝังตัวอยู่ — หากกู้คืนตอนนี้ มัลแวร์จะเขียนทับไฟล์สะอาดทั้งหมดทันที!\nกรุณาทำ 7A (Safe Mode -> ลบ Task -> กักกันไฟล์ .dat) ให้ครบก่อน")
		return
	if backup_puzzle and backup_puzzle.visible:
		return
	if _circuit_breaker_puzzle and _circuit_breaker_puzzle.visible:
		return
	if report_puzzle and report_puzzle.visible:
		return
	if evaluation_ui and evaluation_ui.visible:
		return
	if _task_scheduler_app and _task_scheduler_app.visible:
		_task_scheduler_app.hide()
	if _quarantine_win and _quarantine_win.visible:
		_quarantine_win.hide()
	if _gg_disk_window:
		_gg_disk_window.show()
		_gg_disk_window.move_to_front()
		if _gg_disk_window.has_method("set_recovery_mode"):
			_gg_disk_window.call("set_recovery_mode", true)
	stage_label.text = "GG Disk (7B): กดปุ่มรูปนาฬิกา (มุมขวาบน) เพื่อเปิด Backup & Version History"

func _on_gg_disk_wrong_action(message: String) -> void:
	if has_node("/root/GlobalSettings"):
		GlobalSettings.play_sfx("notify_alert", 0.03, -2.0)
	_show_warning_toast(message)

func _show_warning_toast(message: String, is_success: bool = false) -> void:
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
		canvas.add_child(_warning_toast)

		_warning_toast_label = Label.new()
		_warning_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_warning_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_warning_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_warning_toast_label.add_theme_font_override("font", FONT_THAI)
		_warning_toast_label.add_theme_font_size_override("font_size", 11)
		_warning_toast_label.add_theme_color_override("font_color", Color(1, 1, 1, 1))
		_warning_toast.add_child(_warning_toast_label)

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.44, 0.24, 0.96) if is_success else Color(0.58, 0.14, 0.16, 0.96)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color(0.45, 0.95, 0.65, 0.95) if is_success else Color(1.0, 0.55, 0.55, 0.95)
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
	if not _persistence_cleaned:
		_record_error_pattern("tried_backup_before_7a_cleanup")
		_show_warning_toast("⚠ ต้องตัดวงจร Persistence ใน Safe Mode (7A) ให้เรียบร้อยก่อนกู้ไฟล์!")
		return
	_dismiss_quick_notes()
	if _warning_toast:
		_warning_toast.hide()
	if _gg_disk_window:
		_gg_disk_window.hide()
	backup_puzzle.z_as_relative = false
	backup_puzzle.z_index = 250
	backup_puzzle.show()
	backup_puzzle.move_to_front()
	backup_puzzle.start_puzzle()
	stage_label.text = "7B กู้คืนข้อมูล: เลือกเวอร์ชันสะอาด (< 19:02) และกู้คืนตามกฎ 3-2-1"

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

	# Unlock MS Word icon on Desktop so player launches the Visual Circuit Breaker Post-test!
	if _ms_word_icon_btn:
		_ms_word_icon_btn.disabled = false
		_ms_word_icon_btn.mouse_filter = Control.MOUSE_FILTER_STOP
		_ms_word_icon_btn.tooltip_text = ""

	if phone_panel:
		phone_panel.set_task_completed("s7_backup", true)
		phone_panel.add_task("s7_write_word", "เปิดแอป MS Word บนหน้าจอ เพื่อตัดวงจรสรุปเหตุ-ผลฉบับสมบูรณ์ (Post-test)", true)
		phone_panel.append_chat_entry("march", "May", "กู้คืนไฟล์สไลด์กับแผนภาพกลับมาได้ครบแล้วค่ะพี่มาร์ช! เดี๋ยวหนูเปิด MS Word สรุปวงจรส่งงานต่อเลยนะคะ", "22:22", "smile")

	if _recovered_folder_win:
		_recovered_folder_win.z_as_relative = false
		_recovered_folder_win.z_index = 240
		_recovered_folder_win.show()
		_recovered_folder_win.move_to_front()

	stage_label.text = "7B กู้คืนไฟล์สำเร็จ! เปิดแอป 'MS Word' เพื่อทำ Visual Circuit Breaker (Post-test)"

func _open_ms_word_posttest() -> void:
	_hide_start_menu_if_open()
	if not _backup_completed:
		if has_node("/root/GlobalSettings"):
			GlobalSettings.play_sfx("notify_alert", 0.03, -2.0)
		_show_warning_toast("⚠ กรุณาตัดวงจร Safe Mode (7A) และกู้ไฟล์สะอาดผ่าน GG Disk (7B) ให้เสร็จก่อนเปิด MS Word!")
		return
	if _word_opened:
		return
	_word_opened = true
	_dismiss_quick_notes()
	if _warning_toast:
		_warning_toast.hide()
	if is_instance_valid(_phone_taskbar_btn):
		_phone_taskbar_btn.disabled = true
	if _recovered_folder_win:
		_recovered_folder_win.hide()
	if _gg_disk_window:
		_gg_disk_window.hide()
	if _task_scheduler_app:
		_task_scheduler_app.hide()
	if _quarantine_win:
		_quarantine_win.hide()
	if phone_panel:
		phone_panel.set_hint_button_enabled(false)
		if phone_panel.visible:
			phone_panel.close_phone()
			_refresh_phone_taskbar_style()
	if report_puzzle:
		report_puzzle.hide()
	if _circuit_breaker_puzzle:
		_circuit_breaker_puzzle.z_as_relative = false
		_circuit_breaker_puzzle.z_index = 250
		_circuit_breaker_puzzle.show()
		_circuit_breaker_puzzle.move_to_front()
		_circuit_breaker_puzzle.start_puzzle()
	stage_label.text = "Visual Circuit Breaker: ตัดวงจรเหตุและผลตามลำดับที่ถูกต้อง (Post-test)"

func _on_circuit_breaker_completed(_post_score: int, _metrics: Dictionary) -> void:
	if _circuit_breaker_puzzle:
		_circuit_breaker_puzzle.hide()
	_transition_to_evaluation_ui()

func _on_report_submitted() -> void:
	report_puzzle.hide()
	_transition_to_evaluation_ui()

func _dismiss_quick_notes() -> void:
	for ch in get_children():
		if ch.name.begins_with("QuickNoteCard_"):
			ch.queue_free()

func _transition_to_evaluation_ui() -> void:
	if phone_panel:
		phone_panel.set_task_completed("s7_write_word", true)
		phone_panel.hide()
	if stage_banner:
		stage_banner.hide()
	if desktop_screen:
		desktop_screen.hide()
	_dismiss_quick_notes()
	evaluation_ui.z_as_relative = false
	evaluation_ui.z_index = 300
	evaluation_ui.show()
	evaluation_ui.move_to_front()
	evaluation_ui.start_puzzle()

func _setup_scene_7a_desktop_icons(icons_box: Control) -> void:
	var vbox := icons_box.find_child("VBoxContainer", true, false) as VBoxContainer
	if not vbox:
		return
	_task_scheduler_icon_btn = _create_desktop_shortcut_btn(
		"TaskSchedulerIcon",
		"Task\nScheduler",
		ICON_TASK_SCHEDULER,
		"",
		_open_task_scheduler
	)
	vbox.add_child(_task_scheduler_icon_btn)
	_quarantine_icon_btn = _create_desktop_shortcut_btn(
		"QuarantineFileIcon",
		"AppData\n(.dat)",
		ICON_QUARANTINE_DAT,
		"",
		_open_quarantine_explorer
	)
	vbox.add_child(_quarantine_icon_btn)
	if _gg_disk_icon_btn:
		vbox.move_child(_task_scheduler_icon_btn, _gg_disk_icon_btn.get_index() + 1)
		vbox.move_child(_quarantine_icon_btn, _task_scheduler_icon_btn.get_index() + 1)

func _create_desktop_shortcut_btn(btn_name: String, label_text: String, tex: Texture2D, tip: String, cb: Callable) -> Button:
	var btn := Button.new()
	btn.name = btn_name
	btn.custom_minimum_size = Vector2(64, 54)
	btn.text = label_text
	btn.icon = tex
	if not tip.is_empty():
		btn.tooltip_text = tip
	btn.focus_mode = Control.FOCUS_NONE
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	btn.theme_type_variation = &"DesktopIconButton"
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if is_instance_valid(_gg_disk_icon_btn):
		for st_name: String in ["normal", "hover", "pressed"]:
			var sb := _gg_disk_icon_btn.get_theme_stylebox(st_name)
			if sb:
				btn.add_theme_stylebox_override(st_name, sb)
		btn.add_theme_color_override("font_color", _gg_disk_icon_btn.get_theme_color("font_color"))
		btn.add_theme_color_override("font_outline_color", _gg_disk_icon_btn.get_theme_color("font_outline_color"))
	else:
		btn.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	btn.add_theme_font_override("font", FONT_THAI)
	btn.add_theme_font_size_override("font_size", 10)
	btn.pressed.connect(cb)
	return btn

func _setup_scene_7a_start_menu(start_leave_btn: Button) -> void:
	var start_menu_popup := desktop_screen.find_child("StartMenuPopup", true, false) as Control
	if not start_menu_popup:
		return
	var target_vbox: VBoxContainer = start_leave_btn.get_parent() as VBoxContainer if start_leave_btn else start_menu_popup.find_child("VBoxContainer", true, false) as VBoxContainer
	if not target_vbox:
		return
	var menu_files := desktop_screen.find_child("MenuFiles", true, false) as Button
	if menu_files:
		menu_files.hide()
	var menu_discord := desktop_screen.find_child("MenuDiscord", true, false) as Button
	if menu_discord:
		menu_discord.hide()

	var insert_idx: int = start_leave_btn.get_index() if (start_leave_btn and start_leave_btn.get_parent() == target_vbox) else target_vbox.get_child_count()
	_menu_task_scheduler_btn = _create_start_menu_item("MenuTaskScheduler", "  Task Scheduler (7A)", ICON_TASK_SCHEDULER, _open_task_scheduler)
	target_vbox.add_child(_menu_task_scheduler_btn)
	target_vbox.move_child(_menu_task_scheduler_btn, insert_idx)

	_menu_quarantine_btn = _create_start_menu_item("MenuQuarantineDat", "  AppData (.dat) (7A)", ICON_QUARANTINE_DAT, _open_quarantine_explorer)
	target_vbox.add_child(_menu_quarantine_btn)
	target_vbox.move_child(_menu_quarantine_btn, insert_idx + 1)

	_menu_safe_mode_btn = _create_start_menu_item("MenuSafeModeReboot", "  รีบูตเข้า Safe Mode", ICON_SAFE_REBOOT, _on_safe_mode_reboot_pressed)
	target_vbox.add_child(_menu_safe_mode_btn)
	target_vbox.move_child(_menu_safe_mode_btn, insert_idx + 2)

func _create_start_menu_item(btn_name: String, label_text: String, tex: Texture2D, cb: Callable) -> Button:
	var btn := Button.new()
	btn.name = btn_name
	btn.text = label_text
	btn.icon = tex
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.expand_icon = true
	btn.custom_minimum_size = Vector2(0, 28)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var menu_gg := desktop_screen.find_child("MenuGGDisk", true, false) as Button if desktop_screen else null
	if menu_gg:
		for st_name: String in ["normal", "hover", "pressed"]:
			var sb := menu_gg.get_theme_stylebox(st_name)
			if sb:
				btn.add_theme_stylebox_override(st_name, sb)
		btn.add_theme_color_override("font_color", menu_gg.get_theme_color("font_color"))
		btn.add_theme_color_override("font_hover_color", menu_gg.get_theme_color("font_hover_color"))
	btn.add_theme_font_override("font", FONT_THAI)
	btn.add_theme_font_size_override("font_size", 11)
	btn.pressed.connect(func() -> void:
		var popup := desktop_screen.find_child("StartMenuPopup", true, false) as Control if desktop_screen else null
		if popup:
			popup.hide()
		cb.call()
	)
	return btn

func _setup_stage_banner_safe_mode_button() -> void:
	if not is_instance_valid(stage_banner) or not is_instance_valid(stage_label):
		return
	stage_banner.offset_left = -390.0
	stage_banner.offset_right = 460.0
	stage_banner.offset_top = 6.0
	stage_banner.offset_bottom = 38.0

	var hb := HBoxContainer.new()
	hb.name = "StageBannerRow"
	hb.add_theme_constant_override("separation", 10)
	var old_parent: Node = stage_label.get_parent()
	if old_parent == stage_banner:
		stage_banner.remove_child(stage_label)
		stage_banner.add_child(hb)
		hb.add_child(stage_label)
	stage_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	stage_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stage_label.clip_text = true

	_safe_mode_reboot_btn = Button.new()
	_safe_mode_reboot_btn.name = "SafeModeRebootButton"
	_safe_mode_reboot_btn.text = "🔄 รีบูตเข้า Safe Mode"
	_safe_mode_reboot_btn.custom_minimum_size = Vector2(168, 24)
	_safe_mode_reboot_btn.focus_mode = Control.FOCUS_NONE
	_safe_mode_reboot_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_safe_mode_reboot_btn.add_theme_font_override("font", FONT_THAI)
	_safe_mode_reboot_btn.add_theme_font_size_override("font_size", 11)
	_style_safe_mode_reboot_btn(false)
	_safe_mode_reboot_btn.pressed.connect(_on_safe_mode_reboot_pressed)
	hb.add_child(_safe_mode_reboot_btn)

func _style_safe_mode_reboot_btn(active: bool) -> void:
	if not is_instance_valid(_safe_mode_reboot_btn):
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.14, 0.44, 0.24, 1.0) if active else Color(0.84, 0.48, 0.10, 1.0)
	sb.corner_radius_top_left = 5
	sb.corner_radius_top_right = 5
	sb.corner_radius_bottom_left = 5
	sb.corner_radius_bottom_right = 5
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	_safe_mode_reboot_btn.add_theme_stylebox_override("normal", sb)
	var hov := sb.duplicate() as StyleBoxFlat
	hov.bg_color = sb.bg_color.lightened(0.08)
	_safe_mode_reboot_btn.add_theme_stylebox_override("hover", hov)
	_safe_mode_reboot_btn.add_theme_stylebox_override("pressed", hov)
	_safe_mode_reboot_btn.add_theme_stylebox_override("disabled", sb)
	_safe_mode_reboot_btn.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	_safe_mode_reboot_btn.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
	_safe_mode_reboot_btn.add_theme_color_override("font_disabled_color", Color(0.85, 0.98, 0.88, 1))

func _setup_task_scheduler_app() -> void:
	var win_parent: Node = desktop_screen.find_child("WindowContainer", true, false) if desktop_screen else null
	if not win_parent:
		win_parent = get_node_or_null("CanvasLayer")
	if not win_parent:
		return
	_task_scheduler_app = TASK_SCHEDULER_SCRIPT.new()
	_task_scheduler_app.name = "TaskSchedulerApp"
	_task_scheduler_app.hide()
	win_parent.add_child(_task_scheduler_app)
	_task_scheduler_app.set_safe_mode(false)
	_task_scheduler_app.task_disabled.connect(_on_task_disabled)
	_task_scheduler_app.task_deleted.connect(_on_task_deleted)
	_task_scheduler_app.wrong_action.connect(_on_task_scheduler_wrong_action)
	_task_scheduler_app.close_requested.connect(func() -> void: _task_scheduler_app.hide())
	_task_scheduler_app.minimize_requested.connect(func() -> void: _task_scheduler_app.hide())

func _build_quarantine_window() -> void:
	var win_parent: Node = desktop_screen.find_child("WindowContainer", true, false) if desktop_screen else null
	if not win_parent:
		win_parent = get_node_or_null("CanvasLayer")
	if not win_parent:
		return

	_quarantine_win = PanelContainer.new()
	_quarantine_win.name = "QuarantineAppDataWindow"
	_quarantine_win.position = Vector2(180, 150)
	_quarantine_win.size = Vector2(510, 290)
	_quarantine_win.mouse_filter = Control.MOUSE_FILTER_STOP
	_quarantine_win.hide()
	var wsb := StyleBoxFlat.new()
	wsb.bg_color = Color(0.97, 0.98, 0.995, 1.0)
	wsb.border_width_left = 1
	wsb.border_width_top = 1
	wsb.border_width_right = 1
	wsb.border_width_bottom = 1
	wsb.border_color = Color(0.68, 0.74, 0.84, 1.0)
	wsb.corner_radius_top_left = 8
	wsb.corner_radius_top_right = 8
	wsb.corner_radius_bottom_left = 8
	wsb.corner_radius_bottom_right = 8
	wsb.shadow_size = 12
	wsb.shadow_color = Color(0, 0, 0, 0.25)
	_quarantine_win.add_theme_stylebox_override("panel", wsb)
	win_parent.add_child(_quarantine_win)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 0)
	_quarantine_win.add_child(vbox)

	var hdr := PanelContainer.new()
	hdr.custom_minimum_size = Vector2(0, 30)
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color(0.16, 0.26, 0.42, 1.0)
	hsb.corner_radius_top_left = 7
	hsb.corner_radius_top_right = 7
	hsb.content_margin_left = 10.0
	hsb.content_margin_right = 6.0
	hsb.content_margin_top = 4.0
	hsb.content_margin_bottom = 4.0
	hdr.add_theme_stylebox_override("panel", hsb)
	vbox.add_child(hdr)

	var gs = get_node_or_null("/root/GlobalSettings")
	if gs and gs.has_method("make_window_draggable"):
		gs.call("make_window_draggable", _quarantine_win, hdr)

	var hrow := HBoxContainer.new()
	hdr.add_child(hrow)
	var htitle := Label.new()
	htitle.text = "File Explorer — C:\\Users\\May\\AppData\\Roaming\\Microsoft"
	htitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	htitle.add_theme_font_override("font", FONT_THAI)
	htitle.add_theme_font_size_override("font_size", 11)
	htitle.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	hrow.add_child(htitle)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.flat = true
	close_btn.custom_minimum_size = Vector2(24, 22)
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close_btn.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	close_btn.pressed.connect(func() -> void: _quarantine_win.hide())
	hrow.add_child(close_btn)

	var body_m := MarginContainer.new()
	body_m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_m.add_theme_constant_override("margin_left", 14)
	body_m.add_theme_constant_override("margin_right", 14)
	body_m.add_theme_constant_override("margin_top", 12)
	body_m.add_theme_constant_override("margin_bottom", 12)
	vbox.add_child(body_m)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	body_m.add_child(body)

	var file_card := PanelContainer.new()
	var fcsb := StyleBoxFlat.new()
	fcsb.bg_color = Color(0.99, 0.94, 0.94, 1.0)
	fcsb.border_width_left = 3
	fcsb.border_width_top = 1
	fcsb.border_width_right = 1
	fcsb.border_width_bottom = 1
	fcsb.border_color = Color(0.84, 0.24, 0.22, 1.0)
	fcsb.corner_radius_top_left = 5
	fcsb.corner_radius_top_right = 5
	fcsb.corner_radius_bottom_left = 5
	fcsb.corner_radius_bottom_right = 5
	fcsb.content_margin_left = 10.0
	fcsb.content_margin_right = 10.0
	fcsb.content_margin_top = 8.0
	fcsb.content_margin_bottom = 8.0
	file_card.add_theme_stylebox_override("panel", fcsb)
	body.add_child(file_card)

	var fc_hb := HBoxContainer.new()
	fc_hb.add_theme_constant_override("separation", 10)
	file_card.add_child(fc_hb)

	var f_ico := TextureRect.new()
	f_ico.texture = ICON_QUARANTINE_DAT
	f_ico.custom_minimum_size = Vector2(28, 28)
	f_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fc_hb.add_child(f_ico)

	var fc_vb := VBoxContainer.new()
	fc_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fc_vb.add_theme_constant_override("separation", 2)
	fc_hb.add_child(fc_vb)

	var fname_lbl := Label.new()
	fname_lbl.text = "Office_Update_Helper.dat  (Payload: FILE_WIPE)"
	fname_lbl.add_theme_font_override("font", FONT_MONO)
	fname_lbl.add_theme_font_size_override("font_size", 12)
	fname_lbl.add_theme_color_override("font_color", Color(0.14, 0.14, 0.18, 1.0))
	fc_vb.add_child(fname_lbl)

	_quarantine_status_lbl = Label.new()
	_quarantine_status_lbl.text = "สถานะ: Active Process — ถูกล็อกโดย Task Scheduler (Normal Mode)"
	_quarantine_status_lbl.add_theme_font_override("font", FONT_THAI)
	_quarantine_status_lbl.add_theme_font_size_override("font_size", 11)
	_quarantine_status_lbl.add_theme_color_override("font_color", Color(0.76, 0.16, 0.14, 1.0))
	fc_vb.add_child(_quarantine_status_lbl)

	_quarantine_hint_lbl = Label.new()
	_quarantine_hint_lbl.text = "พาธจริง: %APPDATA%\\Microsoft\\Office_Update_Helper.dat\nต้องอยู่ใน Safe Mode และปิด/ลบ Scheduled Task 'Office_Update_Helper' ก่อน จึงจะกักกันไฟล์นี้ได้ถาวร"
	_quarantine_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quarantine_hint_lbl.add_theme_font_override("font", FONT_THAI_REG)
	_quarantine_hint_lbl.add_theme_font_size_override("font_size", 11)
	_quarantine_hint_lbl.add_theme_color_override("font_color", Color(0.24, 0.28, 0.34, 1.0))
	body.add_child(_quarantine_hint_lbl)

	_quarantine_feedback_lbl = Label.new()
	_quarantine_feedback_lbl.text = ""
	_quarantine_feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quarantine_feedback_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_quarantine_feedback_lbl.add_theme_font_override("font", FONT_THAI)
	_quarantine_feedback_lbl.add_theme_font_size_override("font_size", 11)
	body.add_child(_quarantine_feedback_lbl)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", 8)
	body.add_child(footer)

	_quarantine_btn = Button.new()
	_quarantine_btn.name = "QuarantineFileButton"
	_quarantine_btn.text = "กักกันไฟล์นี้ (Quarantine)"
	_quarantine_btn.custom_minimum_size = Vector2(180, 30)
	_quarantine_btn.focus_mode = Control.FOCUS_NONE
	_quarantine_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_quarantine_btn.add_theme_font_override("font", FONT_THAI)
	_quarantine_btn.add_theme_font_size_override("font_size", 12)
	var qsb := StyleBoxFlat.new()
	qsb.bg_color = Color(0.76, 0.18, 0.18, 1.0)
	qsb.corner_radius_top_left = 5
	qsb.corner_radius_top_right = 5
	qsb.corner_radius_bottom_left = 5
	qsb.corner_radius_bottom_right = 5
	_quarantine_btn.add_theme_stylebox_override("normal", qsb)
	var qhov := qsb.duplicate() as StyleBoxFlat
	qhov.bg_color = Color(0.62, 0.12, 0.12, 1.0)
	var qdis := qsb.duplicate() as StyleBoxFlat
	qdis.bg_color = Color(0.14, 0.48, 0.26, 1.0)
	_quarantine_btn.add_theme_stylebox_override("hover", qhov)
	_quarantine_btn.add_theme_stylebox_override("pressed", qhov)
	_quarantine_btn.add_theme_stylebox_override("disabled", qdis)
	_quarantine_btn.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	_quarantine_btn.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
	_quarantine_btn.add_theme_color_override("font_disabled_color", Color(0.92, 0.99, 0.94, 1.0))
	_quarantine_btn.pressed.connect(_on_quarantine_file_pressed)
	footer.add_child(_quarantine_btn)

func _setup_circuit_breaker_puzzle() -> void:
	var canvas: Node = get_node_or_null("CanvasLayer")
	if not canvas or not CIRCUIT_BREAKER_SCENE:
		return
	_circuit_breaker_puzzle = CIRCUIT_BREAKER_SCENE.instantiate() as VisualCircuitBreakerPuzzle
	if not _circuit_breaker_puzzle:
		return
	_circuit_breaker_puzzle.name = "VisualCircuitBreakerPuzzle"
	_circuit_breaker_puzzle.scene_id = "Scene_06"
	_circuit_breaker_puzzle.hide()
	canvas.add_child(_circuit_breaker_puzzle)
	_circuit_breaker_puzzle.circuit_completed.connect(_on_circuit_breaker_completed)

func _open_task_scheduler() -> void:
	_hide_start_menu_if_open()
	if _quarantine_win and _quarantine_win.visible:
		_quarantine_win.hide()
	if _gg_disk_window and _gg_disk_window.visible:
		_gg_disk_window.hide()
	if _task_scheduler_app:
		_task_scheduler_app.open_scheduler()

func _open_quarantine_explorer() -> void:
	_hide_start_menu_if_open()
	if _task_scheduler_app and _task_scheduler_app.visible:
		_task_scheduler_app.hide()
	if _gg_disk_window and _gg_disk_window.visible:
		_gg_disk_window.hide()
	if _quarantine_win:
		_refresh_quarantine_ui()
		_quarantine_win.show()
		_quarantine_win.move_to_front()

func _refresh_quarantine_ui() -> void:
	if not is_instance_valid(_quarantine_status_lbl):
		return
	if _file_quarantined:
		_quarantine_status_lbl.text = "✓ กักกันไฟล์ Office_Update_Helper.dat ออกจากระบบถาวรแล้ว"
		_quarantine_status_lbl.add_theme_color_override("font_color", Color(0.08, 0.50, 0.24, 1.0))
		if is_instance_valid(_quarantine_btn):
			_quarantine_btn.disabled = true
			_quarantine_btn.text = "✓ กักกันเรียบร้อยแล้ว"
	elif not _safe_mode_active:
		_quarantine_status_lbl.text = "สถานะ: Active Process — ถูกล็อกโดยระบบใน Normal Mode"
		_quarantine_status_lbl.add_theme_color_override("font_color", Color(0.76, 0.16, 0.14, 1.0))
	elif not _task_deleted:
		_quarantine_status_lbl.text = "สถานะ: Idle (Safe Mode) — แต่ Task 'Office_Update_Helper' ยังไม่ถูกลบ"
		_quarantine_status_lbl.add_theme_color_override("font_color", Color(0.74, 0.44, 0.08, 1.0))
	else:
		_quarantine_status_lbl.text = "สถานะ: Task ถูกลบแล้ว (Safe Mode) — พร้อมกักกันไฟล์ .dat ทันที!"
		_quarantine_status_lbl.add_theme_color_override("font_color", Color(0.12, 0.38, 0.72, 1.0))

func _on_safe_mode_reboot_pressed() -> void:
	if _safe_mode_active:
		return
	_safe_mode_active = true
	_record_sequence_step("reboot_safe_mode")
	if desktop_screen and desktop_screen.has_method("set_safe_mode"):
		desktop_screen.call("set_safe_mode", true)
	if _task_scheduler_app:
		_task_scheduler_app.set_safe_mode(true)
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state:
		inv.playground_state.safe_mode_active = true
	if is_instance_valid(_safe_mode_reboot_btn):
		_safe_mode_reboot_btn.text = "✓ อยู่ใน Safe Mode"
		_safe_mode_reboot_btn.disabled = true
		_style_safe_mode_reboot_btn(true)
	if is_instance_valid(_menu_safe_mode_btn):
		_menu_safe_mode_btn.text = "  ✓ อยู่ใน Safe Mode แล้ว"
		_menu_safe_mode_btn.disabled = true
	_refresh_quarantine_ui()
	if has_node("/root/GlobalSettings"):
		GlobalSettings.play_sfx("notify_info", 0.03, -2.0)
	_show_warning_toast("เข้าสู่ Safe Mode แล้ว — โปรเซส Office_Update_Helper ถูกหยุดชั่วคราว! เปิด Task Scheduler เพื่อ Disable & Delete งาน", true)
	stage_label.text = "7A (Safe Mode): เปิด 'Task Scheduler' -> Disable แล้ว Delete 'Office_Update_Helper'"

func _on_task_scheduler_wrong_action(message: String, reason_code: String) -> void:
	_record_error_pattern(reason_code)
	if has_node("/root/GlobalSettings"):
		GlobalSettings.play_sfx("notify_alert", 0.04, -2.0)
	_show_warning_toast(message)

func _on_task_disabled(_task_name: String) -> void:
	_task_disabled = true
	_record_sequence_step("disable_task")
	if _warning_toast:
		_warning_toast.hide()
	stage_label.text = "7A (Safe Mode): ปิดงานแล้ว! กด 'ลบรายการ (Delete Task)' ใน Task Scheduler ต่อเลย"

func _on_task_deleted(_task_name: String) -> void:
	_task_deleted = true
	_record_sequence_step("delete_task")
	_refresh_quarantine_ui()
	_show_warning_toast("✓ ลบ Scheduled Task 'Office_Update_Helper' สำเร็จ! ต่อไปเปิด AppData (.dat) เพื่อกักกันไฟล์", true)
	stage_label.text = "7A (Safe Mode): ลบ Task สำเร็จ! ต่อไปเปิด 'AppData (.dat)' เพื่อกักกันไฟล์"
	_check_7a_cleanup_complete()

func _on_quarantine_file_pressed() -> void:
	if _file_quarantined:
		return
	if not _safe_mode_active:
		_record_error_pattern("tried_quarantine_normal_mode")
		var msg := "Access Denied — โปรเซส Office_Update_Helper กำลังล็อกไฟล์ .dat ใน Normal Mode! ต้องรีบูตเข้า Safe Mode ก่อน"
		if is_instance_valid(_quarantine_feedback_lbl):
			_quarantine_feedback_lbl.text = "✗ " + msg
			_quarantine_feedback_lbl.add_theme_color_override("font_color", Color(0.76, 0.16, 0.14, 1.0))
		if has_node("/root/GlobalSettings"):
			GlobalSettings.play_sfx("notify_alert", 0.04, -2.0)
		_show_warning_toast(msg)
		return
	if not _task_deleted:
		_record_error_pattern("tried_quarantine_before_task_deleted")
		var warn := "⚠ Task Scheduler 'Office_Update_Helper' ยังไม่ถูกลบ! หากกักกันตอนนี้ ตัวตั้งเวลาจะปลุกไฟล์นี้ซ้ำ ต้อง Disable & Delete Task ก่อน"
		if is_instance_valid(_quarantine_feedback_lbl):
			_quarantine_feedback_lbl.text = warn
			_quarantine_feedback_lbl.add_theme_color_override("font_color", Color(0.78, 0.42, 0.06, 1.0))
		if has_node("/root/GlobalSettings"):
			GlobalSettings.play_sfx("notify_alert", 0.04, -2.0)
		_show_warning_toast(warn)
		return

	_file_quarantined = true
	_record_sequence_step("quarantine_dat_file")
	if is_instance_valid(_quarantine_feedback_lbl):
		_quarantine_feedback_lbl.text = "✓ กักกัน Office_Update_Helper.dat ออกจากโฟลเดอร์ระบบแล้ว!"
		_quarantine_feedback_lbl.add_theme_color_override("font_color", Color(0.08, 0.50, 0.24, 1.0))
	_refresh_quarantine_ui()
	if has_node("/root/GlobalSettings"):
		GlobalSettings.play_sfx("notify_info", 0.04, -2.0)
	_check_7a_cleanup_complete()

func _check_7a_cleanup_complete() -> void:
	if _persistence_cleaned or not (_task_deleted and _file_quarantined):
		return
	_persistence_cleaned = true
	_record_sequence_step("persistence_cleaned")
	var inv = get_node_or_null("/root/InventoryManager")
	if inv:
		if "playground_state" in inv and inv.playground_state:
			inv.playground_state.safe_mode_active = true
			inv.playground_state.persistence_cleaned = true
		if inv.has_method("award_knowledge_note"):
			inv.call("award_knowledge_note", "note_persistence_stop", self)
		if inv.has_method("pin_all_inventory_notes_to_board"):
			inv.call("pin_all_inventory_notes_to_board")

	# Emit T12 via TelemetryManager.track_param so assessment aggregation records T12
	var param := SequenceTelemetryParam.new()
	param.scene_id = "Scene_05"
	param.task_id = "T12"
	param.event_type = "puzzle_submitted"
	param.duration_seconds = maxf(0.5, float(Time.get_ticks_msec() - _t12_start_ms) / 1000.0)
	param.is_correct = true
	param.attempt_count = maxi(1, 1 + _error_patterns.size())
	param.hint_used = _hint_count > 0
	param.sequence_steps = _sequence_steps.duplicate()
	param.sequence_correct = _error_patterns.is_empty()
	param.metrics["error_patterns"] = _error_patterns.duplicate()
	param.sync_metrics()
	TelemetryManager.track_param(param)

	if phone_panel:
		phone_panel.set_task_completed("s7_cleanup", true)
		phone_panel.add_task("s7_backup", "7B: เปิด GG Disk กดปุ่มนาฬิกา (Backup) เลือกเวอร์ชันสะอาด (< 19:02) และกู้คืนตามกฎ 3-2-1", true)
		phone_panel.append_chat_entry("march", "May", "ลบ Task Scheduler กับกักกันไฟล์ .dat ใน Safe Mode สำเร็จแล้วค่ะ! ต่อไปหนูเปิด GG Disk กู้คืนเวอร์ชันสะอาดเลยนะคะ", "22:19", "smile")

	stage_label.text = "7A สำเร็จ! ขั้นตอน 7B: เปิดแอป 'GG Disk' แล้วกดปุ่มนาฬิกาเพื่อกู้คืนไฟล์สะอาด"
	_show_warning_toast("✓ ตัดวงจร Persistence สำเร็จ! ตอนนี้สามารถเปิด GG Disk เพื่อกู้ไฟล์สะอาดตามกฎ 3-2-1 ได้อย่างปลอดภัยแล้ว", true)

func _on_hint_requested() -> void:
	if _word_opened:
		return
	var state_key: String = ""
	var task_ref: String = "T12"
	var hint_msg: String = ""
	if not _safe_mode_active:
		state_key = "need_safe_mode"
		task_ref = "T12"
		hint_msg = "💡 [Safe Mode] ตอนนี้เครื่องยังรันอยู่ใน Normal Mode ทำให้ตัวแฝงล็อกตัวเองอยู่ กดปุ่ม 'รีบูตเข้า Safe Mode' ที่แถบด้านบน (หรือเมนู Start) ก่อนนะ!"
	elif not _task_deleted:
		state_key = "need_task_delete"
		task_ref = "T12"
		hint_msg = "💡 [Task Scheduler] เปิดแอป 'Task Scheduler' เลือกรายการ Office_Update_Helper แล้วกด 'ปิดการทำงาน (Disable)' จากนั้นกด 'ลบรายการ (Delete)' ก่อนค่อยไปจัดการไฟล์ .dat"
	elif not _file_quarantined:
		state_key = "need_quarantine_dat"
		task_ref = "T12"
		hint_msg = "💡 [AppData] ลบ Task เรียบร้อยแล้ว! ต่อไปเปิดไอคอน 'AppData (.dat)' แล้วกด 'กักกันไฟล์นี้ (Quarantine)' เพื่อหยุด Office_Update_Helper.dat ถาวร"
	elif not _backup_completed:
		task_ref = "T13"
		var autosync_off: bool = true
		if backup_puzzle and backup_puzzle.visible:
			state_key = "need_backup_select_v2"
			autosync_off = not bool(backup_puzzle.get("_is_auto_sync_active"))
			if not autosync_off:
				hint_msg = "💡 [Backup 3-2-1] สลับ Auto-Sync ด้านบนให้เป็น OFF ก่อน! จากนั้นเลือกเวอร์ชันสะอาด v2 (18:55 น. ก่อน 19:02), เลือกปลายทาง External Drive (D:\\) และติ๊กยืนยันกฎ 3-2-1"
			else:
				hint_msg = "💡 [Backup 3-2-1] Auto-Sync ปิดไว้ปลอดภัยแล้ว! เลือกเวอร์ชันสะอาด v2 (18:55 น.) ก่อนเวลาติดเชื้อ 19:02 แล้วเลือกปลายทาง External Drive (D:\\) + ติ๊กถูกกฎ 3-2-1"
		elif _gg_disk_window and _gg_disk_window.visible:
			state_key = "need_gg_disk_clock"
			hint_msg = "💡 [GG Disk] เปิดหน้าต่าง GG Disk แล้ว! กดปุ่มรูปนาฬิกา (มุมขวาบนของ GG Disk) เพื่อเข้าหน้าประวัติเวอร์ชัน Backup & Restore ได้เลย"
		else:
			state_key = "need_open_gg_disk"
			var inv = get_node_or_null("/root/InventoryManager")
			if inv and "playground_state" in inv and inv.playground_state:
				var st: Object = inv.playground_state
				var paused_self: bool = st.has_method("has_self_initiated_action") and st.call("has_self_initiated_action", "autosync_paused") == true
				var paused_guided: bool = "guided_containment_actions" in st and st.guided_containment_actions.get("autosync_paused", false) == true
				autosync_off = paused_self or paused_guided
			if not autosync_off:
				hint_msg = "💡 [Backup 3-2-1] 7A เรียบร้อยแล้ว! เปิดไอคอน 'GG Disk' -> กดปุ่มนาฬิกา -> สลับ Auto-Sync เป็น OFF แล้วกู้เวอร์ชันสะอาด v2 (18:55 น.) ลงไดรฟ์แยก"
			else:
				hint_msg = "💡 [Backup 3-2-1] 7A เรียบร้อยและ Auto-Sync ถูกปิดไว้แล้ว! เปิดไอคอน 'GG Disk' -> กดปุ่มนาฬิกา (มุมขวาบน) เพื่อกู้เวอร์ชันสะอาด v2 (18:55 น.) ลงไดรฟ์แยกตามกฎ 3-2-1"
	else:
		state_key = "need_open_ms_word"
		task_ref = "T14"
		hint_msg = "💡 [Post-test] กู้คืนไฟล์สะอาดเรียบร้อยแล้ว! กดเปิดไอคอน 'MS Word' บนหน้าจอ Desktop เพื่อทำ Visual Circuit Breaker สรุปลำดับเหตุและผลได้เลย"

	_hint_count += 1
	TelemetryManager.track_event(
		"Scene_05" if task_ref == "T12" else "Scene_06",
		task_ref,
		"hint_requested",
		float(Time.get_ticks_msec() - _t12_start_ms) / 1000.0,
		true,
		_hint_count,
		true,
		{
			"state": state_key,
			"safe_mode": _safe_mode_active,
			"task_deleted": _task_deleted,
			"file_quarantined": _file_quarantined,
			"backup_completed": _backup_completed
		}
	)
	if phone_panel:
		phone_panel.append_chat_entry("march", "March", hint_msg, "22:18", "serious")
		phone_panel.open_phone("chat")
		phone_panel.z_as_relative = false
		phone_panel.z_index = 260
		phone_panel.move_to_front()
		_refresh_phone_taskbar_style()

func _record_sequence_step(step_name: String) -> void:
	if not _sequence_steps.has(step_name):
		_sequence_steps.append(step_name)

func _record_error_pattern(reason_code: String) -> void:
	if reason_code.is_empty():
		return
	if not _error_patterns.has(reason_code):
		_error_patterns.append(reason_code)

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
