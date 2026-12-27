extends BaseClickSelectPuzzle

const SPOOFED_EMAIL: String = "mesasohot.sukj@universcity.example"
const SPOOFED_DOMAIN: String = "universcity.example"

@onready var entries: ItemList = $Panel/Content/Entries
@onready var feedback_label: Label = $Panel/Content/FeedbackLabel

func _ready() -> void:
	hint_tier_1 = "สังเกตชื่อผู้ส่งและชื่อโดเมนของแต่ละไฟล์ใน Drive ว่ามีตัวสะกดใดผิดปกติ"
	hint_tier_2 = "ระวังเทคนิค Typosquatting ที่สะกดคำว่า 'university' ผิด หรืออีเมลที่ไม่ใช่ของมหาวิทยาลัยจริง"
	hint_tier_3 = "คลิกเลือกบรรทัด Report_Final.docx ที่ส่งมาจาก mesasohot.sukj@universcity.example (สะกด universcity มีตัว c เกินมา)"
	super._ready()
	_add_entry(
		"18:54 | Network_Diagram.png | mesa.sukj@university.example | Normal",
		"network_diagram",
		"mesa.sukj@university.example"
	)
	_add_entry(
		"18:56 | Research_Data.xlsx | mesa.sukj@university.example | Normal",
		"research_data",
		"mesa.sukj@university.example"
	)
	_add_entry(
		"18:58 | Report_Final.docx | mesasohot.sukj@universcity.example | Macro-enabled",
		"report_final",
		SPOOFED_EMAIL
	)
	entries.item_selected.connect(_on_entry_selected)

func start_puzzle() -> void:
	super.start_puzzle()
	if not is_resolved and entries:
		entries.deselect_all()
		entries.mouse_filter = Control.MOUSE_FILTER_STOP

func _add_entry(label: String, option_id: String, sender_email: String) -> void:
	var index: int = entries.add_item(label)
	entries.set_item_metadata(index, {
		"selected_email": sender_email,
		"domain_checked": sender_email.get_slice("@", 1),
		"file_name": option_id
	})

func _on_entry_selected(index: int) -> void:
	mark_decision_started()
	var metadata: Dictionary = entries.get_item_metadata(index)
	submit_selection(StringName(metadata["file_name"]), metadata)

func on_solve_success() -> void:
	feedback_label.text = "[OK] ถูกต้อง: พบโดเมนปลอมแปลง %s (สะกดผิดจาก university.example)" % SPOOFED_DOMAIN
	for i: int in range(entries.item_count):
		entries.set_item_disabled(i, true)
	entries.mouse_filter = Control.MOUSE_FILTER_IGNORE

func on_solve_failed() -> void:
	feedback_label.text = "X ไฟล์นี้มาจากโดเมนจริง (@university.example) สังเกตตัวสะกดโดเมนที่ต่างออกไป (กด [H] เพื่อดูคำใบ้)"
