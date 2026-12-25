extends Control

## Scene 7 — May's PC Recovery & Visual Circuit Breaker Finale (Act 4A–4C / Issues #33, #34, #35).
## - Phase 7A: Hands-on Safe Mode Persistence Cleanup (T12) with productive-failure feedback.
## - Phase 7B: GG Disk 3-2-1 Clean Snapshot Recovery (T13: v2 18:55, Auto-Sync OFF) & Recovered Folder check.
## - State-Aware On-Demand Hints across all 6 sub-states via DesktopPhonePanel.
## - Phase 7C: Visual Circuit Breaker Post-test (T14) -> Cinema End Credit & Live Morning Chat (T15).

const MAIN_MENU_PATH: String = "res://ui/menus/MainMenu.tscn"
const PHONE_PANEL_SCENE: PackedScene = preload("res://ui/os_simulation/phone_panel.tscn")
const FONT_THAI: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")

const T12_CANONICAL_SEQUENCE: Array[String] = [
	"safe_mode",
	"disable_task",
	"quarantine_helper",
	"check_persistence",
	"confirm_stopped",
	"pause_cloud_sync",
	"restore_backup"
]

const STATE_HINT_TIERS: Dictionary = {
	"s7_state1_safemode": [
		"คำใบ้ 7A (ระดับ 1 - แนวคิด): ตอนนี้เครื่องยังรันใน Normal Mode โปรเซส Office_Update_Helper เลยทำงานล็อกทั้งไฟล์และ Task ไม่ให้ลบ",
		"คำใบ้ 7A (ระดับ 2 - แหล่งข้อมูล): สังเกตแถบสถานะสีแดงด้านบนสุดของหน้าจอ เราต้องรีบูตเข้าโหมดที่โหลดเฉพาะไดรเวอร์พื้นฐานก่อน",
		"คำใบ้ 7A (ระดับ 3 - วิธีทำ): กดปุ่ม 'รีบูตเข้า Safe Mode' บนแถบด้านบนสุด (หรือผ่านปุ่ม Boot Options ▾)"
	],
	"s7_state2_scheduler": [
		"คำใบ้ 7A (ระดับ 1 - แนวคิด): ตอนนี้อยู่ใน Safe Mode มัลแวร์หยุดรันชั่วคราวแล้ว แต่ตัวตั้งเวลาปลุกอัตโนมัติยังฝังอยู่ในระบบ",
		"คำใบ้ 7A (ระดับ 2 - แหล่งข้อมูล): เปิดไอคอน 'Task Sched' (Task Scheduler) บนหน้าจอ Desktop แล้วหารายการที่สั่งรัน --mode=FILE_WIPE",
		"คำใบ้ 7A (ระดับ 3 - วิธีทำ): ใน Task Scheduler คลิกเลือกรายการ Office_Update_Helper แล้วกด 'ลบ Task ถาวร (Delete)'"
	],
	"s7_state3_quarantine": [
		"คำใบ้ 7A (ระดับ 1 - แนวคิด): ถอดตัวปลุกใน Task Scheduler แล้ว เหลือไฟล์เพย์โหลดตัวร้ายที่ยังซ่อนอยู่ในโฟลเดอร์ระบบของผู้ใช้",
		"คำใบ้ 7A (ระดับ 2 - แหล่งข้อมูล): เปิดไอคอน 'AppData' (%APPDATA%\\Microsoft\\) บนหน้าจอ Desktop เพื่อตรวจหาไฟล์ .dat แปลกปลอม",
		"คำใบ้ 7A (ระดับ 3 - วิธีทำ): ในหน้าต่าง AppData & Quarantine คลิกเลือก Office_Update_Helper.dat แล้วกด 'กักกันและลบไฟล์ (Quarantine & Delete)'"
	],
	"s7_state4_ggdisk_clock": [
		"คำใบ้ 7B (ระดับ 1 - แนวคิด): เครื่องสะอาดปลอดภัยจากวงจรฝังตัวแล้ว! ถึงเวลากู้คืนไฟล์งานจากระบบสำรองข้อมูลบนคลาวด์",
		"คำใบ้ 7B (ระดับ 2 - แหล่งข้อมูล): เปิดแอป 'GG Disk' บนหน้าจอ Desktop แล้วมองหาเมนูประวัติเวอร์ชันย้อนหลัง (ไม่ใช่ปุ่มดาวน์โหลดปกติ)",
		"คำใบ้ 7B (ระดับ 3 - วิธีทำ): ในหน้าต่าง GG Disk กดปุ่มไอคอนรูปนาฬิกา (Version History / Backup) ที่มุมขวาบน"
	],
	"s7_state5_backup321": [
		"คำใบ้ 7B (ระดับ 1 - แนวคิด): ตามกฎ 3-2-1 ต้องเลือกจุดกู้คืน (Snapshot) ที่บันทึกไว้ก่อนเวลาเริ่มติดมัลแวร์ และห้ามเปิดซิงค์อัตโนมัติทับ",
		"คำใบ้ 7B (ระดับ 2 - แหล่งข้อมูล): เปิดดูโน้ตไทม์ไลน์ในแท็บ Items — มัลแวร์เริ่มรันตอน 19:02 น. ดังนั้นต้องเลือกเวอร์ชันก่อนหน้านั้น",
		"คำใบ้ 7B (ระดับ 3 - วิธีทำ): เลือก Snapshot v2 (เวลา 18:55 น.) กู้ลง External Drive (D:) และคงสถานะ Auto-Sync ปิดไว้ แล้วกดยืนยันกู้คืน"
	],
	"s7_state6_open_word": [
		"คำใบ้ 7C (ระดับ 1 - แนวคิด): กู้คืนไฟล์สไลด์และแผนภาพกลับมาแล้ว ลองตรวจดูในโฟลเดอร์ 'งานกลุ่ม' ว่าขาดไฟล์ไหนที่ต้องทำสรุปปิดท้าย",
		"คำใบ้ 7C (ระดับ 2 - แหล่งข้อมูล): ในโฟลเดอร์งานกลุ่มยังไม่มีไฟล์ Report.docx เมย์ต้องเปิดโปรแกรมเอกสารขึ้นมาสรุปแผนป้องกัน",
		"คำใบ้ 7C (ระดับ 3 - วิธีทำ): กดเปิดไอคอน 'MS Word' บนหน้าจอ Desktop (หรือกดปุ่ม 'เปิด MS Word สรุปงานทันที' ในหน้าต่างโฟลเดอร์ที่กู้มา)"
	]
}

@onready var desktop_screen: Control = %DesktopScreen
@onready var phase7a_icons_box: VBoxContainer = %Phase7ADesktopIcons
@onready var task_scheduler_icon: Button = %TaskSchedulerIcon
@onready var quarantine_folder_icon: Button = %QuarantineFolderIcon
@onready var safe_mode_bar: Control = %SafeModeStatusBar
@onready var stage_banner: Control = %StageBanner
@onready var stage_label: Label = %StageLabel
@onready var task_scheduler_app: Control = %TaskSchedulerApp
@onready var quarantine_app: Control = %MalwareQuarantineApp
@onready var recovered_folder_win: Control = %RecoveredFolderWindow
@onready var backup_puzzle: BackupRecoveryPuzzle = %Puzzle_321_Backup
@onready var circuit_breaker_puzzle: BasePuzzleUI = %VisualCircuitBreakerPuzzle
@onready var evaluation_ui: KsaEvaluation = %KSA_Evaluation_UI
@onready var warning_toast: PanelContainer = %RecoveryWarningToast
@onready var warning_toast_label: Label = %RecoveryWarningLabel

var phone_panel: PhonePanelController = null
var _phone_taskbar_btn: Button = null
var _gg_disk_window: Control = null
var _gg_disk_icon_btn: Button = null
var _ms_word_icon_btn: Button = null
var _group_folder_icon_btn: Button = null

var _in_safe_mode: bool = false
var _task_removed: bool = false
var _payload_quarantined: bool = false
var _persistence_cleaned: bool = false
var _persistence_wrong_attempts: int = 0
var _persistence_error_log: Array[String] = []
var _phase7a_started_msec: int = 0
var _s7a_hints_used: int = 0

var _backup_completed: bool = false
var _recovered_folder_inspected: bool = false
var _word_opened: bool = false
var _warning_toast_id: int = 0
var _local_hint_tiers: Dictionary = {}

func _ready() -> void:
	_phase7a_started_msec = Time.get_ticks_msec()
	TelemetryManager.start_task_timer("T12")

	var inv = get_node_or_null("/root/InventoryManager")
	if inv:
		if inv.has_method("hide_inventory"):
			inv.hide_inventory()
		if inv.has_method("ensure_field_manual"):
			inv.ensure_field_manual()

	if backup_puzzle and "idle_highlight_seconds" in backup_puzzle:
		backup_puzzle.idle_highlight_seconds = 0.0
	if circuit_breaker_puzzle and "idle_highlight_seconds" in circuit_breaker_puzzle:
		circuit_breaker_puzzle.idle_highlight_seconds = 0.0

	_configure_desktop_screen()
	_wire_phase7a_apps()
	_setup_desktop_task_chat_pane()

	if recovered_folder_win:
		recovered_folder_win.hide()
		if recovered_folder_win.has_signal("open_word_requested") and not recovered_folder_win.is_connected("open_word_requested", _open_ms_word_posttest):
			recovered_folder_win.connect("open_word_requested", _open_ms_word_posttest)

	backup_puzzle.hide()
	circuit_breaker_puzzle.hide()
	evaluation_ui.hide()
	if warning_toast:
		warning_toast.hide()

	if not backup_puzzle.puzzle_resolved.is_connected(_on_backup_recovered):
		backup_puzzle.puzzle_resolved.connect(_on_backup_recovered)
	if not circuit_breaker_puzzle.puzzle_resolved.is_connected(_on_circuit_breaker_completed):
		circuit_breaker_puzzle.puzzle_resolved.connect(_on_circuit_breaker_completed)
	if not evaluation_ui.puzzle_resolved.is_connected(_on_evaluation_acknowledged):
		evaluation_ui.puzzle_resolved.connect(_on_evaluation_acknowledged)

	_refresh_stage_banner()

func _configure_desktop_screen() -> void:
	if not desktop_screen:
		return
	desktop_screen.set_process_unhandled_input(false)
	desktop_screen.set_process_input(false)
	if desktop_screen.has_method("set_wifi_connected"):
		desktop_screen.call("set_wifi_connected", false)

	var clock_lbl: Label = desktop_screen.find_child("ClockLabel", true, false) as Label
	if clock_lbl:
		clock_lbl.text = "22:15"
	var leave_btn: Button = desktop_screen.find_child("LeavePCButton", true, false) as Button
	if leave_btn:
		leave_btn.hide()
	var start_leave_btn: Button = desktop_screen.find_child("StartMenuLeaveBtn", true, false) as Button
	if start_leave_btn:
		start_leave_btn.hide()
	var toast_node: Control = desktop_screen.find_child("NotificationToast", true, false) as Control
	if toast_node:
		toast_node.hide()

	var icons_box: MarginContainer = desktop_screen.find_child("IconsContainer", true, false) as MarginContainer
	if icons_box:
		# Shift top margin below SafeModeStatusBar (y = 6..44) so Desktop icons never collide with the bar
		icons_box.add_theme_constant_override("margin_top", 50)
		for child in icons_box.find_children("*", "Button", true, false):
			if child is Button:
				var btn := child as Button
				match btn.name:
					"GGdisk":
						_gg_disk_icon_btn = btn
						btn.disabled = false
						btn.mouse_filter = Control.MOUSE_FILTER_STOP
						btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
						_clear_pressed_connections(btn)
						btn.pressed.connect(_open_gg_disk_for_backup)
					"MSword":
						_ms_word_icon_btn = btn
						btn.disabled = true
						btn.mouse_filter = Control.MOUSE_FILTER_STOP
						btn.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN
						_clear_pressed_connections(btn)
						btn.pressed.connect(_on_locked_or_ready_word_pressed)
					"Folder":
						_group_folder_icon_btn = btn
						btn.disabled = false
						btn.mouse_filter = Control.MOUSE_FILTER_STOP
						btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
						_clear_pressed_connections(btn)
						btn.pressed.connect(_on_group_folder_pressed)
					"Discord":
						btn.hide()
					_:
						btn.disabled = true
						btn.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_gg_disk_window = desktop_screen.find_child("GgDisk", true, false) as Control
	if _gg_disk_window:
		_gg_disk_window.hide()
		if _gg_disk_window.has_method("set_recovery_mode"):
			_gg_disk_window.call("set_recovery_mode", true)
		if _gg_disk_window.has_signal("backup_requested") and not _gg_disk_window.is_connected("backup_requested", _on_gg_disk_backup_requested):
			_gg_disk_window.connect("backup_requested", _on_gg_disk_backup_requested)
		if _gg_disk_window.has_signal("wrong_recovery_action") and not _gg_disk_window.is_connected("wrong_recovery_action", _on_gg_disk_wrong_action):
			_gg_disk_window.connect("wrong_recovery_action", _on_gg_disk_wrong_action)

	var menu_gg := desktop_screen.find_child("MenuGGDisk", true, false) as Button
	if menu_gg:
		_clear_pressed_connections(menu_gg)
		menu_gg.pressed.connect(_open_gg_disk_for_backup)
	var menu_word := desktop_screen.find_child("MenuWord", true, false) as Button
	if menu_word:
		_clear_pressed_connections(menu_word)
		menu_word.pressed.connect(_on_locked_or_ready_word_pressed)
	var menu_files := desktop_screen.find_child("MenuFiles", true, false) as Button
	if menu_files:
		_clear_pressed_connections(menu_files)
		menu_files.pressed.connect(_on_group_folder_pressed)

func _wire_phase7a_apps() -> void:
	if safe_mode_bar:
		safe_mode_bar.call("set_safe_mode", false, false)
		if safe_mode_bar.has_signal("reboot_safe_mode_requested") and not safe_mode_bar.is_connected("reboot_safe_mode_requested", _on_reboot_safe_mode_requested):
			safe_mode_bar.connect("reboot_safe_mode_requested", _on_reboot_safe_mode_requested)

	if task_scheduler_icon and not task_scheduler_icon.pressed.is_connected(_open_task_scheduler_app):
		task_scheduler_icon.pressed.connect(_open_task_scheduler_app)
	if quarantine_folder_icon and not quarantine_folder_icon.pressed.is_connected(_open_quarantine_app):
		quarantine_folder_icon.pressed.connect(_open_quarantine_app)

	if task_scheduler_app:
		task_scheduler_app.hide()
		task_scheduler_app.call("set_safe_mode_state", false)
		if task_scheduler_app.has_signal("malicious_task_removed") and not task_scheduler_app.is_connected("malicious_task_removed", _on_malicious_task_removed):
			task_scheduler_app.connect("malicious_task_removed", _on_malicious_task_removed)
		if task_scheduler_app.has_signal("wrong_action_attempted") and not task_scheduler_app.is_connected("wrong_action_attempted", _on_phase7a_wrong_action):
			task_scheduler_app.connect("wrong_action_attempted", _on_phase7a_wrong_action)

	if quarantine_app:
		quarantine_app.hide()
		quarantine_app.call("set_system_state", false, false, false)
		if quarantine_app.has_signal("quarantine_attempted") and not quarantine_app.is_connected("quarantine_attempted", _on_quarantine_attempted):
			quarantine_app.connect("quarantine_attempted", _on_quarantine_attempted)
		if quarantine_app.has_signal("malware_quarantined") and not quarantine_app.is_connected("malware_quarantined", _on_malware_quarantined):
			quarantine_app.connect("malware_quarantined", _on_malware_quarantined)
		if quarantine_app.has_signal("benign_quarantine_blocked") and not quarantine_app.is_connected("benign_quarantine_blocked", func() -> void: _on_phase7a_wrong_action("benign_file_delete_attempted")):
			quarantine_app.connect("benign_quarantine_blocked", func() -> void: _on_phase7a_wrong_action("benign_file_delete_attempted"))

func _unhandled_input(event: InputEvent) -> void:
	if evaluation_ui and evaluation_ui.visible:
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused and (focused is LineEdit or focused is TextEdit):
		return

	if event.is_action_pressed("toggle_panel") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_TAB):
		_toggle_phone("")
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("Exit") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Q):
		if phone_panel and phone_panel.visible:
			phone_panel.close_phone()
			_refresh_phone_taskbar_style()
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("Chat") or (event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_C or event.keycode == KEY_P)):
		_toggle_phone("chat")
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("Task") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_T):
		_toggle_phone("task")
		get_viewport().set_input_as_handled()
		return

# ---------------------------------------------------------------------------
# Phase 7A — Hands-on Safe Mode Persistence Cleanup (T12)
# ---------------------------------------------------------------------------
func _open_task_scheduler_app() -> void:
	if _is_modal_puzzle_blocking():
		return
	if task_scheduler_app:
		task_scheduler_app.show()
		task_scheduler_app.move_to_front()

func _open_quarantine_app() -> void:
	if _is_modal_puzzle_blocking():
		return
	if quarantine_app:
		quarantine_app.show()
		quarantine_app.move_to_front()

func _on_reboot_safe_mode_requested() -> void:
	if _in_safe_mode:
		return
	_in_safe_mode = true
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state:
		inv.playground_state.safe_mode_active = true

	if has_node("/root/GlobalSettings"):
		GlobalSettings.play_sfx("notify_info", 0.04, -3.0)

	if safe_mode_bar:
		safe_mode_bar.call("set_safe_mode", true, _persistence_cleaned)
	if task_scheduler_app:
		task_scheduler_app.call("set_safe_mode_state", true)
	if quarantine_app:
		quarantine_app.call("set_system_state", true, _task_removed, _payload_quarantined)

	if phone_panel:
		phone_panel.set_task_completed("s7_safe_mode", true)

	_refresh_stage_banner()

func _on_phase7a_wrong_action(reason_code: String) -> void:
	_persistence_wrong_attempts += 1
	_persistence_error_log.append(reason_code)
	if has_node("/root/GlobalSettings"):
		GlobalSettings.play_sfx("notify_alert", 0.03, -2.0)

func _on_quarantine_attempted() -> void:
	if not _in_safe_mode:
		_on_phase7a_wrong_action("normal_mode_file_locked")
		_show_warning_toast("Access Denied — โปรเซส Office_Update_Helper กำลังทำงานล็อกไฟล์อยู่ใน Normal Mode! ต้องรีบูตเข้า Safe Mode ก่อน")
		return
	if not _task_removed:
		_on_phase7a_wrong_action("quarantine_before_task_removed")
		_show_warning_toast("ระวัง! ตัวตั้งเวลา Office_Update_Helper ใน Task Scheduler ยังเปิดค้างอยู่ ไปลบ Scheduled Task ก่อนกักกันไฟล์!")

func _on_malicious_task_removed() -> void:
	if _task_removed:
		return
	_task_removed = true
	if has_node("/root/GlobalSettings"):
		GlobalSettings.play_sfx("notify_info", 0.04, -3.0)
	if quarantine_app:
		quarantine_app.call("set_system_state", _in_safe_mode, true, _payload_quarantined)
	if phone_panel:
		phone_panel.set_task_completed("s7_remove_task", true)
	_refresh_stage_banner()

func _on_malware_quarantined() -> void:
	if _payload_quarantined:
		return
	_payload_quarantined = true
	_persistence_cleaned = (_in_safe_mode and _task_removed and _payload_quarantined)

	if safe_mode_bar:
		safe_mode_bar.call("set_safe_mode", true, true)
	if quarantine_app:
		quarantine_app.call("set_system_state", true, true, true)

	var inv = get_node_or_null("/root/InventoryManager")
	if inv:
		if "playground_state" in inv and inv.playground_state:
			inv.playground_state.persistence_cleaned = true
		if inv.has_method("award_knowledge_note") and not inv.has_knowledge_note("note_persistence_stop"):
			inv.call("award_knowledge_note", "note_persistence_stop", self)

	_dispatch_t12_persistence_telemetry()

	if phone_panel:
		phone_panel.set_task_completed("s7_quarantine_payload", true)
		phone_panel.add_task(
			"s7_backup",
			"Phase 7B: เปิด GG Disk กดปุ่มรูปนาฬิกา (Version History) เลือกเวอร์ชันสะอาดก่อน 19:02 น. (18:55) ตามกฎ 3-2-1",
			false
		)
		phone_panel.append_chat_entry(
			"march",
			"May",
			"รีบูตเข้า Safe Mode ถอด Task 'Office_Update_Helper' และกักกันไฟล์ Helper.dat เรียบร้อยแล้วค่ะ วงจรฝังตัวดับสนิทแล้ว!",
			"22:18",
			"smile"
		)
		phone_panel.append_chat_entry(
			"march",
			"March",
			"เยี่ยมมากเมย์! เครื่องสะอาดปลอดภัยแล้ว ตอนนี้เปิด GG Disk กดปุ่มรูปนาฬิกามุมขวาบน เพื่อกู้ไฟล์เวอร์ชันสะอาดก่อน 19:02 น. ได้เลย!",
			"22:18",
			"smile"
		)

	_refresh_stage_banner()

func _dispatch_t12_persistence_telemetry() -> void:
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
	param.hint_used = (_s7a_hints_used > 0)
	param.sequence_steps = T12_CANONICAL_SEQUENCE.duplicate()
	param.sequence_correct = true
	param.metrics = {
		"puzzle_id": "P07",
		"wrong_order_attempts": _persistence_wrong_attempts,
		"error_patterns": _persistence_error_log.duplicate(),
		"hint_tier_reached": _get_max_s7a_hint_tier()
	}
	param.sync_metrics()
	TelemetryManager.track_param(param)

func _get_max_s7a_hint_tier() -> int:
	var m: int = 0
	for k: String in ["s7_state1_safemode", "s7_state2_scheduler", "s7_state3_quarantine"]:
		m = maxi(m, int(_local_hint_tiers.get(k, 0)))
	return m

# ---------------------------------------------------------------------------
# Phase 7B — GG Disk 3-2-1 Recovery (T13) & Recovered Folder Verification
# ---------------------------------------------------------------------------
func _on_group_folder_pressed() -> void:
	if _is_modal_puzzle_blocking():
		return
	if not _persistence_cleaned:
		_on_phase7a_wrong_action("opened_infected_folder_before_cleanup")
		_show_warning_toast("ไฟล์ในโฟลเดอร์งานกลุ่มยังเสียหายและมัลแวร์โหมด FILE_WIPE ยังฝังตัวอยู่! กำจัด Persistence ใน Safe Mode ก่อน")
		return
	if not _backup_completed:
		_show_warning_toast("เครื่องสะอาดแล้ว! เปิดแอป 'GG Disk' แล้วกดปุ่มรูปนาฬิกา (มุมขวาบน) เพื่อกู้คืนไฟล์งานกลุ่มก่อน")
		return
	_open_recovered_folder()

func _open_gg_disk_for_backup() -> void:
	if _is_modal_puzzle_blocking():
		return
	if not _persistence_cleaned:
		_on_phase7a_wrong_action("ggdisk_before_persistence_cleanup")
		_show_warning_toast("อันตราย! มัลแวร์โหมด FILE_WIPE ยังฝังตัวอยู่ในเครื่อง ถ้ากู้ไฟล์ลงมาตอนนี้ ไฟล์ที่กู้มาจะถูกทำลายซ้ำทันที! กำจัด Persistence ให้ครบก่อน")
		return
	if _backup_completed:
		_open_recovered_folder()
		return
	if _gg_disk_window:
		_gg_disk_window.show()
		_gg_disk_window.move_to_front()
		if _gg_disk_window.has_method("set_recovery_mode"):
			_gg_disk_window.call("set_recovery_mode", true)
	stage_label.text = "Phase 7B (GG Disk): กดปุ่มไอคอนรูปนาฬิกา (มุมขวาบน) เพื่อเปิด Backup & Version History"

func _on_gg_disk_wrong_action(message: String) -> void:
	if has_node("/root/GlobalSettings"):
		GlobalSettings.play_sfx("notify_alert", 0.03, -2.0)
	_show_warning_toast(message)

func _on_gg_disk_backup_requested() -> void:
	if _backup_completed:
		return
	if not _persistence_cleaned:
		_on_phase7a_wrong_action("restore_before_persistence_cleanup")
		_show_warning_toast("อันตราย! ต้องเข้า Safe Mode ลบ Scheduled Task และกักกันไฟล์มัลแวร์ให้ครบก่อนกู้คืน Backup!")
		return
	if warning_toast:
		warning_toast.hide()
	if _gg_disk_window:
		_gg_disk_window.hide()
	if task_scheduler_app:
		task_scheduler_app.hide()
	if quarantine_app:
		quarantine_app.hide()
	backup_puzzle.show()
	backup_puzzle.move_to_front()
	backup_puzzle.start_puzzle()
	_refresh_stage_banner()

func _on_backup_recovered() -> void:
	_backup_completed = true
	backup_puzzle.hide()
	if _gg_disk_window:
		_gg_disk_window.hide()

	var inv = get_node_or_null("/root/InventoryManager")
	if inv:
		if inv.has_method("award_knowledge_note"):
			inv.call("award_knowledge_note", "note_backup_recovery", self)
		if inv.has_method("pin_all_inventory_notes_to_board"):
			inv.call("pin_all_inventory_notes_to_board")

	if _ms_word_icon_btn:
		_ms_word_icon_btn.disabled = false
		_ms_word_icon_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_ms_word_icon_btn.tooltip_text = "เปิด Microsoft Word เพื่อสรุปแผนผังตัดวงจรมัลแวร์และปิดงานรายงาน"

	if phone_panel:
		phone_panel.set_task_completed("s7_backup", true)
		phone_panel.add_task(
			"s7_write_word",
			"Phase 7C: เปิดดูโฟลเดอร์ 'งานกลุ่ม' แล้วเข้าแอป MS Word เพื่อสรุปแผนผังตัดวงจรมัลแวร์ปิดงานรายงาน",
			true
		)
		phone_panel.append_chat_entry(
			"march",
			"May",
			"กู้คืนไฟล์สไลด์กับแผนภาพเวอร์ชัน 18:55 กลับมาได้ครบแล้วค่ะพี่มาร์ช! เดี๋ยวหนูเปิด MS Word สรุปแผนป้องกันปิดท้ายรายงานเลยนะคะ",
			"22:24",
			"smile"
		)

	_open_recovered_folder()
	_refresh_stage_banner()

func _open_recovered_folder() -> void:
	_recovered_folder_inspected = true
	if recovered_folder_win:
		if recovered_folder_win.has_method("open_folder"):
			recovered_folder_win.call("open_folder")
		else:
			recovered_folder_win.show()
			recovered_folder_win.move_to_front()

# ---------------------------------------------------------------------------
# Phase 7C — Visual Circuit Breaker Post-test (T14) -> End Credit (T15)
# ---------------------------------------------------------------------------
func _on_locked_or_ready_word_pressed() -> void:
	if _word_opened:
		return
	if not _persistence_cleaned:
		_show_warning_toast("ยังเปิด MS Word ตอนนี้ไม่ได้! ต้องเข้า Safe Mode กำจัดวงจรฝังตัว (Persistence) ให้เสร็จก่อน")
		return
	if not _backup_completed:
		_show_warning_toast("กู้คืนไฟล์งานกลุ่มจาก GG Disk (ปุ่มรูปนาฬิกา) ให้เรียบร้อยก่อนเปิด MS Word")
		return
	_open_ms_word_posttest()

func _open_ms_word_posttest() -> void:
	if not _backup_completed or _word_opened:
		return
	_word_opened = true
	if recovered_folder_win:
		recovered_folder_win.hide()
	if _gg_disk_window:
		_gg_disk_window.hide()
	if task_scheduler_app:
		task_scheduler_app.hide()
	if quarantine_app:
		quarantine_app.hide()
	if phone_panel and phone_panel.visible:
		phone_panel.close_phone()
		_refresh_phone_taskbar_style()

	if circuit_breaker_puzzle.has_method("start_circuit_puzzle"):
		circuit_breaker_puzzle.call("start_circuit_puzzle")
	else:
		circuit_breaker_puzzle.show()
		circuit_breaker_puzzle.start_puzzle()
	circuit_breaker_puzzle.move_to_front()
	_refresh_stage_banner()

func _on_circuit_breaker_completed() -> void:
	circuit_breaker_puzzle.hide()

	# Sync Flashback Stealth Baseline -> TelemetryManager.pretest_score for accurate 3x3 End Credit & KSA Learning Gain
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state:
		inv.playground_state.posttest_score = TelemetryManager.posttest_score
		if TelemetryManager.pretest_score < 0:
			TelemetryManager.pretest_score = int(inv.playground_state.get_baseline_score())

	if phone_panel:
		phone_panel.set_task_completed("s7_write_word", true)
		phone_panel.set_hint_button_enabled(false)
		phone_panel.hide()
	if stage_banner:
		stage_banner.hide()
	if safe_mode_bar:
		safe_mode_bar.hide()
	if phase7a_icons_box:
		phase7a_icons_box.hide()
	if desktop_screen:
		desktop_screen.hide()
	for ch in get_children():
		if ch.name.begins_with("QuickNoteCard_"):
			ch.queue_free()

	evaluation_ui.z_as_relative = false
	evaluation_ui.z_index = 300
	evaluation_ui.show()
	evaluation_ui.move_to_front()
	evaluation_ui.start_puzzle()

# ---------------------------------------------------------------------------
# State-Aware On-Demand Hints (V2-12: 6 Live Sub-States)
# ---------------------------------------------------------------------------
func detect_current_hint_state() -> String:
	if not _in_safe_mode:
		return "s7_state1_safemode"
	if not _task_removed:
		return "s7_state2_scheduler"
	if not _payload_quarantined:
		return "s7_state3_quarantine"
	if not _backup_completed:
		if backup_puzzle and backup_puzzle.visible:
			return "s7_state5_backup321"
		return "s7_state4_ggdisk_clock"
	if not _word_opened:
		return "s7_state6_open_word"
	return ""

func _on_hint_requested() -> void:
	var state_key: String = detect_current_hint_state()
	if state_key.is_empty():
		if phone_panel:
			phone_panel.open_phone("chat")
			phone_panel.append_chat_entry("march", "March", "ตอนนี้ถึงขั้นสรุปแผนผังตัดวงจรมัลแวร์ใน MS Word แล้ว ลองไล่ตัดตั้งแต่ต้นทาง -> Safe Mode -> Task -> Payload -> กู้คืนไฟล์สะอาดได้เลย!", "22:26", "smile")
		return

	var prev_tier: int = int(_local_hint_tiers.get(state_key, 0))
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state:
		prev_tier = maxi(prev_tier, int(inv.playground_state.get_hint_tier(state_key)))
	var next_tier: int = mini(3, prev_tier + 1)
	_local_hint_tiers[state_key] = next_tier

	if inv and "playground_state" in inv and inv.playground_state:
		inv.playground_state.record_hint_tier(state_key, next_tier)

	if state_key in ["s7_state1_safemode", "s7_state2_scheduler", "s7_state3_quarantine"]:
		_s7a_hints_used += 1
	elif state_key in ["s7_state4_ggdisk_clock", "s7_state5_backup321"] and backup_puzzle:
		backup_puzzle.hint_used = true
		backup_puzzle.current_hint_tier = maxi(backup_puzzle.current_hint_tier, next_tier)

	var tiers: Array = STATE_HINT_TIERS.get(state_key, [])
	if not tiers.is_empty() and phone_panel:
		var msg: String = str(tiers[clampi(next_tier - 1, 0, tiers.size() - 1)])
		if state_key == "s7_state6_open_word" and _recovered_folder_inspected and next_tier == 1:
			msg = "คำใบ้ 7C: ตรวจโฟลเดอร์งานกลุ่มเห็นแล้วว่าขาด Report.docx — กดเปิดไอคอน 'MS Word' บนหน้าจอ Desktop เพื่อทำสรุปปิดงานได้เลย!"
		phone_panel.open_phone("chat")
		phone_panel.play_task_chime()
		phone_panel.append_chat_entry("march", "March", msg, "22:20", "normal")

# ---------------------------------------------------------------------------
# Right Panel (Task | Chat | Items) & Toast Helpers
# ---------------------------------------------------------------------------
func _setup_desktop_task_chat_pane() -> void:
	var canvas: Node = get_node_or_null("CanvasLayer")
	if not canvas or not PHONE_PANEL_SCENE:
		return
	phone_panel = PHONE_PANEL_SCENE.instantiate() as PhonePanelController
	if not phone_panel:
		return
	phone_panel.name = "DesktopPhonePanel"
	phone_panel._show_contact_switcher = false
	phone_panel.current_contact = "march"
	canvas.add_child(phone_panel)
	phone_panel.set_bottom_inset(36.0)
	phone_panel.z_as_relative = false
	phone_panel.z_index = 260

	phone_panel.set_hint_button_enabled(
		true,
		"ขอคำใบ้พี่มาร์ช",
		"ขอคำใบ้ตามสถานะปัจจุบันบนเครื่อง PC ของเมย์"
	)
	if phone_panel.has_signal("hint_requested") and not phone_panel.hint_requested.is_connected(_on_hint_requested):
		phone_panel.hint_requested.connect(_on_hint_requested)

	if phone_panel.march_chat_entries.is_empty():
		phone_panel.append_chat_entry(
			"march",
			"March",
			"กลับมาที่เครื่อง PC แล้วนะเมย์! จำที่แกะได้จากเต่าดำไว้: มัลแวร์ฝัง Task ชื่อ Office_Update_Helper สั่งรัน Helper.dat โหมด FILE_WIPE ห้ามกู้ไฟล์ก่อนถอนวงจรฝังตัวเด็ดขาด!",
			"22:15",
			"normal"
		)

	phone_panel.set_tasks([
		{"id": "s7_safe_mode", "text": "Phase 7A.1: รีบูตเครื่อง PC เข้าสู่ Safe Mode เพื่อหยุดโปรเซสมัลแวร์เบื้องหลัง", "completed": false},
		{"id": "s7_remove_task", "text": "Phase 7A.2: เปิด Task Scheduler ปิดและลบงานตั้งเวลา Office_Update_Helper", "completed": false},
		{"id": "s7_quarantine_payload", "text": "Phase 7A.3: เปิด AppData กักกันและลบไฟล์เพย์โหลด Office_Update_Helper.dat", "completed": false}
	])
	phone_panel.hide()
	phone_panel.mark_chat_unread(false)
	phone_panel.mark_task_unread(true)
	if phone_panel.has_signal("closed"):
		phone_panel.connect("closed", func() -> void: _refresh_phone_taskbar_style())

	if desktop_screen:
		var tabs := desktop_screen.find_child("TaskbarTabsContainer", true, false) as HBoxContainer
		if tabs and not tabs.has_node("DesktopPhonePaneTab"):
			var btn := Button.new()
			btn.name = "DesktopPhonePaneTab"
			btn.theme_type_variation = &"TaskbarButton"
			btn.text = "แชท / ภารกิจ [Tab]"
			btn.tooltip_text = "เปิด/ปิด แผง Task | Chat | Items และปุ่มขอคำใบ้ [Tab]"
			btn.icon = preload("res://assets/Icon32x32/dialogue_page.png")
			btn.expand_icon = true
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.custom_minimum_size = Vector2(126, 24)
			btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			btn.pressed.connect(func() -> void: _toggle_phone(""))
			tabs.add_child(btn)
			_phone_taskbar_btn = btn
			if phone_panel.has_method("attach_unread_dot_to_button"):
				phone_panel.attach_unread_dot_to_button(btn)
			_refresh_phone_taskbar_style()

func _toggle_phone(target_mode: String = "") -> void:
	if not phone_panel:
		return
	if target_mode.is_empty():
		if phone_panel.visible:
			phone_panel.close_phone()
		else:
			phone_panel.open_phone("chat")
	else:
		phone_panel.toggle_phone(target_mode)
	if phone_panel.visible:
		phone_panel.z_as_relative = false
		phone_panel.z_index = 260
		phone_panel.move_to_front()
	_refresh_phone_taskbar_style()

func _refresh_phone_taskbar_style() -> void:
	if not is_instance_valid(_phone_taskbar_btn) or not phone_panel:
		return
	var is_open: bool = phone_panel.visible
	var sb := StyleBoxFlat.new()
	sb.content_margin_left = 6.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	sb.bg_color = Color(0.18, 0.42, 0.74, 0.96) if is_open else Color(0.76, 0.79, 0.84, 0.95)
	_phone_taskbar_btn.add_theme_stylebox_override("normal", sb)
	_phone_taskbar_btn.add_theme_stylebox_override("hover", sb)
	_phone_taskbar_btn.add_theme_stylebox_override("pressed", sb)
	_phone_taskbar_btn.add_theme_color_override("font_color", Color(1, 1, 1, 1) if is_open else Color(0.12, 0.16, 0.22, 1))

func _refresh_stage_banner() -> void:
	if not stage_label:
		return
	if _word_opened:
		stage_label.text = "Phase 7C (MS Word): ตัดวงจรมัลแวร์ 5 จุดตามลำดับเหตุและผล เพื่อปิดงานรายงานอย่างปลอดภัย"
	elif _backup_completed:
		stage_label.text = "Phase 7C: กู้คืนสไลด์สำเร็จ! ตรวจโฟลเดอร์ 'งานกลุ่ม' แล้วเปิดแอป 'MS Word' เพื่อสรุปปิดงาน"
	elif backup_puzzle and backup_puzzle.visible:
		stage_label.text = "Phase 7B (3-2-1 Backup): เลือกเวอร์ชันสะอาดก่อน 19:02 น. และคงปิด Auto-Sync [กด Tab ดูโน้ตใน Items]"
	elif _persistence_cleaned:
		stage_label.text = "Phase 7B: วงจรฝังตัวถูกกำจัดแล้ว! เปิดแอป 'GG Disk' แล้วกดปุ่มรูปนาฬิกา (มุมขวาบน) เพื่อกู้คืนไฟล์"
	elif not _in_safe_mode:
		stage_label.text = "Phase 7A (1/3): มัลแวร์รันล็อกระบบอยู่ใน Normal Mode — รีบูตเข้า Safe Mode ที่แถบด้านบนสุด [กด Tab ขอคำใบ้]"
	elif not _task_removed:
		stage_label.text = "Phase 7A (2/3): อยู่ใน Safe Mode แล้ว — เปิด 'Task Sched' เพื่อปิดและลบงานตั้งเวลา Office_Update_Helper"
	else:
		stage_label.text = "Phase 7A (3/3): ลบ Scheduled Task แล้ว — เปิด 'AppData' เพื่อกักกันไฟล์ Office_Update_Helper.dat"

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
	get_tree().create_timer(3.4).timeout.connect(func() -> void:
		var s := scene_ref.get_ref() as Node
		var t := toast_ref.get_ref() as Control
		if is_instance_valid(s) and is_instance_valid(t) and s.get("_warning_toast_id") == cur_id:
			t.hide()
	)

func _is_modal_puzzle_blocking() -> bool:
	return (
		(backup_puzzle and backup_puzzle.visible)
		or (circuit_breaker_puzzle and circuit_breaker_puzzle.visible)
		or (evaluation_ui and evaluation_ui.visible)
	)

func _clear_pressed_connections(btn: Button) -> void:
	if not btn:
		return
	for conn in btn.pressed.get_connections():
		var cb: Callable = conn.get("callable", Callable())
		if cb.is_valid() and btn.pressed.is_connected(cb):
			btn.pressed.disconnect(cb)

func _on_evaluation_acknowledged() -> void:
	TelemetryManager.active_timers.clear()
	var result: Error = get_tree().change_scene_to_file(MAIN_MENU_PATH)
	if result != OK:
		push_error("Unable to return to the main menu: %s" % result)
