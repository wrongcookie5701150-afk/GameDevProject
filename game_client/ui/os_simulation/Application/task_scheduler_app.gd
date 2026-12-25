class_name TaskSchedulerApp extends Control

## Hands-on Windows Task Scheduler simulation for Scene 7A Safe Mode Cleanup (Issue #33 / V2-11).
## Displays Scheduled Tasks including malicious 'Office_Update_Helper' pointing to
## %APPDATA%\Microsoft\Office_Update_Helper.dat. Enforces rebooting to Safe Mode before
## Disable -> Delete can terminate persistence.

signal task_disabled(task_name: String)
signal task_deleted(task_name: String)
signal wrong_action(message: String, reason_code: String)
signal minimize_requested
signal close_requested

const FONT_THAI: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")
const FONT_THAI_REG: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Regular.ttf")
const FONT_MONO: FontFile = preload("res://assets/fonts/Share_Tech_Mono/ShareTechMono-Regular.ttf")
const ICON_CLOCK: Texture2D = preload("res://assets/Icon32x32/clock.png")

var _win: PanelContainer = null
var _head: Control = null
var _max_btn: Button = null
var _status_banner: Label = null
var _helper_card: Button = null
var _detail_lbl: Label = null
var _disable_btn: Button = null
var _delete_btn: Button = null
var _feedback_lbl: Label = null

var _is_safe_mode: bool = false
var _task_disabled: bool = false
var _task_deleted: bool = false
var _selected_task: String = "Office_Update_Helper"
var _is_maximized: bool = false
var _pre_max_pos: Vector2 = Vector2(145, 52)
var _pre_max_size: Vector2 = Vector2(540, 326)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()
	_refresh_ui()


func set_safe_mode(enabled: bool) -> void:
	_is_safe_mode = enabled
	_refresh_ui()


func open_scheduler() -> void:
	show()
	move_to_front()
	_refresh_ui()


func _build_ui() -> void:
	_win = PanelContainer.new()
	_win.name = "ColorRect"
	_win.position = _pre_max_pos
	_win.size = _pre_max_size
	_win.custom_minimum_size = Vector2(460, 280)
	_win.mouse_filter = Control.MOUSE_FILTER_STOP

	var win_sb := StyleBoxFlat.new()
	win_sb.bg_color = Color(0.97, 0.98, 0.995, 1.0)
	win_sb.border_width_left = 1
	win_sb.border_width_top = 1
	win_sb.border_width_right = 1
	win_sb.border_width_bottom = 1
	win_sb.border_color = Color(0.68, 0.74, 0.84, 1.0)
	win_sb.corner_radius_top_left = 8
	win_sb.corner_radius_top_right = 8
	win_sb.corner_radius_bottom_left = 8
	win_sb.corner_radius_bottom_right = 8
	win_sb.shadow_size = 12
	win_sb.shadow_color = Color(0, 0, 0, 0.25)
	win_sb.shadow_offset = Vector2(0, 4)
	_win.add_theme_stylebox_override("panel", win_sb)
	add_child(_win)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 0)
	_win.add_child(vbox)

	# Title bar
	var head := PanelContainer.new()
	head.custom_minimum_size = Vector2(0, 30)
	var h_sb := StyleBoxFlat.new()
	h_sb.bg_color = Color(0.14, 0.22, 0.36, 1.0)
	h_sb.corner_radius_top_left = 7
	h_sb.corner_radius_top_right = 7
	h_sb.content_margin_left = 10.0
	h_sb.content_margin_right = 6.0
	h_sb.content_margin_top = 4.0
	h_sb.content_margin_bottom = 4.0
	head.add_theme_stylebox_override("panel", h_sb)
	vbox.add_child(head)
	_head = head

	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 8)
	head.add_child(hrow)

	var icon_r := TextureRect.new()
	icon_r.texture = ICON_CLOCK
	icon_r.custom_minimum_size = Vector2(16, 16)
	icon_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hrow.add_child(icon_r)

	var ttl := Label.new()
	ttl.text = "Task Scheduler — Active Scheduled Tasks"
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ttl.add_theme_font_override("font", FONT_THAI)
	ttl.add_theme_font_size_override("font_size", 12)
	ttl.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0, 1.0))
	hrow.add_child(ttl)

	var min_btn := _make_win_btn("─", false)
	min_btn.pressed.connect(func() -> void:
		hide()
		minimize_requested.emit()
	)
	hrow.add_child(min_btn)

	_max_btn = _make_win_btn("□", false)
	_max_btn.pressed.connect(_toggle_maximize)
	hrow.add_child(_max_btn)

	var cls_btn := _make_win_btn("✕", true)
	cls_btn.pressed.connect(func() -> void:
		hide()
		close_requested.emit()
	)
	hrow.add_child(cls_btn)

	# Status Strip
	var strip := PanelContainer.new()
	var s_sb := StyleBoxFlat.new()
	s_sb.bg_color = Color(0.92, 0.94, 0.98, 1.0)
	s_sb.border_width_bottom = 1
	s_sb.border_color = Color(0.80, 0.85, 0.92, 1.0)
	s_sb.content_margin_left = 10.0
	s_sb.content_margin_right = 10.0
	s_sb.content_margin_top = 5.0
	s_sb.content_margin_bottom = 5.0
	strip.add_theme_stylebox_override("panel", s_sb)
	vbox.add_child(strip)

	_status_banner = Label.new()
	_status_banner.add_theme_font_override("font", FONT_THAI)
	_status_banner.add_theme_font_size_override("font_size", 11)
	strip.add_child(_status_banner)

	# Task List Area
	var list_margin := MarginContainer.new()
	list_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_margin.add_theme_constant_override("margin_left", 10)
	list_margin.add_theme_constant_override("margin_right", 10)
	list_margin.add_theme_constant_override("margin_top", 8)
	list_margin.add_theme_constant_override("margin_bottom", 6)
	vbox.add_child(list_margin)

	var list_vb := VBoxContainer.new()
	list_vb.add_theme_constant_override("separation", 5)
	list_margin.add_child(list_vb)

	for row_info: Array in [
		["AudioDeviceSync", "Ready", "Microsoft Windows Audio Device Graph", false],
		["FontCacheService", "Ready", "Windows Presentation Font Cache", false]
	]:
		var b := _make_task_row(str(row_info[0]), str(row_info[1]), str(row_info[2]), false)
		var captured_name: String = str(row_info[0])
		b.pressed.connect(func() -> void:
			_selected_task = captured_name
			_refresh_ui()
		)
		list_vb.add_child(b)

	_helper_card = _make_task_row(
		"Office_Update_Helper",
		"Running",
		"Trigger: At Logon & every 5m | %APPDATA%\\Microsoft\\Office_Update_Helper.dat",
		true
	)
	_helper_card.name = "HelperTaskRow"
	_helper_card.pressed.connect(func() -> void:
		_selected_task = "Office_Update_Helper"
		_refresh_ui()
	)
	list_vb.add_child(_helper_card)

	# Detail & Action Panel
	var det_panel := PanelContainer.new()
	var d_sb := StyleBoxFlat.new()
	d_sb.bg_color = Color(0.95, 0.96, 0.99, 1.0)
	d_sb.border_width_top = 1
	d_sb.border_color = Color(0.76, 0.82, 0.90, 1.0)
	d_sb.corner_radius_bottom_left = 7
	d_sb.corner_radius_bottom_right = 7
	d_sb.content_margin_left = 10.0
	d_sb.content_margin_right = 10.0
	d_sb.content_margin_top = 8.0
	d_sb.content_margin_bottom = 8.0
	det_panel.add_theme_stylebox_override("panel", d_sb)
	vbox.add_child(det_panel)

	var det_vb := VBoxContainer.new()
	det_vb.add_theme_constant_override("separation", 6)
	det_panel.add_child(det_vb)

	_detail_lbl = Label.new()
	_detail_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_lbl.add_theme_font_override("font", FONT_THAI_REG)
	_detail_lbl.add_theme_font_size_override("font_size", 11)
	_detail_lbl.add_theme_color_override("font_color", Color(0.14, 0.18, 0.24, 1.0))
	det_vb.add_child(_detail_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	det_vb.add_child(btn_row)

	_disable_btn = Button.new()
	_disable_btn.name = "DisableTaskButton"
	_disable_btn.text = "ปิดการทำงาน (Disable)"
	_disable_btn.custom_minimum_size = Vector2(150, 28)
	_disable_btn.focus_mode = Control.FOCUS_NONE
	_disable_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_disable_btn.add_theme_font_override("font", FONT_THAI)
	_disable_btn.add_theme_font_size_override("font_size", 11)
	_disable_btn.pressed.connect(_on_disable_pressed)
	btn_row.add_child(_disable_btn)

	_delete_btn = Button.new()
	_delete_btn.name = "DeleteTaskButton"
	_delete_btn.text = "ลบรายการ (Delete Task)"
	_delete_btn.custom_minimum_size = Vector2(160, 28)
	_delete_btn.focus_mode = Control.FOCUS_NONE
	_delete_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_delete_btn.add_theme_font_override("font", FONT_THAI)
	_delete_btn.add_theme_font_size_override("font_size", 11)
	_delete_btn.pressed.connect(_on_delete_pressed)
	btn_row.add_child(_delete_btn)

	_feedback_lbl = Label.new()
	_feedback_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_lbl.add_theme_font_override("font", FONT_THAI_REG)
	_feedback_lbl.add_theme_font_size_override("font_size", 10)
	btn_row.add_child(_feedback_lbl)

	var gs: Node = get_node_or_null("/root/GlobalSettings")
	if gs and gs.has_method("make_window_draggable"):
		gs.make_window_draggable(_win, _head)


func _make_task_row(task_name: String, status_txt: String, desc_txt: String, is_danger: bool) -> Button:
	var btn := Button.new()
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(0, 34)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.text = "%s  [%s] — %s" % [task_name, status_txt, desc_txt]
	btn.add_theme_font_override("font", FONT_THAI_REG)
	btn.add_theme_font_size_override("font_size", 11)
	_apply_row_btn_style(btn, is_danger, task_name == _selected_task)
	return btn


func _apply_row_btn_style(btn: Button, is_danger: bool, selected: bool) -> void:
	var bg := Color(0.98, 0.92, 0.92, 1.0) if is_danger else Color(0.98, 0.985, 0.995, 1.0)
	var border := Color(0.86, 0.45, 0.45, 1.0) if is_danger else Color(0.82, 0.86, 0.92, 1.0)
	var fg := Color(0.58, 0.08, 0.08, 1.0) if is_danger else Color(0.14, 0.18, 0.24, 1.0)
	if selected:
		bg = bg.darkened(0.05)
		border = Color(0.16, 0.48, 0.88, 1.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_width_left = 2 if selected else 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = border
	sb.corner_radius_top_left = 5
	sb.corner_radius_top_right = 5
	sb.corner_radius_bottom_left = 5
	sb.corner_radius_bottom_right = 5
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	btn.add_theme_stylebox_override("normal", sb)
	var hov := sb.duplicate() as StyleBoxFlat
	hov.bg_color = bg.darkened(0.04)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", hov)
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", fg)


func _refresh_ui() -> void:
	if is_instance_valid(_status_banner):
		if _task_deleted:
			_status_banner.text = "✓ Scheduled Task 'Office_Update_Helper' ถูกลบออกจากระบบแล้ว"
			_status_banner.add_theme_color_override("font_color", Color(0.06, 0.48, 0.24, 1.0))
		elif _is_safe_mode:
			_status_banner.text = "Safe Mode Active: โปรเซสเบื้องหลังหยุดชั่วคราวแล้ว — สามารถ Disable และ Delete Task ได้"
			_status_banner.add_theme_color_override("font_color", Color(0.12, 0.36, 0.68, 1.0))
		else:
			_status_banner.text = "Normal Mode Alert: 'Office_Update_Helper' กำลังรันอัตโนมัติในพื้นหลัง!"
			_status_banner.add_theme_color_override("font_color", Color(0.74, 0.14, 0.12, 1.0))

	if is_instance_valid(_helper_card):
		var st_label: String = "Deleted" if _task_deleted else ("Disabled" if _task_disabled else ("Idle / Safe Mode" if _is_safe_mode else "RUNNING"))
		_helper_card.text = "Office_Update_Helper  [%s] — Trigger: Logon & 5m | %%APPDATA%%\\Microsoft\\Office_Update_Helper.dat" % st_label
		_apply_row_btn_style(_helper_card, not _task_deleted, _selected_task == "Office_Update_Helper")

	if is_instance_valid(_detail_lbl):
		if _selected_task != "Office_Update_Helper":
			_detail_lbl.text = "%s: งานระบบ Windows ปกติ (ไม่ต้องแก้ไข) — เลือก Office_Update_Helper เพื่อจัดการตัวแฝง" % _selected_task
		elif _task_deleted:
			_detail_lbl.text = "Office_Update_Helper ถูกลบจาก Scheduled Tasks แล้ว! อย่าลืมกักกันไฟล์ .dat ใน AppData (Quarantine) ให้เรียบร้อย"
		elif _task_disabled:
			_detail_lbl.text = "Office_Update_Helper ถูก Disable แล้ว! กด 'ลบรายการ (Delete Task)' ต่อเพื่อถอนถาวร"
		else:
			_detail_lbl.text = "Action: รัน %%APPDATA%%\\Microsoft\\Office_Update_Helper.dat ทุก 5 นาที (โหมด: %s)" % ("Safe Mode" if _is_safe_mode else "Normal Mode - กำลังป้องกันตัวเอง")

	if is_instance_valid(_disable_btn) and is_instance_valid(_delete_btn):
		var is_helper_sel: bool = (_selected_task == "Office_Update_Helper")
		_disable_btn.disabled = (not is_helper_sel) or _task_disabled or _task_deleted
		_delete_btn.disabled = (not is_helper_sel) or _task_deleted

		_style_action_btn(_disable_btn, Color(0.88, 0.93, 0.99, 1.0), Color(0.10, 0.34, 0.68, 1.0))
		_style_action_btn(_delete_btn, Color(0.96, 0.84, 0.84, 1.0), Color(0.68, 0.12, 0.12, 1.0))


func _style_action_btn(btn: Button, bg: Color, fg: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = fg.lightened(0.35)
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_left = 4
	sb.corner_radius_bottom_right = 4
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	btn.add_theme_stylebox_override("normal", sb)
	var hov := sb.duplicate() as StyleBoxFlat
	hov.bg_color = bg.darkened(0.06)
	var dis := sb.duplicate() as StyleBoxFlat
	dis.bg_color = Color(0.86, 0.89, 0.93, 1.0)
	dis.border_color = Color(0.74, 0.78, 0.84, 1.0)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", hov)
	btn.add_theme_stylebox_override("disabled", dis)
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", fg)
	btn.add_theme_color_override("font_disabled_color", Color(0.42, 0.48, 0.56, 1.0))


func _on_disable_pressed() -> void:
	if _selected_task != "Office_Update_Helper":
		_set_feedback("กรุณาคลิกเลือกงาน Office_Update_Helper ก่อน", false)
		return
	if not _is_safe_mode:
		var msg := "Access Denied — โปรเซส Office_Update_Helper กำลังล็อกตัวเองใน Normal Mode! ต้องรีบูตเข้า Safe Mode ก่อน"
		_set_feedback(msg, false)
		wrong_action.emit(msg, "tried_disable_task_normal_mode")
		return
	_task_disabled = true
	_set_feedback("✓ ปิดการทำงาน Office_Update_Helper แล้ว (ต่อไปกดลบ Delete Task)", true)
	_refresh_ui()
	task_disabled.emit("Office_Update_Helper")


func _on_delete_pressed() -> void:
	if _selected_task != "Office_Update_Helper":
		_set_feedback("กรุณาคลิกเลือกงาน Office_Update_Helper ก่อน", false)
		return
	if not _is_safe_mode:
		var msg := "Access Denied — ไม่สามารถลบ Task ขณะรันอยู่ใน Normal Mode ได้! ต้องรีบูตเข้า Safe Mode ก่อน"
		_set_feedback(msg, false)
		wrong_action.emit(msg, "tried_delete_task_normal_mode")
		return
	if not _task_disabled:
		var msg := "งานยังเปิดใช้งานอยู่! กด 'ปิดการทำงาน (Disable)' ก่อนสั่งลบ"
		_set_feedback(msg, false)
		wrong_action.emit(msg, "tried_delete_enabled_task")
		return
	_task_deleted = true
	_set_feedback("✓ ลบ Scheduled Task 'Office_Update_Helper' สำเร็จ!", true)
	_refresh_ui()
	task_deleted.emit("Office_Update_Helper")


func _set_feedback(msg: String, ok: bool) -> void:
	if is_instance_valid(_feedback_lbl):
		_feedback_lbl.text = msg
		_feedback_lbl.add_theme_color_override(
			"font_color",
			Color(0.06, 0.48, 0.24, 1.0) if ok else Color(0.75, 0.14, 0.12, 1.0)
		)


func _make_win_btn(glyph: String, is_close: bool) -> Button:
	var b := Button.new()
	b.text = glyph
	b.custom_minimum_size = Vector2(24, 22)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var norm := StyleBoxEmpty.new()
	var hov := StyleBoxFlat.new()
	hov.bg_color = Color(0.88, 0.14, 0.18, 1.0) if is_close else Color(1, 1, 1, 0.16)
	hov.corner_radius_top_left = 4
	hov.corner_radius_top_right = 4
	hov.corner_radius_bottom_left = 4
	hov.corner_radius_bottom_right = 4
	b.add_theme_stylebox_override("normal", norm)
	b.add_theme_stylebox_override("hover", hov)
	b.add_theme_stylebox_override("pressed", hov)
	b.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98, 1.0))
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1.0))
	return b


func _toggle_maximize() -> void:
	if not is_instance_valid(_win):
		return
	_is_maximized = not _is_maximized
	var vp: Vector2 = get_viewport_rect().size
	if vp == Vector2.ZERO:
		vp = Vector2(960, 540)
	if _is_maximized:
		_pre_max_pos = _win.position
		_pre_max_size = _win.size
		_win.position = Vector2(6, 6)
		_win.size = Vector2(vp.x - 12.0, vp.y - 44.0)
		if is_instance_valid(_max_btn):
			_max_btn.text = "❐"
	else:
		_win.position = _pre_max_pos
		_win.size = _pre_max_size
		if is_instance_valid(_max_btn):
			_max_btn.text = "□"
