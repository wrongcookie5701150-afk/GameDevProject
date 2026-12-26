extends Control

const SCENE_06_INVESTIGATION_PATH: String = "res://scenes/scene_06_taodam_investigation/Scene_06_TaoDam_Investigation.tscn"
const SCENE_04_BEDROOM_PATH: String = "res://scenes/scene_04_investigation_intro/Scene_04_Investigation_Intro.tscn"
const PHONE_PANEL_SCENE: PackedScene = preload("res://ui/os_simulation/phone_panel.tscn")
const TERMINAL_SCENE: PackedScene = preload("res://ui/os_simulation/Application/terminal.tscn")
const SettingsAppClass = preload("res://ui/os_simulation/Application/taodam_settings_app.gd")

@onready var notebook_screen: Control = $CanvasLayer/NotebookScreen
@onready var checklist: BasePuzzleUI = $CanvasLayer/NotebookScreen/Checklist_UI
@onready var app_login_window: Control = $CanvasLayer/NotebookScreen/AppLoginWindow
@onready var file_explorer_window: Control = $CanvasLayer/NotebookScreen/FileExplorerWindow
@onready var guide_banner: Control = get_node_or_null("CanvasLayer/NotebookScreen/GuideBanner") as Control
@onready var completion_panel: Control = $CanvasLayer/CompletionPanel
@onready var continue_button: Button = $CanvasLayer/CompletionPanel/VBox/ContinueButton

var _wifi_disconnected: bool = false
var _personal_accounts_unlinked: bool = false
var _no_important_files: bool = false

var settings_app: Control = null
var inspector_app: Control = null
var decoder_app: Control = null
var terminal_app: Control = null
var phone_panel: PhonePanelController = null
var _phone_taskbar_btn: Button = null

var _wifi_tray_btn: Button = null
var _wifi_popup: Control = null
var _wifi_status_lbl: Label = null
var _ssid_lbl: Label = null
var _wifi_toggle_btn: Button = null
var _wifi_sync_lbl: Label = null

func _ready() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and inv.has_method("hide_inventory"):
		inv.hide_inventory()

	# Hide legacy windows, guide banner, and Checklist_UI (replaced by Gradient Task/Chat Pane)
	if app_login_window:
		app_login_window.hide()
	if file_explorer_window:
		file_explorer_window.hide()
	if completion_panel:
		completion_panel.hide()
	if is_instance_valid(guide_banner):
		guide_banner.hide()

	# Keep Checklist_UI hidden visually, used silently for T05 telemetry tracking only
	if checklist:
		checklist.visible = false
		checklist.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if checklist.has_method("start_puzzle"):
			checklist.start_puzzle()
		if not checklist.puzzle_resolved.is_connected(_on_checklist_completed):
			checklist.puzzle_resolved.connect(_on_checklist_completed)

	if continue_button and not continue_button.pressed.is_connected(_on_continue_to_investigation):
		continue_button.pressed.connect(_on_continue_to_investigation)

	_setup_unified_taodam_desktop()
	_setup_settings_app()
	_setup_task_chat_pane()
	_setup_layer_hierarchy()
	_setup_exit_anytime_button()
	_restore_taodam_state()

	if has_node("/root/GlobalSettings"):
		GlobalSettings.preload_scene_async(SCENE_06_INVESTIGATION_PATH)
		GlobalSettings.preload_scene_async(SCENE_04_BEDROOM_PATH)
		if GlobalSettings.has_method("play_bgm"):
			GlobalSettings.play_bgm("investigation", -0.5, 0.85)

func _unhandled_input(event: InputEvent) -> void:
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused is LineEdit or focused is TextEdit:
		return
	if event.is_action_pressed("Exit") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Q):
		if phone_panel and phone_panel.visible:
			phone_panel.close_phone()
			_refresh_phone_taskbar_style()
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("Chat") or (event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_P or event.keycode == KEY_C)):
		_toggle_phone("chat")
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("Task") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_T):
		_toggle_phone("task")
		get_viewport().set_input_as_handled()
		return

func _get_taskbar_tabs() -> HBoxContainer:
	if not notebook_screen:
		return null
	return notebook_screen.find_child("TaskbarTabsContainer", true, false) as HBoxContainer

func _setup_unified_taodam_desktop() -> void:
	if not notebook_screen:
		return

	var old_task: Control = notebook_screen.get_node_or_null("TaskObjective") as Control
	if old_task:
		old_task.queue_free()

	var window_container: Control = notebook_screen.get_node_or_null("WindowContainer") as Control
	if window_container:
		window_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
		window_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		window_container.offset_bottom = -30.0

	# Hide May's personal apps (same as Scene 6)
	for node_name: String in ["Discord", "GGdisk", "MSword", "MenuDiscord", "MenuGGDisk", "MenuWord", "Folder"]:
		var btn: Control = notebook_screen.find_child(node_name, true, false) as Control
		if btn:
			btn.hide()

	# Scene 5 vs Scene 6 difference: EV-01 is NOT mounted yet until Isolation is complete!
	var evfile_icon: Button = notebook_screen.find_child("EvfileIcon", true, false) as Button
	if evfile_icon:
		evfile_icon.hide()

	# Keep Inspector & Decoder visible and usable on Scene 5 (unified desktop!)
	inspector_app = notebook_screen.find_child("InspectorApp", true, false) as Control
	decoder_app = notebook_screen.find_child("DecoderApp", true, false) as Control
	var ev_folder_app: Control = notebook_screen.find_child("EvFolder", true, false) as Control
	if ev_folder_app:
		ev_folder_app.hide()

	if inspector_app:
		_position_app_window(inspector_app, Vector2(530, 380), Vector2(460, 290), Vector2(84, 18))
		if inspector_app.has_method("set_evidence_mounted"):
			inspector_app.call("set_evidence_mounted", false)
		_wire_app_lifecycle(inspector_app)
		inspector_app.hide()
	if decoder_app:
		_position_app_window(decoder_app, Vector2(526, 360), Vector2(450, 280), Vector2(88, 32))
		_wire_app_lifecycle(decoder_app)
		decoder_app.hide()

	# Instantiate Terminal (CMD) inside WindowContainer so ALL desktop apps share the exact same parent for Z-order + input hit-testing!
	var app_host: Node = window_container if window_container else get_node_or_null("CanvasLayer")
	if app_host and TERMINAL_SCENE:
		terminal_app = TERMINAL_SCENE.instantiate() as Control
		if terminal_app:
			terminal_app.name = "Terminal"
			app_host.add_child(terminal_app)
			_position_app_window(terminal_app, Vector2(520, 308), Vector2(430, 230), Vector2(92, 50))
			_wire_app_lifecycle(terminal_app)
			terminal_app.hide()

	var inspector_icon: Button = notebook_screen.find_child("InspectorIcon", true, false) as Button
	if inspector_icon:
		inspector_icon.show()
		if not inspector_icon.pressed.is_connected(_on_inspector_pressed):
			inspector_icon.pressed.connect(_on_inspector_pressed)

	var decoder_icon: Button = notebook_screen.find_child("DecoderIcon", true, false) as Button
	if decoder_icon:
		decoder_icon.show()
		if not decoder_icon.pressed.is_connected(_on_decoder_pressed):
			decoder_icon.pressed.connect(_on_decoder_pressed)

	# Add CMD & Settings desktop icons (matching Scene 6 — no Phone/Chat app on offline notebook!)
	var icon_vbox := notebook_screen.get_node_or_null("MarginContainer/VBoxContainer")
	if icon_vbox:
		if not icon_vbox.has_node("CmdDesktopIcon"):
			var cmd_icon := _create_desktop_icon("CmdDesktopIcon", "CMD", preload("res://assets/Icon32x32/script_text.png"))
			cmd_icon.pressed.connect(_on_cmd_pressed)
			icon_vbox.add_child(cmd_icon)
		if not icon_vbox.has_node("SettingsDesktopIcon"):
			var set_icon := _create_desktop_icon("SettingsDesktopIcon", "ตั้งค่าระบบ", preload("res://assets/Icon32x32/settings_gear.png"))
			set_icon.pressed.connect(_on_settings_pressed)
			icon_vbox.add_child(set_icon)

	# Wire Start Menu & Wi-Fi Popup (now closes cleanly!)
	_wifi_tray_btn = notebook_screen.find_child("WifiTrayButton", true, false) as Button
	_wifi_popup = notebook_screen.find_child("WifiPopup", true, false) as Control
	var wifi_close_btn: Button = notebook_screen.find_child("WifiCloseBtn", true, false) as Button
	_wifi_toggle_btn = notebook_screen.find_child("WifiToggleBtn", true, false) as Button
	_wifi_status_lbl = notebook_screen.find_child("WifiStatusLabel", true, false) as Label
	_ssid_lbl = notebook_screen.find_child("SSIDLabel", true, false) as Label
	_wifi_sync_lbl = notebook_screen.find_child("WifiCloudSyncLabel", true, false) as Label

	var start_btn: Button = notebook_screen.find_child("StartButton", true, false) as Button
	var start_popup: Control = notebook_screen.find_child("StartMenuPopup", true, false) as Control
	var start_leave_btn: Button = notebook_screen.find_child("StartMenuLeaveBtn", true, false) as Button

	if start_btn and start_popup:
		start_btn.pressed.connect(func() -> void:
			start_popup.visible = !start_popup.visible
			if _wifi_popup:
				_wifi_popup.hide()
		)
	if start_leave_btn:
		start_leave_btn.text = "ลุกจากเครื่องเต่าดำ (กลับห้องนอน)"
		start_leave_btn.pressed.connect(func() -> void:
			if start_popup:
				start_popup.hide()
			_leave_taodam_to_bedroom()
		)

	if start_popup:
		var start_vbox: VBoxContainer = start_popup.find_child("VBox", true, false) as VBoxContainer
		if start_vbox and not start_vbox.has_node("MenuSettings"):
			var menu_settings := Button.new()
			menu_settings.name = "MenuSettings"
			menu_settings.theme_type_variation = &"StartMenuButton"
			menu_settings.text = "ตั้งค่าระบบ (Settings)"
			menu_settings.icon = preload("res://assets/Icon32x32/settings_gear.png")
			menu_settings.expand_icon = true
			menu_settings.custom_minimum_size = Vector2(0, 26)
			menu_settings.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			menu_settings.alignment = HORIZONTAL_ALIGNMENT_LEFT
			start_vbox.add_child(menu_settings)
			start_vbox.move_child(menu_settings, 2)
			menu_settings.pressed.connect(func() -> void:
				start_popup.hide()
				_on_settings_pressed()
			)

	if _wifi_tray_btn and _wifi_popup:
		_wifi_tray_btn.pressed.connect(func() -> void:
			_wifi_popup.visible = !_wifi_popup.visible
			if start_popup:
				start_popup.hide()
		)
	if _wifi_toggle_btn:
		_wifi_toggle_btn.pressed.connect(func() -> void:
			_set_wifi_connected(_wifi_disconnected) # toggle
		)
	if wifi_close_btn and _wifi_popup:
		wifi_close_btn.pressed.connect(func() -> void:
			_wifi_popup.hide()
		)

	var menu_files: Button = notebook_screen.find_child("MenuFiles", true, false) as Button
	if menu_files:
		menu_files.pressed.connect(func() -> void:
			if start_popup:
				start_popup.hide()
			_open_settings_tab("storage")
		)

	_apply_wifi_ui()

func _create_desktop_icon(node_name: String, label_txt: String, icon_tex: Texture2D) -> Button:
	var btn := Button.new()
	btn.name = node_name
	btn.theme_type_variation = &"DesktopIconButton"
	btn.text = label_txt
	btn.icon = icon_tex
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	btn.expand_icon = true
	btn.custom_minimum_size = Vector2(64, 54)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return btn

func _setup_settings_app() -> void:
	var win_container: Node = notebook_screen.get_node_or_null("WindowContainer") if notebook_screen else null
	var app_host: Node = win_container if win_container else get_node_or_null("CanvasLayer")
	if not app_host:
		return
	settings_app = SettingsAppClass.new() as Control
	app_host.add_child(settings_app)
	settings_app.hide()
	_wire_app_lifecycle(settings_app)
	settings_app.connect("wifi_toggled", func(is_conn: bool) -> void:
		_set_wifi_connected(is_conn)
	)
	settings_app.connect("accounts_verified", func() -> void:
		_personal_accounts_unlinked = true
		if checklist and checklist.has_method("update_condition"):
			checklist.update_condition("personal_accounts_unlinked", true)
		if phone_panel:
			phone_panel.set_task_completed("personal_accounts_unlinked", true)
		_save_taodam_state()
		_check_isolation_complete()
	)
	settings_app.connect("storage_verified", func() -> void:
		_no_important_files = true
		if checklist and checklist.has_method("update_condition"):
			checklist.update_condition("no_important_files", true)
		if phone_panel:
			phone_panel.set_task_completed("no_important_files", true)
		_save_taodam_state()
		_check_isolation_complete()
	)

func _setup_task_chat_pane() -> void:
	var canvas: Node = get_node_or_null("CanvasLayer")
	if not canvas or not PHONE_PANEL_SCENE:
		return
	phone_panel = PHONE_PANEL_SCENE.instantiate() as PhonePanelController
	if not phone_panel:
		return
	phone_panel.name = "PhonePanel"
	phone_panel._show_contact_switcher = false
	phone_panel.current_contact = "march"
	canvas.add_child(phone_panel)
	phone_panel.set_bottom_inset(30.0)
	var inv_s5 = get_node_or_null("/root/InventoryManager")
	var s5_intro_sent: bool = false
	if inv_s5 and "playground_state" in inv_s5 and inv_s5.playground_state:
		s5_intro_sent = inv_s5.playground_state.get_story_flag("scene05_intro_sent", false)
		inv_s5.playground_state.set_story_flag("scene05_intro_sent", true)
	if not s5_intro_sent:
		phone_panel.append_chat_entry("march", "March", "เปิดเครื่องเต่าดำแล้วนะน้อง! ก่อนเสียบแฟลชไดรฟ์ EV-01 ต้องเตรียมเครื่องแยกส่วน (Isolation) ให้ครบก่อน", "21:42", "normal")
		phone_panel.append_chat_entry("march", "March", "ลองเปิดแอป 'ตั้งค่าระบบ' เพื่อตัด Wi-Fi เช็คบัญชี และตรวจพื้นที่ไดรฟ์ C: ให้ครบทั้ง 3 ข้อนะ (กด [T] ดูรายการภารกิจได้)", "21:42", "smile")
	phone_panel.set_tasks([
		{"id": "wifi_disabled", "text": "ตัดการเชื่อมต่อ Wi-Fi (ผ่าน Settings > Network หรือปุ่มมุมขวาล่าง)", "completed": false},
		{"id": "personal_accounts_unlinked", "text": "ตรวจ Settings > Accounts ยืนยันไม่ผูกบัญชีส่วนตัว", "completed": false},
		{"id": "no_important_files", "text": "ตรวจ Settings > Storage (C:) ยืนยันไม่พบไฟล์สำคัญตกค้าง", "completed": false}
	])
	phone_panel.open_phone("task")
	# Phone panel is May's separate mobile phone overlay opened via [C] / [T] (not an app on the offline notebook taskbar)

func _toggle_phone(target_mode: String = "") -> void:
	if not phone_panel:
		return
	if target_mode.is_empty():
		if phone_panel.visible:
			phone_panel.close_phone()
		else:
			phone_panel.open_phone("task")
	else:
		phone_panel.toggle_phone(target_mode)
	if phone_panel.visible:
		phone_panel.z_as_relative = false
		phone_panel.z_index = 310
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

func _set_wifi_connected(is_conn: bool) -> void:
	_wifi_disconnected = not is_conn
	_apply_wifi_ui()
	if settings_app and settings_app.has_method("sync_wifi_state"):
		settings_app.call("sync_wifi_state", is_conn)
	if checklist and checklist.has_method("update_condition"):
		checklist.update_condition("wifi_disabled", _wifi_disconnected)
		checklist.update_condition("lan_unplugged", _wifi_disconnected)
	if phone_panel:
		phone_panel.set_task_completed("wifi_disabled", _wifi_disconnected)
	_save_taodam_state()
	_check_isolation_complete()

func _apply_wifi_ui() -> void:
	if _wifi_tray_btn:
		_wifi_tray_btn.icon = preload("res://assets/Icon32x32/world_disable.png") if _wifi_disconnected else preload("res://assets/Icon32x32/world_enable.png")
		_wifi_tray_btn.text = "No Net" if _wifi_disconnected else "Wi-Fi"
	if _wifi_status_lbl:
		_wifi_status_lbl.text = "สถานะ: ตัดการเชื่อมต่อแล้ว (Disconnected)" if _wifi_disconnected else "สถานะ: เชื่อมต่ออยู่ (Connected)"
		_wifi_status_lbl.add_theme_color_override("font_color", Color(0.38, 0.92, 0.56, 1.0) if _wifi_disconnected else Color(0.95, 0.35, 0.35, 1.0))
	if _ssid_lbl:
		_ssid_lbl.text = "เครือข่าย: ไม่ได้เชื่อมต่อ (Disconnected)" if _wifi_disconnected else "เครือข่าย: Lab-WiFi-5G"
	if _wifi_toggle_btn:
		_wifi_toggle_btn.text = "เปิด Wi-Fi อีกครั้ง" if _wifi_disconnected else "ปิด Wi-Fi (ตัดเน็ต)"
	if _wifi_sync_lbl:
		_wifi_sync_lbl.text = "CloudSync: ปิดการทำงาน (Offline)" if _wifi_disconnected else "CloudSync: กำลังทำงาน (Active)"

func _check_isolation_complete() -> void:
	if _wifi_disconnected and _personal_accounts_unlinked and _no_important_files:
		if checklist and checklist.has_method("submit_puzzle") and not checklist.is_resolved:
			var cur_vals: Variant = checklist._checklist_values() if checklist.has_method("_checklist_values") else null
			checklist.submit_puzzle(cur_vals)
		_on_checklist_completed()

func _open_window(app_node: Control, title: String, icon_tex: Texture2D, force_open: bool = false) -> bool:
	if not app_node:
		return false
	var tabs := _get_taskbar_tabs()
	if has_node("/root/GlobalSettings"):
		if force_open:
			app_node.show()
			GlobalSettings.register_taskbar_tab(tabs, app_node, title, icon_tex)
			GlobalSettings.os_focus_window(app_node)
			return true
		return GlobalSettings.os_toggle_window(app_node, tabs, title, icon_tex)
	app_node.show()
	return true

func _on_settings_pressed() -> void:
	_open_window(settings_app, "ตั้งค่าระบบ", preload("res://assets/Icon32x32/settings_gear.png"))

func _open_settings_tab(tab_id: String) -> void:
	_open_window(settings_app, "ตั้งค่าระบบ", preload("res://assets/Icon32x32/settings_gear.png"), true)
	if settings_app and settings_app.has_method("open_tab"):
		settings_app.call("open_tab", tab_id)

func _on_inspector_pressed() -> void:
	_open_window(inspector_app, "Inspector", preload("res://assets/Icon32x32/eye.png"))

func _on_decoder_pressed() -> void:
	_open_window(decoder_app, "Decoder", preload("res://assets/Icon32x32/tools.png"))

func _on_cmd_pressed() -> void:
	var opened := _open_window(terminal_app, "CMD", preload("res://assets/Icon32x32/script_text.png"))
	if opened and terminal_app and terminal_app.has_method("open_terminal"):
		terminal_app.call("open_terminal")

func _position_app_window(app_node: Control, target_size: Vector2, min_size: Vector2, target_pos: Vector2) -> void:
	if not app_node:
		return
	app_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	app_node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := app_node.get_node_or_null("ColorRect") as Control
	if not box:
		box = app_node.get_node_or_null("WindowPanel") as Control
	if box:
		box.mouse_filter = Control.MOUSE_FILTER_STOP
		box.grow_horizontal = Control.GROW_DIRECTION_END
		box.grow_vertical = Control.GROW_DIRECTION_END
		box.anchor_left = 0.0
		box.anchor_top = 0.0
		box.anchor_right = 0.0
		box.anchor_bottom = 0.0
		box.offset_left = target_pos.x
		box.offset_top = target_pos.y
		box.offset_right = target_pos.x + target_size.x
		box.offset_bottom = target_pos.y + target_size.y
		box.custom_minimum_size = min_size

func _wire_app_lifecycle(app_node: Control) -> void:
	if not app_node:
		return
	var tabs := _get_taskbar_tabs()
	if app_node.has_signal("minimized"):
		app_node.connect("minimized", func() -> void:
			if has_node("/root/GlobalSettings"):
				GlobalSettings.os_hide_window(app_node)
		)
	if app_node.has_signal("closed"):
		app_node.connect("closed", func() -> void:
			if tabs and has_node("/root/GlobalSettings"):
				GlobalSettings.remove_taskbar_tab(tabs, app_node)
		)

func _on_checklist_completed() -> void:
	if settings_app:
		settings_app.hide()
	# Paced Note #2 (Isolation & Air-Gap) awarded right here — 1 note at a time!
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and inv.has_method("award_knowledge_note"):
		if not inv.has_knowledge_note("note_isolation_logs"):
			inv.award_knowledge_note("note_isolation_logs", self)
	if completion_panel:
		completion_panel.show()
		completion_panel.move_to_front()

func _on_continue_to_investigation() -> void:
	_save_taodam_state(true)
	var result: Error = GlobalSettings.change_scene_preloaded(get_tree(), SCENE_06_INVESTIGATION_PATH) if has_node("/root/GlobalSettings") else get_tree().change_scene_to_file(SCENE_06_INVESTIGATION_PATH)
	if result != OK:
		push_error("Unable to load Scene 6 Investigation: %s (error %d)" % [SCENE_06_INVESTIGATION_PATH, result])

func _setup_layer_hierarchy() -> void:
	if notebook_screen:
		var taskbar := notebook_screen.find_child("Taskbar", true, false) as Control
		if taskbar:
			taskbar.z_as_relative = false
			taskbar.z_index = 300
		var start_popup := notebook_screen.find_child("StartMenuPopup", true, false) as Control
		if start_popup:
			start_popup.z_as_relative = false
			start_popup.z_index = 320
		if _wifi_popup:
			_wifi_popup.z_as_relative = false
			_wifi_popup.z_index = 320
	if phone_panel:
		phone_panel.z_as_relative = false
		phone_panel.z_index = 310
	if completion_panel:
		completion_panel.z_as_relative = false
		completion_panel.z_index = 350

func _setup_exit_anytime_button() -> void:
	if not notebook_screen:
		return
	var taskbar_hbox: HBoxContainer = notebook_screen.find_child("TaskbarHBox", true, false) as HBoxContainer
	if not taskbar_hbox:
		var tabs := _get_taskbar_tabs()
		if tabs and tabs.get_parent() is HBoxContainer:
			taskbar_hbox = tabs.get_parent() as HBoxContainer
	if not taskbar_hbox or taskbar_hbox.has_node("ExitTaoDamBtn"):
		return
	var exit_btn := Button.new()
	exit_btn.name = "ExitTaoDamBtn"
	exit_btn.text = "Exit"
	exit_btn.tooltip_text = "ออกจากหน้าจอเต่าดำกลับห้องนอนได้ทุกเมื่อ (บันทึกความคืบหน้าอัตโนมัติ)"
	exit_btn.custom_minimum_size = Vector2(58, 24)
	exit_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var thai_font: FontFile = load("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")
	if thai_font:
		exit_btn.add_theme_font_override("font", thai_font)
	exit_btn.add_theme_font_size_override("font_size", 11)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.62, 0.14, 0.16, 0.96)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(0.78, 0.18, 0.20, 1.0)
	var sb_p := sb.duplicate() as StyleBoxFlat
	sb_p.bg_color = Color(0.48, 0.10, 0.12, 1.0)
	exit_btn.add_theme_stylebox_override("normal", sb)
	exit_btn.add_theme_stylebox_override("hover", sb_h)
	exit_btn.add_theme_stylebox_override("pressed", sb_p)
	exit_btn.add_theme_stylebox_override("focus", sb_h)
	exit_btn.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	exit_btn.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
	exit_btn.add_theme_color_override("font_pressed_color", Color(1, 1, 1, 1))
	exit_btn.add_theme_color_override("font_focus_color", Color(1, 1, 1, 1))
	exit_btn.pressed.connect(_leave_taodam_to_bedroom)
	taskbar_hbox.add_child(exit_btn)
	var wifi_btn := taskbar_hbox.find_child("WifiTrayButton", true, false)
	if wifi_btn and wifi_btn.get_parent() == taskbar_hbox:
		taskbar_hbox.move_child(exit_btn, wifi_btn.get_index())

func _save_taodam_state(isolation_done: bool = false) -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if not inv or not ("playground_state" in inv) or not inv.playground_state:
		return
	inv.playground_state.save_taodam_scene05({
		"wifi_disconnected": _wifi_disconnected,
		"personal_accounts_unlinked": _personal_accounts_unlinked,
		"no_important_files": _no_important_files,
		"isolation_completed": isolation_done
	})

func _restore_taodam_state() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if not inv or not ("playground_state" in inv) or not inv.playground_state:
		return
	var s5: Dictionary = inv.playground_state.get_taodam_scene05()
	if bool(s5.get("wifi_disconnected", false)):
		_wifi_disconnected = true
		_apply_wifi_ui()
		if settings_app:
			settings_app.call("sync_wifi_state", false)
		if checklist and checklist.has_method("update_condition"):
			checklist.update_condition("wifi_disabled", true)
			checklist.update_condition("lan_unplugged", true)
		if phone_panel:
			phone_panel.set_task_completed("wifi_disabled", true)
	if bool(s5.get("personal_accounts_unlinked", false)):
		_personal_accounts_unlinked = true
		if settings_app:
			settings_app.call("sync_accounts_verified", true)
		if checklist and checklist.has_method("update_condition"):
			checklist.update_condition("personal_accounts_unlinked", true)
		if phone_panel:
			phone_panel.set_task_completed("personal_accounts_unlinked", true)
	if bool(s5.get("no_important_files", false)):
		_no_important_files = true
		if settings_app:
			settings_app.call("sync_storage_verified", true)
		if checklist and checklist.has_method("update_condition"):
			checklist.update_condition("no_important_files", true)
		if phone_panel:
			phone_panel.set_task_completed("no_important_files", true)

func _leave_taodam_to_bedroom() -> void:
	_save_taodam_state(false)
	var result: Error = GlobalSettings.change_scene_preloaded(get_tree(), SCENE_04_BEDROOM_PATH) if has_node("/root/GlobalSettings") else get_tree().change_scene_to_file(SCENE_04_BEDROOM_PATH)
	if result != OK:
		push_error("Unable to return to Scene 4 bedroom: %s (error %d)" % [SCENE_04_BEDROOM_PATH, result])
