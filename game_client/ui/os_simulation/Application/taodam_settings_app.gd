class_name TaoDamSettingsApp
extends Control

## Windows 11 Dark Theme System Settings window shared between Scene 5 & Scene 6.
## 3 Sidebar tabs: Network & Internet (real Wi-Fi toggle), Accounts, Storage (C:).

signal minimized
signal closed
signal wifi_toggled(is_connected: bool)
signal accounts_verified
signal storage_verified

const FONT_THAI: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")
const FONT_THAI_REG: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Regular.ttf")
const FONT_MONO: FontFile = preload("res://assets/fonts/Share_Tech_Mono/ShareTechMono-Regular.ttf")

var window_panel: Panel = null
var _tab_buttons: Dictionary = {}
var _tab_pages: Dictionary = {}
var _current_tab: String = "network"

# State
var _wifi_connected: bool = true
var _accounts_checked: bool = false
var _storage_checked: bool = false
var _locked_mode: bool = false

# Dynamic UI refs
var _device_hdr_lbl: Label = null
var _wifi_state_lbl: Label = null
var _wifi_sub_lbl: Label = null
var _wifi_toggle_btn: Button = null
var _cloud_sync_lbl: Label = null
var _acc_status_lbl: Label = null
var _acc_verify_btn: Button = null
var _stor_status_lbl: Label = null
var _stor_verify_btn: Button = null

func _ready() -> void:
	name = "TaoDamSettingsApp"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_refresh_all_views()

func _build_ui() -> void:
	window_panel = Panel.new()
	window_panel.name = "WindowPanel"
	window_panel.custom_minimum_size = Vector2(520, 344)
	window_panel.position = Vector2(88, 28)
	window_panel.size = Vector2(520, 344)
	window_panel.grow_horizontal = Control.GROW_DIRECTION_END
	window_panel.grow_vertical = Control.GROW_DIRECTION_END
	window_panel.mouse_filter = Control.MOUSE_FILTER_STOP

	var win_sb := StyleBoxFlat.new()
	win_sb.bg_color = Color(0.11, 0.125, 0.155, 0.98)
	win_sb.border_width_left = 1
	win_sb.border_width_top = 1
	win_sb.border_width_right = 1
	win_sb.border_width_bottom = 1
	win_sb.border_color = Color(0.24, 0.28, 0.36, 0.95)
	win_sb.shadow_size = 10
	win_sb.shadow_color = Color(0, 0, 0, 0.45)
	window_panel.add_theme_stylebox_override("panel", win_sb)
	add_child(window_panel)

	var root_vbox := VBoxContainer.new()
	root_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_vbox.add_theme_constant_override("separation", 0)
	window_panel.add_child(root_vbox)

	# Title Bar
	var title_bg := PanelContainer.new()
	title_bg.name = "TitleBar"
	var tb_sb := StyleBoxFlat.new()
	tb_sb.bg_color = Color(0.08, 0.095, 0.12, 1.0)
	tb_sb.border_width_bottom = 1
	tb_sb.border_color = Color(0.20, 0.24, 0.30, 1.0)
	tb_sb.content_margin_left = 10.0
	tb_sb.content_margin_right = 6.0
	tb_sb.content_margin_top = 4.0
	tb_sb.content_margin_bottom = 4.0
	title_bg.add_theme_stylebox_override("panel", tb_sb)
	root_vbox.add_child(title_bg)

	var tb_hbox := HBoxContainer.new()
	tb_hbox.add_theme_constant_override("separation", 6)
	title_bg.add_child(tb_hbox)

	var title_lbl := Label.new()
	title_lbl.text = "Settings - TaoDam Lab System"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_override("font", FONT_THAI)
	title_lbl.add_theme_font_size_override("font_size", 12)
	title_lbl.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0, 1.0))
	tb_hbox.add_child(title_lbl)

	var min_btn := _make_win_ctrl_btn("-", false)
	min_btn.pressed.connect(func() -> void:
		hide()
		minimized.emit()
	)
	tb_hbox.add_child(min_btn)

	var close_btn := _make_win_ctrl_btn("X", true)
	close_btn.pressed.connect(func() -> void:
		hide()
		closed.emit()
	)
	tb_hbox.add_child(close_btn)

	# Body: Sidebar (left) + Content (right)
	var body_hbox := HBoxContainer.new()
	body_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hbox.add_theme_constant_override("separation", 0)
	root_vbox.add_child(body_hbox)

	var sidebar_panel := PanelContainer.new()
	sidebar_panel.custom_minimum_size = Vector2(154, 0)
	var sb_side := StyleBoxFlat.new()
	sb_side.bg_color = Color(0.09, 0.105, 0.135, 1.0)
	sb_side.border_width_right = 1
	sb_side.border_color = Color(0.19, 0.23, 0.30, 1.0)
	sb_side.content_margin_left = 8.0
	sb_side.content_margin_right = 8.0
	sb_side.content_margin_top = 10.0
	sb_side.content_margin_bottom = 10.0
	sidebar_panel.add_theme_stylebox_override("panel", sb_side)
	body_hbox.add_child(sidebar_panel)

	var side_vbox := VBoxContainer.new()
	side_vbox.add_theme_constant_override("separation", 6)
	sidebar_panel.add_child(side_vbox)

	_device_hdr_lbl = Label.new()
	_device_hdr_lbl.text = "TaoDam-Lab PC\nOffline Forensic Kit"
	_device_hdr_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_device_hdr_lbl.add_theme_font_override("font", FONT_THAI_REG)
	_device_hdr_lbl.add_theme_font_size_override("font_size", 10)
	_device_hdr_lbl.add_theme_color_override("font_color", Color(0.65, 0.72, 0.84, 0.9))
	side_vbox.add_child(_device_hdr_lbl)

	var sep := HSeparator.new()
	side_vbox.add_child(sep)

	var tabs_spec: Array[Dictionary] = [
		{"id": "network", "label": "Network & Internet"},
		{"id": "accounts", "label": "Accounts"},
		{"id": "storage", "label": "Storage (C:)"}
	]
	for spec: Dictionary in tabs_spec:
		var tbtn := Button.new()
		tbtn.text = str(spec["label"])
		tbtn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		tbtn.custom_minimum_size = Vector2(0, 32)
		tbtn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tbtn.focus_mode = Control.FOCUS_NONE
		tbtn.add_theme_font_override("font", FONT_THAI)
		tbtn.add_theme_font_size_override("font_size", 11)
		var tid: String = str(spec["id"])
		tbtn.pressed.connect(func() -> void: open_tab(tid))
		side_vbox.add_child(tbtn)
		_tab_buttons[tid] = tbtn

	# Right Content Area
	var content_margin := MarginContainer.new()
	content_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_margin.add_theme_constant_override("margin_left", 14)
	content_margin.add_theme_constant_override("margin_right", 14)
	content_margin.add_theme_constant_override("margin_top", 12)
	content_margin.add_theme_constant_override("margin_bottom", 12)
	body_hbox.add_child(content_margin)

	_tab_pages["network"] = _build_network_page()
	_tab_pages["accounts"] = _build_accounts_page()
	_tab_pages["storage"] = _build_storage_page()
	for page: Control in _tab_pages.values():
		content_margin.add_child(page)

	open_tab("network")

	var gs := get_node_or_null("/root/GlobalSettings")
	if gs and gs.has_method("make_window_draggable"):
		gs.call("make_window_draggable", window_panel, title_bg, true)

func _make_win_ctrl_btn(txt: String, is_close: bool) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.custom_minimum_size = Vector2(26, 22)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_override("font", FONT_THAI)
	btn.add_theme_font_size_override("font_size", 11)
	var sb_n := StyleBoxEmpty.new()
	var sb_h := StyleBoxFlat.new()
	sb_h.bg_color = Color(0.85, 0.16, 0.18, 1.0) if is_close else Color(1, 1, 1, 0.14)
	var sb_p := StyleBoxFlat.new()
	sb_p.bg_color = Color(0.68, 0.10, 0.12, 1.0) if is_close else Color(1, 1, 1, 0.22)
	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_color_override("font_color", Color(0.90, 0.93, 0.98, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
	btn.add_theme_color_override("font_pressed_color", Color(1, 1, 1, 1))
	return btn

func _make_dark_card() -> PanelContainer:
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.15, 0.17, 0.21, 0.96)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color(0.24, 0.28, 0.36, 0.9)
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	card.add_theme_stylebox_override("panel", sb)
	return card

func _make_action_btn(label_txt: String, bg_col: Color) -> Button:
	var btn := Button.new()
	btn.text = label_txt
	btn.custom_minimum_size = Vector2(0, 30)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", FONT_THAI)
	btn.add_theme_font_size_override("font_size", 11)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.corner_radius_top_left = 5
	sb.corner_radius_top_right = 5
	sb.corner_radius_bottom_left = 5
	sb.corner_radius_bottom_right = 5
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = bg_col.lightened(0.14)
	var sb_p := sb.duplicate() as StyleBoxFlat
	sb_p.bg_color = bg_col.darkened(0.14)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_stylebox_override("focus", sb_h)
	btn.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	btn.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
	btn.add_theme_color_override("font_pressed_color", Color(1, 1, 1, 1))
	btn.add_theme_color_override("font_focus_color", Color(1, 1, 1, 1))
	return btn

func _build_network_page() -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)

	var hdr := Label.new()
	hdr.text = "Network & Internet"
	hdr.add_theme_font_override("font", FONT_THAI)
	hdr.add_theme_font_size_override("font_size", 15)
	hdr.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0, 1.0))
	vb.add_child(hdr)

	var wifi_card := _make_dark_card()
	vb.add_child(wifi_card)
	var w_vb := VBoxContainer.new()
	w_vb.add_theme_constant_override("separation", 6)
	wifi_card.add_child(w_vb)

	_wifi_state_lbl = Label.new()
	_wifi_state_lbl.add_theme_font_override("font", FONT_THAI)
	_wifi_state_lbl.add_theme_font_size_override("font_size", 12)
	w_vb.add_child(_wifi_state_lbl)

	_wifi_sub_lbl = Label.new()
	_wifi_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_wifi_sub_lbl.add_theme_font_override("font", FONT_THAI_REG)
	_wifi_sub_lbl.add_theme_font_size_override("font_size", 11)
	_wifi_sub_lbl.add_theme_color_override("font_color", Color(0.76, 0.82, 0.90, 1.0))
	w_vb.add_child(_wifi_sub_lbl)

	_wifi_toggle_btn = _make_action_btn("ปิด Wi-Fi (ตัดการเชื่อมต่อเครือข่าย)", Color(0.76, 0.22, 0.22, 1.0))
	_wifi_toggle_btn.pressed.connect(func() -> void:
		if _locked_mode:
			return
		_wifi_connected = not _wifi_connected
		_refresh_all_views()
		wifi_toggled.emit(_wifi_connected)
	)
	w_vb.add_child(_wifi_toggle_btn)

	var sync_card := _make_dark_card()
	vb.add_child(sync_card)
	_cloud_sync_lbl = Label.new()
	_cloud_sync_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cloud_sync_lbl.add_theme_font_override("font", FONT_THAI_REG)
	_cloud_sync_lbl.add_theme_font_size_override("font_size", 11)
	_cloud_sync_lbl.add_theme_color_override("font_color", Color(0.84, 0.88, 0.94, 1.0))
	sync_card.add_child(_cloud_sync_lbl)

	return vb

func _build_accounts_page() -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)

	var hdr := Label.new()
	hdr.text = "Accounts & External Sync"
	hdr.add_theme_font_override("font", FONT_THAI)
	hdr.add_theme_font_size_override("font_size", 15)
	hdr.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0, 1.0))
	vb.add_child(hdr)

	var acc_card := _make_dark_card()
	vb.add_child(acc_card)
	var a_vb := VBoxContainer.new()
	a_vb.add_theme_constant_override("separation", 6)
	acc_card.add_child(a_vb)

	var info := Label.new()
	info.text = "บัญชีปัจจุบัน: TaoDam-Lab-User (บัญชีมาตรฐานส่วนกลาง)\n| GG Disk Cloud: ไม่ได้เข้าสู่ระบบ\n| Discord / อีเมลส่วนตัว: ไม่มีการเชื่อมต่อ"
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_font_override("font", FONT_THAI_REG)
	info.add_theme_font_size_override("font_size", 11)
	info.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96, 1.0))
	a_vb.add_child(info)

	_acc_status_lbl = Label.new()
	_acc_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_acc_status_lbl.add_theme_font_override("font", FONT_THAI)
	_acc_status_lbl.add_theme_font_size_override("font_size", 11)
	a_vb.add_child(_acc_status_lbl)

	_acc_verify_btn = _make_action_btn("ยืนยันว่าไม่มีบัญชีส่วนตัวผูกค้างอยู่", Color(0.14, 0.44, 0.78, 1.0))
	_acc_verify_btn.pressed.connect(func() -> void:
		_accounts_checked = true
		_refresh_all_views()
		accounts_verified.emit()
	)
	a_vb.add_child(_acc_verify_btn)

	return vb

func _build_storage_page() -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)

	var hdr := Label.new()
	hdr.text = "Storage - Local Disk (C:)"
	hdr.add_theme_font_override("font", FONT_THAI)
	hdr.add_theme_font_size_override("font_size", 15)
	hdr.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0, 1.0))
	vb.add_child(hdr)

	var stor_card := _make_dark_card()
	vb.add_child(stor_card)
	var s_vb := VBoxContainer.new()
	s_vb.add_theme_constant_override("separation", 6)
	stor_card.add_child(s_vb)

	var info := Label.new()
	info.text = "ไดรฟ์ระบบ C:\\TaoDam-Lab (ว่าง 184 GB / 256 GB)\n| C:\\ForensicTools - Inspector, Decoder, CMD\n| C:\\Users\\TaoDam-Lab\\Documents - (ว่างเปล่า ไม่มีไฟล์งานส่วนตัว)"
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_font_override("font", FONT_THAI_REG)
	info.add_theme_font_size_override("font_size", 11)
	info.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96, 1.0))
	s_vb.add_child(info)

	_stor_status_lbl = Label.new()
	_stor_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stor_status_lbl.add_theme_font_override("font", FONT_THAI)
	_stor_status_lbl.add_theme_font_size_override("font_size", 11)
	s_vb.add_child(_stor_status_lbl)

	_stor_verify_btn = _make_action_btn("ยืนยันไม่พบไฟล์สำคัญตกค้างในไดรฟ์ C:", Color(0.14, 0.44, 0.78, 1.0))
	_stor_verify_btn.pressed.connect(func() -> void:
		_storage_checked = true
		_refresh_all_views()
		storage_verified.emit()
	)
	s_vb.add_child(_stor_verify_btn)

	return vb

func open_tab(tab_id: String) -> void:
	if not _tab_pages.has(tab_id):
		return
	_current_tab = tab_id
	for k: String in _tab_pages.keys():
		(_tab_pages[k] as Control).visible = (k == tab_id)

	var active_sb := StyleBoxFlat.new()
	active_sb.bg_color = Color(0.18, 0.24, 0.34, 1.0)
	active_sb.border_width_left = 3
	active_sb.border_color = Color(0.28, 0.64, 1.0, 1.0)
	active_sb.corner_radius_top_right = 4
	active_sb.corner_radius_bottom_right = 4
	active_sb.content_margin_left = 8.0

	var idle_sb := StyleBoxFlat.new()
	idle_sb.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	idle_sb.content_margin_left = 10.0
	var hover_sb := StyleBoxFlat.new()
	hover_sb.bg_color = Color(1.0, 1.0, 1.0, 0.08)
	hover_sb.corner_radius_top_left = 4
	hover_sb.corner_radius_top_right = 4
	hover_sb.corner_radius_bottom_left = 4
	hover_sb.corner_radius_bottom_right = 4
	hover_sb.content_margin_left = 10.0

	for k: String in _tab_buttons.keys():
		var btn: Button = _tab_buttons[k] as Button
		var is_cur: bool = (k == tab_id)
		btn.add_theme_stylebox_override("normal", active_sb if is_cur else idle_sb)
		btn.add_theme_stylebox_override("hover", active_sb if is_cur else hover_sb)
		btn.add_theme_stylebox_override("pressed", active_sb)
		btn.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0) if is_cur else Color(0.76, 0.82, 0.90, 0.95))
		btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))

func sync_wifi_state(is_connected: bool) -> void:
	_wifi_connected = is_connected
	_refresh_all_views()

func sync_accounts_verified(done: bool) -> void:
	_accounts_checked = done
	_refresh_all_views()

func sync_storage_verified(done: bool) -> void:
	_storage_checked = done
	_refresh_all_views()

func set_locked_mode(locked: bool) -> void:
	_locked_mode = locked
	_refresh_all_views()

func _refresh_all_views() -> void:
	if _device_hdr_lbl:
		if _locked_mode:
			_device_hdr_lbl.text = "TaoDam-Lab PC\n[Forensic Lock: ACTIVE]"
			_device_hdr_lbl.add_theme_color_override("font_color", Color(0.45, 0.94, 0.62, 0.98))
		else:
			_device_hdr_lbl.text = "TaoDam-Lab PC\nOffline Forensic Kit"
			_device_hdr_lbl.add_theme_color_override("font_color", Color(0.65, 0.72, 0.84, 0.9))
	if _wifi_state_lbl:
		if _wifi_connected:
			_wifi_state_lbl.text = "Wi-Fi Adapter: เชื่อมต่ออยู่ (Connected - Lab-WiFi-5G)"
			_wifi_state_lbl.add_theme_color_override("font_color", Color(1.0, 0.45, 0.42, 1.0))
		else:
			_wifi_state_lbl.text = "Wi-Fi Adapter: ตัดการเชื่อมต่อแล้ว (Offline / Air-Gapped)"
			_wifi_state_lbl.add_theme_color_override("font_color", Color(0.38, 0.92, 0.56, 1.0))
	if _wifi_sub_lbl:
		if _locked_mode and not _wifi_connected:
			_wifi_sub_lbl.text = "ล็อกโหมดออฟไลน์ถาวรระหว่างการสืบสวนหลักฐาน เพื่อป้องกันการซิงค์ทับหรือข้อมูลรั่วไหล"
		else:
			_wifi_sub_lbl.text = "การเชื่อมต่ออินเทอร์เน็ตขณะวิเคราะห์หลักฐานเสี่ยงทำให้สคริปต์ส่งข้อมูลออกหรือซิงค์ทับคลาวด์" if _wifi_connected else "ตัดการเชื่อมต่อไร้สายและเครือข่ายภายนอกเรียบร้อย พร้อมสำหรับการวิเคราะห์หลักฐานแบบแยกส่วน"
	if _wifi_toggle_btn:
		_wifi_toggle_btn.disabled = _locked_mode
		_wifi_toggle_btn.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN if _locked_mode else Control.CURSOR_POINTING_HAND
		if _locked_mode:
			_wifi_toggle_btn.text = "ล็อกออฟไลน์แล้ว (ห้ามปรับคืนระหว่างสืบสวน)"
		else:
			_wifi_toggle_btn.text = "ปิด Wi-Fi (ตัดการเชื่อมต่อเครือข่าย)" if _wifi_connected else "เปิด Wi-Fi อีกครั้ง"
		var col: Color = Color(0.14, 0.28, 0.22, 0.94) if _locked_mode else (Color(0.76, 0.22, 0.22, 1.0) if _wifi_connected else Color(0.20, 0.46, 0.30, 1.0))
		var sb := StyleBoxFlat.new()
		sb.bg_color = col
		if _locked_mode:
			sb.border_width_left = 1
			sb.border_width_top = 1
			sb.border_width_right = 1
			sb.border_width_bottom = 1
			sb.border_color = Color(0.32, 0.78, 0.50, 0.85)
		sb.corner_radius_top_left = 5
		sb.corner_radius_top_right = 5
		sb.corner_radius_bottom_left = 5
		sb.corner_radius_bottom_right = 5
		sb.content_margin_left = 10.0
		sb.content_margin_right = 10.0
		var sb_h := sb.duplicate() as StyleBoxFlat
		sb_h.bg_color = col if _locked_mode else col.lightened(0.14)
		_wifi_toggle_btn.add_theme_stylebox_override("normal", sb)
		_wifi_toggle_btn.add_theme_stylebox_override("hover", sb_h)
		_wifi_toggle_btn.add_theme_stylebox_override("pressed", sb)
		_wifi_toggle_btn.add_theme_stylebox_override("disabled", sb)
		_wifi_toggle_btn.add_theme_color_override("font_disabled_color", Color(0.74, 0.96, 0.82, 1.0))
	if _cloud_sync_lbl:
		_cloud_sync_lbl.text = "Cloud Sync Service: ACTIVE (เสี่ยงซิงค์ไฟล์เสีย!)" if _wifi_connected else "Cloud Sync Service: PAUSED (ออฟไลน์ปลอดภัย)"
	if _acc_status_lbl:
		_acc_status_lbl.text = "สถานะ: ยืนยันแล้ว - ไม่พบบัญชีส่วนตัวผูกค้าง" if _accounts_checked else "สถานะ: รอการตรวจสอบยืนยัน"
		_acc_status_lbl.add_theme_color_override("font_color", Color(0.38, 0.92, 0.56, 1.0) if _accounts_checked else Color(0.98, 0.84, 0.42, 1.0))
	if _acc_verify_btn:
		_acc_verify_btn.disabled = _accounts_checked or _locked_mode
		_acc_verify_btn.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN if _acc_verify_btn.disabled else Control.CURSOR_POINTING_HAND
		_acc_verify_btn.text = "[OK] ล็อกการตั้งค่าแล้ว (ไม่มีบัญชีส่วนตัว)" if _locked_mode else ("[OK] ยืนยันบัญชีเรียบร้อยแล้ว" if _accounts_checked else "ยืนยันว่าไม่มีบัญชีส่วนตัวผูกค้างอยู่")
	if _stor_status_lbl:
		_stor_status_lbl.text = "สถานะ: ยืนยันแล้ว - พื้นที่ไดรฟ์ C: ปลอดภัย" if _storage_checked else "สถานะ: รอการตรวจสอบยืนยัน"
		_stor_status_lbl.add_theme_color_override("font_color", Color(0.38, 0.92, 0.56, 1.0) if _storage_checked else Color(0.98, 0.84, 0.42, 1.0))
	if _stor_verify_btn:
		_stor_verify_btn.disabled = _storage_checked or _locked_mode
		_stor_verify_btn.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN if _stor_verify_btn.disabled else Control.CURSOR_POINTING_HAND
		_stor_verify_btn.text = "[OK] ล็อกการตั้งค่าแล้ว (ไดรฟ์ C: ปลอดภัย)" if _locked_mode else ("[OK] ยืนยันพื้นที่จัดเก็บเรียบร้อยแล้ว" if _storage_checked else "ยืนยันไม่พบไฟล์สำคัญตกค้างในไดรฟ์ C:")
