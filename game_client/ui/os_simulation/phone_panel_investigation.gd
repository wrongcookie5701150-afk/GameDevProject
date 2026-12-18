class_name PhonePanelInvestigation
extends PhonePanelController

## Inherited right-side Gradient Pane controller for Scene 4 (Investigation Intro — 21:30 Present).
## Adapts May & March's dialogue & task checklist from PlaygroundSessionState.self_initiated_actions
## done in the Flashback (wifi_off, autosync_paused, event_checked, drive_checked) without repeating
## completed containment steps (Issue #31 / V2-08).

signal march_chat_completed
signal taodam_phase_unlocked

var march_chat_done: bool = false
var pc_containment_replied: bool = false
var is_march_typing: bool = false

var _cached_phase1_lines: Array[Dictionary] = []
var _phase1_appended_count: int = 0


func _ready() -> void:
	current_contact = "march"
	super._ready()
	var st: Object = _get_story_state()
	if st and st.has_method("get_story_flag"):
		march_chat_done = st.call("get_story_flag", "scene04_phase1_done", false) == true
		pc_containment_replied = st.call("get_story_flag", "scene04_pc_contained_done", false) == true

	var pre_wifi: bool = _has_self_action("wifi_off")
	var pre_sync: bool = _has_self_action("autosync_paused")

	if not march_chat_done and march_chat_entries.is_empty():
		current_view_mode = "chat"
		saved_view_mode = "chat"
		if current_tasks.is_empty():
			add_task("consult_march", "เล่าเหตุการณ์และปรึกษาพี่มาร์ช [Tab / C]", false)
		mark_chat_unread(true)
	else:
		march_chat_done = true
		_rebuild_chat_cards()
		if current_tasks.is_empty():
			if not (pre_wifi and pre_sync) and not pc_containment_replied:
				add_task("isolate_network", _build_missing_containment_task_text(pre_wifi, pre_sync), false)
			if pc_containment_replied or (pre_wifi and pre_sync):
				pc_containment_replied = true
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
	_cached_phase1_lines = _build_adaptive_phase1_lines()

	if chat_name_btn:
		chat_name_btn.text = "March (พี่มาร์ช)"

	await get_tree().create_timer(0.35).timeout
	if not is_march_typing or not is_instance_valid(self):
		return

	while _phase1_appended_count < _cached_phase1_lines.size():
		if not is_march_typing or not is_instance_valid(self):
			return
		var msg: Dictionary = _cached_phase1_lines[_phase1_appended_count]
		if chat_name_btn:
			chat_name_btn.text = "%s (กำลังพิมพ์...)" % str(msg.get("sender", "March"))
		await get_tree().create_timer(0.55).timeout
		if not is_instance_valid(self) or not is_march_typing:
			return

		append_chat_entry(
			"march",
			str(msg.get("sender", "March")),
			str(msg.get("text", "")),
			str(msg.get("time", "21:30")),
			str(msg.get("emotion", "normal"))
		)
		_phase1_appended_count += 1

		if msg.get("is_task", false) == true:
			play_task_chime()
			add_task(str(msg.get("task_id", "")), str(msg.get("task_text", "")), false)

		await get_tree().create_timer(0.30).timeout
		if not is_instance_valid(self) or not is_march_typing:
			return

	finish_march_chat()


func finish_march_chat() -> void:
	var already_finished: bool = march_chat_done
	is_march_typing = false
	march_chat_done = true

	var st: Object = _get_story_state()
	if st and st.has_method("set_story_flag"):
		st.call("set_story_flag", "scene04_phase1_done", true)
	set_task_completed("consult_march", true)

	if _cached_phase1_lines.is_empty():
		_cached_phase1_lines = _build_adaptive_phase1_lines()

	if not already_finished:
		while _phase1_appended_count < _cached_phase1_lines.size():
			var msg: Dictionary = _cached_phase1_lines[_phase1_appended_count]
			if msg.get("is_task", false) == true:
				add_task(str(msg.get("task_id", "")), str(msg.get("task_text", "")), false)
			append_chat_entry(
				"march",
				str(msg.get("sender", "March")),
				str(msg.get("text", "")),
				str(msg.get("time", "21:30")),
				str(msg.get("emotion", "normal"))
			)
			_phase1_appended_count += 1

	if chat_name_btn:
		chat_name_btn.text = "March (พี่มาร์ช)"

	# Branch B convergence: if both wifi_off & autosync_paused were already done in Flashback, unlock TaoDam immediately
	if _has_self_action("wifi_off") and _has_self_action("autosync_paused") and not pc_containment_replied:
		pc_containment_replied = true
		if st and st.has_method("set_story_flag"):
			st.call("set_story_flag", "scene04_pc_contained_done", true)
		taodam_phase_unlocked.emit()

	_scroll_to_bottom()
	march_chat_completed.emit()


func trigger_pc_contained_reply(instant: bool = false) -> void:
	if pc_containment_replied:
		return
	pc_containment_replied = true
	var st: Object = _get_story_state()
	if st and st.has_method("set_story_flag"):
		st.call("set_story_flag", "scene04_pc_contained_done", true)
	set_task_completed("isolate_network", true)

	if not march_chat_done:
		finish_march_chat()
		return

	var phase2_lines: Array[Dictionary] = _build_adaptive_phase2_lines()
	if instant:
		for msg: Dictionary in phase2_lines:
			append_chat_entry(
				"march",
				str(msg.get("sender", "March")),
				str(msg.get("text", "")),
				str(msg.get("time", "21:32")),
				str(msg.get("emotion", "normal"))
			)
			if msg.get("is_task", false) == true:
				add_task(str(msg.get("task_id", "")), str(msg.get("task_text", "")), false)
		taodam_phase_unlocked.emit()
		return

	_play_pc_contained_dialogue(phase2_lines)


func _play_pc_contained_dialogue(phase2_lines: Array[Dictionary]) -> void:
	if phase2_lines.size() < 2:
		taodam_phase_unlocked.emit()
		return
	var may_msg: Dictionary = phase2_lines[0]
	append_chat_entry(
		"march",
		str(may_msg["sender"]),
		str(may_msg["text"]),
		str(may_msg["time"]),
		str(may_msg["emotion"])
	)
	await get_tree().create_timer(0.75).timeout
	if not is_instance_valid(self):
		return
	var march_msg: Dictionary = phase2_lines[1]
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


# ---------------------------------------------------------------------------
# Adaptive Narrative Builders (Branch A / Partial / Branch B)
# ---------------------------------------------------------------------------
func _build_adaptive_phase1_lines() -> Array[Dictionary]:
	var wifi_done: bool = _has_self_action("wifi_off")
	var sync_done: bool = _has_self_action("autosync_paused")
	var ev_done: bool = _has_self_action("event_checked")
	var drv_done: bool = _has_self_action("drive_checked")

	var did_parts: Array[String] = []
	if wifi_done:
		did_parts.append("ตัด Wi-Fi แล้ว")
	if sync_done:
		did_parts.append("กดหยุด Cloud Auto-Sync ใน GG Disk แล้ว")
	if ev_done:
		did_parts.append("เปิดดู Event Viewer เห็นสคริปต์แปลกปลอมรันหลังเปิด Word ตอน 19:02 น.")
	if drv_done:
		did_parts.append("เช็ก Drive Activity เจอชื่อคนส่งไฟล์ตอน 18:58 น.")

	var may_summary: String = ""
	if did_parts.is_empty():
		may_summary = "พี่มาร์ชคะ พอกด Enable Content ใน Report_Final.docx เสร็จ ไฟล์ก็ถูกล็อกหมดเลย! ตอนนั้นหนูตกใจมากเลยยังไม่ได้กดแก้หรือเปิดดูอะไรเพิ่มบนคอมเลยค่ะ ไม่กล้ากดมั่ว"
	else:
		may_summary = "พอหนูเปิด Report_Final.docx แล้วกด Enable Content ไฟล์ก็โดนล็อกเลยค่ะ! ระหว่างที่เช็กดูบนเครื่อง หนู%s" % " และ".join(did_parts)

	var lines: Array[Dictionary] = [
		{
			"sender": "May",
			"time": "21:30",
			"emotion": "tire" if did_parts.is_empty() else "normal",
			"text": may_summary
		}
	]

	var log_praise: String = ""
	if ev_done and drv_done:
		log_praise = "ดีมากเลยที่รู้จักเช็กทั้ง Event Viewer กับ Drive Activity เก็บเบาะแสไว้ด้วย! "
	elif ev_done:
		log_praise = "ดีเลยที่ลองเปิดเช็ก Event Viewer เพื่อดูอาการเบื้องต้น! "
	elif drv_done:
		log_praise = "รอบคอบมากที่ไปเช็ก Drive Activity เก็บข้อมูลผู้ส่งไฟล์ไว้! "

	# Branch B: Player already isolated both Wi-Fi & Auto-Sync on their own
	if wifi_done and sync_done:
		lines.append({
			"sender": "March",
			"time": "21:30",
			"emotion": "smile",
			"text": "%sสุดยอดมากเมย์! ตั้งสติรับมือด่านแรกได้ดีเลย ทั้งตัด Wi-Fi และหยุด Cloud Auto-Sync ไว้ทัน ทำให้ไฟล์เสียไม่ซิงค์ทับงานสะอาดบนคลาวด์!" % log_praise
		})
		lines.append({
			"sender": "March",
			"time": "21:31",
			"emotion": "normal",
			"text": "ตอนนี้เครื่อง PC ถูกกักกันเบื้องต้นเรียบร้อยแล้ว ห้ามแก้ไฟล์บนเครื่องนั้นตรงๆ นะ ไปที่ชั้นหนังสือหยิบโน้ตบุ๊ก 'เต่าดำ' (TaoDam) กับ Flashdrive (EV-DRIVE) มาทำ Forensic Image ตรวจหาต้นตอกัน!",
			"is_task": true,
			"task_id": "prepare_taodam",
			"task_text": "เดินไปที่ชั้นหนังสือ หยิบโน้ตบุ๊ก 'เต่าดำ' และ Flashdrive (EV-DRIVE)"
		})
		return lines

	# Branch A (Full or Partial containment needed)
	var march_text: String = ""
	if not wifi_done and not sync_done:
		march_text = "%sคิดถูกแล้วที่ไม่กดลบหรือซ่อมมั่ว! ตอนนี้รีบไปที่เครื่อง PC ของเมย์ ตัด Wi-Fi มุมขวาล่าง แล้วเปิด GG Disk (ปุ่มนาฬิกา) กดหยุด Auto-Sync ด่วนเลย อย่าให้ไฟล์เสียซิงค์ทับบนคลาวด์!" % log_praise
	elif not wifi_done and sync_done:
		march_text = "%sเยี่ยมมากที่หยุด Auto-Sync ไว้ทัน! แต่ยังไม่ได้ตัด Wi-Fi ออกเลย รีบไปที่เครื่อง PC กดตัด Wi-Fi มุมขวาล่างก่อน เผื่อมัลแวร์ยังเชื่อมต่อออกภายนอกอยู่!" % log_praise
	else:
		march_text = "%sดีมากที่รีบตัด Wi-Fi ออกก่อน! แต่ต้องเปิด GG Disk (ปุ่มนาฬิกา) กดหยุด Cloud Auto-Sync เอาไว้ด้วยนะ เผื่อเน็ตต่อกลับขึ้นมาไฟล์เสียจะได้ไม่ซิงค์ทับคลาวด์!" % log_praise

	lines.append({
		"sender": "March",
		"time": "21:30",
		"emotion": "shock" if (not wifi_done and not sync_done) else "normal",
		"text": march_text,
		"is_task": true,
		"task_id": "isolate_network",
		"task_text": _build_missing_containment_task_text(wifi_done, sync_done)
	})
	lines.append({
		"sender": "May",
		"time": "21:31",
		"emotion": "normal",
		"text": "ได้เลยค่ะพี่! เดี๋ยวหนูไปจัดการส่วนที่เหลือให้เรียบร้อยทันทีค่ะ!"
	})
	return lines


func _build_adaptive_phase2_lines() -> Array[Dictionary]:
	var pre_wifi: bool = _has_self_action("wifi_off")
	var pre_sync: bool = _has_self_action("autosync_paused")
	var may_txt: String = "พี่มาร์ชคะ หนูจัดการตัด Wi-Fi กับหยุด Auto-Sync ใน GG Disk ครบเรียบร้อยแล้วค่ะ!"
	if pre_wifi and not pre_sync:
		may_txt = "พี่มาร์ชคะ หนูเข้าไปกดหยุด Auto-Sync ใน GG Disk ตามที่พี่บอกเรียบร้อยแล้วค่ะ (ตัด Wi-Fi ครบกับที่ทำไว้ก่อนหน้าแล้ว)!"
	elif not pre_wifi and pre_sync:
		may_txt = "พี่มาร์ชคะ หนูไปกดตัด Wi-Fi เรียบร้อยแล้วค่ะ (พร้อมกับที่หยุด Auto-Sync ไว้ก่อนหน้านี้แล้ว)!"

	return [
		{ "sender": "May", "time": "21:32", "emotion": "smile", "text": may_txt },
		{
			"sender": "March",
			"time": "21:32",
			"emotion": "confuse",
			"text": "เยี่ยมมากน้อง! ห้ามยุ่งกับไฟล์ในเครื่อง PC ตรงๆ นะ ยังมีโน้ตบุ๊ก 'เต่าดำ' (TaoDam) กับแฟลชไดรฟ์บนชั้นหนังสือใช่มั้ย? ไปเอามาใช้ทำ Forensic Image ตรวจหาต้นตอกัน!",
			"is_task": true,
			"task_id": "prepare_taodam",
			"task_text": "เดินไปที่ชั้นหนังสือ หยิบโน้ตบุ๊ก 'เต่าดำ' และ Flashdrive (EV-DRIVE)"
		}
	]


func _build_missing_containment_task_text(wifi_done: bool, sync_done: bool) -> String:
	if not wifi_done and not sync_done:
		return "ไปที่ PC ตัด Wi-Fi มุมขวาล่าง และกดหยุด Auto-Sync ใน GG Disk (ปุ่มนาฬิกา)"
	if not wifi_done:
		return "ไปที่ PC กดตัด Wi-Fi มุมขวาล่าง (Auto-Sync หยุดไว้แล้ว)"
	if not sync_done:
		return "ไปที่ PC กดหยุด Auto-Sync ใน GG Disk (ตัด Wi-Fi ไว้แล้ว)"
	return "เครื่อง PC กักกันครบแล้ว"


func _has_self_action(action_key: String) -> bool:
	var st: Object = _get_story_state()
	if st and st.has_method("has_self_initiated_action"):
		return st.call("has_self_initiated_action", action_key) == true
	return false
