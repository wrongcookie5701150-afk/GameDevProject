class_name PhonePanelInvestigation
extends PhonePanelController

## Inherited right-side Gradient Pane controller for Scene 4 (Investigation Intro).
## Syncs directly with InventoryManager.playground_state (OOP StorySessionState) so returning from
## Scene 5 / Scene 6 ALWAYS preserves the full up-to-date March chat timeline and never resets backwards!

signal march_chat_completed
signal taodam_phase_unlocked

var march_chat_done: bool = false
var pc_containment_replied: bool = false
var is_march_typing: bool = false

const MARCH_CHAT_LINES_PHASE1: Array[Dictionary] = [
	{ "sender": "March", "time": "19:16", "emotion": "smile", "text": "เล่น Roblox ป่าวน้อง" },
	{ "sender": "May", "time": "19:16", "emotion": "shock", "text": "พี่มาร์ชคะ! แย่แล้ว คอมหนูโดนมัลแวร์ ไฟล์รายงานเปิดไม่ได้เลย เหมือนถูกเขียนทับจนเสียหายหมดแล้ว!" },
	{ "sender": "March", "time": "19:17", "emotion": "shock", "text": "เฮ้ย โดนไฟล์ปลอมหรือฟิชชิ่งเล่นงานแล้ว! เพิ่งโหลดไฟล์แปลกๆ หรือเผลอกดอนุญาตอะไรไปใช่มั้ย?" },
	{ "sender": "May", "time": "19:17", "emotion": "tire", "text": "หนูเพิ่งเปิดไฟล์รายงานใน GG Disk แล้วเผลอกด 'Enable Content' ไปค่ะ..." },
	{
		"sender": "March",
		"time": "19:18",
		"emotion": "normal",
		"text": "นั่นแหละสคริปต์ Macro อันตราย! รีบไปที่เครื่อง PC ของเมย์ ตัด Wi-Fi แล้วเข้า GG Disk (ปุ่มรูปนาฬิกา) กดหยุด Auto-Sync / Backup ด่วนเลย อย่าให้ไฟล์เสียซิงค์ทับบนคลาวด์!",
		"is_task": true,
		"task_id": "isolate_network",
		"task_text": "ไปที่เครื่อง PC ตัด Wi-Fi และกดหยุด Auto-Sync ใน GG Disk (ปุ่มนาฬิกา)"
	},
	{ "sender": "May", "time": "19:19", "emotion": "shock", "text": "ได้เลยค่ะพี่! เดี๋ยวหนูรีบไปตัดเน็ตกับหยุด Backup ที่เครื่อง PC ก่อน แล้วจะรีบทักกลับมานะคะ!" }
]

const MARCH_CHAT_LINES_PHASE2: Array[Dictionary] = [
	{ "sender": "May", "time": "19:21", "emotion": "smile", "text": "พี่มาร์ชคะ หนูตัด Wi-Fi แล้วก็กดหยุด Auto-Sync ใน GG Disk เรียบร้อยแล้วค่ะ! ต้องทำยังไงต่อดีคะ?" },
	{
		"sender": "March",
		"time": "19:21",
		"emotion": "confuse",
		"text": "เยี่ยมมากน้อง! ห้ามยุ่งกับไฟล์ในเครื่อง PC ตรงๆ นะ ยังมีโน้ตบุ๊ก 'เต่าดำ' (TaoDam) กับแฟลชไดรฟ์บนชั้นหนังสือใช่มั้ย? ไปเอามาใช้ทำ Forensic Image ตรวจหาต้นตอกัน!",
		"is_task": true,
		"task_id": "prepare_taodam",
		"task_text": "เดินไปที่ชั้นหนังสือ หยิบโน้ตบุ๊ก 'เต่าดำ' และ Flashdrive (EV-DRIVE)"
	}
]

func _ready() -> void:
	current_contact = "march"
	super._ready()
	var st := _get_story_state()
	if st and st.has_method("get_story_flag"):
		march_chat_done = bool(st.call("get_story_flag", "scene04_phase1_done", false))
		pc_containment_replied = bool(st.call("get_story_flag", "scene04_pc_contained_done", false))

	# If we already have persisted March chat (e.g. returning from Scene 5 or 6), NEVER wipe it!
	if not march_chat_done and march_chat_entries.is_empty():
		if current_tasks.is_empty():
			add_task("consult_march", "ปรึกษาพี่มาร์ช (March) ทางแชท [C]", false)
	else:
		march_chat_done = true
		_rebuild_chat_cards()
		if current_tasks.is_empty():
			add_task("isolate_network", "ไปที่เครื่อง PC ตัด Wi-Fi และกดหยุด Auto-Sync ใน GG Disk (ปุ่มนาฬิกา)", false)
			set_task_completed("isolate_network", pc_containment_replied)
			if pc_containment_replied:
				add_task("prepare_taodam", "เดินไปที่ชั้นหนังสือ หยิบโน้ตบุ๊ก 'เต่าดำ' และ Flashdrive (EV-DRIVE)", false)
		mark_task_unread(false)
		mark_chat_unread(false)

func open_phone(target_mode: String = "") -> void:
	super.open_phone(target_mode)
	switch_to_contact("march")
	if current_view_mode == "chat":
		if march_chat_done:
			march_chat_completed.emit()
		elif not is_march_typing:
			start_march_chat()

func switch_to_contact(contact: String) -> void:
	super.switch_to_contact(contact)
	if contact == "march" and visible and current_view_mode == "chat":
		if march_chat_done:
			march_chat_completed.emit()
		elif not is_march_typing:
			start_march_chat()

func switch_view_mode(mode: String) -> void:
	super.switch_view_mode(mode)
	if mode == "chat" and visible and current_contact == "march":
		if march_chat_done:
			march_chat_completed.emit()
		elif not is_march_typing:
			start_march_chat()

func close_phone() -> void:
	if is_march_typing or not march_chat_done:
		finish_march_chat()
	super.close_phone()

func start_march_chat() -> void:
	if is_march_typing:
		return
	if march_chat_done:
		march_chat_completed.emit()
		return
	is_march_typing = true
	current_contact = "march"

	if chat_name_btn:
		chat_name_btn.text = "March (พี่มาร์ช)"

	await get_tree().create_timer(0.45).timeout
	if not is_march_typing or not is_instance_valid(self):
		return

	for msg: Dictionary in MARCH_CHAT_LINES_PHASE1:
		if not is_march_typing:
			break
		if chat_name_btn:
			chat_name_btn.text = "%s (กำลังพิมพ์...)" % str(msg["sender"])
		await get_tree().create_timer(0.65).timeout
		if not is_instance_valid(self) or not is_march_typing:
			return
		append_chat_entry(
			"march",
			str(msg["sender"]),
			str(msg["text"]),
			str(msg.get("time", "19:18")),
			str(msg.get("emotion", "normal"))
		)

		if msg.get("is_task", false):
			play_task_chime()
			add_task(str(msg.get("task_id", "")), str(msg.get("task_text", "")), false)

		await get_tree().create_timer(0.35).timeout
		if not is_instance_valid(self) or not is_march_typing:
			return

	finish_march_chat()

func finish_march_chat() -> void:
	is_march_typing = false
	march_chat_done = true
	var st := _get_story_state()
	if st and st.has_method("set_story_flag"):
		st.call("set_story_flag", "scene04_phase1_done", true)
	set_task_completed("consult_march", true)
	for msg: Dictionary in MARCH_CHAT_LINES_PHASE1:
		if msg.get("is_task", false):
			add_task(str(msg.get("task_id", "")), str(msg.get("task_text", "")), false)
		append_chat_entry(
			"march",
			str(msg["sender"]),
			str(msg["text"]),
			str(msg.get("time", "19:18")),
			str(msg.get("emotion", "normal"))
		)
	if chat_name_btn:
		chat_name_btn.text = "March (พี่มาร์ช)"
	if pc_containment_replied:
		for msg2: Dictionary in MARCH_CHAT_LINES_PHASE2:
			append_chat_entry(
				"march",
				str(msg2["sender"]),
				str(msg2["text"]),
				str(msg2.get("time", "19:21")),
				str(msg2.get("emotion", "normal"))
			)
	_scroll_to_bottom()
	march_chat_completed.emit()

func trigger_pc_contained_reply(instant: bool = false) -> void:
	if pc_containment_replied:
		return
	pc_containment_replied = true
	var st := _get_story_state()
	if st and st.has_method("set_story_flag"):
		st.call("set_story_flag", "scene04_pc_contained_done", true)
	set_task_completed("isolate_network", true)
	if not march_chat_done:
		finish_march_chat()
		return

	if instant:
		for msg: Dictionary in MARCH_CHAT_LINES_PHASE2:
			append_chat_entry(
				"march",
				str(msg["sender"]),
				str(msg["text"]),
				str(msg.get("time", "19:21")),
				str(msg.get("emotion", "normal"))
			)
			if msg.get("is_task", false):
				add_task(str(msg.get("task_id", "")), str(msg.get("task_text", "")), false)
		taodam_phase_unlocked.emit()
		return

	_play_pc_contained_dialogue()

func _play_pc_contained_dialogue() -> void:
	var may_msg: Dictionary = MARCH_CHAT_LINES_PHASE2[0]
	append_chat_entry(
		"march",
		str(may_msg["sender"]),
		str(may_msg["text"]),
		str(may_msg["time"]),
		str(may_msg["emotion"])
	)
	await get_tree().create_timer(0.8).timeout
	if not is_instance_valid(self):
		return
	var march_msg: Dictionary = MARCH_CHAT_LINES_PHASE2[1]
	append_chat_entry(
		"march",
		str(march_msg["sender"]),
		str(march_msg["text"]),
		str(march_msg["time"]),
		str(march_msg["emotion"])
	)
	if has_node("/root/GlobalSettings"):
		GlobalSettings.play_sfx("notify_chat")
	add_task(str(march_msg["task_id"]), str(march_msg["task_text"]), true)
	taodam_phase_unlocked.emit()
