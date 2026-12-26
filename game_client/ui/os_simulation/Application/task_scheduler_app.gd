extends Control

## Simulated Windows Task Scheduler window for Phase 7A Persistence Cleanup (T12).
## Authored scene-first in task_scheduler_app.tscn with %UniqueName bindings.

signal malicious_task_removed
signal wrong_action_attempted(reason: String)
signal close_requested

@onready var window_panel: PanelContainer = %WindowPanel
@onready var header_bar: PanelContainer = %HeaderBar
@onready var title_label: Label = %TitleLabel
@onready var btn_close: Button = %BtnClose
@onready var task_list_container: VBoxContainer = %TaskListContainer
@onready var row_benign_defender: Button = %RowBenignDefender
@onready var row_malicious_task: Button = %RowMaliciousTask
@onready var row_benign_onenote: Button = %RowBenignOneNote
@onready var selected_task_detail_label: Label = %SelectedTaskDetailLabel
@onready var btn_disable_task: Button = %BtnDisableTask
@onready var btn_delete_task: Button = %BtnDeleteTask
@onready var task_status_panel: PanelContainer = %TaskStatusPanel
@onready var task_status_label: Label = %TaskStatusLabel

var _in_safe_mode: bool = false
var _selected_task_id: String = "defender"
var _malicious_disabled: bool = false
var _malicious_removed: bool = false

func _ready() -> void:
	var gs = get_node_or_null("/root/GlobalSettings")
	if gs and gs.has_method("make_window_draggable") and window_panel and header_bar:
		gs.make_window_draggable(window_panel, header_bar)

	if btn_close and not btn_close.pressed.is_connected(_on_close_pressed):
		btn_close.pressed.connect(_on_close_pressed)
	if row_benign_defender and not row_benign_defender.pressed.is_connected(func() -> void: select_task("defender")):
		row_benign_defender.pressed.connect(func() -> void: select_task("defender"))
	if row_malicious_task and not row_malicious_task.pressed.is_connected(func() -> void: select_task("office_helper")):
		row_malicious_task.pressed.connect(func() -> void: select_task("office_helper"))
	if row_benign_onenote and not row_benign_onenote.pressed.is_connected(func() -> void: select_task("onenote")):
		row_benign_onenote.pressed.connect(func() -> void: select_task("onenote"))

	if btn_disable_task and not btn_disable_task.pressed.is_connected(_on_disable_task_pressed):
		btn_disable_task.pressed.connect(_on_disable_task_pressed)
	if btn_delete_task and not btn_delete_task.pressed.is_connected(_on_delete_task_pressed):
		btn_delete_task.pressed.connect(_on_delete_task_pressed)

	select_task(_selected_task_id)
	_set_status_banner("คลิกเลือกรายการ Task ที่น่าสงสัย แล้วตรวจสอบ Trigger และคำสั่ง Action ด้านล่าง", "neutral")

func set_safe_mode_state(is_safe: bool) -> void:
	_in_safe_mode = is_safe
	_refresh_rows_and_detail()

func is_malicious_task_removed() -> bool:
	return _malicious_removed

func select_task(task_id: String) -> void:
	_selected_task_id = task_id
	_refresh_rows_and_detail()

func _refresh_rows_and_detail() -> void:
	if row_benign_defender:
		row_benign_defender.button_pressed = (_selected_task_id == "defender")
	if row_benign_onenote:
		row_benign_onenote.button_pressed = (_selected_task_id == "onenote")
	if row_malicious_task:
		row_malicious_task.button_pressed = (_selected_task_id == "office_helper")
		if _malicious_removed:
			row_malicious_task.text = "✓ [ลบออกแล้ว] Office_Update_Helper   |   Removed from Task Scheduler"
			row_malicious_task.disabled = true
		elif _malicious_disabled:
			row_malicious_task.text = "⏸ [Disabled] Office_Update_Helper   |   OnIdle / AtLogon   |   %APPDATA%\\Microsoft\\Office_Update_Helper.dat --mode=FILE_WIPE"
		elif _in_safe_mode:
			row_malicious_task.text = "⚠ [Ready - Safe Mode] Office_Update_Helper   |   OnIdle / AtLogon   |   %APPDATA%\\Microsoft\\Office_Update_Helper.dat --mode=FILE_WIPE"
		else:
			row_malicious_task.text = "⚠ [Running] Office_Update_Helper   |   OnIdle / AtLogon   |   %APPDATA%\\Microsoft\\Office_Update_Helper.dat --mode=FILE_WIPE"

	if not selected_task_detail_label:
		return

	match _selected_task_id:
		"defender":
			selected_task_detail_label.text = "Task: WindowsDefenderCacheScan (Microsoft Corporation)\nTrigger: Daily 12:00   |   Action: MpCmdRun.exe -Scan -ScanType 1 (งานสแกนความปลอดภัยปกติของระบบ)"
		"onenote":
			selected_task_detail_label.text = "Task: OneNoteQuickSync (Microsoft Office)\nTrigger: AtLogon   |   Action: OneNoteM.exe /tsr (บริการซิงค์สมุดโน้ตปกติ)"
		"office_helper":
			var state_desc: String = "REMOVED (ถอดจุดฝังตัวสำเร็จแล้ว)"
			if not _malicious_removed:
				if _malicious_disabled:
					state_desc = "DISABLED (ปิดชั่วคราวแล้ว — กด Delete เพื่อลบรายการออกถาวร)"
				elif _in_safe_mode:
					state_desc = "INACTIVE IN SAFE MODE (ไม่ได้รันล็อกอยู่ สามารถปิดและลบออกได้)"
				else:
					state_desc = "RUNNING & SELF-PROTECTED (กำลังทำงานเบื้องหลังใน Normal Mode)"
			selected_task_detail_label.text = "Task: Office_Update_Helper (Unknown Publisher)   |   Status: %s\nTrigger: OnIdle / AtLogon   |   Action: %%APPDATA%%\\Microsoft\\Office_Update_Helper.dat --mode=FILE_WIPE" % state_desc
		_:
			selected_task_detail_label.text = "กรุณาเลือกรายการ Task ด้านบนเพื่อดูรายละเอียด"

	var can_act_on_selected: bool = not (_selected_task_id == "office_helper" and _malicious_removed)
	if btn_disable_task:
		btn_disable_task.disabled = (not can_act_on_selected) or (_selected_task_id == "office_helper" and _malicious_disabled)
	if btn_delete_task:
		btn_delete_task.disabled = not can_act_on_selected

func _on_disable_task_pressed() -> void:
	if _selected_task_id != "office_helper":
		_set_status_banner("นี่เป็น Task ปกติของระบบ ไม่ใช่มัลแวร์! ลองตรวจสอบรายการที่มีคำสั่งแปลกปลอมอีกครั้ง", "warning")
		wrong_action_attempted.emit("benign_task_disable_attempted")
		return

	if _malicious_removed:
		return

	if not _in_safe_mode:
		_set_status_banner("Access Denied — โปรเซส Office_Update_Helper กำลังทำงานปกป้อง Task อยู่ใน Normal Mode! ต้องรีบูตเข้า Safe Mode ก่อน", "error")
		wrong_action_attempted.emit("normal_mode_task_locked")
		return

	_malicious_disabled = true
	_refresh_rows_and_detail()
	_set_status_banner("ปิดการทำงาน (Disabled) Office_Update_Helper แล้ว! กดปุ่ม 'ลบ Task ถาวร (Delete)' เพื่อถอนรายการฝังตัวออกถาวร", "success")

func _on_delete_task_pressed() -> void:
	if _selected_task_id != "office_helper":
		_set_status_banner("นี่เป็น Task ปกติของระบบ ไม่ใช่มัลแวร์! ห้ามลบงานสำคัญของ Windows", "warning")
		wrong_action_attempted.emit("benign_task_delete_attempted")
		return

	if _malicious_removed:
		return

	if not _in_safe_mode:
		_set_status_banner("Access Denied — โปรเซส Office_Update_Helper กำลังทำงานล็อก Task อยู่ใน Normal Mode! ต้องรีบูตเข้า Safe Mode ก่อน", "error")
		wrong_action_attempted.emit("normal_mode_task_locked")
		return

	_malicious_disabled = true
	_malicious_removed = true
	_refresh_rows_and_detail()
	_set_status_banner("ลบ Scheduled Task 'Office_Update_Helper' ออกจากระบบถาวรแล้ว! มัลแวร์จะไม่ถูกปลุกขึ้นมาทำงานซ้ำเมื่อรีบูตอีก", "success")
	malicious_task_removed.emit()

func _set_status_banner(msg: String, tone: String) -> void:
	if task_status_label:
		task_status_label.text = msg
	if not task_status_panel:
		return
	var sb := StyleBoxFlat.new()
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	sb.border_width_left = 3
	sb.corner_radius_top_left = 5
	sb.corner_radius_top_right = 5
	sb.corner_radius_bottom_left = 5
	sb.corner_radius_bottom_right = 5
	match tone:
		"error":
			sb.bg_color = Color(0.992, 0.925, 0.925, 1.0)
			sb.border_color = Color(0.863, 0.149, 0.149, 1.0)
			if task_status_label:
				task_status_label.add_theme_color_override("font_color", Color(0.600, 0.106, 0.106, 1.0))
		"warning":
			sb.bg_color = Color(1.0, 0.969, 0.898, 1.0)
			sb.border_color = Color(0.89, 0.56, 0.08, 1.0)
			if task_status_label:
				task_status_label.add_theme_color_override("font_color", Color(0.573, 0.251, 0.055, 1.0))
		"success":
			sb.bg_color = Color(0.918, 0.988, 0.941, 1.0)
			sb.border_color = Color(0.133, 0.690, 0.345, 1.0)
			if task_status_label:
				task_status_label.add_theme_color_override("font_color", Color(0.082, 0.451, 0.216, 1.0))
		_:
			sb.bg_color = Color(0.925, 0.953, 0.992, 1.0)
			sb.border_color = Color(0.12, 0.45, 0.88, 1.0)
			if task_status_label:
				task_status_label.add_theme_color_override("font_color", Color(0.118, 0.227, 0.45, 1.0))
	task_status_panel.add_theme_stylebox_override("panel", sb)

func _on_close_pressed() -> void:
	hide()
	close_requested.emit()
