class_name NoteBoardUI
extends Control

## หน้าต่าง UI แสดงกระดานเบาะแส & องค์ความรู้
## (Knowledge Notes & Investigation Clues NoteBoard)

signal closed()

const FONT_THAI_REG: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Medium.ttf")
const FONT_THAI_BOLD: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")
const FONT_MONO: FontFile = preload("res://assets/fonts/Share_Tech_Mono/ShareTechMono-Regular.ttf")

const CALENDAR_EVENTS: Dictionary = {
	18: {"color": Color(0.08, 0.52, 0.56, 1.0), "note": "18 ธ.ค.: ติวชมรม Cybersecurity กับพี่มาร์ช"},
	23: {"color": Color(0.48, 0.32, 0.78, 1.0), "note": "23 ธ.ค.: นัดแบ่งงานกลุ่ม & ทำสไลด์กับเมษา"},
	26: {"color": Color(0.14, 0.45, 0.88, 1.0), "note": "26 ธ.ค. (วันนี้): ปั่นรายงาน Report_Final.docx ให้เสร็จ!"},
	27: {"color": Color(0.84, 0.18, 0.20, 1.0), "note": "27 ธ.ค. (พรุ่งนี้!): เดดไลน์ส่งรายงาน & พรีเซนต์ 09:00 น."},
	30: {"color": Color(0.85, 0.52, 0.08, 1.0), "note": "30 ธ.ค.: สอบ Quiz รายสัปดาห์วิชา Cyber"}
}

const DAILY_QUOTES: Array[String] = [
	"✨ วันนี้ทำเต็มที่แล้ว เก่งมากนะ!",
	"☕ พักหายใจสักนิด แล้วลุยต่อนะเมย์",
	"🌟 ทีละก้าวก็ถึงเส้นชัยได้นะ!",
	"💪 เหนื่อยก็พัก แต่อย่ายอมแพ้นะ!",
	"🌈 ทุกปัญหาแก้ได้ ค่อยๆ คิดทีละขั้น",
	"🌷 ใจดีกับตัวเองบ้างนะคนเก่ง"
]

@onready var board_area: Panel = get_node_or_null("BoardArea") as Panel
@onready var close_button: Button = get_node_or_null("BoardArea/CloseButton")
@onready var pin_notes_button: Button = get_node_or_null("BoardArea/PinNotesButton")
@onready var title_label: Label = get_node_or_null("BoardArea/TitleLabel")
@onready var today_deadline_panel: Panel = get_node_or_null("BoardArea/TodayDeadline") as Panel
@onready var monthly_schedule_panel: Panel = get_node_or_null("BoardArea/MonthlySchedule") as Panel

var _calendar_note_label: Label = null
var _daily_quote_idx: int = 0
var _daily_quote_btn: Button = null

# Inspect Modal
@onready var inspect_modal: Panel = get_node_or_null("InspectModal")
@onready var modal_title_label: Label = get_node_or_null("InspectModal/ModalVBox/ModalHeader/ModalTitleLabel")
@onready var modal_content_label: Label = get_node_or_null("InspectModal/ModalVBox/ModalScroll/ModalContentLabel")
@onready var modal_close_top_btn: Button = get_node_or_null("InspectModal/ModalVBox/ModalHeader/ModalCloseTopBtn")
@onready var modal_confirm_btn: Button = get_node_or_null("InspectModal/ModalVBox/ModalFooter/ModalConfirmBtn")

# Post-it buttons and labels (8 sheets)
var postit_buttons: Array[Button] = []
var postit_labels: Array[Label] = []

const POSTITS: Array[Dictionary] = [
	{
		"required_note": "note_forensic_prep",
		"panel_title": "1. Forensic Image",
		"panel_preview": "สำเนาหลักฐาน\n- Read-only ไดรฟ์แยก\n- Chain of Custody\n[คลิกเพื่อ Inspect]",
		"detail_title": "แผ่นที่ 1: Forensic Image & Chain of Custody",
		"detail_content": "• Forensic Image คืออะไร?\nการทำสำเนาข้อมูลแบบ Bit-by-Bit จากดิสก์ต้นฉบับ โดยไม่เปิดไฟล์หรือแก้ไขข้อมูลบนเครื่องที่ติดมัลแวร์โดยตรง\n\n• เหตุผลที่ต้องใช้ไดรฟ์แยก (EV-DRIVE):\nป้องกันไม่ให้มัลแวร์เขียนทับข้อมูลหรือแพร่กระจาย และรักษา Chain of Custody (ห่วงโซ่การครอบครองพยานหลักฐานดิจิทัล) ให้มีความสมบูรณ์ถูกต้องตามหลักนิติวิทยาศาสตร์\n\n• ข้อควรระวัง:\nเครื่องที่ถูกโจมตีต้องตัดการเชื่อมต่อเครือข่ายทันที เพื่อไม่ให้ CloudSync ซิงค์ไฟล์ที่เสียหายขึ้นไประบบคลาวด์",
		"bg_color": Color(0.99, 0.93, 0.65) # Pastel Yellow
	},
	{
		"required_note": "note_isolation_logs",
		"panel_title": "2. เต่าดำ (Isolated)",
		"panel_preview": "ระบบแยกส่วน\n- ไม่ต่อเน็ต / ออฟไลน์\n- ป้องกันมัลแวร์แพร่\n[คลิกเพื่อ Inspect]",
		"detail_title": "แผ่นที่ 2: Isolated Environment (เต่าดำ)",
		"detail_content": "• ทำไมต้องใช้ 'เต่าดำ'?\nเป็นเครื่องโน้ตบุ๊กสำรองที่ไม่ต่ออินเทอร์เน็ต (Air-Gapped/Offline), ไม่ผูกบัญชีส่วนตัว และไม่มีไฟล์สำคัญ ทำให้มัลแวร์ไม่สามารถติดต่อ C2 Server หรือขโมยข้อมูลออกไปได้\n\n• หลักการ Sandbox / Isolation:\nการตรวจหลักฐานดิจิทัลต้องทำในระบบปิดที่ควบคุมได้ เพื่อความปลอดภัยสูงสุดของผู้ตรวจพิสูจน์และเครือข่าย",
		"bg_color": Color(0.85, 0.94, 0.99) # Pastel Blue
	},
	{
		"required_note": "note_isolation_logs",
		"panel_title": "3. MD5 Integrity",
		"panel_preview": "ลายนิ้วมือดิจิทัล\n- เทียบ Evidence Manifest\n- ยืนยันไฟล์แท้ 100%\n[คลิกเพื่อ Inspect]",
		"detail_title": "แผ่นที่ 3: MD5 Hash Integrity",
		"detail_content": "• ค่า Hash คืออะไร?\nเสมือน 'ลายนิ้วมือดิจิทัล' ของไฟล์ คำนวณด้วยฟังก์ชันคณิตศาสตร์ (เช่น MD5, SHA-256) ซึ่งหากข้อมูลในไฟล์เปลี่ยนไปแม้แต่บิตเดียว ค่า Hash จะเปลี่ยนไปทันที\n\n• การยืนยันความสมบูรณ์ (Integrity):\nนำค่า MD5 ที่คำนวณได้จากไฟล์บน EV-DRIVE ไปเทียบกับค่าใน Evidence_Manifest.txt หากตรงกัน แสดงว่าหลักฐานไม่ถูกดัดแปลงหรือเสียหายระหว่างนำส่ง",
		"bg_color": Color(0.85, 0.94, 0.99) # Pastel Blue
	},
	{
		"required_note": "note_isolation_logs",
		"panel_title": "4. Event Log & Typo",
		"panel_preview": "วิเคราะห์ไทม์ไลน์\n- 19:02:10 WINWORD\n- @universcity ปลอม\n[คลิกเพื่อ Inspect]",
		"detail_title": "แผ่นที่ 4: Event Log & Typosquatting",
		"detail_content": "• วิเคราะห์ Windows Event Log:\nEvent ID 4688 บันทึกเวลา 19:02:10 ที่ WINWORD.EXE ถูกเปิด และ 19:03:16 ที่ผู้ใช้กดยอมรับ 'Enable Content' จากนั้น 21:21:50 โปรเซสผิดปกติเริ่มทำงาน\n\n• เทคนิค Typosquatting:\nคนร้ายสะกดชื่อโดเมนให้คล้ายของจริงเพื่อหลอกเหยื่อ:\n- ของคนร้าย: @universcity.example (มีตัว 'c' เกินมา)\n- ของจริง: @university.example\nดังนั้นต้องสังเกตและตรวจเช็คการสะกดของอีเมลผู้ส่งทุกครั้ง!",
		"bg_color": Color(0.85, 0.94, 0.99) # Pastel Blue
	},
	{
		"required_note": "note_malware_payload",
		"panel_title": "5. Word Macro",
		"panel_preview": "โครงสร้างเอกสาร\n- โฟลเดอร์ word/\n- vbaProject.bin แฝง\n[คลิกเพื่อ Inspect]",
		"detail_title": "แผ่นที่ 5: Word Macro (vbaProject.bin)",
		"detail_content": "• ไฟล์ .docx คือ ZIP Archive:\nสามารถแตกไฟล์ออกมาดูโครงสร้างภายในได้\n\n• vbaProject.bin:\nไฟล์ไบนารีในโฟลเดอร์ word/ ซึ่งเป็นที่เก็บโค้ด VBA Macro ที่ทำงานอัตโนมัติเมื่อกด Enable Content\n\n• ข้อควรระวัง:\nห้ามกด 'Enable Content' หรือ 'Enable Editing' ในเอกสารที่ได้รับจากแหล่งที่ไม่น่าเชื่อถือเด็ดขาด!",
		"bg_color": Color(0.99, 0.88, 0.88) # Pastel Red/Pink
	},
	{
		"required_note": "note_malware_payload",
		"panel_title": "6. Obfuscation",
		"panel_preview": "ถอดรหัสพรางโค้ด\n- Office_Update_Helper\n- โหมด FILE_WIPE\n[คลิกเพื่อ Inspect]",
		"detail_title": "แผ่นที่ 6: Obfuscation (Base64/Hex) & FILE_WIPE",
		"detail_content": "• เทคนิค Obfuscation (การพรางโค้ด):\nคนร้ายซ่อนชื่อโปรเซสและคำสั่งด้วยการเข้ารหัส:\n- Base64: T2ZmaWNlX1VwZGF0ZV9IZWxwZXI= ถอดรหัสได้ 'Office_Update_Helper'\n- Hex: 46494C455F57495045 ถอดรหัสได้ 'FILE_WIPE'\n\n• พฤติกรรมของมัลแวร์:\nสคริปต์แฝงจะเขียนทับและทำลายโครงสร้างไฟล์เอกสารในโฟลเดอร์งานจนเปิดไม่ได้ (Wiper / Malicious Macro)",
		"bg_color": Color(0.99, 0.88, 0.88) # Pastel Red/Pink
	},
	{
		"required_note": "note_persistence_stop",
		"panel_title": "7. ตัด Persistence",
		"panel_preview": "ลำดับ Safe Mode\n- ปิด Task & Registry\n- ลบ Helper.dat 7 ขั้น\n[คลิกเพื่อ Inspect]",
		"detail_title": "แผ่นที่ 7: 7-Step Persistence Containment",
		"detail_content": "• ทำไมต้องมีขั้นตอนที่ถูกต้อง?\nหากไม่ตัดวงจรฝังตัวก่อน มัลแวร์จะทำงานซ้ำเมื่อเปิดเครื่องใหม่\n\n• ลำดับ 7 ขั้นตอนมาตรฐาน:\n1. บูตเข้า Safe Mode (ป้องกันเซอร์วิสแปลกปลอมรันอัตโนมัติ)\n2. สั่งหยุด Process มัลแวร์ (Office_Update_Helper)\n3. ปิด Scheduled Task ใน Task Scheduler\n4. ลบ Startup Registry Key (Run / RunOnce)\n5. ปิด Service มัลแวร์ใน msconfig / services.msc\n6. ลบไฟล์ไบนารีมัลแวร์ (Helper.dat)\n7. ตรวจสอบสถานะการเชื่อมต่อ Network และคงการ Isolate ไว้อยู่",
		"bg_color": Color(0.99, 0.92, 0.80) # Pastel Orange
	},
	{
		"required_note": "note_backup_recovery",
		"panel_title": "8. 3-2-1 Safe Backup",
		"panel_preview": "กฎสำรองข้อมูล\n- จุดกู้คืน 18:55\n- ปิด Cloud Sync ก่อน\n[คลิกเพื่อ Inspect]",
		"detail_title": "แผ่นที่ 8: 3-2-1 Backup & Safe Recovery",
		"detail_content": "• กฎสำรองข้อมูล 3-2-1:\n- สำเนาข้อมูลอย่างน้อย 3 ชุด\n- เก็บในสื่อบันทึกข้อมูลต่างชนิดกันอย่างน้อย 2 แบบ (เช่น SSD และ Cloud)\n- เก็บสำเนาไว้นอกสถานที่ (Off-site / Cloud) อย่างน้อย 1 แห่ง\n\n• จุดเวลากู้คืน (Recovery Point):\nต้องเลือกจุดเวลาก่อนที่มัลแวร์จะเริ่มทำงาน (เช่น 18:55 น. ก่อนเปิดไฟล์เวลา 19:02 น.)\n\n• ปิด Cloud Sync ชั่วคราว:\nก่อนกู้คืนต้องปิด Cloud Sync เพื่อไม่ให้ไฟล์ที่เสียหายบนเครื่องไปซิงค์ทับไฟล์ดีบน Cloud!",
		"bg_color": Color(0.88, 0.96, 0.88) # Pastel Green
	}
]

var _opened_frame: int = -1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	if close_button and not close_button.pressed.is_connected(close_board):
		close_button.pressed.connect(close_board)
	
	if pin_notes_button and not pin_notes_button.pressed.is_connected(_on_pin_notes_pressed):
		pin_notes_button.pressed.connect(_on_pin_notes_pressed)
	
	if modal_close_top_btn and not modal_close_top_btn.pressed.is_connected(close_inspect_modal):
		modal_close_top_btn.pressed.connect(close_inspect_modal)
	
	if modal_confirm_btn and not modal_confirm_btn.pressed.is_connected(close_inspect_modal):
		modal_confirm_btn.pressed.connect(close_inspect_modal)
	
	_collect_postit_nodes()
	_connect_postits()
	_decorate_schedule_board()
	refresh_board_notes()

func _make_push_pin(color: Color, pos: Vector2) -> Panel:
	var pin := Panel.new()
	pin.position = pos
	pin.size = Vector2(12, 12)
	pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.border_color = Color(1, 1, 1, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.shadow_color = Color(0, 0, 0, 0.42)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(1, 2)
	pin.add_theme_stylebox_override("panel", sb)
	return pin

func _make_washi_tape(color: Color, pos: Vector2, sz: Vector2, rot_deg: float) -> ColorRect:
	var tape := ColorRect.new()
	tape.position = pos
	tape.size = sz
	tape.rotation_degrees = rot_deg
	tape.color = color
	tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tape

func _decorate_schedule_board() -> void:
	if not board_area or board_area.has_node("BoardDecorations"):
		return

	# 1. Decorative corkboard accent strip, masking tape & push pins
	var deco := Control.new()
	deco.name = "BoardDecorations"
	deco.set_anchors_preset(Control.PRESET_FULL_RECT)
	deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board_area.add_child(deco)

	# Subtle warm underline beneath title
	var title_line := ColorRect.new()
	title_line.position = Vector2(204, 49)
	title_line.size = Vector2(214, 2)
	title_line.color = Color(0.45, 0.28, 0.14, 0.45)
	title_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deco.add_child(title_line)

	# Cute masking tape strips & push pins on both cards
	deco.add_child(_make_washi_tape(Color(0.98, 0.85, 0.42, 0.72), Vector2(104, 51), Vector2(64, 14), -3.0))
	deco.add_child(_make_push_pin(Color(0.88, 0.25, 0.25, 1.0), Vector2(130, 50)))
	deco.add_child(_make_push_pin(Color(0.22, 0.56, 0.92, 1.0), Vector2(264, 48)))
	deco.add_child(_make_push_pin(Color(0.22, 0.56, 0.92, 1.0), Vector2(582, 48)))
	deco.add_child(_make_washi_tape(Color(0.95, 0.68, 0.72, 0.65), Vector2(18, 286), Vector2(40, 12), 28.0))
	deco.add_child(_make_washi_tape(Color(0.66, 0.86, 0.78, 0.65), Vector2(564, 286), Vector2(42, 12), -24.0))

	# 2. Polish Left Panel (TodayDeadline) with crisp header pill & reminder note
	if today_deadline_panel:
		var old_day_lbl := today_deadline_panel.get_node_or_null("Label") as Label
		var old_rtl := today_deadline_panel.get_node_or_null("RichTextLabel") as RichTextLabel

		var badge := PanelContainer.new()
		badge.position = Vector2(38, 12)
		badge.size = Vector2(148, 25)
		var b_sb := StyleBoxFlat.new()
		b_sb.bg_color = Color(0.84, 0.24, 0.26, 0.95)
		b_sb.set_corner_radius_all(10)
		b_sb.content_margin_left = 8.0
		b_sb.content_margin_right = 8.0
		b_sb.content_margin_top = 1.0
		b_sb.content_margin_bottom = 1.0
		badge.add_theme_stylebox_override("panel", b_sb)
		var b_lbl := Label.new()
		b_lbl.text = "วันนี้ • เสาร์ 26 ธ.ค."
		b_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b_lbl.add_theme_font_override("font", FONT_THAI_BOLD)
		b_lbl.add_theme_font_size_override("font_size", 11)
		b_lbl.add_theme_color_override("font_color", Color(1, 1, 1, 1))
		badge.add_child(b_lbl)
		today_deadline_panel.add_child(badge)

		if old_day_lbl:
			old_day_lbl.position = Vector2(12, 34)
			old_day_lbl.size = Vector2(200, 56)
			old_day_lbl.text = "26th"
			old_day_lbl.add_theme_font_override("font", FONT_MONO)
			old_day_lbl.add_theme_font_size_override("font_size", 42)
			old_day_lbl.add_theme_color_override("font_color", Color(0.98, 0.99, 1.0, 1.0))

		var sep := ColorRect.new()
		sep.position = Vector2(16, 92)
		sep.size = Vector2(192, 1)
		sep.color = Color(1, 1, 1, 0.18)
		today_deadline_panel.add_child(sep)

		if old_rtl:
			old_rtl.position = Vector2(14, 96)
			old_rtl.size = Vector2(196, 106)
			old_rtl.bbcode_enabled = true
			old_rtl.scroll_active = false
			old_rtl.add_theme_font_override("normal_font", FONT_THAI_REG)
			old_rtl.add_theme_font_override("bold_font", FONT_THAI_BOLD)
			old_rtl.add_theme_font_size_override("normal_font_size", 12)
			old_rtl.add_theme_font_size_override("bold_font_size", 12)
			old_rtl.text = "[b][color=#fbbf24]รายการงานด่วน (Deadlines)[/color][/b]\n[color=#fca5a5]●[/color] 1. รายงาน Cyber [color=#fca5a5](พรุ่งนี้!)[/color]\n[color=#fdba74]●[/color] 2. พรีเซนต์กับเมษา 09:00\n[color=#fde047]●[/color] 3. Quiz รายสัปดาห์ (30 ธ.ค.)"

		var tip_btn := Button.new()
		tip_btn.name = "DailyQuoteButton"
		tip_btn.position = Vector2(10, 204)
		tip_btn.size = Vector2(204, 30)
		tip_btn.focus_mode = Control.FOCUS_NONE
		tip_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tip_btn.tooltip_text = "คำคมให้กำลังใจรายวัน (คลิกเพื่อเปลี่ยนข้อความ)"
		tip_btn.text = DAILY_QUOTES[_daily_quote_idx]
		tip_btn.clip_text = true
		var t_sb := StyleBoxFlat.new()
		t_sb.bg_color = Color(0.99, 0.94, 0.68, 0.96)
		t_sb.set_corner_radius_all(4)
		t_sb.content_margin_left = 6.0
		t_sb.content_margin_right = 6.0
		t_sb.content_margin_top = 3.0
		t_sb.content_margin_bottom = 3.0
		var t_sb_hover := t_sb.duplicate() as StyleBoxFlat
		t_sb_hover.bg_color = Color(1.0, 0.96, 0.76, 1.0)
		tip_btn.add_theme_stylebox_override("normal", t_sb)
		tip_btn.add_theme_stylebox_override("hover", t_sb_hover)
		tip_btn.add_theme_stylebox_override("pressed", t_sb_hover)
		tip_btn.add_theme_font_override("font", FONT_THAI_BOLD)
		tip_btn.add_theme_font_size_override("font_size", 11)
		tip_btn.add_theme_color_override("font_color", Color(0.32, 0.20, 0.04, 1.0))
		tip_btn.add_theme_color_override("font_hover_color", Color(0.24, 0.14, 0.02, 1.0))
		tip_btn.add_theme_color_override("font_pressed_color", Color(0.24, 0.14, 0.02, 1.0))
		tip_btn.pressed.connect(func() -> void:
			_daily_quote_idx = (_daily_quote_idx + 1) % DAILY_QUOTES.size()
			if is_instance_valid(_daily_quote_btn):
				_daily_quote_btn.text = DAILY_QUOTES[_daily_quote_idx]
			var gs = get_node_or_null("/root/GlobalSettings")
			if gs and gs.has_method("play_sfx"):
				gs.call("play_sfx", "page_turn", 0.06, 4.0)
		)
		_daily_quote_btn = tip_btn
		today_deadline_panel.add_child(tip_btn)

	# 3. Populate Right Whiteboard (MonthlySchedule) with a full December 2026 Wall Calendar!
	if monthly_schedule_panel:
		_build_monthly_calendar(monthly_schedule_panel)

	# 4. Soft custom front ambient lighting (replaces harsh 2D room PointLight2D bleed)
	_build_soft_board_lighting()

func _make_radial_glow(col_center: Color, col_mid: Color, pos: Vector2, sz: Vector2, mat: CanvasItemMaterial) -> TextureRect:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.46, 1.0])
	grad.colors = PackedColorArray([col_center, col_mid, Color(col_center.r, col_center.g, col_center.b, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 256
	tex.height = 256
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)

	var rect := TextureRect.new()
	rect.texture = tex
	rect.position = pos
	rect.size = sz
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.material = mat
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect

func _build_soft_board_lighting() -> void:
	if not board_area or board_area.has_node("BoardSoftLighting"):
		return
	var light_host := Control.new()
	light_host.name = "BoardSoftLighting"
	light_host.z_index = 12
	light_host.clip_contents = true
	light_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	light_host.set_anchors_preset(Control.PRESET_FULL_RECT)
	light_host.offset_left = 6.0
	light_host.offset_top = 6.0
	light_host.offset_right = -6.0
	light_host.offset_bottom = -6.0
	board_area.add_child(light_host)

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED

	# Gentle warm lamp glow from top-left (soft, non-blinding)
	light_host.add_child(_make_radial_glow(
		Color(1.0, 0.83, 0.54, 0.16),
		Color(1.0, 0.80, 0.48, 0.06),
		Vector2(-115, -110),
		Vector2(430, 340),
		add_mat
	))

	# Gentle cool monitor glow from top-right
	light_host.add_child(_make_radial_glow(
		Color(0.52, 0.80, 1.0, 0.13),
		Color(0.48, 0.76, 1.0, 0.05),
		Vector2(290, -105),
		Vector2(430, 340),
		add_mat
	))

	# Subtle warm top rim sheen across upper edge
	var rim_grad := Gradient.new()
	rim_grad.offsets = PackedFloat32Array([0.0, 1.0])
	rim_grad.colors = PackedColorArray([Color(1.0, 0.96, 0.88, 0.07), Color(1.0, 0.96, 0.88, 0.0)])
	var rim_tex := GradientTexture2D.new()
	rim_tex.gradient = rim_grad
	rim_tex.width = 64
	rim_tex.height = 64
	rim_tex.fill = GradientTexture2D.FILL_LINEAR
	rim_tex.fill_from = Vector2(0.5, 0.0)
	rim_tex.fill_to = Vector2(0.5, 1.0)
	var rim := TextureRect.new()
	rim.texture = rim_tex
	rim.set_anchors_preset(Control.PRESET_TOP_WIDE)
	rim.offset_bottom = 64.0
	rim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rim.stretch_mode = TextureRect.STRETCH_SCALE
	rim.material = add_mat
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	light_host.add_child(rim)

func _build_monthly_calendar(host: Panel) -> void:
	if host.has_node("CalendarRoot"):
		return
	var root_vb := VBoxContainer.new()
	root_vb.name = "CalendarRoot"
	root_vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_vb.offset_left = 0.0
	root_vb.offset_top = 0.0
	root_vb.offset_right = 0.0
	root_vb.offset_bottom = 0.0
	root_vb.add_theme_constant_override("separation", 0)
	host.add_child(root_vb)

	# Top red calendar banner
	var hdr := PanelContainer.new()
	hdr.custom_minimum_size = Vector2(0, 32)
	var h_sb := StyleBoxFlat.new()
	h_sb.bg_color = Color(0.76, 0.22, 0.24, 1.0)
	h_sb.corner_radius_top_left = 5
	h_sb.corner_radius_top_right = 5
	h_sb.content_margin_left = 18.0
	h_sb.content_margin_right = 18.0
	h_sb.content_margin_top = 4.0
	h_sb.content_margin_bottom = 4.0
	hdr.add_theme_stylebox_override("panel", h_sb)
	root_vb.add_child(hdr)

	var hdr_hb := HBoxContainer.new()
	hdr.add_child(hdr_hb)
	var month_th := Label.new()
	month_th.text = "📅 ปฏิทิน • ธันวาคม 2026"
	month_th.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	month_th.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	month_th.add_theme_font_override("font", FONT_THAI_BOLD)
	month_th.add_theme_font_size_override("font_size", 12)
	month_th.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	hdr_hb.add_child(month_th)

	var month_en := Label.new()
	month_en.text = "DEC 2026"
	month_en.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	month_en.add_theme_font_override("font", FONT_MONO)
	month_en.add_theme_font_size_override("font_size", 11)
	month_en.add_theme_color_override("font_color", Color(1.0, 0.88, 0.86, 0.95))
	hdr_hb.add_child(month_en)

	# Calendar body padding
	var body_m := MarginContainer.new()
	body_m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_m.add_theme_constant_override("margin_left", 8)
	body_m.add_theme_constant_override("margin_right", 8)
	body_m.add_theme_constant_override("margin_top", 5)
	body_m.add_theme_constant_override("margin_bottom", 6)
	root_vb.add_child(body_m)

	var body_vb := VBoxContainer.new()
	body_vb.add_theme_constant_override("separation", 3)
	body_m.add_child(body_vb)

	# Weekday labels row (Sun..Sat)
	var dow_grid := GridContainer.new()
	dow_grid.columns = 7
	dow_grid.add_theme_constant_override("h_separation", 3)
	body_vb.add_child(dow_grid)

	var dow_names: Array[String] = ["อา", "จ", "อ", "พ", "พฤ", "ศ", "ส"]
	for i: int in range(7):
		var dl := Label.new()
		dl.text = dow_names[i]
		dl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dl.add_theme_font_override("font", FONT_THAI_BOLD)
		dl.add_theme_font_size_override("font_size", 10)
		if i == 0:
			dl.add_theme_color_override("font_color", Color(0.80, 0.20, 0.22, 1.0))
		elif i == 6:
			dl.add_theme_color_override("font_color", Color(0.18, 0.42, 0.78, 1.0))
		else:
			dl.add_theme_color_override("font_color", Color(0.32, 0.34, 0.40, 1.0))
		dow_grid.add_child(dl)

	var dow_sep := ColorRect.new()
	dow_sep.custom_minimum_size = Vector2(0, 1)
	dow_sep.color = Color(0.82, 0.80, 0.76, 1.0)
	body_vb.add_child(dow_sep)

	# Dates grid (December 2026 starts on Tuesday -> 2 leading empty slots, 31 days -> 5 rows = 35 cells)
	var day_grid := GridContainer.new()
	day_grid.columns = 7
	day_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	day_grid.add_theme_constant_override("h_separation", 3)
	day_grid.add_theme_constant_override("v_separation", 3)
	body_vb.add_child(day_grid)

	var start_col: int = 2 # Tuesday (0=Sun, 1=Mon, 2=Tue)
	for cell_idx: int in range(35):
		var day_num: int = cell_idx - start_col + 1
		if day_num < 1 or day_num > 31:
			var blank := Control.new()
			blank.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			blank.size_flags_vertical = Control.SIZE_EXPAND_FILL
			day_grid.add_child(blank)
			continue

		var col: int = cell_idx % 7
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 26)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_override("font", FONT_THAI_BOLD if CALENDAR_EVENTS.has(day_num) else FONT_THAI_REG)
		btn.add_theme_font_size_override("font_size", 12)

		var cell_sb := StyleBoxFlat.new()
		cell_sb.set_corner_radius_all(5)
		cell_sb.content_margin_left = 2.0
		cell_sb.content_margin_right = 2.0
		cell_sb.content_margin_top = 1.0
		cell_sb.content_margin_bottom = 1.0

		if day_num == 26:
			btn.text = "26"
			btn.tooltip_text = str(CALENDAR_EVENTS[26]["note"])
			btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			cell_sb.bg_color = Color(0.14, 0.45, 0.88, 1.0)
			btn.add_theme_color_override("font_color", Color(1, 1, 1, 1))
			btn.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
		elif day_num == 27:
			btn.text = "27!"
			btn.tooltip_text = str(CALENDAR_EVENTS[27]["note"])
			btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			cell_sb.bg_color = Color(0.84, 0.18, 0.20, 1.0)
			btn.add_theme_color_override("font_color", Color(1, 1, 1, 1))
			btn.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
		elif CALENDAR_EVENTS.has(day_num):
			var ev_col: Color = CALENDAR_EVENTS[day_num]["color"]
			btn.text = "%d•" % day_num
			btn.tooltip_text = str(CALENDAR_EVENTS[day_num]["note"])
			btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			cell_sb.bg_color = Color(ev_col.r, ev_col.g, ev_col.b, 0.18)
			cell_sb.border_color = ev_col
			cell_sb.set_border_width_all(1)
			btn.add_theme_color_override("font_color", ev_col.darkened(0.25))
			btn.add_theme_color_override("font_hover_color", ev_col.darkened(0.35))
		else:
			btn.text = str(day_num)
			cell_sb.bg_color = Color(0.93, 0.92, 0.89, 0.72) if day_num < 26 else Color(1.0, 1.0, 1.0, 0.88)
			var txt_col: Color = Color(0.55, 0.55, 0.58, 0.85) if day_num < 26 else Color(0.18, 0.20, 0.25, 1.0)
			if col == 0 and day_num >= 26:
				txt_col = Color(0.76, 0.22, 0.24, 1.0)
			elif col == 6 and day_num >= 26:
				txt_col = Color(0.18, 0.42, 0.78, 1.0)
			btn.add_theme_color_override("font_color", txt_col)
			btn.add_theme_color_override("font_hover_color", txt_col)

		var hover_sb := cell_sb.duplicate() as StyleBoxFlat
		hover_sb.bg_color = cell_sb.bg_color.darkened(0.08)
		btn.add_theme_stylebox_override("normal", cell_sb)
		btn.add_theme_stylebox_override("hover", hover_sb)
		btn.add_theme_stylebox_override("pressed", hover_sb)
		if CALENDAR_EVENTS.has(day_num):
			var note_txt: String = str(CALENDAR_EVENTS[day_num]["note"])
			btn.pressed.connect(func() -> void:
				if is_instance_valid(_calendar_note_label):
					_calendar_note_label.text = "📌 " + note_txt
				var gs = get_node_or_null("/root/GlobalSettings")
				if gs and gs.has_method("play_ui_click"):
					gs.call("play_ui_click")
			)
		day_grid.add_child(btn)

	# Bottom calendar legend / interactive event note strip
	var foot := PanelContainer.new()
	foot.custom_minimum_size = Vector2(0, 26)
	var f_sb := StyleBoxFlat.new()
	f_sb.bg_color = Color(0.92, 0.90, 0.86, 1.0)
	f_sb.set_corner_radius_all(4)
	f_sb.content_margin_left = 8.0
	f_sb.content_margin_right = 8.0
	f_sb.content_margin_top = 2.0
	f_sb.content_margin_bottom = 2.0
	foot.add_theme_stylebox_override("panel", f_sb)
	body_vb.add_child(foot)

	_calendar_note_label = Label.new()
	_calendar_note_label.text = "🔵 26 วันนี้   🔴 27 ส่งรายงาน Cyber!   🟡 30 Quiz"
	_calendar_note_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_calendar_note_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_calendar_note_label.clip_text = true
	_calendar_note_label.add_theme_font_override("font", FONT_THAI_BOLD)
	_calendar_note_label.add_theme_font_size_override("font_size", 11)
	_calendar_note_label.add_theme_color_override("font_color", Color(0.24, 0.22, 0.20, 1.0))
	foot.add_child(_calendar_note_label)

func _collect_postit_nodes() -> void:
	postit_buttons.clear()
	postit_labels.clear()
	for i in range(8):
		var btn = get_node_or_null("BoardArea/NoteArea/PostIt_%d" % i) as Button
		if not btn:
			# Fallback if named differently
			btn = find_child("PostIt_%d" % i, true, false) as Button
		if btn:
			postit_buttons.append(btn)
			var lbl = btn.get_node_or_null("Label") as Label
			if not lbl:
				lbl = btn.find_child("Label", true, false) as Label
			postit_labels.append(lbl)

func _connect_postits() -> void:
	for i in range(postit_buttons.size()):
		var btn: Button = postit_buttons[i]
		var idx: int = i
		if btn and not btn.pressed.is_connected(_on_postit_clicked.bind(idx)):
			btn.pressed.connect(_on_postit_clicked.bind(idx))

func is_postit_unlocked(index: int) -> bool:
	if index < 0 or index >= POSTITS.size():
		return false
	var required: String = POSTITS[index]["required_note"]
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and "pinned_notes" in inv:
		return inv.pinned_notes.has(required)
	return false

func refresh_board_notes() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	var pinned_list: Array = []
	if inv and "pinned_notes" in inv:
		pinned_list = inv.pinned_notes

	# Update Pin button visibility / state
	if pin_notes_button:
		var has_inventory_notes: bool = false
		if inv and "slots" in inv:
			for s: Dictionary in inv.slots:
				if not s.is_empty() and String(s.get("id", "")).begins_with("note_"):
					has_inventory_notes = true
					break
		pin_notes_button.visible = has_inventory_notes

	for i in range(POSTITS.size()):
		if i >= postit_buttons.size() or i >= postit_labels.size():
			continue
		var btn: Button = postit_buttons[i]
		var lbl: Label = postit_labels[i]
		if not btn or not lbl:
			continue

		var postit_data: Dictionary = POSTITS[i]
		var is_unlocked: bool = pinned_list.has(postit_data["required_note"])

		if is_unlocked:
			# Apply active pastel sticky note style
			var style: StyleBoxFlat = StyleBoxFlat.new()
			style.bg_color = postit_data["bg_color"]
			style.border_color = Color(0.42, 0.35, 0.25, 0.85)
			style.border_width_left = 0
			style.border_width_top = 0
			style.border_width_right = 0
			style.border_width_bottom = 0
			style.corner_radius_top_left = 0
			style.corner_radius_top_right = 0
			style.corner_radius_bottom_right = 0
			style.corner_radius_bottom_left = 0
			style.shadow_color = Color(0, 0, 0, 0.3)
			style.shadow_size = 2
			style.content_margin_left = 4.0
			style.content_margin_top = 3.0
			style.content_margin_right = 4.0
			style.content_margin_bottom = 3.0
			btn.add_theme_stylebox_override("normal", style)
			btn.add_theme_stylebox_override("hover", style)
			btn.add_theme_stylebox_override("pressed", style)

			lbl.text = "%s\n%s" % [postit_data["panel_title"], postit_data["panel_preview"]]
			lbl.add_theme_color_override("font_color", Color(0.12, 0.08, 0.04, 1.0))
			btn.tooltip_text = "คลิกเพื่อเปิดอ่านสรุปองค์ความรู้ละเอียด"
		else:
			# Faded / Locked placeholder
			var style: StyleBoxFlat = StyleBoxFlat.new()
			style.bg_color = Color(0.55, 0.50, 0.42, 0.35)
			style.border_color = Color(0.45, 0.40, 0.32, 0.5)
			style.border_width_left = 0
			style.border_width_top = 0
			style.border_width_right = 0
			style.border_width_bottom = 0
			style.corner_radius_top_left = 0
			style.corner_radius_top_right = 0
			style.corner_radius_bottom_right = 0
			style.corner_radius_bottom_left = 0
			style.content_margin_left = 4.0
			style.content_margin_top = 3.0
			style.content_margin_right = 4.0
			style.content_margin_bottom = 3.0
			btn.add_theme_stylebox_override("normal", style)
			btn.add_theme_stylebox_override("hover", style)
			btn.add_theme_stylebox_override("pressed", style)

			lbl.text = "[ ช่องว่างแปะโน้ต ]\n\n(สืบสวนหาหลักฐาน\nเพื่อปลดล็อก)"
			lbl.add_theme_color_override("font_color", Color(0.35, 0.28, 0.22, 0.6))
			btn.tooltip_text = "ยังไม่มีโน้ตแปะในช่องนี้ (สืบสวนเพื่อรวบรวมโน้ต)"

func _on_postit_clicked(index: int) -> void:
	if not is_postit_unlocked(index):
		return
	var postit_data: Dictionary = POSTITS[index]
	open_inspect_modal(postit_data["detail_title"], postit_data["detail_content"])

func open_inspect_modal(title_text: String, content_text: String) -> void:
	if not inspect_modal:
		return
	if modal_title_label:
		modal_title_label.text = title_text
	if modal_content_label:
		modal_content_label.text = content_text
	inspect_modal.show()

func close_inspect_modal() -> void:
	if inspect_modal:
		inspect_modal.hide()

func _on_pin_notes_pressed() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and inv.has_method("pin_all_inventory_notes_to_board"):
		inv.pin_all_inventory_notes_to_board()
	refresh_board_notes()

func open_board() -> void:
	_opened_frame = Engine.get_process_frames()
	var gs = get_node_or_null("/root/GlobalSettings")
	if gs and gs.has_method("play_sfx"):
		gs.call("play_sfx", "paper_rustle", 0.05, 4.0)
	
	# Automatically pin any knowledge notes held in inventory upon opening board!
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and inv.has_method("pin_all_inventory_notes_to_board"):
		inv.pin_all_inventory_notes_to_board()
	
	close_inspect_modal()
	refresh_board_notes()
	show()
	
	# Stop player movement while reviewing board
	var player = get_tree().root.find_child("Player", true, false)
	if player and player.has_method("set_movement_enabled"):
		player.set_movement_enabled(false)

func close_board() -> void:
	var gs = get_node_or_null("/root/GlobalSettings")
	if gs and gs.has_method("play_sfx"):
		gs.call("play_sfx", "page_turn", 0.05, 3.0)
	close_inspect_modal()
	hide()
	var player = get_tree().root.find_child("Player", true, false)
	if player and player.has_method("set_movement_enabled"):
		player.set_movement_enabled(true)
	closed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if Engine.get_process_frames() == _opened_frame:
		return

	# Handle Inspect Modal dismissal first
	if inspect_modal and inspect_modal.visible:
		if event.is_action_pressed("Exit") or (event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_Q or event.keycode == KEY_ESCAPE or event.keycode == KEY_SPACE or event.keycode == KEY_ENTER)):
			close_inspect_modal()
			get_viewport().set_input_as_handled()
			return

	# Handle board closing
	if event.is_action_pressed("Exit") or (event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_Q or event.keycode == KEY_ESCAPE or event.keycode == KEY_SPACE or event.keycode == KEY_ENTER)):
		close_board()
		get_viewport().set_input_as_handled()
