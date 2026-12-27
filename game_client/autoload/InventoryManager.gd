# res://autoload/InventoryManager.gd
extends Node

## ระบบ Inventory สำหรับผู้เล่น (Player Item Inventory)
## - จัดเก็บไอเทมได้สูงสุด 3 ช่อง (Slot 0=ปุ่ม 1, Slot 1=ปุ่ม 2, Slot 2=ปุ่ม 3)
## - ไอเทมที่หยิบก่อนจะอยู่ช่องเลขน้อยกว่า
## - กดเลข 1, 2, 3 เพื่อสลับเลือกไอเทม
## - กดเลขเดิมซ้ำ หรือกดปุ่ม V เพื่อไม่ถือไอเทมชิ้นใดเลย

signal slot_selected(slot_index: int, item_data: Dictionary)
signal item_added(slot_index: int, item_data: Dictionary)
signal item_removed(slot_index: int, item_data: Dictionary)
signal inventory_updated()
signal visibility_changed(is_visible: bool)
signal panel_items_updated()
signal panel_item_added(item_data: Dictionary)

const MAX_SLOTS: int = 3
const FIELD_MANUAL_ID: String = "field_manual"

const PANEL_ITEM_CATALOG: Dictionary = {
	"field_manual": {
		"title": "คู่มือภาคสนาม (Forensic Field Manual)",
		"category": "คู่มืออ้างอิง",
		"icon_path": "res://assets/Icon32x32/book.png",
		"ability": "เปิดอ่านอ้างอิงคำสั่งตรวจ MD5 Hash, วิธีดู Event Log, โดเมนปลอม Typosquatting, โครงสร้างไฟล์ .docx และกฎ 3-2-1 ได้ตลอดทั้งเกมผ่านปุ่ม [Tab]",
		"body": "สรุปหลักการตรวจพิสูจน์หลักฐานดิจิทัลสำหรับเมย์:\n• Chain of Custody & MD5: ใช้คำสั่ง certutil -hashfile <ชื่อไฟล์> MD5 เพื่อเทียบลายนิ้วมือดิจิทัลกับ Manifest ว่าไม่ถูกดัดแปลง\n• วิเคราะห์ไทม์ไลน์ (Event Log): หาเวลาเริ่มต้นที่โปรเซสผิดปกติ (เช่น WINWORD.EXE) ถูกเปิดและรันสคริปต์\n• โดเมนปลอม (Typosquatting): ตรวจตัวสะกดอีเมลผู้ส่งทีละตัวอักษร ระวังตัวอักษรเกินหรือคล้ายกัน\n• โครงสร้าง .docx & การถอดรหัส: ไฟล์ .docx เป็นแพ็กเกจ ZIP (โฟลเดอร์ word/ อาจซ่อนไฟล์ Macro เช่น vbaProject.bin) และโค้ดพรางตัวมักใช้ Base64 (ลงท้าย =) หรือ Hex (0-9 A-F เป็นคู่)\n• กักกัน & กู้คืน 3-2-1: หากลบจุดฝังตัวไม่ได้ในโหมดปกติให้เข้า Safe Mode, ปิด Scheduled Task ก่อนลบไฟล์, และกู้เวอร์ชันสะอาดก่อนเวลาเกิดเหตุโดยปิด Cloud Auto-Sync"
	},
	"board_checklist": {
		"title": "ตารางงาน & เช็กลิสต์ฉุกเฉินบนบอร์ด",
		"category": "ตารางงานบนบอร์ด",
		"icon_path": "res://assets/Icon32x32/doc.png",
		"ability": "เตือนลำดับงานกลุ่มและขั้นตอนรับมือเบื้องต้นเมื่อคอมรวน (ตัด Wi-Fi, หยุด Cloud Auto-Sync, เช็ก Event Viewer & ประวัติ GG Disk)",
		"body": "กระดาษโน้ตที่เมย์ปักหมุดไว้บนกระดานวางแผนงาน (NoteBoard):\n1. ปั่นรายงานกลุ่ม Report_Final.docx ส่งเมษาให้ทันก่อนเดดไลน์พรุ่งนี้เช้า\n2. [โน้ตกันพลาดจากคาบเรียน Cyber] ถ้าเปิดไฟล์แล้วคอมรวนหรือสงสัยติดมัลแวร์:\n   • ตัด Wi-Fi และกดหยุด Cloud Auto-Sync ใน GG Disk ทันที เพื่อไม่ให้ไฟล์เสียซิงค์ขึ้นไปทับงานบนคลาวด์!\n   • ลองเปิดดู Event Viewer และประวัติ Activity ใน GG Disk เพื่อจดจำเวลาเกิดเหตุไว้ก่อน"
	},
	"march_card": {
		"title": "นามบัตรพี่มาร์ช (ชมรม Cybersecurity)",
		"category": "ข้อมูลติดต่อ",
		"icon_path": "res://assets/Icon32x32/dialogue_page.png",
		"ability": "ใช้ปลดล็อกปุ่ม '📞 โทรปรึกษาพี่มาร์ช' ในหน้าต่างกระเป๋า [Tab] หลังจากสำรวจเบาะแสในห้องและตรวจเช็กไอเทมครบแล้ว",
		"body": "นามบัตรรุ่นพี่ชมรม Cybersecurity มหาวิทยาลัย (สอดคั่นไว้บนชั้นหนังสือ):\n• ชื่อ: พี่มาร์ช (March) — ประธานฝ่าย Incident Response & Digital Forensics\n• เบอร์ติดต่อฉุกเฉิน: 089-XXX-XXXX (สายด่วนให้คำปรึกษาสมาชิกชมรม)\n• หมายเหตุ: รุ่นพี่ใจดีที่เคยสอนเมย์ใช้โน้ตบุ๊กสืบสวนของชมรม โทรปรึกษาได้เมื่อเกิดเหตุฉุกเฉินทางไซเบอร์"
	},
	"room_note": {
		"title": "ตารางงาน & เช็กลิสต์ฉุกเฉินบนบอร์ด",
		"category": "ตารางงานบนบอร์ด",
		"icon_path": "res://assets/Icon32x32/doc.png",
		"ability": "เตือนลำดับงานกลุ่มและขั้นตอนรับมือเบื้องต้นเมื่อคอมรวน (ตัด Wi-Fi, หยุด Cloud Auto-Sync, เช็ก Event Viewer & ประวัติ GG Disk)",
		"body": "กระดาษโน้ตที่เมย์ปักหมุดไว้บนกระดานวางแผนงาน (NoteBoard):\n1. ปั่นรายงานกลุ่ม Report_Final.docx ส่งเมษาให้ทันก่อนเดดไลน์พรุ่งนี้เช้า\n2. [โน้ตกันพลาดจากคาบเรียน Cyber] ถ้าเปิดไฟล์แล้วคอมรวนหรือสงสัยติดมัลแวร์:\n   • ตัด Wi-Fi และกดหยุด Cloud Auto-Sync ใน GG Disk ทันที เพื่อไม่ให้ไฟล์เสียซิงค์ขึ้นไปทับงานบนคลาวด์!\n   • ลองเปิดดู Event Viewer และประวัติ Activity ใน GG Disk เพื่อจดจำเวลาเกิดเหตุไว้ก่อน"
	},
	"taodam_notebook": {
		"title": "โน้ตบุ๊กชมรม 'เต่าดำ' (Isolated Forensic Lab)",
		"category": "เครื่องมือสืบสวน",
		"icon_path": "res://assets/Icon32x32/computer.png",
		"ability": "ใช้เปิดวิเคราะห์หลักฐานจากแฟลชไดรฟ์ EV-01 ด้วยเครื่องมือ CMD, Inspector และ Decoder ในสภาพแวดล้อมปิด (Isolated) 100%",
		"body": "โน้ตบุ๊กภาคสนามประจำชมรม Cybersecurity ('เต่าดำ'):\n• ติดตั้งเครื่องมือตรวจพิสูจน์หลักฐานดิจิทัลครบชุด (CMD Hash, Inspector ส่องโครงสร้างไฟล์/Log และ Decoder ถอดรหัส)\n• ทำงานในสภาพแวดล้อม Isolated (ตัดขาดจากอินเทอร์เน็ตและเครือข่ายภายนอกถาวร ไม่ผูกบัญชีส่วนตัว) เพื่อป้องกันไม่ให้มัลแวร์เล็ดลอดออกไปแพร่กระจายหรือติดต่อเซิร์ฟเวอร์คนร้ายได้"
	},
	"ev_drive": {
		"title": "แฟลชไดรฟ์หลักฐาน EV-01 (Read-Only)",
		"category": "อุปกรณ์หลักฐาน",
		"icon_path": "res://assets/Icon32x32/disk.png",
		"ability": "ใช้คัดลอก Forensic Image แบบอ่านอย่างเดียว (Read-Only) จากคอมหลักของเมย์ เพื่อนำไปตรวจบนโน้ตบุ๊ก 'เต่าดำ' โดยไม่ทำหลักฐานต้นฉบับเสียหาย",
		"body": "แฟลชไดรฟ์เปล่า EV-DRIVE (E:) พร้อมสวิตช์ป้องกันการเขียนทับ (Write-Blocker / Read-Only) สำหรับทำสำเนาไฟล์ต้องสงสัยและไฟล์ Log ไปวิเคราะห์บนเครื่องแยกส่วนตามหลัก Chain of Custody"
	}
}

## One-way investigation progression phase
## 0 = Before TaoDam (Scene 4 initial)
## 1 = Investigating on TaoDam (Scene 5 & 6)
## 2 = TaoDam investigation done (Returned to bedroom in Scene 4 to pin notes and go to PC)
## 3 = Recovery & Post-test in Scene 7
var investigation_phase: int = 0
var pinned_notes: Array[String] = []
var playground_state: PlaygroundSessionState = PlaygroundSessionState.new()

## รายการ note_id ของโน้ตความรู้ที่ผู้เล่นถืออยู่ในกระเป๋าขณะนี้
var knowledge_notes: Array[String]:
	get:
		var held: Array[String] = []
		for slot in slots:
			if not slot.is_empty():
				var item_id: String = slot.get("id", "")
				if item_id.begins_with("note_"):
					held.append(item_id)
		return held

const KNOWLEDGE_NOTES: Dictionary = {
	"note_forensic_prep": {
		"name": "โน้ต #1: การเก็บสำเนาหลักฐาน",
		"short_title": "Forensic Image",
		"description": "บันทึกการทำ Forensic Image แบบ Read-only ลงแฟลชไดรฟ์แยก",
		"summary": "• คัดลอกไฟล์หลักฐานแบบ Read-Only ลงไดรฟ์แยก (EV-DRIVE)\n• ไม่แก้ไขหรือเปิดไฟล์ต้นฉบับบนเครื่องที่ติดเชื้อโดยตรง (Chain of Custody)"
	},
	"note_isolation_logs": {
		"name": "โน้ต #2: การแยกเครื่องวิเคราะห์ (Isolation)",
		"short_title": "Isolation & Logs",
		"description": "บันทึกการตัดเน็ตและเตรียมเครื่องวิเคราะห์แยกส่วน (เต่าดำ)",
		"summary": "• ตัดการเชื่อมต่อ Wi-Fi / LAN และระงับ Cloud Auto-Sync ทันที\n• ยืนยันว่าเครื่องวิเคราะห์ไม่ผูกบัญชีส่วนตัวและไม่มีไฟล์สำคัญตกค้าง"
	},
	"note_malware_payload": {
		"name": "โน้ต #3: โครงสร้างมาโคร & เพย์โหลด",
		"short_title": "Macro & Payload",
		"description": "บันทึกการตรวจ Hash, Log, Typosquatting และการถอดรหัส Base64/Hex",
		"summary": "• เทียบ MD5 Hash + Event Log (19:02) + โดเมนปลอม @universcity.example\n• พบ word/vbaProject.bin และถอดรหัส Base64/Hex ได้ Office_Update_Helper (FILE_WIPE)"
	},
	"note_persistence_stop": {
		"name": "โน้ต #4: การตัดวงจรฝังตัว (Persistence)",
		"short_title": "Persistence Stop",
		"description": "บันทึกขั้นตอนหยุดการรันซ้ำ 7 ขั้นตอนใน Safe Mode",
		"summary": "• บูตเข้า Safe Mode เพื่อหยุดโปรเซสแฝงก่อนลบ Scheduled Task & Helper\n• ตรวจสอบว่าหยุดทำงานสนิทและปิด Cloud Sync ก่อนกู้คืนไฟล์"
	},
	"note_backup_recovery": {
		"name": "โน้ต #5: กฎสำรองข้อมูล 3-2-1",
		"short_title": "3-2-1 Backup",
		"description": "บันทึกกฎสำรองข้อมูล 3-2-1 และการเลือกจุดกู้คืนก่อนเกิดเหตุ",
		"summary": "• เก็บสำเนา 3 ชุด บนสื่อ 2 ชนิด และแยกนอกสถานที่ 1 แห่ง\n• กู้คืนเวอร์ชันก่อนเวลาเกิดเหตุ (18:55) ลงไดรฟ์แยกโดยระงับ Auto-Sync"
	}
}

var _pencil_sfx_player: AudioStreamPlayer = null
var _paper_pin_player: AudioStreamPlayer = null

# ช่องเก็บไอเทม: Array ขนาด MAX_SLOTS เก็บ Dictionary ของแต่ละไอเทม (หรือ {} ถ้าว่าง)
# โครงสร้างของ Dictionary:
# {
#   "id": "ev_drive",
#   "name": "EV Drive",
#   "icon": Texture2D,
#   "description": "Flash drive containing evidence"
# }
var slots: Array[Dictionary] = []

# ช่องที่กำลังเลือกอยู่ (-1 = ไม่ได้เลือก / ไม่ถือของชิ้นใดเลย)
var selected_slot: int = -1

# สถานะการเปิด/ปิดแสดงผล Inventory (ซ่อนเมื่อไม่ได้อยู่ใน Playground เช่น ตอนใช้คอม)
var is_visible: bool = true:
	set(value):
		if is_visible != value:
			is_visible = value
			visibility_changed.emit(is_visible)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_init_slots()
	ensure_field_manual()

func _init_slots() -> void:
	slots.clear()
	for i in range(MAX_SLOTS):
		slots.append({})

## เพิ่มไอเทมเข้ากระเป๋า:
## ไอเทมที่หยิบก่อนจะเข้าช่องเลขน้อยกว่าเสมอ (Slot 0 = [1], Slot 1 = [2], Slot 2 = [3])
## คืนค่า slot_index ที่เก็บได้ (0..2) หรือ -1 ถ้ากระเป๋าเต็ม
func add_item(item_id: String, item_name: String = "", icon: Texture2D = null, description: String = "") -> int:
	if item_id.is_empty():
		return -1

	# 1. หากมีไอเทมนี้อยู่ในกระเป๋าแล้ว ไม่เพิ่มซ้ำ และคืนตำแหน่งเดิม
	for i in range(MAX_SLOTS):
		if not slots[i].is_empty() and slots[i].get("id", "") == item_id:
			return i

	# 2. หาช่องว่างที่มี index ต่ำที่สุด (เลขน้อยกว่า)
	for i in range(MAX_SLOTS):
		if slots[i].is_empty():
			var default_icon: Texture2D = icon
			if not default_icon:
				if "disk" in item_id or "drive" in item_id or "usb" in item_id:
					default_icon = load("res://assets/Icon32x32/disk.png")
				elif "note" in item_id or "book" in item_id:
					default_icon = load("res://assets/Icon32x32/book.png")
				else:
					default_icon = load("res://assets/Icon32x32/item.png")

			var data: Dictionary = {
				"id": item_id,
				"name": item_name if not item_name.is_empty() else item_id.capitalize(),
				"icon": default_icon,
				"description": description
			}
			slots[i] = data
			item_added.emit(i, data)
			inventory_updated.emit()
			add_panel_item(item_id, str(data["name"]), "ไอเทมหลักฐาน", description, "", true)
			print("[InventoryManager] Item added: %s at slot %d" % [item_id, i + 1])
			return i

	print("[InventoryManager] Inventory is full (%d/%d slots)" % [MAX_SLOTS, MAX_SLOTS])
	return -1

## เลือกช่องไอเทม (slot_index: 0=เลข 1, 1=เลข 2, 2=เลข 3)
## หากกดเลขเดิมซ้ำ จะยกเลิกการเลือก (ไม่ถือของชิ้นใดเลย)
func select_slot(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= MAX_SLOTS:
		return

	if selected_slot == slot_index:
		# กดเลขเดิมซ้ำ -> ไม่ถือของชิ้นใดเลย
		deselect()
	else:
		selected_slot = slot_index
		var active_item: Dictionary = get_active_item()
		slot_selected.emit(selected_slot, active_item)
		inventory_updated.emit()
		print("[InventoryManager] Selected slot: %d (%s)" % [slot_index + 1, active_item.get("name", "Empty")])

## ไม่ถือของชิ้นใดเลย (กด V หรือเรียกใช้โดยตรง)
func deselect() -> void:
	if selected_slot != -1:
		selected_slot = -1
		slot_selected.emit(-1, {})
		inventory_updated.emit()
		print("[InventoryManager] Deselected: Holding nothing")

## ข้อมูลไอเทมในช่องที่กำลังเลือกอยู่ (หรือ {} ถ้าไม่ได้เลือก)
func get_active_item() -> Dictionary:
	if selected_slot >= 0 and selected_slot < MAX_SLOTS:
		return slots[selected_slot]
	return {}

## ID ของไอเทมที่กำลังถืออยู่ (หรือ "" ถ้าไม่ได้เลือก)
func get_active_item_id() -> String:
	return get_active_item().get("id", "")

## ตรวจสอบว่ามีไอเทมตาม ID ในกระเป๋าหรือไม่
func has_item(item_id: String) -> bool:
	for slot in slots:
		if not slot.is_empty() and slot.get("id", "") == item_id:
			return true
	return false

## ตรวจสอบว่าผู้เล่นได้รับโน้ตนี้แล้วหรือไม่ (ทั้งในกระเป๋าหรือแปะบนกระดานแล้ว)
func has_knowledge_note(note_id: String) -> bool:
	if pinned_notes.has(note_id):
		return true
	return has_item(note_id)

## นำไอเทมออกจากกระเป๋า
func remove_item(item_id: String) -> bool:
	for i in range(MAX_SLOTS):
		if not slots[i].is_empty() and slots[i].get("id", "") == item_id:
			var removed_data: Dictionary = slots[i]
			slots[i] = {}
			if selected_slot == i:
				deselect()
			item_removed.emit(i, removed_data)
			inventory_updated.emit()
			print("[InventoryManager] Item removed: %s from slot %d" % [item_id, i + 1])
			return true
	return false

## ล้างของทั้งหมดในกระเป๋า
func clear() -> void:
	_init_slots()
	deselect()
	investigation_phase = 0
	pinned_notes.clear()
	if playground_state:
		playground_state.reset()
	ensure_field_manual()
	inventory_updated.emit()
	panel_items_updated.emit()

# ---------------------------------------------------------------------------
# Unified 3-Tab Panel Items API (Issue #25 / V2-01)
# ---------------------------------------------------------------------------
func ensure_field_manual() -> void:
	if not playground_state:
		return
	if not playground_state.has_panel_item(FIELD_MANUAL_ID):
		add_panel_item(FIELD_MANUAL_ID, "", "", "", "", false)

func add_panel_item(
	item_id: String,
	title: String = "",
	category: String = "หลักฐาน",
	body_text: String = "",
	icon_path: String = "",
	mark_unread: bool = true
) -> Dictionary:
	if item_id.is_empty() or not playground_state:
		return {}

	var resolved_title: String = title
	var resolved_cat: String = category
	var resolved_body: String = body_text
	var resolved_icon: String = icon_path
	var resolved_ability: String = ""

	if PANEL_ITEM_CATALOG.has(item_id):
		var cat_entry: Dictionary = PANEL_ITEM_CATALOG[item_id]
		if resolved_title.is_empty():
			resolved_title = str(cat_entry.get("title", item_id))
		if resolved_cat.is_empty() or resolved_cat == "หลักฐาน":
			resolved_cat = str(cat_entry.get("category", "คู่มืออ้างอิง"))
		if resolved_body.is_empty():
			resolved_body = str(cat_entry.get("body", ""))
		if resolved_icon.is_empty():
			resolved_icon = str(cat_entry.get("icon_path", ""))
		resolved_ability = str(cat_entry.get("ability", ""))
	elif KNOWLEDGE_NOTES.has(item_id):
		var kn: Dictionary = KNOWLEDGE_NOTES[item_id]
		if resolved_title.is_empty():
			resolved_title = str(kn.get("name", item_id))
		resolved_cat = "โน้ตความรู้"
		if resolved_body.is_empty():
			resolved_body = "%s\n\n%s" % [str(kn.get("description", "")), str(kn.get("summary", ""))]
		if resolved_icon.is_empty():
			resolved_icon = "res://assets/Icon32x32/book.png"
		resolved_ability = "บันทึกสรุปความรู้จากการสืบสวนจริง เปิดทบทวนได้ทุกเมื่อผ่านปุ่ม [Tab]"

	if resolved_title.is_empty():
		resolved_title = item_id.capitalize()
	if resolved_icon.is_empty():
		if "disk" in item_id or "drive" in item_id or "usb" in item_id:
			resolved_icon = "res://assets/Icon32x32/disk.png"
		elif "note" in item_id or "manual" in item_id or "book" in item_id:
			resolved_icon = "res://assets/Icon32x32/book.png"
		else:
			resolved_icon = "res://assets/Icon32x32/doc.png"

	var entry: Dictionary = {
		"id": item_id,
		"title": resolved_title,
		"category": resolved_cat,
		"ability": resolved_ability,
		"body": resolved_body,
		"icon_path": resolved_icon,
		"unread": mark_unread
	}
	var added: bool = playground_state.add_panel_item(entry)
	if added:
		panel_item_added.emit(entry.duplicate(true))
		panel_items_updated.emit()
	return entry

func get_panel_items() -> Array[Dictionary]:
	ensure_field_manual()
	if not playground_state:
		return []
	return playground_state.get_panel_items()

func has_panel_item(item_id: String) -> bool:
	if not playground_state:
		return false
	return playground_state.has_panel_item(item_id)

func mark_panel_item_read(item_id: String) -> void:
	if not playground_state:
		return
	if playground_state.mark_panel_item_read(item_id):
		panel_items_updated.emit()

func has_unread_panel_items() -> bool:
	if not playground_state:
		return false
	return playground_state.has_unread_panel_items()

func _init_pencil_sfx() -> void:
	if _pencil_sfx_player:
		return
	_pencil_sfx_player = AudioStreamPlayer.new()
	_pencil_sfx_player.name = "PencilSFXPlayer"
	var sfx_idx: int = AudioServer.get_bus_index("SFX")
	_pencil_sfx_player.bus = "SFX" if sfx_idx != -1 else "Master"
	add_child(_pencil_sfx_player)
	
	var sample_rate: int = 22050
	var duration: float = 0.38
	var num_samples: int = int(sample_rate * duration)
	var data: PackedByteArray = PackedByteArray()
	data.resize(num_samples * 2)
	
	for i in range(num_samples):
		var t: float = float(i) / float(sample_rate)
		var stroke_env: float = 0.0
		if t < 0.11:
			stroke_env = sin(t / 0.11 * PI)
		elif t >= 0.13 and t < 0.24:
			stroke_env = sin((t - 0.13) / 0.11 * PI)
		elif t >= 0.26 and t < 0.37:
			stroke_env = sin((t - 0.26) / 0.11 * PI)
		
		var noise: float = randf_range(-1.0, 1.0) * 0.75
		var resonance: float = sin(t * 3100.0 * TAU) * 0.25
		var sample_val: float = (noise + resonance) * stroke_env * 0.22
		var sample_int: int = int(clamp(sample_val, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, sample_int)
	
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.data = data
	_pencil_sfx_player.stream = wav

func play_pencil_sfx() -> void:
	if not _pencil_sfx_player:
		_init_pencil_sfx()
	if _pencil_sfx_player and _pencil_sfx_player.stream:
		_pencil_sfx_player.play()

func _init_paper_pin_sfx() -> void:
	if _paper_pin_player:
		return
	_paper_pin_player = AudioStreamPlayer.new()
	_paper_pin_player.name = "PaperPinPlayer"
	var sfx_idx: int = AudioServer.get_bus_index("SFX")
	_paper_pin_player.bus = "SFX" if sfx_idx != -1 else "Master"
	add_child(_paper_pin_player)
	
	var sample_rate: int = 22050
	var duration: float = 0.15
	var num_samples: int = int(sample_rate * duration)
	var data: PackedByteArray = PackedByteArray()
	data.resize(num_samples * 2)
	
	for i in range(num_samples):
		var t: float = float(i) / float(sample_rate)
		var env: float = exp(-t * 28.0)
		var pop: float = sin(t * 450.0 * TAU) * 0.6 + randf_range(-0.4, 0.4) * 0.4
		var sample_val: float = pop * env * 0.3
		var sample_int: int = int(clamp(sample_val, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, sample_int)
	
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.data = data
	_paper_pin_player.stream = wav

func play_paper_pin_sfx() -> void:
	if not _paper_pin_player:
		_init_paper_pin_sfx()
	if _paper_pin_player and _paper_pin_player.stream:
		_paper_pin_player.play()

## แจกโน้ตองค์ความรู้ทีละ 1 แผ่น พร้อมการ์ดสรุปสั้นและปุ่มปักหมุดลง NoteBoard ทันที
func award_knowledge_note(note_id: String, parent_context: Node = null) -> int:
	if not KNOWLEDGE_NOTES.has(note_id):
		push_warning("[InventoryManager] Unknown note_id: %s" % note_id)
		return -1

	if pinned_notes.has(note_id):
		return -1
	for slot in slots:
		if not slot.is_empty() and slot.get("id", "") == note_id:
			return -1

	play_pencil_sfx()

	var note_info: Dictionary = KNOWLEDGE_NOTES[note_id]
	var note_name: String = note_info.get("name", "โน้ตความรู้")
	var note_desc: String = note_info.get("description", "")
	var note_summary: String = note_info.get("summary", note_desc)
	var note_icon: Texture2D = load("res://assets/Icon32x32/book.png")

	var slot_idx: int = add_item(note_id, note_name, note_icon, note_desc)
	add_panel_item(note_id, note_name, "โน้ตความรู้", "%s\n\n%s" % [note_desc, note_summary], "res://assets/Icon32x32/book.png", true)
	_show_quick_note_card(note_id, note_name, note_summary, parent_context)
	return slot_idx

func pin_note_by_id(note_id: String) -> bool:
	if not KNOWLEDGE_NOTES.has(note_id):
		return false
	if not pinned_notes.has(note_id):
		pinned_notes.append(note_id)
	remove_item(note_id)
	play_paper_pin_sfx()
	return true

func _show_quick_note_card(note_id: String, title_txt: String, summary_txt: String, parent_context: Node = null) -> void:
	var target_parent: Node = parent_context
	if not target_parent:
		var tree: SceneTree = get_tree()
		if tree and tree.root:
			target_parent = tree.root
	if not target_parent:
		return

	var layer := CanvasLayer.new()
	layer.name = "QuickNoteCard_" + note_id
	layer.layer = 95
	target_parent.add_child(layer)

	var card := PanelContainer.new()
	card.anchor_left = 0.0
	card.anchor_right = 0.0
	card.anchor_top = 0.0
	card.anchor_bottom = 0.0
	card.offset_left = 96.0
	card.offset_right = 596.0
	card.offset_top = 12.0
	card.offset_bottom = 136.0
	card.grow_horizontal = Control.GROW_DIRECTION_END
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.12, 0.18, 0.96)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color(0.32, 0.66, 0.96, 0.9)
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	sb.shadow_size = 10
	sb.shadow_color = Color(0, 0, 0, 0.45)
	card.add_theme_stylebox_override("panel", sb)
	layer.add_child(card)

	var thai_bold: FontFile = load("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")
	var thai_reg: FontFile = load("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Regular.ttf")

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var t_lbl := Label.new()
	t_lbl.text = "บันทึกความรู้ใหม่: " + title_txt
	if thai_bold:
		t_lbl.add_theme_font_override("font", thai_bold)
	t_lbl.add_theme_font_size_override("font_size", 12)
	t_lbl.add_theme_color_override("font_color", Color(0.45, 0.85, 1.0, 1.0))
	vb.add_child(t_lbl)

	var body_lbl := Label.new()
	body_lbl.text = summary_txt
	body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if thai_reg:
		body_lbl.add_theme_font_override("font", thai_reg)
	body_lbl.add_theme_font_size_override("font_size", 11)
	body_lbl.add_theme_color_override("font_color", Color(0.92, 0.95, 0.99, 1.0))
	vb.add_child(body_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	btn_row.add_theme_constant_override("separation", 8)
	vb.add_child(btn_row)

	var keep_btn := Button.new()
	keep_btn.text = "เก็บใส่กระเป๋าไว้แปะเอง"
	keep_btn.custom_minimum_size = Vector2(0, 26)
	keep_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if thai_reg:
		keep_btn.add_theme_font_override("font", thai_reg)
	keep_btn.add_theme_font_size_override("font_size", 11)
	var k_sb := StyleBoxFlat.new()
	k_sb.bg_color = Color(0.20, 0.24, 0.32, 1.0)
	k_sb.corner_radius_top_left = 4
	k_sb.corner_radius_top_right = 4
	k_sb.corner_radius_bottom_left = 4
	k_sb.corner_radius_bottom_right = 4
	k_sb.content_margin_left = 8.0
	k_sb.content_margin_right = 8.0
	keep_btn.add_theme_stylebox_override("normal", k_sb)
	keep_btn.add_theme_stylebox_override("hover", k_sb)
	keep_btn.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0, 1.0))
	keep_btn.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
	keep_btn.pressed.connect(func() -> void:
		if is_instance_valid(layer):
			layer.queue_free()
	)
	btn_row.add_child(keep_btn)

	var pin_btn := Button.new()
	pin_btn.text = "อ่านแล้ว • ปักหมุดลงบอร์ดเลย"
	pin_btn.custom_minimum_size = Vector2(0, 26)
	pin_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if thai_bold:
		pin_btn.add_theme_font_override("font", thai_bold)
	pin_btn.add_theme_font_size_override("font_size", 11)
	var p_sb := StyleBoxFlat.new()
	p_sb.bg_color = Color(0.14, 0.48, 0.30, 1.0)
	p_sb.corner_radius_top_left = 4
	p_sb.corner_radius_top_right = 4
	p_sb.corner_radius_bottom_left = 4
	p_sb.corner_radius_bottom_right = 4
	p_sb.content_margin_left = 10.0
	p_sb.content_margin_right = 10.0
	var p_sb_h := p_sb.duplicate() as StyleBoxFlat
	p_sb_h.bg_color = Color(0.18, 0.60, 0.38, 1.0)
	pin_btn.add_theme_stylebox_override("normal", p_sb)
	pin_btn.add_theme_stylebox_override("hover", p_sb_h)
	pin_btn.add_theme_stylebox_override("pressed", p_sb)
	pin_btn.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	pin_btn.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
	pin_btn.pressed.connect(func() -> void:
		pin_note_by_id(note_id)
		if is_instance_valid(layer):
			layer.queue_free()
	)
	btn_row.add_child(pin_btn)

	var gs = get_node_or_null("/root/GlobalSettings")
	if gs and gs.has_method("play_sfx"):
		gs.call("play_sfx", "notify_info")

	# Auto-dismiss after 9s if user ignores it (note stays safely in inventory)
	var layer_ref: WeakRef = weakref(layer)
	get_tree().create_timer(9.0).timeout.connect(func() -> void:
		var target_layer := layer_ref.get_ref() as Node
		if is_instance_valid(target_layer):
			target_layer.queue_free()
	)

const KNOWLEDGE_TOAST_SCENE: PackedScene = preload("res://ui/overlays/knowledge_toast.tscn")

## แสดงแบนเนอร์ Toast แจ้งเตือนสั้นๆ ด้านบนของจอ
func show_knowledge_toast(message: String, parent_context: Node = null) -> void:
	var target_parent: Node = parent_context
	if not target_parent:
		var tree: SceneTree = get_tree()
		if tree and tree.root:
			target_parent = tree.root
	if not target_parent:
		return

	var toast_layer: CanvasLayer = KNOWLEDGE_TOAST_SCENE.instantiate() as CanvasLayer
	if not toast_layer:
		return
	target_parent.add_child(toast_layer)
	if toast_layer.has_method("show_message"):
		toast_layer.call("show_message", message, 3.0)
	var gs = get_node_or_null("/root/GlobalSettings")
	if gs and gs.has_method("play_sfx"):
		gs.call("play_sfx", "notify_info")

## แปะโน้ตที่กำลังเลือกอยู่ลงกระดาน NoteBoard
func pin_active_note_to_board() -> String:
	var active_id: String = get_active_item_id()
	if active_id.begins_with("note_") and KNOWLEDGE_NOTES.has(active_id):
		if not pinned_notes.has(active_id):
			pinned_notes.append(active_id)
		remove_item(active_id)
		play_paper_pin_sfx()
		return active_id
	return ""

## แปะโน้ตความรู้ทั้งหมดในกระเป๋าลงกระดาน NoteBoard
func pin_all_inventory_notes_to_board() -> Array[String]:
	var pinned_list: Array[String] = []
	for i in range(MAX_SLOTS):
		if not slots[i].is_empty():
			var item_id: String = slots[i].get("id", "")
			if item_id.begins_with("note_") and KNOWLEDGE_NOTES.has(item_id):
				if not pinned_notes.has(item_id):
					pinned_notes.append(item_id)
				pinned_list.append(item_id)
				remove_item(item_id)
	if not pinned_list.is_empty():
		play_paper_pin_sfx()
	return pinned_list

## กำหนดการแสดงผล Inventory (ซ่อนเมื่อไม่ได้อยู่ใน Playground เช่น ตอนใช้คอม)
func set_inventory_visible(visible_state: bool) -> void:
	is_visible = visible_state

func show_inventory() -> void:
	is_visible = true

func hide_inventory() -> void:
	is_visible = false

func is_inventory_active() -> bool:
	if not is_visible:
		return false
	var tree = get_tree()
	if tree and tree.root:
		var inv_bar = tree.root.find_child("InventoryBar", true, false)
		if inv_bar and is_instance_valid(inv_bar) and not inv_bar.visible:
			return false
	return true

## จัดการปุ่มกดลัด Item1, Item2, Item3 และ EmptyHands (หรือคีย์ 1, 2, 3, V)
func _unhandled_input(event: InputEvent) -> void:
	# ไม่ทำงานหาก Inventory ถูกซ่อนอยู่ (ไม่ได้อยู่ใน Playground เช่น ขณะใช้คอมพิวเตอร์)
	if not is_inventory_active():
		return

	# ไม่จับคีย์หากกำลังพิมพ์ในกล่องข้อความ
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused and (focused is LineEdit or focused is TextEdit):
		return

	if event.is_action_pressed("Item1"):
		select_slot(0)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("Item2"):
		select_slot(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("Item3"):
		select_slot(2)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("EmptyHands"):
		deselect()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				select_slot(0)
				get_viewport().set_input_as_handled()
			KEY_2:
				select_slot(1)
				get_viewport().set_input_as_handled()
			KEY_3:
				select_slot(2)
				get_viewport().set_input_as_handled()
			KEY_V:
				deselect()
				get_viewport().set_input_as_handled()
