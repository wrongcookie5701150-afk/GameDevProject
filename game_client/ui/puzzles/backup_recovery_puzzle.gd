class_name BackupRecoveryPuzzle
extends BasePuzzleUI

const FONT_THAI: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")
const FONT_MONO: FontFile = preload("res://assets/fonts/Share_Tech_Mono/ShareTechMono-Regular.ttf")
const SIM_CONSOLE_MODAL_SCENE: PackedScene = preload("res://ui/overlays/sim_console_modal.tscn")

const CLEAN_VERSION: String = "before_1902"
const SEPARATE_DESTINATION: String = "external_drive"
const CLOUD_SYNC_DISABLED: String = "disabled"
const CLOUD_SYNC_ENABLED: String = "enabled"

const WINDOW_DEFAULT_SIZE: Vector2 = Vector2(820.0, 444.0)
const WINDOW_MAX_SIZE: Vector2 = Vector2(840.0, 452.0)

@onready var panel_window: Panel = $Panel
@onready var top_header_bar: PanelContainer = $Panel/Content/TopHeaderBar
@onready var auto_sync_status_label: Label = find_child("AutoSyncStatusLabel", true, false) as Label
@onready var auto_sync_toggle_button: Button = find_child("AutoSyncToggleButton", true, false) as Button
@onready var btn_close_backup: Button = find_child("BtnCloseBackup", true, false) as Button
@onready var version_list: ItemList = find_child("VersionList", true, false) as ItemList
@onready var version_detail_label: RichTextLabel = find_child("VersionDetailLabel", true, false) as RichTextLabel
@onready var destination_selector: OptionButton = find_child("DestinationSelector", true, false) as OptionButton
@onready var confirm_321_checkbox: CheckBox = find_child("Confirm321CheckBox", true, false) as CheckBox
@onready var copies_badge: Label = find_child("CopiesBadge", true, false) as Label
@onready var media_badge: Label = find_child("MediaBadge", true, false) as Label
@onready var offsite_badge: Label = find_child("OffsiteBadge", true, false) as Label
@onready var restore_progress_bar: ProgressBar = find_child("RestoreProgressBar", true, false) as ProgressBar
@onready var feedback_label: Label = find_child("FeedbackLabel", true, false) as Label
@onready var submit_button: Button = find_child("SubmitButton", true, false) as Button

var _is_auto_sync_active: bool = false # Already paused by May during Scene 4 PC Containment!
var _sim_panel: PanelContainer = null
var _sim_output: RichTextLabel = null
var _sim_btn_retry: Button = null
var _sim_btn_continue: Button = null
var _is_simulating: bool = false

var _badge_style_idle: StyleBoxFlat = null
var _badge_style_ready: StyleBoxFlat = null
var _pill_style_ok: StyleBoxFlat = null
var _pill_style_danger: StyleBoxFlat = null

const VERSION_DATA: Array[Dictionary] = [
	{
		"id": "infected_1910",
		"display": "v4 | 19:10 น. | 48.0 KB | Auto-Sync (May's PC)",
		"detail": "[b]v4 (19:10 น.) — Report_Final.docx (48.0 KB)[/b]\n[color=#334155]อัปโหลดอัตโนมัติโดยบริการ Cloud Auto-Sync จากเครื่อง PC ของเมย์[/color]"
	},
	{
		"id": "infected_1905",
		"display": "v3 | 19:05 น. | 47.1 KB | mesasohot.sukj@universcity.example",
		"detail": "[b]v3 (19:05 น.) — Report_Final.docx (47.1 KB)[/b]\n[color=#334155]อัปโหลดโดยบัญชี mesasohot.sukj@universcity.example[/color]"
	},
	{
		"id": "before_1902",
		"display": "v2 | 18:55 น. | 42.5 KB | mesa.sukj@university.example",
		"detail": "[b]v2 (18:55 น.) — Report_Final.docx (42.5 KB)[/b]\n[color=#334155]อัปโหลดโดยบัญชี mesa.sukj@university.example[/color]"
	},
	{
		"id": "draft_outline",
		"display": "v1 | เมื่อวาน 20:30 | 12.0 KB | mesa.sukj@university.example",
		"detail": "[b]v1 (เมื่อวาน 20:30 น.) — Report_Draft_Outline.docx (12.0 KB)[/b]\n[color=#334155]ไฟล์โครงร่างเริ่มต้น อัปโหลดโดย mesa.sukj@university.example[/color]"
	}
]


func _ready() -> void:
	hint_tier_1 = "ก่อนกู้คืน ต้องกดระงับ Auto-Sync เพื่อไม่ให้ระบบคลาวด์ซิงค์ไฟล์เสียหายมาทับไฟล์ดี"
	hint_tier_2 = "เลือกจุดเวลาสะอาด v2 (18:55 น.) ก่อนเปิดไฟล์ปลอม (19:02) และกู้คืนลง External Drive แยกต่างหากตามกฎ 3-2-1"
	hint_tier_3 = "กดปุ่ม 'ระงับ Auto-Sync' -> เลือกเวอร์ชัน v2 (18:55) -> เลือกปลายทาง Separate external recovery drive -> ติ๊กถูกกฎ 3-2-1 แล้วเริ่มกู้คืน"
	super._ready()

	_init_light_theme_styles()
	_setup_version_list()
	_setup_destination_selector()

	if auto_sync_toggle_button:
		auto_sync_toggle_button.pressed.connect(_toggle_auto_sync)
	if btn_close_backup:
		btn_close_backup.pressed.connect(hide)
	if submit_button:
		submit_button.pressed.connect(_on_submit_pressed)
	if confirm_321_checkbox:
		confirm_321_checkbox.toggled.connect(func(_b: bool) -> void:
			mark_decision_started()
			_update_321_badges()
		)

	_update_auto_sync_ui()
	_update_321_badges()

	call_deferred("_fit_window_to_content")

	var global_settings = get_node_or_null("/root/GlobalSettings")
	if global_settings and global_settings.has_method("make_window_draggable") and panel_window and top_header_bar:
		global_settings.make_window_draggable(panel_window, top_header_bar)


func _init_light_theme_styles() -> void:
	_badge_style_idle = StyleBoxFlat.new()
	_badge_style_idle.bg_color = Color(0.945, 0.961, 0.976, 1.0)
	_badge_style_idle.border_color = Color(0.796, 0.835, 0.882, 1.0)
	_badge_style_idle.set_border_width_all(1)
	_badge_style_idle.set_corner_radius_all(6)
	_badge_style_idle.content_margin_left = 6.0
	_badge_style_idle.content_margin_right = 6.0
	_badge_style_idle.content_margin_top = 4.0
	_badge_style_idle.content_margin_bottom = 4.0

	_badge_style_ready = _badge_style_idle.duplicate() as StyleBoxFlat
	_badge_style_ready.bg_color = Color(0.863, 0.988, 0.906, 1.0)
	_badge_style_ready.border_color = Color(0.525, 0.937, 0.675, 1.0)

	_pill_style_ok = StyleBoxFlat.new()
	_pill_style_ok.bg_color = Color(0.863, 0.988, 0.906, 1.0)
	_pill_style_ok.border_color = Color(0.525, 0.937, 0.675, 1.0)
	_pill_style_ok.set_border_width_all(1)
	_pill_style_ok.set_corner_radius_all(10)
	_pill_style_ok.content_margin_left = 10.0
	_pill_style_ok.content_margin_right = 10.0
	_pill_style_ok.content_margin_top = 3.0
	_pill_style_ok.content_margin_bottom = 3.0

	_pill_style_danger = _pill_style_ok.duplicate() as StyleBoxFlat
	_pill_style_danger.bg_color = Color(0.996, 0.886, 0.886, 1.0)
	_pill_style_danger.border_color = Color(0.988, 0.647, 0.647, 1.0)


func _fit_window_to_content() -> void:
	if not panel_window:
		return
	var vp_size := get_viewport_rect().size
	if vp_size.x <= 0.0:
		vp_size = Vector2(960.0, 540.0)
	var max_w: float = minf(WINDOW_MAX_SIZE.x, vp_size.x - 40.0)
	var max_h: float = minf(WINDOW_MAX_SIZE.y, vp_size.y - 88.0)
	var target_w: float = clampf(WINDOW_DEFAULT_SIZE.x, 760.0, max_w)
	var target_h: float = clampf(WINDOW_DEFAULT_SIZE.y, 400.0, max_h)

	var content_box := panel_window.get_node_or_null("Content") as Control
	if content_box:
		var cmin := content_box.get_combined_minimum_size()
		target_w = clampf(maxf(WINDOW_DEFAULT_SIZE.x, cmin.x), 760.0, max_w)
		target_h = clampf(maxf(WINDOW_DEFAULT_SIZE.y, cmin.y), 400.0, max_h)

	panel_window.custom_minimum_size = Vector2(target_w, target_h)
	panel_window.size = Vector2(target_w, target_h)
	var pos_x: float = clampf((vp_size.x - target_w) * 0.5, 16.0, maxf(16.0, vp_size.x - target_w - 16.0))
	var pos_y: float = clampf(40.0, 16.0, maxf(16.0, vp_size.y - target_h - 48.0))
	panel_window.position = Vector2(pos_x, pos_y)


func _setup_version_list() -> void:
	if not version_list:
		return
	version_list.clear()
	for v in VERSION_DATA:
		var idx: int = version_list.add_item(str(v["display"]))
		version_list.set_item_metadata(idx, str(v["id"]))
	if not version_list.item_selected.is_connected(_on_version_selected):
		version_list.item_selected.connect(_on_version_selected)
	version_list.select(0)
	_on_version_selected(0)


func _setup_destination_selector() -> void:
	if not destination_selector:
		return
	destination_selector.clear()
	destination_selector.add_item("Original system drive (C:\\Users\\May\\Documents)")
	destination_selector.set_item_metadata(0, "original_drive")
	destination_selector.add_item("Separate external recovery drive (D:\\External + C:\\Clean)")
	destination_selector.set_item_metadata(1, SEPARATE_DESTINATION)
	destination_selector.select(0)
	destination_selector.item_selected.connect(func(_idx: int) -> void:
		mark_decision_started()
		_update_321_badges()
	)
	_style_light_popup(destination_selector.get_popup())


func _style_light_popup(popup: PopupMenu) -> void:
	if not popup:
		return
	var pop_panel := StyleBoxFlat.new()
	pop_panel.bg_color = Color(1.0, 1.0, 1.0, 1.0)
	pop_panel.border_color = Color(0.796, 0.835, 0.882, 1.0)
	pop_panel.set_border_width_all(1)
	pop_panel.set_corner_radius_all(6)
	pop_panel.content_margin_left = 4.0
	pop_panel.content_margin_right = 4.0
	pop_panel.content_margin_top = 4.0
	pop_panel.content_margin_bottom = 4.0

	var pop_hover := StyleBoxFlat.new()
	pop_hover.bg_color = Color(0.859, 0.918, 0.996, 1.0)
	pop_hover.set_corner_radius_all(4)

	popup.add_theme_stylebox_override("panel", pop_panel)
	popup.add_theme_stylebox_override("hover", pop_hover)
	popup.add_theme_color_override("font_color", Color(0.059, 0.090, 0.165, 1.0))
	popup.add_theme_color_override("font_hover_color", Color(0.118, 0.227, 0.541, 1.0))
	popup.add_theme_font_override("font", FONT_THAI)
	popup.add_theme_font_size_override("font_size", 11)


func _update_321_badges() -> void:
	var has_3_copies: bool = confirm_321_checkbox != null and confirm_321_checkbox.button_pressed
	var has_2_media: bool = _get_selected_destination() == SEPARATE_DESTINATION
	var has_offsite: bool = has_3_copies
	var col_ready := Color(0.082, 0.502, 0.239, 1.0) # #15803d
	var col_idle := Color(0.392, 0.455, 0.545, 1.0) # #64748b

	_apply_badge_visual(copies_badge, has_3_copies, col_ready, col_idle)
	_apply_badge_visual(media_badge, has_2_media, col_ready, col_idle)
	_apply_badge_visual(offsite_badge, has_offsite, col_ready, col_idle)


func _apply_badge_visual(badge: Label, ready: bool, col_ready: Color, col_idle: Color) -> void:
	if not badge:
		return
	badge.add_theme_color_override("font_color", col_ready if ready else col_idle)
	var style := _badge_style_ready if ready else _badge_style_idle
	if style:
		badge.add_theme_stylebox_override("normal", style)


func _on_version_selected(index: int) -> void:
	mark_decision_started()
	if index >= 0 and index < VERSION_DATA.size() and version_detail_label:
		version_detail_label.text = str(VERSION_DATA[index]["detail"])


func _toggle_auto_sync() -> void:
	mark_decision_started()
	_is_auto_sync_active = !_is_auto_sync_active
	_update_auto_sync_ui()


func _update_auto_sync_ui() -> void:
	if auto_sync_status_label:
		if _is_auto_sync_active:
			auto_sync_status_label.text = "Auto-Sync: ACTIVE (เสี่ยงซิงค์ไฟล์เสีย!)"
			auto_sync_status_label.add_theme_color_override("font_color", Color(0.725, 0.11, 0.11, 1.0))
			if _pill_style_danger:
				auto_sync_status_label.add_theme_stylebox_override("normal", _pill_style_danger)
		else:
			auto_sync_status_label.text = "Auto-Sync: ระงับไว้แล้ว (ปลอดภัย)"
			auto_sync_status_label.add_theme_color_override("font_color", Color(0.082, 0.502, 0.239, 1.0))
			if _pill_style_ok:
				auto_sync_status_label.add_theme_stylebox_override("normal", _pill_style_ok)

	if auto_sync_toggle_button:
		# Auto-Sync was already paused in Scene 4 — no need to toggle it off a second time!
		auto_sync_toggle_button.hide()


func _get_selected_version() -> String:
	if not version_list or version_list.get_selected_items().is_empty():
		return "infected_1910"
	var sel_idx: int = version_list.get_selected_items()[0]
	return str(version_list.get_item_metadata(sel_idx))


func _get_selected_destination() -> String:
	if not destination_selector or destination_selector.selected < 0:
		return "original_drive"
	return str(destination_selector.get_item_metadata(destination_selector.selected))


func validate_answer(answer: Variant) -> bool:
	if not answer is Dictionary:
		return false
	var selections: Dictionary = answer
	return (
		str(selections.get("version", "")) == CLEAN_VERSION
		and str(selections.get("destination", "")) == SEPARATE_DESTINATION
		and str(selections.get("sync", "")) == CLOUD_SYNC_DISABLED
	)


func get_submission_metrics() -> Dictionary:
	var ver: String = _get_selected_version()
	var dest: String = _get_selected_destination()
	var sync_val: String = CLOUD_SYNC_DISABLED if not _is_auto_sync_active else CLOUD_SYNC_ENABLED
	return {
		"selected_version": ver,
		"selected_destination": dest,
		"cloud_sync": sync_val,
		"recovery_point": ver,
		"isolated_sync": sync_val == CLOUD_SYNC_DISABLED
	}


func _build_telemetry_param(
	is_correct: bool,
	duration_seconds: float,
	metrics: Dictionary
) -> BaseTelemetryParam:
	var param: RecoveryTelemetryParam = RecoveryTelemetryParam.new()
	param.scene_id = scene_id
	param.task_id = String(task_id)
	param.event_type = "puzzle_submitted"
	param.duration_seconds = duration_seconds
	param.is_correct = is_correct
	param.attempt_count = attempt_count
	param.hint_used = hint_used
	param.metrics = metrics.duplicate(true)
	param.selected_version = str(metrics.get("selected_version", ""))
	param.separate_destination = str(metrics.get("selected_destination", "")) == SEPARATE_DESTINATION
	param.cloud_sync_disabled = str(metrics.get("cloud_sync", "")) == CLOUD_SYNC_DISABLED
	param.sync_metrics()
	return param


func on_solve_success() -> void:
	if feedback_label:
		feedback_label.add_theme_color_override("font_color", Color(0.082, 0.502, 0.239, 1.0))
		feedback_label.text = "[สำเร็จ] กู้คืนไฟล์ v2 (18:55 น.) ลงไดรฟ์แยกและระงับ Cloud Sync ตามกฎ 3-2-1 ปลอดภัย 100%!"
	if restore_progress_bar:
		restore_progress_bar.value = 100
	_set_controls_disabled(true)


func on_solve_failed() -> void:
	var ver: String = _get_selected_version()
	var dest: String = _get_selected_destination()

	if feedback_label:
		feedback_label.add_theme_color_override("font_color", Color(0.725, 0.11, 0.11, 1.0))

	if _is_auto_sync_active:
		feedback_label.text = "[ล้มเหลว]: เปิด Auto-Sync ทิ้งไว้! Cloud ซิงค์ไฟล์เสียหายลงมาทับไฟล์สะอาดทันที!"
		return

	if ver != CLEAN_VERSION:
		feedback_label.text = "[ล้มเหลว]: เวอร์ชันที่เลือกเสียหายหรือยังไม่สมบูรณ์! ต้องเลือกสแนปช็อตก่อนเวลา 19:02 น."
		return

	if dest != SEPARATE_DESTINATION:
		feedback_label.text = "[ล้มเหลว]: กู้คืนลงไดรฟ์เดิมที่เสี่ยงปนเปื้อน! ต้องใช้ Separate external recovery drive!"
		return

	feedback_label.text = "การตั้งค่ายังไม่ปลอดภัย กรุณาตรวจสอบกฎ 3-2-1 แล้วทดสอบใหม่"


func _on_submit_pressed() -> void:
	mark_decision_started()
	if _is_simulating:
		return
	_build_or_show_sim_console()
	_run_recovery_simulation()


# ---------------------------------------------------------------------------
# Live Trial-and-Error Simulation Console (T13)
# ---------------------------------------------------------------------------
func _build_or_show_sim_console() -> void:
	if not _sim_panel:
		_sim_panel = SIM_CONSOLE_MODAL_SCENE.instantiate() as PanelContainer
		if not _sim_panel:
			return
		_sim_panel.name = "LiveBackupSimulationConsole"
		add_child(_sim_panel)
		_apply_light_theme_to_sim_modal()
		if _sim_panel.has_method("configure"):
			_sim_panel.call(
				"configure",
				"☁ ตรวจสอบเงื่อนไขการกู้คืนข้อมูลปลอดภัย (3-2-1 Cloud Restore Check)",
				"ย้อนกลับไปตั้งค่าใหม่"
			)
		_sim_output = _sim_panel.get_node_or_null("%OutputLog") as RichTextLabel
		_sim_btn_retry = _sim_panel.get_node_or_null("%RetryButton") as Button
		_sim_btn_continue = _sim_panel.get_node_or_null("%ContinueButton") as Button
		if _sim_panel.has_signal("retry_pressed"):
			_sim_panel.connect("retry_pressed", func() -> void:
				_sim_panel.hide()
				_is_simulating = false
				submit_button.disabled = false
			)
		if _sim_panel.has_signal("continue_pressed"):
			_sim_panel.connect("continue_pressed", func() -> void:
				_sim_panel.hide()
				_is_simulating = false
				_submit_final_payload()
			)

	if _sim_panel.has_method("open_console"):
		_sim_panel.call("open_console")
	else:
		_sim_panel.show()
		_sim_panel.move_to_front()
		if _sim_output:
			_sim_output.clear()
		if _sim_btn_retry:
			_sim_btn_retry.hide()
		if _sim_btn_continue:
			_sim_btn_continue.hide()


func _run_recovery_simulation() -> void:
	_is_simulating = true
	submit_button.disabled = true
	if restore_progress_bar:
		restore_progress_bar.value = 10

	var ver: String = _get_selected_version()
	var dest: String = _get_selected_destination()

	_sim_output.append_text("[color=#0f4fa8]▶ เริ่มต้นตรวจสอบการกู้คืนข้อมูล GG Disk (3-2-1 Backup)...[/color]\n")
	await get_tree().create_timer(0.25).timeout

	# 1. Check Auto-Sync Status
	_sim_output.append_text("[color=#1e3a8a][ขั้นตอนที่ 1/4][/color] ตรวจสอบสถานะ Cloud Auto-Sync...\n")
	await get_tree().create_timer(0.25).timeout

	if _is_auto_sync_active:
		_sim_output.append_text("[color=#b91c1c][SYNC COLLISION]: Auto-Sync ยังทำงานอยู่! ไดรฟ์คลาวด์ซิงค์ไฟล์เสียหายลงมาทับไฟล์สะอาดที่เพิ่งกู้คืนทันที!\nกรุณาระงับ Auto-Sync ก่อนเริ่มกู้คืน![/color]\n")
		_sim_btn_retry.show()
		_is_simulating = false
		_submit_final_payload()
		return

	_sim_output.append_text("[color=#15803d]  ✓ ผ่าน: ระงับ Cloud Auto-Sync ไว้แล้ว ปลอดภัยจากการซิงค์ไฟล์เสียทับซ้อน[/color]\n")
	if restore_progress_bar:
		restore_progress_bar.value = 35
	await get_tree().create_timer(0.2).timeout

	# 2. Check Version Snapshot
	_sim_output.append_text("[color=#1e3a8a][ขั้นตอนที่ 2/4][/color] ตรวจสอบจุดเวลาเวอร์ชันที่เลือก (%s)...\n" % ver)
	await get_tree().create_timer(0.25).timeout

	if ver != CLEAN_VERSION:
		if ver == "infected_1910":
			_sim_output.append_text("[color=#b91c1c][ไม่ผ่าน]: เลือก v4 (19:10 น.) ซึ่งเป็นไฟล์ที่ถูกมัลแวร์ล็อกและซิงค์ทับไปแล้ว![/color]\n")
		elif ver == "infected_1905":
			_sim_output.append_text("[color=#b91c1c][ไม่ผ่าน]: เลือก v3 (19:05 น.) ซึ่งเป็นไฟล์ปลอมที่มีสคริปต์มาโครอันตรายฝังอยู่![/color]\n")
		else:
			_sim_output.append_text("[color=#b91c1c][ไม่ผ่าน]: เลือก v1 เป็นเพียงโครงร่างเริ่มต้น เนื้อหารายงานของกลุ่มยังไม่ครบ![/color]\n")
		_sim_btn_retry.show()
		_is_simulating = false
		_submit_final_payload()
		return

	_sim_output.append_text("[color=#15803d]  ✓ ผ่าน: สแนปช็อต v2 (18:55 น.) เป็นจุดเวลาก่อนติดมัลแวร์ (19:02 น.) ไฟล์สะอาดสมบูรณ์[/color]\n")
	if restore_progress_bar:
		restore_progress_bar.value = 65
	await get_tree().create_timer(0.2).timeout

	# 3. Check Destination
	_sim_output.append_text("[color=#1e3a8a][ขั้นตอนที่ 3/4][/color] ตรวจสอบไดรฟ์ปลายทางบันทึกไฟล์ (%s)...\n" % dest)
	await get_tree().create_timer(0.25).timeout

	if dest != SEPARATE_DESTINATION:
		_sim_output.append_text("[color=#b45309][ความเสี่ยงด้านจัดเก็บ]: กู้คืนทับไดรฟ์เดิมโดยตรง!\nตามกฎ 3-2-1 ควรเลือกไดรฟ์สำรองแยกส่วน (Separate external recovery drive)![/color]\n")
		_sim_btn_retry.show()
		_is_simulating = false
		_submit_final_payload()
		return

	_sim_output.append_text("[color=#15803d]  ✓ ผ่าน: บันทึกแยกไดรฟ์สำรอง (D:\\External + C:\\Clean) ป้องกันการปนเปื้อนซ้ำ[/color]\n")
	if restore_progress_bar:
		restore_progress_bar.value = 85
	await get_tree().create_timer(0.2).timeout

	# 4. Check 3-2-1 Rule
	_sim_output.append_text("[color=#1e3a8a][ขั้นตอนที่ 4/4][/color] ยืนยันหลักการ 3-2-1 Backup Rule...\n")
	await get_tree().create_timer(0.2).timeout

	_sim_output.append_text("[color=#15803d]  ✓ 3 Copies: Cloud Snapshot + External Drive + Clean Local\n  ✓ 2 Media: Cloud Storage + USB External Drive\n  ✓ 1 Off-site: GG Disk Cloud Server[/color]\n")
	if restore_progress_bar:
		restore_progress_bar.value = 100

	# Complete
	_sim_output.append_text("\n[color=#15803d][กู้คืนสำเร็จ 100%]: กู้ไฟล์เวอร์ชันสะอาด 18:55 น. ลงไดรฟ์แยกตามกฎ 3-2-1 เรียบร้อย![/color]\n")
	_sim_btn_continue.show()
	_is_simulating = false


func _apply_light_theme_to_sim_modal() -> void:
	if not _sim_panel:
		return
	_sim_panel.theme_type_variation = &""
	var card_sb := StyleBoxFlat.new()
	card_sb.bg_color = Color(0.985, 0.99, 1.0, 0.99)
	card_sb.border_color = Color(0.102, 0.451, 0.910, 1.0)
	card_sb.set_border_width_all(2)
	card_sb.set_corner_radius_all(8)
	card_sb.content_margin_left = 14.0
	card_sb.content_margin_right = 14.0
	card_sb.content_margin_top = 12.0
	card_sb.content_margin_bottom = 12.0
	card_sb.shadow_size = 14
	card_sb.shadow_color = Color(0.06, 0.09, 0.16, 0.24)
	_sim_panel.add_theme_stylebox_override("panel", card_sb)

	var t_lbl := _sim_panel.get_node_or_null("%TitleLabel") as Label
	if t_lbl:
		t_lbl.add_theme_color_override("font_color", Color(0.082, 0.341, 0.690, 1.0))
		t_lbl.add_theme_font_override("font", FONT_THAI)
		t_lbl.add_theme_font_size_override("font_size", 13)

	var out_rtl := _sim_panel.get_node_or_null("%OutputLog") as RichTextLabel
	if out_rtl:
		var log_sb := StyleBoxFlat.new()
		log_sb.bg_color = Color(0.955, 0.972, 0.992, 1.0)
		log_sb.border_color = Color(0.796, 0.835, 0.882, 1.0)
		log_sb.set_border_width_all(1)
		log_sb.set_corner_radius_all(6)
		log_sb.content_margin_left = 10.0
		log_sb.content_margin_right = 10.0
		log_sb.content_margin_top = 8.0
		log_sb.content_margin_bottom = 8.0
		out_rtl.add_theme_stylebox_override("normal", log_sb)
		out_rtl.add_theme_color_override("default_color", Color(0.09, 0.13, 0.20, 1.0))
		out_rtl.add_theme_font_override("normal_font", FONT_THAI)
		out_rtl.add_theme_font_size_override("normal_font_size", 11)


func _submit_final_payload() -> void:
	submit_puzzle({
		"version": _get_selected_version(),
		"destination": _get_selected_destination(),
		"sync": CLOUD_SYNC_DISABLED if not _is_auto_sync_active else CLOUD_SYNC_ENABLED
	})


func _set_controls_disabled(disabled: bool) -> void:
	if version_list:
		for i: int in range(version_list.item_count):
			version_list.set_item_disabled(i, disabled)
	if destination_selector:
		destination_selector.disabled = disabled
	if auto_sync_toggle_button:
		auto_sync_toggle_button.disabled = disabled
	if btn_close_backup:
		btn_close_backup.disabled = disabled
	if confirm_321_checkbox:
		confirm_321_checkbox.disabled = disabled
	if submit_button:
		submit_button.disabled = disabled
