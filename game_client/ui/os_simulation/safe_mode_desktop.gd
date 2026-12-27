extends Control

## Dedicated Windows Safe Mode Desktop (Scene 7 Phase 7A-7C).
## Intentionally omits global class_name to avoid parallel class-cache conflicts.

signal app_requested(app_id: String)
signal items_requested
signal leave_pc_requested

@onready var safe_backdrop: ColorRect = %SafeBackdrop
@onready var grid_scan_overlay: Panel = %GridScanOverlay
@onready var safe_build_banner: PanelContainer = %SafeBuildBanner
@onready var safe_mode_status_label: Label = %SafeModeStatusLabel

@onready var corner_top_left: Label = %CornerTopLeft
@onready var corner_top_right: Label = %CornerTopRight
@onready var corner_bottom_left: Label = %CornerBottomLeft
@onready var corner_bottom_right: Label = %CornerBottomRight

@onready var desktop_icons_column: VBoxContainer = %DesktopIconsColumn
@onready var icon_task_scheduler: Button = %IconTaskScheduler
@onready var icon_app_data: Button = %IconAppData
@onready var icon_gg_disk: Button = %IconGGDisk
@onready var icon_group_folder: Button = %IconGroupFolder
@onready var icon_ms_word: Button = %IconMSWord

@onready var safe_taskbar: PanelContainer = %SafeTaskbar
@onready var safe_start_badge: Label = %SafeStartBadge
@onready var safe_task_status_pill: Label = %SafeTaskStatusPill
@onready var btn_open_items: Button = %BtnOpenItems
@onready var clock_label: Label = %ClockLabel
@onready var btn_leave_pc: Button = %BtnLeavePC

var _task_removed: bool = false
var _payload_quarantined: bool = false
var _backup_done: bool = false
var _word_unlocked: bool = false


func _ready() -> void:
	_bind_buttons()
	set_cleanup_status(false, false, false)
	set_word_unlocked(false)


func _bind_buttons() -> void:
	var icon_map: Array[Array] = [
		[icon_task_scheduler, "task_scheduler"],
		[icon_app_data, "quarantine"],
		[icon_gg_disk, "gg_disk"],
		[icon_group_folder, "group_folder"],
		[icon_ms_word, "ms_word"]
	]
	for pair: Array in icon_map:
		var btn: Button = pair[0] as Button
		var app_id: String = str(pair[1])
		if btn and not btn.pressed.is_connected(_emit_app_requested.bind(app_id)):
			btn.pressed.connect(_emit_app_requested.bind(app_id))

	if btn_open_items and not btn_open_items.pressed.is_connected(_on_open_items_pressed):
		btn_open_items.pressed.connect(_on_open_items_pressed)
	if btn_leave_pc and not btn_leave_pc.pressed.is_connected(_on_leave_pc_pressed):
		btn_leave_pc.pressed.connect(_on_leave_pc_pressed)


func _emit_app_requested(app_id: String) -> void:
	var gs = get_node_or_null("/root/GlobalSettings")
	if gs and gs.has_method("play_ui_click"):
		gs.call("play_ui_click")
	app_requested.emit(app_id)


func _on_open_items_pressed() -> void:
	var gs = get_node_or_null("/root/GlobalSettings")
	if gs and gs.has_method("play_ui_click"):
		gs.call("play_ui_click")
	items_requested.emit()


func _on_leave_pc_pressed() -> void:
	var gs = get_node_or_null("/root/GlobalSettings")
	if gs and gs.has_method("play_ui_click"):
		gs.call("play_ui_click")
	leave_pc_requested.emit()


func set_cleanup_status(task_removed: bool, payload_quarantined: bool, backup_done: bool) -> void:
	_task_removed = task_removed
	_payload_quarantined = payload_quarantined
	_backup_done = backup_done

	if icon_task_scheduler:
		icon_task_scheduler.text = "Task Scheduler [OK]" if task_removed else "Task Scheduler"
		icon_task_scheduler.modulate = Color(0.76, 0.96, 0.84, 1.0) if task_removed else Color(1, 1, 1, 1)

	if icon_app_data:
		icon_app_data.text = "AppData [OK]" if payload_quarantined else "AppData (กักกัน)"
		icon_app_data.modulate = Color(0.76, 0.96, 0.84, 1.0) if payload_quarantined else Color(1, 1, 1, 1)

	if icon_gg_disk:
		icon_gg_disk.text = "GG Disk [OK]" if backup_done else "GG Disk (Backup)"
		icon_gg_disk.modulate = Color(0.76, 0.96, 0.84, 1.0) if backup_done else Color(1, 1, 1, 1)

	if safe_task_status_pill:
		if not task_removed and not payload_quarantined:
			safe_task_status_pill.text = "สถานะระบบ: รอถอด Scheduled Task & กักกันไฟล์"
			safe_task_status_pill.add_theme_color_override("font_color", Color(0.984, 0.749, 0.141, 1.0))
		elif not task_removed:
			safe_task_status_pill.text = "สถานะระบบ: กักกันไฟล์แล้ว | รอถอด Scheduled Task"
			safe_task_status_pill.add_theme_color_override("font_color", Color(0.984, 0.749, 0.141, 1.0))
		elif not payload_quarantined:
			safe_task_status_pill.text = "สถานะระบบ: ถอด Task แล้ว | รอกักกันไฟล์ร้ายใน AppData"
			safe_task_status_pill.add_theme_color_override("font_color", Color(0.22, 0.741, 0.973, 1.0))
		elif not backup_done:
			safe_task_status_pill.text = "สถานะระบบ: เครื่องสะอาดแล้ว | เปิด GG Disk กู้คืนเวอร์ชันสะอาด"
			safe_task_status_pill.add_theme_color_override("font_color", Color(0.29, 0.871, 0.502, 1.0))
		else:
			safe_task_status_pill.text = "สถานะระบบ: กู้ไฟล์ 3-2-1 สำเร็จ | เปิด MS Word สรุปเหตุการณ์"
			safe_task_status_pill.add_theme_color_override("font_color", Color(0.525, 0.937, 0.675, 1.0))


func set_word_unlocked(unlocked: bool) -> void:
	_word_unlocked = unlocked
	if not icon_ms_word:
		return
	if unlocked:
		icon_ms_word.modulate = Color(1.0, 1.0, 1.0, 1.0)
		icon_ms_word.tooltip_text = "เปิด Microsoft Word เพื่อทำแผนผังสรุปเหตุการณ์"
	else:
		icon_ms_word.modulate = Color(0.68, 0.73, 0.8, 0.72)
		icon_ms_word.tooltip_text = "กำจัดมัลแวร์และกู้คืนไฟล์จาก GG Disk ให้เสร็จก่อนเปิด MS Word"


func is_word_unlocked() -> bool:
	return _word_unlocked
