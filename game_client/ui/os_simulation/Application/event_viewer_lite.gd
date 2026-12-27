class_name EventViewerLiteApp extends Control

## Lightweight Event Viewer (Local Triage) for Act 1B Flashback PC (Issue #30 / V2-07).
## Displays high-level symptom timeline (18:58 - 19:03) without spoiling Scene 6 Lab forensics.

signal logs_inspected
signal minimize_requested
signal close_requested

const FONT_THAI: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Regular.ttf")
const FONT_THAI_BOLD: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")
const FONT_MONO: FontFile = preload("res://assets/fonts/Share_Tech_Mono/ShareTechMono-Regular.ttf")
const ICON_MAGNIFIER: Texture2D = preload("res://assets/Icon32x32/magnifier.png")

const TRIAGE_ENTRIES: Array[Dictionary] = [
	{
		"time": "18:58:14",
		"level": "INFO",
		"source": "GGDiskSync",
		"summary": "ดาวน์โหลดไฟล์ 'งานกลุ่ม/Report_Final.docx' จากโฟลเดอร์ที่แชร์",
		"detail": "อาการเริ่มต้น: มีการรับไฟล์จากคลาวด์เข้ามาที่โฟลเดอร์งานกลุ่ม ก่อนหน้านี้เครื่องยังทำงานปกติ",
		"severity": "info"
	},
	{
		"time": "19:00:05",
		"level": "WARN",
		"source": "MicrosoftWord",
		"summary": "เปิดใช้งาน Macro / Enable Content ในเอกสาร Report_Final.docx",
		"detail": "ข้อสังเกต: หลังจากกดเปิดใช้งานเนื้อหาในไฟล์ Word เพียงไม่นาน ระบบเริ่มบันทึกความผิดปกติ",
		"severity": "warn"
	},
	{
		"time": "19:02:11",
		"level": "ERROR",
		"source": "ProcessMon",
		"summary": "WINWORD.EXE เรียกใช้งานสคริปต์เบื้องหลังที่ไม่รู้จัก (Background Host)",
		"detail": "น่าสงสัยมาก: โปรแกรม Word ไม่ควรสั่งรันสคริปต์ระบบในพื้นหลังเอง - อาจเป็นจุดเริ่มต้นของการติดมัลแวร์",
		"severity": "error"
	},
	{
		"time": "19:02:34",
		"level": "ALERT",
		"source": "FileSystem",
		"summary": "ไฟล์หลายรายการใน '~/Desktop/งานกลุ่ม' ถูกเขียนทับ/ล็อกอย่างรวดเร็ว",
		"detail": "ผลกระทบ: ไฟล์รายงานและสไลด์ในโฟลเดอร์ถูกเปลี่ยนแปลงต่อเนื่อง พร้อมทิ้งข้อความแจ้งเตือนไว้",
		"severity": "error"
	},
	{
		"time": "19:03:02",
		"level": "WARN",
		"source": "SystemSync",
		"summary": "ตรวจพบความพยายามซิงค์สถานะล่าสุดขึ้น Cloud และสร้างรายการทำงานค้าง",
		"detail": "แนวทางเบื้องต้น: ควรระงับการเชื่อมต่อ/ซิงค์อัตโนมัติ และนำประวัติเวลานี้ไปวิเคราะห์ต่อในเครื่องแยกส่วน",
		"severity": "warn"
	}
]

var _win: PanelContainer
var _head: Control
var _hide_btn: Button
var _max_btn: Button
var _close_btn: Button
var _detail_title: Label
var _detail_body: Label
var _entry_rows: Array[Button] = []
var _has_emitted_inspected: bool = false
var _is_maximized: bool = false
var _pre_max_pos: Vector2 = Vector2(165, 42)
var _pre_max_size: Vector2 = Vector2(560, 348)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()
	_select_entry(2)


func open_triage_logs() -> void:
	show()
	move_to_front()
	if not _has_emitted_inspected:
		_has_emitted_inspected = true
		logs_inspected.emit()


func _build_ui() -> void:
	_win = PanelContainer.new()
	_win.name = "ColorRect"
	_win.position = _pre_max_pos
	_win.size = _pre_max_size
	_win.custom_minimum_size = Vector2(460, 300)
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
	var head_panel := PanelContainer.new()
	head_panel.custom_minimum_size = Vector2(0, 30)
	var head_sb := StyleBoxFlat.new()
	head_sb.bg_color = Color(0.11, 0.23, 0.42, 1.0)
	head_sb.corner_radius_top_left = 7
	head_sb.corner_radius_top_right = 7
	head_sb.content_margin_left = 10.0
	head_sb.content_margin_right = 6.0
	head_sb.content_margin_top = 4.0
	head_sb.content_margin_bottom = 4.0
	head_panel.add_theme_stylebox_override("panel", head_sb)
	vbox.add_child(head_panel)
	_head = head_panel

	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 8)
	head_panel.add_child(head_row)

	var icon_rect := TextureRect.new()
	icon_rect.texture = ICON_MAGNIFIER
	icon_rect.custom_minimum_size = Vector2(16, 16)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head_row.add_child(icon_rect)

	var title := Label.new()
	title.text = "Event Viewer (Local Triage) - System & App Symptoms"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", FONT_THAI_BOLD)
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0, 1.0))
	head_row.add_child(title)

	_hide_btn = _make_win_btn("─", false)
	_hide_btn.pressed.connect(_on_hide_pressed)
	head_row.add_child(_hide_btn)

	_max_btn = _make_win_btn("☐", false)
	_max_btn.pressed.connect(_toggle_maximize)
	head_row.add_child(_max_btn)

	_close_btn = _make_win_btn("✕", true)
	_close_btn.pressed.connect(_on_close_pressed)
	head_row.add_child(_close_btn)

	# Toolbar / Summary banner
	var info_strip := PanelContainer.new()
	var strip_sb := StyleBoxFlat.new()
	strip_sb.bg_color = Color(0.92, 0.94, 0.98, 1.0)
	strip_sb.border_width_bottom = 1
	strip_sb.border_color = Color(0.80, 0.85, 0.92, 1.0)
	strip_sb.content_margin_left = 10.0
	strip_sb.content_margin_right = 10.0
	strip_sb.content_margin_top = 5.0
	strip_sb.content_margin_bottom = 5.0
	info_strip.add_theme_stylebox_override("panel", strip_sb)
	vbox.add_child(info_strip)

	var strip_lbl := Label.new()
	strip_lbl.text = "บันทึกเหตุการณ์ย้อนหลัง (18:58 - 19:03 น.) | คลิกแต่ละบรรทัดเพื่อดูสรุปอาการเบื้องต้น"
	strip_lbl.add_theme_font_override("font", FONT_THAI)
	strip_lbl.add_theme_font_size_override("font_size", 11)
	strip_lbl.add_theme_color_override("font_color", Color(0.18, 0.25, 0.36, 1.0))
	info_strip.add_child(strip_lbl)

	# Scrollable Log Table
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	var log_list := VBoxContainer.new()
	log_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_list.add_theme_constant_override("separation", 3)
	var list_margin := MarginContainer.new()
	list_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_margin.add_theme_constant_override("margin_left", 8)
	list_margin.add_theme_constant_override("margin_right", 8)
	list_margin.add_theme_constant_override("margin_top", 6)
	list_margin.add_theme_constant_override("margin_bottom", 6)
	scroll.add_child(list_margin)
	list_margin.add_child(log_list)

	for i in range(TRIAGE_ENTRIES.size()):
		var entry: Dictionary = TRIAGE_ENTRIES[i]
		var row_btn := Button.new()
		row_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row_btn.focus_mode = Control.FOCUS_NONE
		row_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		row_btn.custom_minimum_size = Vector2(0, 32)
		row_btn.text = "%s  [%s]  %s - %s" % [
			str(entry.get("time", "")),
			str(entry.get("level", "")),
			str(entry.get("source", "")),
			str(entry.get("summary", ""))
		]
		row_btn.add_theme_font_override("font", FONT_THAI)
		row_btn.add_theme_font_size_override("font_size", 11)
		_apply_row_style(row_btn, str(entry.get("severity", "info")), false)
		var idx: int = i
		row_btn.pressed.connect(func() -> void:
			_select_entry(idx)
			if not _has_emitted_inspected:
				_has_emitted_inspected = true
				logs_inspected.emit()
		)
		log_list.add_child(row_btn)
		_entry_rows.append(row_btn)

	# Bottom Detail Inspector
	var detail_panel := PanelContainer.new()
	detail_panel.custom_minimum_size = Vector2(0, 76)
	var det_sb := StyleBoxFlat.new()
	det_sb.bg_color = Color(0.95, 0.96, 0.99, 1.0)
	det_sb.border_width_top = 1
	det_sb.border_color = Color(0.76, 0.82, 0.90, 1.0)
	det_sb.content_margin_left = 10.0
	det_sb.content_margin_right = 10.0
	det_sb.content_margin_top = 6.0
	det_sb.content_margin_bottom = 8.0
	det_sb.corner_radius_bottom_left = 7
	det_sb.corner_radius_bottom_right = 7
	detail_panel.add_theme_stylebox_override("panel", det_sb)
	vbox.add_child(detail_panel)

	var det_vbox := VBoxContainer.new()
	det_vbox.add_theme_constant_override("separation", 3)
	detail_panel.add_child(det_vbox)

	_detail_title = Label.new()
	_detail_title.add_theme_font_override("font", FONT_THAI_BOLD)
	_detail_title.add_theme_font_size_override("font_size", 12)
	_detail_title.add_theme_color_override("font_color", Color(0.10, 0.24, 0.45, 1.0))
	det_vbox.add_child(_detail_title)

	_detail_body = Label.new()
	_detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_body.add_theme_font_override("font", FONT_THAI)
	_detail_body.add_theme_font_size_override("font_size", 11)
	_detail_body.add_theme_color_override("font_color", Color(0.16, 0.20, 0.26, 1.0))
	det_vbox.add_child(_detail_body)

	var gs := get_node_or_null("/root/GlobalSettings")
	if gs and gs.has_method("make_window_draggable"):
		gs.make_window_draggable(_win, _head)


func _make_win_btn(glyph: String, is_close: bool) -> Button:
	var b := Button.new()
	b.theme_type_variation = &"WindowControlButton"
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


func _apply_row_style(btn: Button, severity: String, selected: bool) -> void:
	var bg := Color(0.98, 0.985, 0.995, 1.0)
	var border := Color(0.85, 0.88, 0.93, 1.0)
	var fg := Color(0.14, 0.18, 0.24, 1.0)
	if severity == "error":
		bg = Color(0.99, 0.93, 0.93, 1.0)
		border = Color(0.90, 0.62, 0.62, 1.0)
		fg = Color(0.58, 0.08, 0.08, 1.0)
	elif severity == "warn":
		bg = Color(0.995, 0.965, 0.90, 1.0)
		border = Color(0.90, 0.74, 0.42, 1.0)
		fg = Color(0.48, 0.28, 0.04, 1.0)
	if selected:
		bg = bg.darkened(0.06)
		border = Color(0.14, 0.46, 0.84, 1.0)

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


func _select_entry(idx: int) -> void:
	if idx < 0 or idx >= TRIAGE_ENTRIES.size():
		return
	for i in range(_entry_rows.size()):
		var entry: Dictionary = TRIAGE_ENTRIES[i]
		_apply_row_style(_entry_rows[i], str(entry.get("severity", "info")), i == idx)
	var chosen: Dictionary = TRIAGE_ENTRIES[idx]
	if is_instance_valid(_detail_title):
		_detail_title.text = "รายละเอียด [%s | %s]" % [str(chosen.get("time", "")), str(chosen.get("source", ""))]
	if is_instance_valid(_detail_body):
		_detail_body.text = str(chosen.get("detail", ""))


func _on_hide_pressed() -> void:
	hide()
	minimize_requested.emit()


func _on_close_pressed() -> void:
	hide()
	close_requested.emit()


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
			_max_btn.text = "☐"
