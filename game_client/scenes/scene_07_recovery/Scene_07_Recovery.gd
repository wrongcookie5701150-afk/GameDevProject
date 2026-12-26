extends Control

## Scene 7 — Dedicated Safe Mode PC Recovery, Light-Theme 3-2-1 Backup & MS Word Branching Flowchart (v2.1):
## - Cuts directly into dedicated Safe Mode Desktop (%SafeModeDesktop) with unmistakable Safe Mode corners & status bar.
## - Displays a one-time upfront plan Dialogue Box (%StoryDialogueBox), then closes for quiet hands-on play.
## - All PC utility windows (TaskSchedulerApp, MalwareQuarantineApp, Puzzle_321_Backup, RecoveredFolderWindow,
##   WordIncidentFlowchartPuzzle) use crisp Windows Light Theme and fit strictly inside 960x540.
## - If stuck/idle >18s, May voices a state-aware thought bubble (%MayThoughtBubble).
## - [Tab] toggles %UniversalItemPanel anytime; "ลุกจากคอม" lets May return to Scene 4 bedroom freely anytime.

const MAIN_MENU_PATH: String = "res://ui/menus/MainMenu.tscn"
const SCENE_04_BEDROOM_PATH: String = "res://scenes/scene_04_investigation_intro/Scene_04_Investigation_Intro.tscn"

const IDLE_BUBBLE_SEC: float = 18.0

const T12_CANONICAL_SEQUENCE: Array[String] = [
	"safe_mode",
	"disable_task",
	"quarantine_helper",
	"check_persistence",
	"confirm_stopped",
	"pause_cloud_sync",
	"restore_backup"
]

@onready var safe_mode_desktop: Control = %SafeModeDesktop
@onready var task_scheduler_app: Control = %TaskSchedulerApp
@onready var quarantine_app: Control = %MalwareQuarantineApp
@onready var recovered_folder_win: Control = %RecoveredFolderWindow
@onready var backup_puzzle: BackupRecoveryPuzzle = %Puzzle_321_Backup
@onready var word_flowchart_puzzle: BasePuzzleUI = %WordIncidentFlowchartPuzzle
@onready var may_thought_bubble: Control = safe_mode_desktop.get_node_or_null("MayThoughtBubble") as Control if (safe_mode_desktop and safe_mode_desktop.get_node_or_null("MayThoughtBubble")) else %MayThoughtBubble
@onready var universal_item_panel: Control = %UniversalItemPanel
@onready var warning_toast: PanelContainer = %RecoveryWarningToast
@onready var warning_toast_label: Label = %RecoveryWarningLabel
@onready var story_dialogue_box: PanelContainer = %StoryDialogueBox
@onready var evaluation_ui: KsaEvaluation = %KSA_Evaluation_UI

var _in_safe_mode: bool = true
var _task_removed: bool = false
var _payload_quarantined: bool = false
var _persistence_cleaned: bool = false
var _persistence_wrong_attempts: int = 0
var _persistence_error_log: Array[String] = []
var _phase7a_started_msec: int = 0
var _t12_dispatched: bool = false

var _backup_completed: bool = false
var _recovered_folder_inspected: bool = false
var _word_completed: bool = false
var _warning_toast_id: int = 0
var _idle_timer: float = 0.0


func _ready() -> void:
	if has_node("/root/GlobalSettings") and GlobalSettings.has_method("play_bgm"):
		GlobalSettings.play_bgm("investigation", -0.5, 0.85)
	_phase7a_started_msec = Time.get_ticks_msec()
	TelemetryManager.start_task_timer("T12")

	var inv = get_node_or_null("/root/InventoryManager")
	if inv:
		if inv.has_method("hide_inventory"):
			inv.hide_inventory()
		if inv.has_method("ensure_field_manual"):
			inv.ensure_field_manual()
		if "playground_state" in inv and inv.playground_state:
			inv.playground_state.safe_mode_active = true

	if universal_item_panel and universal_item_panel.has_method("set_call_march_visible"):
		universal_item_panel.call("set_call_march_visible", false)

	if backup_puzzle and "idle_highlight_seconds" in backup_puzzle:
		backup_puzzle.idle_highlight_seconds = 0.0
	if word_flowchart_puzzle and "idle_highlight_seconds" in word_flowchart_puzzle:
		word_flowchart_puzzle.idle_highlight_seconds = 0.0

	_restore_saved_recovery_progress()
	_wire_safe_mode_desktop()
	_wire_phase7a_apps()

	if recovered_folder_win:
		recovered_folder_win.hide()
		if recovered_folder_win.has_signal("open_word_requested") and not recovered_folder_win.is_connected("open_word_requested", _open_ms_word_posttest):
			recovered_folder_win.connect("open_word_requested", _open_ms_word_posttest)

	backup_puzzle.hide()
	word_flowchart_puzzle.hide()
	evaluation_ui.hide()
	if warning_toast:
		warning_toast.hide()

	if not backup_puzzle.puzzle_resolved.is_connected(_on_backup_recovered):
		backup_puzzle.puzzle_resolved.connect(_on_backup_recovered)
	if not word_flowchart_puzzle.puzzle_resolved.is_connected(_on_word_flowchart_completed):
		word_flowchart_puzzle.puzzle_resolved.connect(_on_word_flowchart_completed)
	if not evaluation_ui.puzzle_resolved.is_connected(_on_evaluation_acknowledged):
		evaluation_ui.puzzle_resolved.connect(_on_evaluation_acknowledged)

	_sync_desktop_indicators()

	if not _get_story_flag("scene07_intro_plan_shown"):
		_set_story_flag("scene07_intro_plan_shown", true)
		_play_opening_recovery_plan()


func _process(delta: float) -> void:
	if evaluation_ui and evaluation_ui.visible:
		return
	if (story_dialogue_box and story_dialogue_box.visible) or (universal_item_panel and universal_item_panel.visible):
		_idle_timer = 0.0
		return

	_idle_timer += delta
	if _idle_timer >= IDLE_BUBBLE_SEC:
		_idle_timer = 0.0
		_emit_may_idle_thought()


func _input(event: InputEvent) -> void:
	if (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed):
		_idle_timer = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if evaluation_ui and evaluation_ui.visible:
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused and (focused is LineEdit or focused is TextEdit):
		return

	if event.is_action_pressed("Exit") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Q):
		if universal_item_panel and universal_item_panel.visible and universal_item_panel.has_method("close_panel"):
			universal_item_panel.call("close_panel")
			get_viewport().set_input_as_handled()
			return
		if word_flowchart_puzzle and word_flowchart_puzzle.visible and not _word_completed:
			word_flowchart_puzzle.hide()
			get_viewport().set_input_as_handled()
			return
		if backup_puzzle and backup_puzzle.visible:
			backup_puzzle.hide()
			get_viewport().set_input_as_handled()
			return
		if recovered_folder_win and recovered_folder_win.visible:
			recovered_folder_win.hide()
			get_viewport().set_input_as_handled()
			return
		if quarantine_app and quarantine_app.visible:
			quarantine_app.hide()
			get_viewport().set_input_as_handled()
			return
		if task_scheduler_app and task_scheduler_app.visible:
			task_scheduler_app.hide()
			get_viewport().set_input_as_handled()
			return


# ---------------------------------------------------------------------------
# #11 One-Time Upfront Safe Mode Plan Dialogue & May's Idle Thought Bubble
# ---------------------------------------------------------------------------
func _play_opening_recovery_plan() -> void:
	if not story_dialogue_box or not story_dialogue_box.has_method("play_sequence"):
		return
	story_dialogue_box.call("play_sequence", [
		{
			"speaker": "เมย์ (คอมหลัก — SAFE MODE)",
			"character": "may",
			"emotion": "normal",
			"text": "เปิดคอมหลักเข้า Safe Mode มาแล้ว! ตอนนี้ตัวร้าย Office_Update_Helper ไม่ถูกรันอัตโนมัติ เราจัดการถอนรากถอนโคนตามแผนได้เลย"
		},
		{
			"speaker": "เมย์ (แผนกู้คืน 3 ขั้นตอน)",
			"character": "may",
			"emotion": "smile",
			"text": "1) เปิด Task Scheduler ลบตัวตั้งเวลา -> 2) เปิด AppData กักกันและลบไฟล์ .dat -> 3) เปิด GG Disk กู้ไฟล์สะอาดก่อน 19:02 น. แล้วเข้า MS Word สรุปรายงาน!"
		}
	])


func _show_may_thought(text: String, emotion: String = "confuse") -> void:
	if may_thought_bubble and may_thought_bubble.has_method("show_thought"):
		may_thought_bubble.call("show_thought", text, 6.8, emotion)


func _emit_may_idle_thought() -> void:
	if word_flowchart_puzzle and word_flowchart_puzzle.visible:
		_show_may_thought("ทบทวนที่เราทำมา: กักกันตัดเน็ต -> เช็กประวัติ -> แยกกิ่งทำ EV-01 ไปตรวจบนเต่าดำ -> เข้า Safe Mode ลบ Task/ไฟล์ -> กู้ Backup 18:55!", "normal")
		return
	if not _task_removed:
		_show_may_thought("ขั้นแรกใน Safe Mode... ต้องเปิด 'Task Scheduler' ไปลบตัวตั้งเวลา Office_Update_Helper ออกก่อน!", "confuse")
	elif not _payload_quarantined:
		_show_may_thought("ลบ Scheduled Task แล้ว! ต่อไปเปิด 'AppData (กักกันไฟล์)' เพื่อลบไฟล์ Office_Update_Helper.dat ออกได้เลย", "normal")
	elif not _backup_completed:
		if backup_puzzle and backup_puzzle.visible:
			_show_may_thought("มัลแวร์รันตอน 19:02 น. ต้องเลือกเวอร์ชัน v2 (18:55 น.) กู้ลงไดรฟ์แยก (Separate external drive) ตามกฎ 3-2-1!", "normal")
		else:
			_show_may_thought("เครื่องสะอาดปลอดภัยแล้ว! กดไอคอน 'GG Disk (Backup)' เพื่อกู้คืนไฟล์งานเวอร์ชันสะอาดก่อนเวลา 19:02 น. ได้เลย", "smile")
	elif not _word_completed:
		_show_may_thought("ไฟล์สไลด์กลับมาครบแล้ว เหลือเปิดแอป 'MS Word' เพื่อจัดทำแผนผัง Flowchart สรุปเหตุการณ์ส่งเมษา!", "smile")


# ---------------------------------------------------------------------------
# Dedicated Safe Mode Desktop & Persistence Wiring
# ---------------------------------------------------------------------------
func _wire_safe_mode_desktop() -> void:
	if not safe_mode_desktop:
		return
	if safe_mode_desktop.has_signal("app_requested") and not safe_mode_desktop.is_connected("app_requested", _on_safe_desktop_app_requested):
		safe_mode_desktop.connect("app_requested", _on_safe_desktop_app_requested)
	if safe_mode_desktop.has_signal("items_requested") and not safe_mode_desktop.is_connected("items_requested", _on_safe_desktop_items_requested):
		safe_mode_desktop.connect("items_requested", _on_safe_desktop_items_requested)
	if safe_mode_desktop.has_signal("leave_pc_requested") and not safe_mode_desktop.is_connected("leave_pc_requested", _on_leave_pc_to_bedroom):
		safe_mode_desktop.connect("leave_pc_requested", _on_leave_pc_to_bedroom)


func _on_safe_desktop_app_requested(app_id: String) -> void:
	_idle_timer = 0.0
	match app_id:
		"task_scheduler":
			_open_task_scheduler_app()
		"quarantine":
			_open_quarantine_app()
		"gg_disk":
			_open_gg_disk_backup_puzzle()
		"group_folder":
			_on_group_folder_pressed()
		"ms_word":
			_on_locked_or_ready_word_pressed()


func _on_safe_desktop_items_requested() -> void:
	if universal_item_panel and universal_item_panel.has_method("toggle_panel"):
		universal_item_panel.call("toggle_panel")


func _on_leave_pc_to_bedroom() -> void:
	if evaluation_ui and evaluation_ui.visible:
		return
	_save_recovery_progress()
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and "investigation_phase" in inv and inv.investigation_phase > 2:
		inv.investigation_phase = 2
	var result: Error = GlobalSettings.change_scene_preloaded(get_tree(), SCENE_04_BEDROOM_PATH) if has_node("/root/GlobalSettings") else get_tree().change_scene_to_file(SCENE_04_BEDROOM_PATH)
	if result != OK:
		push_error("Unable to return to Scene 4 bedroom: %s (error %d)" % [SCENE_04_BEDROOM_PATH, result])


func _wire_phase7a_apps() -> void:
	if task_scheduler_app:
		task_scheduler_app.hide()
		task_scheduler_app.call("set_safe_mode_state", true)
		if _task_removed:
			task_scheduler_app.set("_malicious_disabled", true)
			task_scheduler_app.set("_malicious_removed", true)
			if task_scheduler_app.has_method("_refresh_rows_and_detail"):
				task_scheduler_app.call("_refresh_rows_and_detail")
		if task_scheduler_app.has_signal("malicious_task_removed") and not task_scheduler_app.is_connected("malicious_task_removed", _on_malicious_task_removed):
			task_scheduler_app.connect("malicious_task_removed", _on_malicious_task_removed)
		if task_scheduler_app.has_signal("wrong_action_attempted") and not task_scheduler_app.is_connected("wrong_action_attempted", _on_phase7a_wrong_action):
			task_scheduler_app.connect("wrong_action_attempted", _on_phase7a_wrong_action)

	if quarantine_app:
		quarantine_app.hide()
		quarantine_app.call("set_system_state", true, _task_removed, _payload_quarantined)
		if quarantine_app.has_signal("quarantine_attempted") and not quarantine_app.is_connected("quarantine_attempted", _on_quarantine_attempted):
			quarantine_app.connect("quarantine_attempted", _on_quarantine_attempted)
		if quarantine_app.has_signal("malware_quarantined") and not quarantine_app.is_connected("malware_quarantined", _on_malware_quarantined):
			quarantine_app.connect("malware_quarantined", _on_malware_quarantined)
		if quarantine_app.has_signal("benign_quarantine_blocked") and not quarantine_app.is_connected("benign_quarantine_blocked", func() -> void: _on_phase7a_wrong_action("benign_file_delete_attempted")):
			quarantine_app.connect("benign_quarantine_blocked", func() -> void: _on_phase7a_wrong_action("benign_file_delete_attempted"))


func _sync_desktop_indicators() -> void:
	if safe_mode_desktop:
		if safe_mode_desktop.has_method("set_cleanup_status"):
			safe_mode_desktop.call("set_cleanup_status", _task_removed, _payload_quarantined, _backup_completed)
		if safe_mode_desktop.has_method("set_word_unlocked"):
			safe_mode_desktop.call("set_word_unlocked", _backup_completed)


# ---------------------------------------------------------------------------
# Phase 7A — Hands-on Safe Mode Persistence Cleanup (T12)
# ---------------------------------------------------------------------------
func _open_task_scheduler_app() -> void:
	if _is_modal_puzzle_blocking():
		return
	if warning_toast:
		warning_toast.hide()
	if may_thought_bubble and may_thought_bubble.has_method("hide_thought"):
		may_thought_bubble.call("hide_thought")
	if quarantine_app:
		quarantine_app.hide()
	if recovered_folder_win:
		recovered_folder_win.hide()
	if task_scheduler_app:
		task_scheduler_app.show()
		task_scheduler_app.move_to_front()


func _open_quarantine_app() -> void:
	if _is_modal_puzzle_blocking():
		return
	if warning_toast:
		warning_toast.hide()
	if may_thought_bubble and may_thought_bubble.has_method("hide_thought"):
		may_thought_bubble.call("hide_thought")
	if task_scheduler_app:
		task_scheduler_app.hide()
	if recovered_folder_win:
		recovered_folder_win.hide()
	if quarantine_app:
		quarantine_app.show()
		quarantine_app.move_to_front()


func _on_phase7a_wrong_action(reason_code: String) -> void:
	_persistence_wrong_attempts += 1
	_persistence_error_log.append(reason_code)
	if has_node("/root/GlobalSettings"):
		GlobalSettings.play_sfx("notify_alert", 0.03, -2.0)


func _on_quarantine_attempted() -> void:
	if not _task_removed:
		_on_phase7a_wrong_action("quarantine_before_task_removed")
		_show_warning_toast("ระวัง! ตัวตั้งเวลา Office_Update_Helper ใน Task Scheduler ยังค้างอยู่ ไปลบ Scheduled Task ก่อนลบไฟล์เพย์โหลด!")


func _on_malicious_task_removed() -> void:
	if _task_removed:
		return
	_task_removed = true
	if warning_toast:
		warning_toast.hide()
	if has_node("/root/GlobalSettings"):
		GlobalSettings.play_sfx("notify_info", 0.04, -3.0)
	if quarantine_app:
		quarantine_app.call("set_system_state", true, true, _payload_quarantined)
	_save_recovery_progress()
	_sync_desktop_indicators()
	_show_may_thought("✓ ลบตัวตั้งเวลา Office_Update_Helper แล้ว! ต่อไปเปิด 'AppData (กักกันไฟล์)' เพื่อลบไฟล์ .dat ออกได้เลย", "smile")


func _on_malware_quarantined() -> void:
	if _payload_quarantined:
		return
	_payload_quarantined = true
	_persistence_cleaned = (_in_safe_mode and _task_removed and _payload_quarantined)

	if quarantine_app:
		quarantine_app.call("set_system_state", true, true, true)

	var inv = get_node_or_null("/root/InventoryManager")
	if inv:
		if "playground_state" in inv and inv.playground_state:
			inv.playground_state.persistence_cleaned = true
		if inv.has_method("add_panel_item"):
			inv.call("add_panel_item", "note_persistence_stop")
		if inv.has_method("pin_note_by_id"):
			inv.call("pin_note_by_id", "note_persistence_stop")

	_save_recovery_progress()
	_sync_desktop_indicators()
	_dispatch_t12_persistence_telemetry()
	_show_may_thought("✓ เครื่องสะอาดปลอดภัย 100% แล้ว! กดไอคอน 'GG Disk (Backup)' เพื่อกู้คืนไฟล์เวอร์ชันสะอาดก่อน 19:02 น. ได้เลย!", "smile")


func _dispatch_t12_persistence_telemetry() -> void:
	if _t12_dispatched:
		return
	_t12_dispatched = true

	var duration_sec: float = TelemetryManager.stop_task_timer("T12")
	if duration_sec <= 0.0 and _phase7a_started_msec > 0:
		duration_sec = maxf(0.1, float(Time.get_ticks_msec() - _phase7a_started_msec) / 1000.0)

	var param := SequenceTelemetryParam.new()
	param.scene_id = "Scene_05"
	param.task_id = "T12"
	param.event_type = "puzzle_submitted"
	param.duration_seconds = duration_sec
	param.is_correct = true
	param.attempt_count = 1 + _persistence_wrong_attempts
	param.hint_used = false
	param.sequence_steps = T12_CANONICAL_SEQUENCE.duplicate()
	param.sequence_correct = true
	param.metrics = {
		"puzzle_id": "P07",
		"wrong_order_attempts": _persistence_wrong_attempts,
		"error_patterns": _persistence_error_log.duplicate(),
		"hint_tier_reached": 0
	}
	param.sync_metrics()
	TelemetryManager.track_param(param)


# ---------------------------------------------------------------------------
# Phase 7B — Light-Theme GG Disk 3-2-1 Backup (T13) & Recovered Folder
# ---------------------------------------------------------------------------
func _on_group_folder_pressed() -> void:
	if _is_modal_puzzle_blocking():
		return
	if not _persistence_cleaned:
		_on_phase7a_wrong_action("opened_infected_folder_before_cleanup")
		_show_warning_toast("ไฟล์ในโฟลเดอร์งานกลุ่มยังเสียหายและมัลแวร์ยังฝังตัวอยู่! ลบ Task ใน Task Scheduler และกักกันไฟล์ใน AppData ก่อน")
		return
	if not _backup_completed:
		_show_warning_toast("เครื่องสะอาดแล้ว! กดไอคอน 'GG Disk (Backup)' เพื่อกู้คืนไฟล์งานกลุ่มเวอร์ชันสะอาดก่อน")
		return
	_open_recovered_folder()


func _open_gg_disk_backup_puzzle() -> void:
	if _is_modal_puzzle_blocking():
		return
	if not _persistence_cleaned:
		_on_phase7a_wrong_action("ggdisk_before_persistence_cleanup")
		_show_warning_toast("อันตราย! มัลแวร์โหมด FILE_WIPE ยังฝังตัวอยู่ในเครื่อง ถ้ากู้ไฟล์ลงมาตอนนี้ ไฟล์จะถูกทำลายซ้ำทันที! ถอน Task & ลบไฟล์ใน AppData ให้ครบก่อน")
		return
	if _backup_completed:
		_open_recovered_folder()
		return
	if warning_toast:
		warning_toast.hide()
	if may_thought_bubble and may_thought_bubble.has_method("hide_thought"):
		may_thought_bubble.call("hide_thought")
	if task_scheduler_app:
		task_scheduler_app.hide()
	if quarantine_app:
		quarantine_app.hide()
	if recovered_folder_win:
		recovered_folder_win.hide()

	backup_puzzle.show()
	backup_puzzle.move_to_front()
	backup_puzzle.start_puzzle()


func _on_backup_recovered() -> void:
	_backup_completed = true
	backup_puzzle.hide()

	var inv = get_node_or_null("/root/InventoryManager")
	if inv:
		if inv.has_method("add_panel_item"):
			inv.call("add_panel_item", "note_backup_recovery")
		if inv.has_method("pin_note_by_id"):
			inv.call("pin_note_by_id", "note_backup_recovery")

	_save_recovery_progress()
	_sync_desktop_indicators()
	_open_recovered_folder()


func _open_recovered_folder() -> void:
	_recovered_folder_inspected = true
	if may_thought_bubble and may_thought_bubble.has_method("hide_thought"):
		may_thought_bubble.call("hide_thought")
	if task_scheduler_app:
		task_scheduler_app.hide()
	if quarantine_app:
		quarantine_app.hide()
	if recovered_folder_win:
		if recovered_folder_win.has_method("open_folder"):
			recovered_folder_win.call("open_folder")
		else:
			recovered_folder_win.show()
			recovered_folder_win.move_to_front()


# ---------------------------------------------------------------------------
# Phase 7C — Light-Theme MS Word Branching Flowchart (T14) -> End Credit (T15)
# ---------------------------------------------------------------------------
func _on_locked_or_ready_word_pressed() -> void:
	if _word_completed:
		return
	if not _persistence_cleaned:
		_show_warning_toast("ยังเปิด MS Word ตอนนี้ไม่ได้! ต้องถอน Scheduled Task และกักกันไฟล์มัลแวร์ใน AppData ให้เสร็จก่อน")
		return
	if not _backup_completed:
		_show_warning_toast("กู้คืนไฟล์งานกลุ่มจาก 'GG Disk (Backup)' ให้เรียบร้อยก่อนเปิด MS Word สรุปรายงาน")
		return
	_open_ms_word_posttest()


func _open_ms_word_posttest() -> void:
	if not _backup_completed or _word_completed:
		return
	if may_thought_bubble and may_thought_bubble.has_method("hide_thought"):
		may_thought_bubble.call("hide_thought")
	if recovered_folder_win:
		recovered_folder_win.hide()
	if task_scheduler_app:
		task_scheduler_app.hide()
	if quarantine_app:
		quarantine_app.hide()
	if universal_item_panel and universal_item_panel.visible and universal_item_panel.has_method("close_panel"):
		universal_item_panel.call("close_panel")

	word_flowchart_puzzle.show()
	word_flowchart_puzzle.move_to_front()
	if not word_flowchart_puzzle.get("_task_started"):
		word_flowchart_puzzle.start_puzzle()


func _on_word_flowchart_completed() -> void:
	_word_completed = true
	word_flowchart_puzzle.hide()

	var inv = get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state:
		inv.playground_state.posttest_score = TelemetryManager.posttest_score
		if TelemetryManager.pretest_score < 0:
			TelemetryManager.pretest_score = int(inv.playground_state.get_baseline_score())

	if universal_item_panel:
		universal_item_panel.hide()
	if may_thought_bubble and may_thought_bubble.has_method("hide_thought"):
		may_thought_bubble.call("hide_thought")
	if story_dialogue_box:
		story_dialogue_box.hide()
	if safe_mode_desktop:
		safe_mode_desktop.hide()

	evaluation_ui.z_as_relative = false
	evaluation_ui.z_index = 300
	evaluation_ui.show()
	evaluation_ui.move_to_front()
	evaluation_ui.start_puzzle()


func _show_warning_toast(message: String) -> void:
	if not warning_toast or not warning_toast_label:
		return
	warning_toast_label.text = message
	warning_toast.show()
	warning_toast.move_to_front()
	_warning_toast_id += 1
	var cur_id: int = _warning_toast_id
	var scene_ref: WeakRef = weakref(self)
	var toast_ref: WeakRef = weakref(warning_toast)
	get_tree().create_timer(3.5).timeout.connect(func() -> void:
		var s := scene_ref.get_ref() as Node
		var t := toast_ref.get_ref() as Control
		if is_instance_valid(s) and is_instance_valid(t) and s.get("_warning_toast_id") == cur_id:
			t.hide()
	)


func _is_modal_puzzle_blocking() -> bool:
	return (
		(backup_puzzle and backup_puzzle.visible)
		or (word_flowchart_puzzle and word_flowchart_puzzle.visible)
		or (evaluation_ui and evaluation_ui.visible)
		or (story_dialogue_box and story_dialogue_box.visible)
	)


func _save_recovery_progress() -> void:
	_set_story_flag("s7_task_removed", _task_removed)
	_set_story_flag("s7_payload_quarantined", _payload_quarantined)
	_set_story_flag("s7_backup_completed", _backup_completed)
	_set_story_flag("s7_t12_dispatched", _t12_dispatched)


func _restore_saved_recovery_progress() -> void:
	_task_removed = _get_story_flag("s7_task_removed")
	_payload_quarantined = _get_story_flag("s7_payload_quarantined")
	_persistence_cleaned = _task_removed and _payload_quarantined
	_backup_completed = _get_story_flag("s7_backup_completed")
	_t12_dispatched = _get_story_flag("s7_t12_dispatched")


func _get_story_flag(flag_name: String) -> bool:
	var inv := get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state and inv.playground_state.has_method("get_story_flag"):
		return bool(inv.playground_state.call("get_story_flag", flag_name, false))
	return false


func _set_story_flag(flag_name: String, val: bool) -> void:
	var inv := get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state and inv.playground_state.has_method("set_story_flag"):
		inv.playground_state.call("set_story_flag", flag_name, val)


func _on_evaluation_acknowledged() -> void:
	TelemetryManager.active_timers.clear()
	var result: Error = get_tree().change_scene_to_file(MAIN_MENU_PATH)
	if result != OK:
		push_error("Unable to return to the main menu: %s" % result)
