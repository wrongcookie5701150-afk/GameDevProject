class_name PhonePanelTaoDam
extends PhonePanelController

## Continuous OOP Chat/Task/Items controller for Scene 6 (TaoDam Active Case Board).
## - Non-linear 3-question Case Board (Q1 Hash, Q2 Timeline & Phishing, Q3 Macro & Payload).
## - Short 3-line opening brief from March, then quiet exploration (NO spoon-feeding commands/filenames).
## - On-Demand 3-Tier Hint button wired via `hint_requested` signal.
## - Preserves continuous May <-> March chat timeline via InventoryManager.playground_state.

signal march_chat_completed
signal evidence_requested(task_id: String)

var march_chat_done: bool = false
var is_march_typing: bool = false
var _chat_queue: Array[Dictionary] = []
var _is_streaming_queue: bool = false
var _persistence_reply_btn: Button = null

const TASK_Q1_ID: String = "q1_hash"
const TASK_Q1_TEXT: String = "Q1 ความสมบูรณ์หลักฐาน: พิสูจน์ว่าไฟล์หลักฐานใน EV-01 ตรงกับต้นฉบับและไม่ถูกดัดแปลง"

const TASK_Q2_ID: String = "q2_timeline_phishing"
const TASK_Q2_TEXT: String = "Q2 เวลาเกิดเหตุ & ต้นตอผู้ส่ง: ระบุเวลาเริ่มติดเชื้อและจับผิดบัญชีผู้ส่งไฟล์ปลอม"

const TASK_Q3_ID: String = "q3_macro_payload"
const TASK_Q3_TEXT: String = "Q3 พาหะ & คำสั่งมัลแวร์: ตรวจหาพาหะแฝงในเอกสารและถอดรหัสตัวแฝงกับโหมดทำลาย"

# Legacy constants retained for safe backward compatibility
const TASK_T08_ID: String = TASK_Q1_ID
const TASK_T08_TEXT: String = TASK_Q1_TEXT
const TASK_T06_ID: String = TASK_Q2_ID
const TASK_T06_TEXT: String = TASK_Q2_TEXT
const TASK_T07_ID: String = TASK_Q2_ID
const TASK_T07_TEXT: String = TASK_Q2_TEXT
const TASK_T09_ID: String = TASK_Q3_ID
const TASK_T09_TEXT: String = TASK_Q3_TEXT
const TASK_T10_ID: String = TASK_Q3_ID
const TASK_T10_TEXT: String = TASK_Q3_TEXT
const TASK_T12_ID: String = "t12_persistence"
const TASK_T12_TEXT: String = ""

const INITIAL_CHAT_LINES: Array[Dictionary] = [
	{
		"sender": "March",
		"time": "21:46",
		"emotion": "normal",
		"text": "เต่าดำตัดเน็ตและล็อกสิทธิ์แก้ไขไว้แล้ว ไดรฟ์หลักฐาน EV-01 (E:) พร้อมให้ตรวจแบบอ่านอย่างเดียว"
	},
	{
		"sender": "March",
		"time": "21:46",
		"emotion": "normal",
		"text": "ลองตั้งสมมติฐานตรวจดู 3 ประเด็นบน Case Board: หลักฐานตรงต้นฉบับไหม / โดนเมื่อไหร่จากใคร / มัลแวร์ซ่อนอะไรไว้ (เลือกตรวจข้อไหนก่อนก็ได้)"
	},
	{
		"sender": "March",
		"time": "21:47",
		"emotion": "smile",
		"text": "เปิดดูคู่มือภาคสนามในแท็บ Items ได้ตลอด ถ้าติดตรงไหนกดปุ่มขอคำใบ้ได้เลย พี่สแตนด์บายรออยู่!"
	}
]

func _get_pane_bottom_inset() -> float:
	return 30.0

func _default_chat_time() -> String:
	return "21:48"

func _ready() -> void:
	_show_contact_switcher = false
	current_contact = "march"
	super._ready()
	switch_to_contact("march")
	set_hint_button_enabled(
		true,
		"ขอคำใบ้พี่มาร์ช",
		"ขอคำใบ้ทีละระดับ (1: แนวคิด -> 2: แหล่งข้อมูล -> 3: วิธีทำ)"
	)
	start_initial_chat()

func get_default_case_tasks() -> Array[Dictionary]:
	return [
		{"id": TASK_Q1_ID, "text": TASK_Q1_TEXT, "completed": false},
		{"id": TASK_Q2_ID, "text": TASK_Q2_TEXT, "completed": false},
		{"id": TASK_Q3_ID, "text": TASK_Q3_TEXT, "completed": false}
	]

func set_persistence_reply_ready(_ready_state: bool) -> void:
	# T12 Persistence cleanup is now hands-on in Scene 7A.
	pass

func get_persistence_reply_button() -> Button:
	return _persistence_reply_btn

func update_evidence_ui() -> void:
	pass

func send_march_hint(hint_text: String) -> void:
	play_task_chime()
	append_chat_entry("march", "March", hint_text, _default_chat_time(), "normal")

func send_may_reminder(reminder_text: String) -> void:
	play_task_chime()
	append_chat_entry("march", "May", reminder_text, _default_chat_time(), "confuse")

func _unhandled_input(event: InputEvent) -> void:
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused is LineEdit or focused is TextEdit:
		return

	if event.is_action_pressed("Exit") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Q):
		if visible:
			close_phone()
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("Chat") or (event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_P or event.keycode == KEY_C)):
		toggle_phone("chat")
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("Task") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_T):
		toggle_phone("task")
		get_viewport().set_input_as_handled()
		return

func start_initial_chat() -> void:
	if march_chat_done or is_march_typing:
		return
	var st := _get_story_state()
	if st and st.has_method("get_story_flag") and bool(st.call("get_story_flag", "scene06_intro_sent", false)):
		march_chat_done = true
		return
	if st and st.has_method("set_story_flag"):
		st.call("set_story_flag", "scene06_intro_sent", true)
	queue_march_dialogue(INITIAL_CHAT_LINES)

func queue_march_dialogue(lines: Array[Dictionary]) -> void:
	for line: Dictionary in lines:
		_chat_queue.append(line)
	if not _is_streaming_queue:
		_process_chat_queue()

func _process_chat_queue() -> void:
	if _chat_queue.is_empty():
		_is_streaming_queue = false
		is_march_typing = false
		march_chat_done = true
		if chat_name_btn:
			chat_name_btn.text = "March (พี่มาร์ช)"
		march_chat_completed.emit()
		return

	_is_streaming_queue = true
	is_march_typing = true
	var item: Dictionary = _chat_queue.pop_front()
	var sender: String = str(item.get("sender", "March"))
	var text: String = str(item.get("text", ""))
	var time_str: String = str(item.get("time", _default_chat_time()))
	var emo: String = str(item.get("emotion", ""))
	var is_task: bool = bool(item.get("is_task", false))
	var task_id: String = str(item.get("task_id", ""))
	var task_text: String = str(item.get("task_text", ""))
	var is_clickable: bool = bool(item.get("clickable", false))

	if chat_name_btn:
		chat_name_btn.text = "%s (กำลังพิมพ์...)" % sender

	await get_tree().create_timer(0.35).timeout
	if not is_instance_valid(self):
		return

	append_chat_entry("march", sender, text, time_str, emo)

	if is_task and not task_id.is_empty():
		play_task_chime()
		add_task(task_id, task_text, false, is_clickable)

	if chat_name_btn:
		chat_name_btn.text = "March (พี่มาร์ช)"

	await get_tree().create_timer(0.18).timeout
	if not is_instance_valid(self):
		return

	_process_chat_queue()

func on_q1_hash_solved() -> void:
	set_task_completed(TASK_Q1_ID, true)
	play_task_chime()
	queue_march_dialogue([
		{
			"sender": "May",
			"time": "21:50",
			"emotion": "smile",
			"text": "พี่มาร์ชคะ ค่า MD5 ของ Report_Final.docx ตรงกับใน Manifest เป๊ะเลย (7d4a2b6e...) สำเนาหลักฐานไม่ถูกดัดแปลงแน่นอนค่ะ"
		},
		{
			"sender": "March",
			"time": "21:50",
			"emotion": "smile",
			"text": "เยี่ยมมากเมย์! Chain of Custody สมบูรณ์ 100% หลักฐานชุดนี้เชื่อถือได้เต็มที่"
		}
	])

func on_q2_timeline_phishing_solved() -> void:
	set_task_completed(TASK_Q2_ID, true)
	play_task_chime()
	queue_march_dialogue([
		{
			"sender": "May",
			"time": "21:54",
			"emotion": "shock",
			"text": "สรุป Q2 ได้แล้วค่ะ! บัญชีปลอม @universcity.example แชร์ไฟล์มาตอน 18:58 แล้วหนูเผลอเปิดด้วย Word ตอน 19:02:10 น."
		},
		{
			"sender": "March",
			"time": "21:54",
			"emotion": "normal",
			"text": "ชัดเลย แบบนี้คือโดเมนเลียนแบบ (Typosquatting) และจุดเวลาก่อน 19:02 น. คือช่วงที่ไฟล์ยังสะอาด!"
		}
	])

func on_q3_macro_payload_solved() -> void:
	set_task_completed(TASK_Q3_ID, true)
	play_task_chime()
	queue_march_dialogue([
		{
			"sender": "May",
			"time": "21:59",
			"emotion": "shock",
			"text": "แกะ Q3 ครบแล้วค่ะพี่! ในไฟล์ซ่อน word/vbaProject.bin ที่แอบสร้าง Scheduled Task ชื่อ Office_Update_Helper โหมด FILE_WIPE ค่ะ!"
		},
		{
			"sender": "March",
			"time": "21:59",
			"emotion": "normal",
			"text": "มิน่าล่ะ! โหมด FILE_WIPE คือเขียนทับทำลายไฟล์ แถมฝัง Task ไว้รันซ้ำด้วย รู้ตัวการครบแบบนี้เรากำจัดถูกจุดแน่"
		}
	])

func on_chain_of_custody_reminder() -> void:
	send_may_reminder("เดี๋ยวก่อน... เรายังไม่ได้เช็กค่า MD5 Hash ยืนยันความสมบูรณ์ของหลักฐานต้นฉบับเลย รีบตรวจ Q1 ให้ครบก่อนสรุปคดีดีกว่า")

func on_case_board_completed_breather() -> void:
	set_hint_button_enabled(false)
	var march_summary := {
		"sender": "March",
		"time": "22:04",
		"emotion": "smile",
		"text": "ไขครบทั้ง 3 ประเด็นแล้วเก่งมากเมย์! สรุปชัดเลย: โดเมนปลอมส่งไฟล์ Macro มารันตอน 19:02 น. ฝัง Task ชื่อ Office_Update_Helper โหมด FILE_WIPE"
	}
	var may_summary := {
		"sender": "May",
		"time": "22:04",
		"emotion": "smile",
		"text": "หนูจดสรุปเพย์โหลดเก็บเข้าแท็บ Items แล้วค่ะ พักหายใจแป๊บนึงแล้วกลับไปเข้า Safe Mode ตัดวงจรบน PC ของหนูกันเลย!"
	}
	var st := _get_story_state()
	if st and "persistence_chat_summary" in st:
		st.persistence_chat_summary = [march_summary.duplicate(true), may_summary.duplicate(true)]
	queue_march_dialogue([march_summary, may_summary])

# Legacy method aliases kept safe in case external callers invoke them
func on_hash_verified() -> void:
	on_q1_hash_solved()

func _march_auto_reply() -> void:
	await get_tree().create_timer(0.6).timeout
	if not is_instance_valid(self):
		return

	var all_done: bool = _is_task_done(TASK_Q1_ID) and _is_task_done(TASK_Q2_ID) and _is_task_done(TASK_Q3_ID)
	var advice: String = ""
	if all_done:
		advice = "สรุปคดีบนเต่าดำครบทั้ง 3 ข้อแล้ว กลับห้องนอนไปจัดการเครื่อง PC ต่อได้เลยน้อง!"
	else:
		advice = "ลองดูประเด็นที่ยังค้างบน Case Board หรือเปิดคู่มือภาคสนามในแท็บ Items นะ ถ้าอยากได้คำใบ้กดปุ่ม 'ขอคำใบ้พี่มาร์ช' ด้านล่างได้เลย!"
	append_chat_entry("march", "March", advice, _default_chat_time(), "normal")

func _is_task_done(task_id: String) -> bool:
	for t: Dictionary in current_tasks:
		if t.get("id", "") == task_id:
			return bool(t.get("completed", false))
	return false
