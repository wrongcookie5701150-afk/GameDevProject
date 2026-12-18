class_name PhonePanelTaoDam
extends PhonePanelController

## Continuous OOP Chat/Task controller for Scene 6 (TaoDam Investigation).
## - ZERO blue shortcut/submission boxes! All tasks (T08, T06, T07, T09, T10-11) trigger automatically
##   from real in-app actions (CMD certutil, Inspector Flag Line, Decoder output).
## - When T12 Persistence is asked by March, a dedicated reply button appears directly in the chat input bar
##   (and clicking the Task 06 card also works as a fallback).
## - Preserves continuous May <-> March chat timeline via InventoryManager.playground_state.

signal march_chat_completed
signal evidence_requested(task_id: String)

var march_chat_done: bool = false
var is_march_typing: bool = false
var _chat_queue: Array[Dictionary] = []
var _is_streaming_queue: bool = false
var _persistence_reply_btn: Button = null
var _persistence_reply_active: bool = false
var _persistence_btn_tween: Tween = null

const TASK_T08_ID: String = "t08_hash"
const TASK_T08_TEXT: String = "เปิด CMD รัน certutil -hashfile Report_Final.docx MD5 เทียบกับ Evidence_Manifest.txt"

const TASK_T06_ID: String = "t06_event_log"
const TASK_T06_TEXT: String = "เปิด Windows_Event_Log.txt ใน Inspector แล้วปักหมุดบรรทัดเวลาที่เริ่มเกิดเหตุ"

const TASK_T07_ID: String = "t07_drive_log"
const TASK_T07_TEXT: String = "เปิด Drive_Activity.log ใน Inspector แล้วปักหมุดบรรทัดโดเมนปลอม (Typosquatting)"

const TASK_T09_ID: String = "t09_macro"
const TASK_T09_TEXT: String = "เปิด Report_Final.docx ใน Inspector แล้วปักหมุดไฟล์มาโครแปลกปลอมในโครงสร้าง"

const TASK_T10_ID: String = "t10_decoder"
const TASK_T10_TEXT: String = "นำโค้ด Base64 & Hex จาก vba_extracted_macro.vba ไปถอดรหัสในแอป Decoder"

const TASK_T12_ID: String = "t12_persistence"
const TASK_T12_TEXT: String = "วางแผนตัดวงจร Persistence 7 ขั้นตอนใน Safe Mode (กดปุ่มจัดลำดับใต้แชทพี่มาร์ชเพื่อส่งแผน)"

const PERSISTENCE_SUMMARY_TEXT: String = "หนูสรุปแผนตัดวงจร Persistence 7 ขั้นตอนไว้กันลืมตอนกู้เครื่อง PC นะคะ:\n1. บูต Safe Mode\n2. ปิด Scheduled Task (Office_Update_Helper)\n3. กักกันไฟล์ Office_Update_Helper.dat\n4. ลบจุดฝังตัว (Persistence)\n5. ยืนยันว่าหยุดทำงานสนิท\n6. คง Auto-Sync ปิดไว้ก่อน\n7. กู้คืนไฟล์สะอาดก่อน 19:02 น. (v2: 18:55 น.) ตามกฎ 3-2-1"

const INITIAL_CHAT_LINES: Array[Dictionary] = [
	{
		"sender": "March",
		"time": "21:46",
		"emotion": "confuse",
		"text": "น้องเมย์ เสียบแฟลชไดรฟ์ EV-01 ติดแล้วใช่มั้ย? ไฟล์หลักฐานอยู่ในไดรฟ์ E: นะ"
	},
	{
		"sender": "May",
		"time": "21:46",
		"emotion": "smile",
		"text": "ติดแล้วค่ะพี่มาร์ช! ไดรฟ์ E: ขึ้นครบเลย ต้องเริ่มตรวจจากตรงไหนก่อนคะ?"
	},
	{
		"sender": "March",
		"time": "21:47",
		"emotion": "normal",
		"text": "ขั้นแรกเปิด Evidence_Manifest.txt ใน Inspector ดูค่า MD5 แล้วเปิด CMD พิมพ์ certutil -hashfile Report_Final.docx MD5 เช็กว่าตรงกันมั้ยนะ!",
		"is_task": true,
		"task_id": TASK_T08_ID,
		"task_text": TASK_T08_TEXT
	},
	{
		"sender": "May",
		"time": "21:47",
		"emotion": "smile",
		"text": "รับทราบค่ะ เดี๋ยวหนูเปิด CMD คำนวณค่า MD5 เทียบกับ Manifest เดี๋ยวนี้!"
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
	_build_persistence_reply_button()
	task_card_clicked.connect(func(tid: String) -> void:
		if tid == TASK_T12_ID:
			evidence_requested.emit(tid)
	)
	start_initial_chat()

func _build_persistence_reply_button() -> void:
	if not _chat_input_row or _persistence_reply_btn:
		return
	var btn := Button.new()
	btn.name = "PersistenceReplyButton"
	btn.text = "จัดลำดับแผนตัดวงจร Persistence (ส่งพี่มาร์ช)"
	btn.tooltip_text = "คลิกเพื่อจัดลำดับแผนตัดวงจร Persistence 7 ขั้นตอนและส่งให้พี่มาร์ช"
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0, 34)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", FONT_THAI)
	btn.add_theme_font_size_override("font_size", 11)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.44, 0.78, 0.98)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color(0.48, 0.86, 1.0, 1.0)
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(0.16, 0.56, 0.92, 1.0)
	sb_h.border_color = Color(0.70, 0.96, 1.0, 1.0)
	var sb_p := sb.duplicate() as StyleBoxFlat
	sb_p.bg_color = Color(0.08, 0.34, 0.62, 1.0)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_stylebox_override("focus", sb_h)
	btn.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	btn.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
	btn.add_theme_color_override("font_pressed_color", Color(1, 1, 1, 1))
	btn.pressed.connect(func() -> void:
		evidence_requested.emit(TASK_T12_ID)
	)
	btn.hide()
	_chat_input_row.add_child(btn)
	_persistence_reply_btn = btn

func set_persistence_reply_ready(ready: bool) -> void:
	_persistence_reply_active = ready
	if not _persistence_reply_btn:
		_build_persistence_reply_button()
	if _persistence_btn_tween and _persistence_btn_tween.is_valid():
		_persistence_btn_tween.kill()
	_persistence_btn_tween = null

	if ready:
		if line_edit:
			line_edit.hide()
		if send_btn:
			send_btn.hide()
		if _persistence_reply_btn:
			_persistence_reply_btn.show()
			_persistence_reply_btn.modulate = Color(1, 1, 1, 1)
			_persistence_btn_tween = create_tween().set_loops()
			_persistence_btn_tween.tween_property(_persistence_reply_btn, "modulate", Color(1.16, 1.24, 1.32, 1.0), 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			_persistence_btn_tween.tween_property(_persistence_reply_btn, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		if _persistence_reply_btn:
			_persistence_reply_btn.modulate = Color(1, 1, 1, 1)
			_persistence_reply_btn.hide()
		if line_edit:
			line_edit.show()
		if send_btn:
			send_btn.show()

func get_persistence_reply_button() -> Button:
	return _persistence_reply_btn

func update_evidence_ui() -> void:
	# Kept as no-op for compatibility; all blue submission boxes are permanently removed.
	pass

func send_march_hint(hint_text: String) -> void:
	play_task_chime()
	append_chat_entry("march", "March", hint_text, _default_chat_time())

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
		if chat_name_btn:
			chat_name_btn.text = "March (พี่มาร์ช)"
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
	var activate_persistence_reply: bool = bool(item.get("activate_persistence_reply", false))

	if chat_name_btn:
		chat_name_btn.text = "%s (กำลังพิมพ์...)" % sender

	await get_tree().create_timer(0.45).timeout
	if not is_instance_valid(self):
		return

	append_chat_entry("march", sender, text, time_str, emo)

	if is_task:
		play_task_chime()
		add_task(task_id, task_text, false, is_clickable)
	if activate_persistence_reply:
		set_persistence_reply_ready(true)

	if chat_name_btn:
		chat_name_btn.text = "March (พี่มาร์ช)"

	await get_tree().create_timer(0.22).timeout
	if not is_instance_valid(self):
		return

	_process_chat_queue()

func on_hash_verified() -> void:
	set_task_completed(TASK_T08_ID, true)
	queue_march_dialogue([
		{
			"sender": "May",
			"time": "21:50",
			"emotion": "smile",
			"text": "พี่มาร์ชคะ หนูรัน certutil เทียบค่า MD5 ของ Report_Final.docx กับ Manifest แล้ว ตรงกันเป๊ะเลย (7d4a2b6...) แปลว่าไฟล์หลักฐานไม่ถูกแก้ระหว่างก๊อปมาใช่มั้ยคะ?"
		},
		{
			"sender": "March",
			"time": "21:50",
			"emotion": "smile",
			"text": "ใช่เลยน้องเมย์! Chain of Custody สมบูรณ์ 100% ต่อไปเปิด Windows_Event_Log.txt ใน Inspector แล้วคลิกปักหมุดบรรทัดเวลาที่เริ่มเปิดไฟล์ Word ให้พี่ดูหน่อย!",
			"is_task": true,
			"task_id": TASK_T06_ID,
			"task_text": TASK_T06_TEXT
		}
	])

func on_event_log_verified() -> void:
	set_task_completed(TASK_T06_ID, true)
	queue_march_dialogue([
		{
			"sender": "May",
			"time": "21:53",
			"emotion": "confuse",
			"text": "หนูเจอแล้วค่ะพี่! ตอน 19:02:10 น. มี WINWORD.EXE เปิดไฟล์ Report_Final.docx แบบนี้ต้นเหตุเริ่มตอน 19:02 น. (ก่อนเกิดเหตุคือ 18:55) ใช่มั้ยคะ?"
		},
		{
			"sender": "March",
			"time": "21:53",
			"emotion": "smile",
			"text": "ใช่เลย! เป๊ะมาก 19:02 น. คือจุดเริ่มต้นเหตุการณ์ ต่อไปเปิด Drive_Activity.log ใน Inspector สังเกตโดเมนผู้ส่งดีๆ แล้วปักหมุดบรรทัดที่ผิดปกติเลย!",
			"is_task": true,
			"task_id": TASK_T07_ID,
			"task_text": TASK_T07_TEXT
		}
	])

func on_drive_history_verified() -> void:
	set_task_completed(TASK_T07_ID, true)
	queue_march_dialogue([
		{
			"sender": "May",
			"time": "21:56",
			"emotion": "shock",
			"text": "อ้าว! บัญชีที่ส่งไฟล์ตอน 18:58 ไม่ใช่ของเมษาค่ะ มันสะกดว่า @universcity.example เกินตัว c มาตัวนึง แบบนี้คือการหลอกเลียนแบบโดเมน (Typosquatting) ใช่มั้ยคะ?"
		},
		{
			"sender": "March",
			"time": "21:56",
			"emotion": "smile",
			"text": "ใช่แล้วน้องเมย์! ตาไวมาก ทีนี้ลองเปิดดูโครงสร้างข้างใน Report_Final.docx ใน Inspector แล้วปักหมุดไฟล์มาโครแปลกปลอมที่แอบซ่อนอยู่เลย",
			"is_task": true,
			"task_id": TASK_T09_ID,
			"task_text": TASK_T09_TEXT
		}
	])

func on_macro_inspected() -> void:
	set_task_completed(TASK_T09_ID, true)
	queue_march_dialogue([
		{
			"sender": "May",
			"time": "21:59",
			"emotion": "shock",
			"text": "เจอตัวการแล้วค่ะ! ใน Report_Final.docx มี word/vbaProject.bin ซ่อนอยู่ เป็น Macro ที่แอบรันตอนหนูกด Enable Content แน่ๆ เลย"
		},
		{
			"sender": "March",
			"time": "21:59",
			"emotion": "normal",
			"text": "จับได้คาหนังคาเขา! เปิดดูโค้ด Base64 และ Hex ใน vba_extracted_macro.vba แล้วเอาไปถอดรหัสในแอป Decoder ดูว่ามันแอบลงไฟล์ชื่ออะไรและโหมดทำลายแบบไหน!",
			"is_task": true,
			"task_id": TASK_T10_ID,
			"task_text": TASK_T10_TEXT
		}
	])

func on_helper_name_decoded() -> void:
	play_task_chime()
	queue_march_dialogue([
		{
			"sender": "May",
			"time": "22:01",
			"emotion": "shock",
			"text": "พี่มาร์ชคะ! หนูถอดรหัส Base64 ได้แล้ว ชื่อตัวแฝงคือ Office_Update_Helper ค่ะ! เดี๋ยวหนูถอดรหัส Hex ของโหมดการทำงานต่อเลยนะคะ!"
		},
		{
			"sender": "March",
			"time": "22:01",
			"emotion": "normal",
			"text": "เยี่ยมมากน้อง! ลองถอดรหัส Hex (แล้วกด '↑ Use Output' ถอด Base64 ซ้ำอีกชั้น) ดูซิว่าโหมดมันสั่งทำอะไร!"
		}
	])

func on_mode_only_decoded() -> void:
	play_task_chime()
	queue_march_dialogue([
		{
			"sender": "May",
			"time": "22:02",
			"emotion": "shock",
			"text": "แย่แล้วพี่! โหมดการทำงานที่ถอดได้คือ FILE_WIPE (ลบ/เขียนทับไฟล์) ค่ะ! เดี๋ยวหนูถอดรหัส Base64 หาชื่อไฟล์ตัวแฝงให้ครบด้วยนะคะ!"
		},
		{
			"sender": "March",
			"time": "22:02",
			"emotion": "shock",
			"text": "FILE_WIPE เลยเหรอ?! รีบเอาโค้ด Base64 ของ rawTarget ไปถอดรหัสหาชื่อไฟล์ตัวแฝงให้ครบด้วยนะน้องเมย์ จะได้รู้ว่ามันฝังตัวไว้ชื่ออะไร!"
		}
	])

func on_decoding_complete() -> void:
	play_task_chime()
	set_task_completed(TASK_T10_ID, true)
	queue_march_dialogue([
		{
			"sender": "May",
			"time": "22:03",
			"emotion": "shock",
			"text": "ครบหมดแล้วค่ะพี่! มันฝัง Office_Update_Helper.dat กับ Scheduled Task ไว้ แถมโหมดเป็น FILE_WIPE ถ้าเรารีสตาร์ทหรือกู้ไฟล์เลยมันจะกลับมาทำลายซ้ำแน่ๆ!"
		},
		{
			"sender": "March",
			"time": "22:03",
			"emotion": "normal",
			"text": "ดีมากที่เจอทัน! งั้นก่อนกลับไปกู้เครื่อง PC เรามาวางแผนตัดวงจร Persistence 7 ขั้นตอนใน Safe Mode กันก่อน กดปุ่มจัดลำดับด้านล่างช่องแชทนี้เพื่อส่งแผนให้พี่ดูได้เลย!",
			"is_task": true,
			"task_id": TASK_T12_ID,
			"task_text": TASK_T12_TEXT,
			"clickable": true,
			"activate_persistence_reply": true
		}
	])

func on_persistence_stopped() -> void:
	set_persistence_reply_ready(false)
	set_task_completed(TASK_T12_ID, true)
	var may_entry := {
		"sender": "May",
		"time": "22:08",
		"emotion": "smile",
		"text": PERSISTENCE_SUMMARY_TEXT
	}
	var march_entry := {
		"sender": "March",
		"time": "22:08",
		"emotion": "smile",
		"text": "แผนนี้รัดกุมมาก ตกลงตามนี้เลยน้องเมย์! พี่บันทึกสรุปนี้ไว้ในแชทให้แล้ว เปิดดูทวนตอนกลับไปกู้ไฟล์บนเครื่อง PC ได้ตลอดเลย ลุย!"
	}
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state:
		inv.playground_state.persistence_chat_summary = [may_entry.duplicate(true), march_entry.duplicate(true)]
	queue_march_dialogue([may_entry, march_entry])

func _march_auto_reply() -> void:
	await get_tree().create_timer(0.8).timeout
	if not is_instance_valid(self):
		return

	var advice: String = ""
	if not _is_task_done(TASK_T08_ID):
		advice = "เปิด CMD พิมพ์ certutil -hashfile Report_Final.docx MD5 แล้วเทียบกับ Evidence_Manifest.txt ได้เลย!"
	elif not _is_task_done(TASK_T06_ID):
		advice = "เปิด Windows_Event_Log.txt ใน Inspector แล้วดับเบิลคลิกหรือกดปักหมุดบรรทัดที่ WINWORD.EXE เริ่มทำงานนะ!"
	elif not _is_task_done(TASK_T07_ID):
		advice = "เปิด Drive_Activity.log ใน Inspector แล้วปักหมุดบรรทัดที่โดเมนอีเมลสะกดผิดเพี้ยนดูนะ!"
	elif not _is_task_done(TASK_T09_ID):
		advice = "เปิด Report_Final.docx ใน Inspector แล้วปักหมุดไฟล์มาโครแปลกปลอมในโครงสร้างไฟล์!"
	elif not _is_task_done(TASK_T10_ID):
		advice = "คัดลอก Base64 และ Hex จาก vba_extracted_macro.vba ไปถอดรหัสในแอป Decoder บน Desktop เลย!"
	elif not _is_task_done(TASK_T12_ID):
		advice = "กดปุ่ม 'จัดลำดับแผนตัดวงจร Persistence' ด้านล่างช่องแชทนี้เพื่อเรียงและส่งแผน 7 ขั้นตอนให้พี่ได้เลย!"
	else:
		advice = "สืบสวนครบแล้ว ลุกจากเต่าดำกลับห้องนอนไปกู้คืนไฟล์บน PC ได้เลยน้อง!"

	append_chat_entry("march", "March", advice, _default_chat_time(), "normal")

func _is_task_done(task_id: String) -> bool:
	for t: Dictionary in current_tasks:
		if t.get("id", "") == task_id:
			return bool(t.get("completed", false))
	return false
