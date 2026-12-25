class_name PhonePanelTaoDam
extends PhonePanelController

## Non-Linear Case Board & On-Demand Hint controller for Scene 6 (TaoDam Lab — Issue #32 / V2-09 & V2-10).
## - Brief 3-line March opening then silence; NO auto-hints and NO auto-blinking.
## - Displays 3 non-linear Case Board cards (Q1 Hash | Q2 Timeline & Phishing | Q3 Macro & Payload).
## - Wires On-Demand 3-Tier Hint button ("ขอคำใบ้พี่มาร์ช") and removes T12 from Scene 6.

signal march_chat_completed
signal evidence_requested(task_id: String)

var march_chat_done: bool = false
var is_march_typing: bool = false
var _chat_queue: Array[Dictionary] = []
var _is_streaming_queue: bool = false

const TASK_Q1_ID: String = "q1_hash"
const TASK_Q2_ID: String = "q2_logs"
const TASK_Q3_ID: String = "q3_payload"
const TASK_RETURN_ID: String = "s6_return_bedroom"

const TASK_Q1_TEXT: String = "Q1 (Chain of Custody): รัน certutil ตรวจ MD5 ของ Report_Final.docx ใน CMD เทียบ Manifest"
const TASK_Q2_BASE: String = "Q2 (Timeline & Phishing): ปักหมุดเวลา 19:02 ใน Event Log และโดเมนปลอมใน Drive Log"
const TASK_Q3_BASE: String = "Q3 (Macro & Payload): ปักหมุด vbaProject.bin และถอดรหัส Base64/Hex ใน Decoder"
const TASK_RETURN_TEXT: String = "ลุกจากเต่าดำกลับห้องนอน ไปกู้เครื่อง PC ของเมย์ที่ห้อง (Scene 7)"

# Legacy constants preserved cleanly if anything reads them
const TASK_T08_ID: String = TASK_Q1_ID
const TASK_T06_ID: String = TASK_Q2_ID
const TASK_T07_ID: String = TASK_Q2_ID
const TASK_T09_ID: String = TASK_Q3_ID
const TASK_T10_ID: String = TASK_Q3_ID

const INITIAL_CHAT_LINES: Array[Dictionary] = [
	{
		"sender": "March",
		"time": "21:46",
		"emotion": "confuse",
		"text": "เสียบ EV-01 ติดครบแล้วใช่มั้ยเมย์? ไฟล์หลักฐานทั้งหมดอยู่ในไดรฟ์ E:"
	},
	{
		"sender": "May",
		"time": "21:46",
		"emotion": "smile",
		"text": "ติดแล้วค่ะพี่มาร์ช! หนูต้องสืบหาความจริงจากจุดไหนบ้างคะ?"
	},
	{
		"sender": "March",
		"time": "21:47",
		"emotion": "normal",
		"text": "บน Case Board มี 3 คำถามหลัก: (1) ยืนยัน MD5 Hash, (2) หาเวลาและผู้ส่งปลอมใน Log, (3) แกะ Macro & ตัวแฝง ลุยสลับข้อได้ตามถนัดเลยนะ! ถ้าติดให้กดเปิด 'คู่มือภาคสนาม' ในแท็บ Items หรือกดปุ่ม 'ขอคำใบ้พี่มาร์ช' ได้"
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
	set_hint_button_enabled(true, "ขอคำใบ้พี่มาร์ช", "กดเมื่อติดขัดเพื่อรับคำใบ้แบบไล่ระดับ 3 ขั้น")
	start_initial_chat()


func set_persistence_reply_ready(_ready: bool) -> void:
	# T12 moved to Scene 7A Safe Mode Cleanup (Issue #32/#33). Keep method no-op for safe compatibility.
	pass


func get_persistence_reply_button() -> Button:
	return null


func update_evidence_ui() -> void:
	pass


func send_march_hint(hint_text: String) -> void:
	play_task_chime()
	append_chat_entry("march", "March", hint_text, _default_chat_time(), "confuse")


func update_case_board_progress(
	hash_done: bool,
	event_done: bool,
	drive_done: bool,
	macro_done: bool,
	helper_done: bool,
	mode_done: bool
) -> void:
	var q1_done: bool = hash_done
	var q2_done: bool = event_done and drive_done
	var q2_cnt: int = int(event_done) + int(drive_done)
	var q3_done: bool = macro_done and helper_done and mode_done
	var q3_cnt: int = int(macro_done) + int(helper_done) + int(mode_done)
	var total_done: int = int(q1_done) + int(q2_done) + int(q3_done)

	var tasks: Array[Dictionary] = [
		{
			"id": TASK_Q1_ID,
			"text": "[Case %d/3] %s" % [total_done, TASK_Q1_TEXT],
			"completed": q1_done
		},
		{
			"id": TASK_Q2_ID,
			"text": "[%d/2] %s" % [q2_cnt, TASK_Q2_BASE],
			"completed": q2_done
		},
		{
			"id": TASK_Q3_ID,
			"text": "[%d/3] %s" % [q3_cnt, TASK_Q3_BASE],
			"completed": q3_done
		}
	]
	if total_done == 3:
		tasks.append({
			"id": TASK_RETURN_ID,
			"text": TASK_RETURN_TEXT,
			"completed": false
		})
	set_tasks(tasks)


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
	var st: Object = _get_story_state()
	if st and st.has_method("get_story_flag") and st.call("get_story_flag", "scene06_intro_sent", false) == true:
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

	if chat_name_btn:
		chat_name_btn.text = "%s (กำลังพิมพ์...)" % sender

	await get_tree().create_timer(0.35).timeout
	if not is_instance_valid(self):
		return

	append_chat_entry("march", sender, text, time_str, emo)

	if chat_name_btn:
		chat_name_btn.text = "March (พี่มาร์ช)"

	await get_tree().create_timer(0.20).timeout
	if not is_instance_valid(self):
		return

	_process_chat_queue()


func on_hash_verified(is_all_done: bool) -> void:
	play_task_chime()
	if not is_all_done:
		queue_march_dialogue([
			{
				"sender": "May",
				"time": "21:50",
				"emotion": "smile",
				"text": "Q1: หนูเทียบค่า MD5 กับ Evidence_Manifest.txt แล้ว ตรงกันเป๊ะ (7d4a2b6...) ยืนยันได้ว่าหลักฐานสมบูรณ์ค่ะ!"
			},
			{
				"sender": "March",
				"time": "21:50",
				"emotion": "smile",
				"text": "ยอดเยี่ยม Chain of Custody ผ่าน! ลุยคำถามที่เหลือต่อได้เลย"
			}
		])


func on_q2_partial(which: String) -> void:
	play_task_chime()
	var msg: String = "Q2A: ปักหมุดเวลา 19:02:10 น. (WINWORD.EXE เริ่มทำงาน) แล้วค่ะ!" if which == "event" else "Q2B: พบโดเมนปลอม @universcity.example (Typosquatting) ใน Drive Activity แล้วค่ะ!"
	append_chat_entry("march", "May", msg, "21:54", "confuse")


func on_q2_completed(is_all_done: bool) -> void:
	play_task_chime()
	if not is_all_done:
		queue_march_dialogue([
			{
				"sender": "May",
				"time": "21:56",
				"emotion": "shock",
				"text": "Q2 ครบแล้วค่ะ! คนส่งปลอมโดเมน @universcity.example มาตอน 18:58 แล้วมัลแวร์เริ่มรันตอน 19:02:10 (จุดสะอาดคือก่อน 19:02)"
			},
			{
				"sender": "March",
				"time": "21:56",
				"emotion": "smile",
				"text": "จับจุดเกิดเหตุและผู้ร้ายได้แม่นมาก! ไปไขข้ออื่นต่อให้ครบ 3/3 เลย"
			}
		])


func on_macro_inspected(q3_all_done: bool, is_all_done: bool) -> void:
	play_task_chime()
	if q3_all_done:
		on_q3_completed(is_all_done)
	else:
		append_chat_entry("march", "May", "Q3A: เจอ word/vbaProject.bin ซ่อนอยู่ใน Report_Final.docx แล้วค่ะ! เดี๋ยวเอาโค้ด Base64 & Hex ไปถอดรหัสต่อ", "21:58", "shock")


func on_helper_name_decoded(q3_all_done: bool, is_all_done: bool) -> void:
	play_task_chime()
	if q3_all_done:
		on_q3_completed(is_all_done)
	else:
		append_chat_entry("march", "May", "ถอดรหัส Base64 ได้ตัวแฝงชื่อ Office_Update_Helper แล้วค่ะ! เหลือเช็กโหมดทำลาย (Hex -> Base64) กับโครงสร้าง Macro ให้ครบ", "22:00", "shock")


func on_mode_only_decoded(q3_all_done: bool, is_all_done: bool) -> void:
	play_task_chime()
	if q3_all_done:
		on_q3_completed(is_all_done)
	else:
		append_chat_entry("march", "May", "ถอดรหัสโหมดได้ FILE_WIPE (สั่งลบ/เขียนทับไฟล์) แล้วค่ะ! ต้องเช็กชื่อตัวแฝงและ vbaProject.bin ให้ครบ", "22:01", "shock")


func on_q3_completed(is_all_done: bool) -> void:
	play_task_chime()
	if not is_all_done:
		queue_march_dialogue([
			{
				"sender": "May",
				"time": "22:02",
				"emotion": "shock",
				"text": "Q3 ครบแล้วค่ะพี่! มันฝังผ่าน word/vbaProject.bin ชื่อตัวแฝง Office_Update_Helper (โหมด FILE_WIPE + ตั้ง Scheduled Task)!"
			},
			{
				"sender": "March",
				"time": "22:02",
				"emotion": "normal",
				"text": "แกะโครงสร้างเพย์โหลดครบหมดแล้ว! ตรวจข้อที่เหลือบน Case Board ให้ครบ 3/3 นะ"
			}
		])


func warn_chain_of_custody_missing() -> void:
	play_task_chime()
	queue_march_dialogue([
		{
			"sender": "May",
			"time": "22:04",
			"emotion": "confuse",
			"text": "เดี๋ยวก่อนค่ะ! เราวิเคราะห์ Log กับแกะ Macro (Q2–Q3) ครบแล้ว แต่ยังไม่ได้ยืนยัน MD5 Hash (Q1) เลย — ถ้าไม่ตรวจ Chain of Custody หลักฐานอาจใช้อ้างอิงไม่ได้ รีบเปิด CMD รัน certutil ให้ครบก่อนนะคะ!"
		}
	])


func on_case_board_completed() -> void:
	play_task_chime()
	set_hint_button_enabled(false)
	var summary_may := {
		"sender": "May",
		"time": "22:06",
		"emotion": "smile",
		"text": "สรุปคดีครบทั้ง 3 ข้อแล้วค่ะ! หลักฐานแท้จริง ถูกส่งจากโดเมนปลอม @universcity.example เริ่มรัน 19:02:10 via vbaProject.bin ฝังตัว Office_Update_Helper (Scheduled Task) โหมด FILE_WIPE"
	}
	var summary_march := {
		"sender": "March",
		"time": "22:06",
		"emotion": "smile",
		"text": "ปิดคดีบนเต่าดำสมบูรณ์ 3/3 แล้วน้องเมย์! พักหายใจแป๊บ แล้วลุกกลับไปที่เครื่อง PC ของเมย์ — จำไว้ว่าต้องบูต Safe Mode ถอน Scheduled Task และกักกันไฟล์ให้จบก่อนค่อยกู้เวอร์ชันก่อน 19:02 น. (v2: 18:55) ลุยเลย!"
	}
	var inv: Node = get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state:
		inv.playground_state.persistence_chat_summary = [summary_may.duplicate(true), summary_march.duplicate(true)]
	queue_march_dialogue([summary_may, summary_march])


func _march_auto_reply() -> void:
	await get_tree().create_timer(0.45).timeout
	if not is_instance_valid(self):
		return
	append_chat_entry(
		"march",
		"March",
		"ลองสลับทำ Q1 (CMD Hash), Q2 (Event + Drive Log) หรือ Q3 (Macro + Decoder) ข้อไหนก่อนก็ได้นะ ถ้าอยากได้คำใบ้แบบไม่เฉลยตรงๆ ให้กดปุ่ม 'ขอคำใบ้พี่มาร์ช' ด้านบนได้เลย!",
		_default_chat_time(),
		"normal"
	)
