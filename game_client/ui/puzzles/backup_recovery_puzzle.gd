class_name BackupRecoveryPuzzle
extends BasePuzzleUI

const FONT_THAI: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")
const FONT_MONO: FontFile = preload("res://assets/fonts/Share_Tech_Mono/ShareTechMono-Regular.ttf")
const SIM_CONSOLE_MODAL_SCENE: PackedScene = preload("res://ui/overlays/sim_console_modal.tscn")

const CLEAN_VERSION: String = "before_1902"
const SEPARATE_DESTINATION: String = "external_drive"
const CLOUD_SYNC_DISABLED: String = "disabled"
const CLOUD_SYNC_ENABLED: String = "enabled"

@onready var panel_window: Panel = $Panel
@onready var top_header_bar: PanelContainer = $Panel/Content/TopHeaderBar
@onready var auto_sync_status_label: Label = find_child("AutoSyncStatusLabel", true, false) as Label
@onready var auto_sync_toggle_button: Button = find_child("AutoSyncToggleButton", true, false) as Button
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

const VERSION_DATA: Array[Dictionary] = [
	{
		"id": "infected_1910",
		"display": "v4 | 19:10 น. | 48.0 KB | Auto-Sync (May's PC)",
		"detail": "[b]v4 (19:10 น.) — Report_Final.docx (48.0 KB)[/b]\nอัปโหลดอัตโนมัติโดยบริการ Cloud Auto-Sync จากเครื่อง PC ของเมย์"
	},
	{
		"id": "infected_1905",
		"display": "v3 | 19:05 น. | 47.1 KB | mesasohot.sukj@universcity.example",
		"detail": "[b]v3 (19:05 น.) — Report_Final.docx (47.1 KB)[/b]\nอัปโหลดโดยบัญชี mesasohot.sukj@universcity.example"
	},
	{
		"id": "before_1902",
		"display": "v2 | 18:55 น. | 42.5 KB | mesa.sukj@university.example",
		"detail": "[b]v2 (18:55 น.) — Report_Final.docx (42.5 KB)[/b]\nอัปโหลดโดยบัญชี mesa.sukj@university.example"
	},
	{
		"id": "draft_outline",
		"display": "v1 | เมื่อวาน 20:30 | 12.0 KB | mesa.sukj@university.example",
		"detail": "[b]v1 (เมื่อวาน 20:30 น.) — Report_Draft_Outline.docx (12.0 KB)[/b]\nไฟล์โครงร่างเริ่มต้น อัปโหลดโดย mesa.sukj@university.example"
	}
]

func _ready() -> void:
	hint_tier_1 = "ก่อนกู้คืน ต้องกดระงับ Auto-Sync เพื่อไม่ให้ระบบคลาวด์ซิงค์ไฟล์เสียหายมาทับไฟล์ดี"
	hint_tier_2 = "เลือกจุดเวลาสะอาด v2 (18:55 น.) ก่อนเปิดไฟล์ปลอม (19:02) และกู้คืนลง External Drive แยกต่างหากตามกฎ 3-2-1"
	hint_tier_3 = "กดปุ่ม 'ระงับ Auto-Sync' -> เลือกเวอร์ชัน v2 (18:55) -> เลือกปลายทาง Separate external recovery drive -> ติ๊กถูกกฎ 3-2-1 แล้วเริ่มกู้คืน"
	idle_highlight_seconds = 0.0
	super._ready()

	_setup_version_list()
	_setup_destination_selector()

	if auto_sync_toggle_button:
		auto_sync_toggle_button.pressed.connect(_toggle_auto_sync)
	if submit_button:
		submit_button.pressed.connect(_on_submit_pressed)
	if confirm_321_checkbox:
		confirm_321_checkbox.toggled.connect(func(_b: bool) -> void:
			mark_decision_started()
			_update_321_badges()
		)

	_sync_auto_sync_from_session_state()
	_update_auto_sync_ui()
	_update_321_badges()


func start_puzzle() -> void:
	super.start_puzzle()
	_sync_auto_sync_from_session_state()
	_update_auto_sync_ui()


func _sync_auto_sync_from_session_state() -> void:
	var inv := get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state:
		var st: Object = inv.playground_state
		var paused_self: bool = st.has_method("has_self_initiated_action") and st.call("has_self_initiated_action", "autosync_paused") == true
		var paused_guided: bool = "guided_containment_actions" in st and st.guided_containment_actions.get("autosync_paused", false) == true
		_is_auto_sync_active = not (paused_self or paused_guided)

	# Defer fit-content sizing until after container width settles (prevents wrapped labels inflating height)
	call_deferred("_fit_window_to_content")

	# Hook draggable header
	var global_settings = get_node_or_null("/root/GlobalSettings")
	if global_settings and global_settings.has_method("make_window_draggable") and panel_window and top_header_bar:
		global_settings.make_window_draggable(panel_window, top_header_bar)

func _fit_window_to_content() -> void:
	if not panel_window:
		return
	var content_box := panel_window.get_node_or_null("Content") as Control
	var vp_size := get_viewport_rect().size
	if vp_size.x <= 0.0:
		vp_size = Vector2(960.0, 540.0)
	var target_w: float = 780.0
	var target_h: float = 420.0
	panel_window.size = Vector2(target_w, target_h)
	if content_box:
		var cmin := content_box.get_combined_minimum_size() + Vector2(24.0, 20.0)
		target_w = clampf(maxf(target_w, cmin.x), 760.0, vp_size.x - 40.0)
		target_h = clampf(maxf(target_h, cmin.y), 400.0, vp_size.y - 88.0)
	panel_window.custom_minimum_size = Vector2(target_w, target_h)
	panel_window.size = Vector2(target_w, target_h)
	var safe_top: float = 40.0
	var safe_bottom: float = vp_size.y - 44.0
	var pos_x: float = (vp_size.x - target_w) * 0.5
	var pos_y: float = safe_top + maxf(0.0, (safe_bottom - safe_top - target_h) * 0.5)
	panel_window.position = Vector2(pos_x, pos_y)

func _setup_version_list() -> void:
	if not version_list:
		return
	version_list.clear()
	for v in VERSION_DATA:
		var idx: int = version_list.add_item(str(v["display"]))
		version_list.set_item_metadata(idx, str(v["id"]))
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

func _update_321_badges() -> void:
	var has_3_copies: bool = confirm_321_checkbox != null and confirm_321_checkbox.button_pressed
	var has_2_media: bool = _get_selected_destination() == SEPARATE_DESTINATION
	var has_offsite: bool = has_3_copies
	var col_ready := Color(0.4, 0.95, 0.6, 1.0)
	var col_idle := Color(0.62, 0.72, 0.84, 1.0)
	if copies_badge:
		copies_badge.add_theme_color_override("font_color", col_ready if has_3_copies else col_idle)
	if media_badge:
		media_badge.add_theme_color_override("font_color", col_ready if has_2_media else col_idle)
	if offsite_badge:
		offsite_badge.add_theme_color_override("font_color", col_ready if has_offsite else col_idle)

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
			auto_sync_status_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35, 1.0))
		else:
			auto_sync_status_label.text = "Auto-Sync: PAUSED (ปิดอยู่แล้วตั้งแต่ตอนกักกัน PC)"
			auto_sync_status_label.add_theme_color_override("font_color", Color(0.4, 0.95, 0.55, 1.0))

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
	feedback_label.text = "[สำเร็จ] กู้คืนไฟล์ v2 (18:55 น.) ลงไดรฟ์แยกและระงับ Cloud Sync ตามกฎ 3-2-1 ปลอดภัย 100%!"
	if restore_progress_bar:
		restore_progress_bar.value = 100
	_set_controls_disabled(true)

func on_solve_failed() -> void:
	var ver: String = _get_selected_version()
	var dest: String = _get_selected_destination()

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
		if _sim_panel.has_method("configure"):
			_sim_panel.call(
				"configure",
				"Live Simulation Console: จำลองการกู้คืนข้อมูลสำรอง 3-2-1 Backup Engine",
				"ย้อนกลับไปตั้งค่าใหม่ (Try Again)"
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

	_sim_output.append_text("[color=#00e676]▶ เริ่มต้นจำลองการกู้คืนข้อมูล 3-2-1 Backup Engine...[/color]\n")
	await get_tree().create_timer(0.25).timeout

	# 1. Check Auto-Sync Status
	_sim_output.append_text("[color=#80d8ff][ขั้นตอนที่ 1/4][/color] ตรวจสอบสถานะ Cloud Auto-Sync...\n")
	await get_tree().create_timer(0.25).timeout

	if _is_auto_sync_active:
		_sim_output.append_text("[color=#ff3333][SYNC COLLISION]: Auto-Sync ยังทำงานอยู่! ไดรฟ์คลาวด์ซิงค์ไฟล์เสียหายลงมาทับไฟล์สะอาดที่เพิ่งกู้คืนทันที!\nกรุณาระงับ Auto-Sync ก่อนเริ่มกู้คืน![/color]\n")
		_sim_btn_retry.show()
		_is_simulating = false
		_submit_final_payload()
		return

	_sim_output.append_text("[color=#a8ffb2]  [OK] ผ่าน: ระงับ Cloud Auto-Sync แล้ว ปลอดภัยจากการซิงค์ไฟล์เสียทับซ้อน[/color]\n")
	if restore_progress_bar:
		restore_progress_bar.value = 35
	await get_tree().create_timer(0.2).timeout

	# 2. Check Version Snapshot
	_sim_output.append_text("[color=#80d8ff][ขั้นตอนที่ 2/4][/color] ตรวจสอบ Recovery Point เวอร์ชันที่เลือก: %s...\n" % ver)
	await get_tree().create_timer(0.25).timeout

	if ver != CLEAN_VERSION:
		if ver == "infected_1910":
			_sim_output.append_text("[color=#ff3333][VERSION ERROR]: เลือก v4 (19:10 น.) ไฟล์ถูกเขียนทับจนเสียหายหมดแล้ว ไม่สามารถนำมาใช้งานได้![/color]\n")
		elif ver == "infected_1905":
			_sim_output.append_text("[color=#ff3333][VERSION ERROR]: เลือก v3 (19:05 น.) เป็นไฟล์ที่มีสคริปต์อันตรายฝังอยู่ จะทำงานซ้ำทันที![/color]\n")
		else:
			_sim_output.append_text("[color=#ff3333][VERSION ERROR]: เลือก v1 เป็นโครงร่างเปล่า เนื้อหารายงานยังไม่สมบูรณ์![/color]\n")
		_sim_btn_retry.show()
		_is_simulating = false
		_submit_final_payload()
		return

	_sim_output.append_text("[color=#a8ffb2]  [OK] ผ่าน: สแนปช็อต v2 (18:55 น.) เป็นจุดเวลาก่อนเกิดเหตุ ไฟล์สมบูรณ์ ปลอดภัย 100%[/color]\n")
	if restore_progress_bar:
		restore_progress_bar.value = 65
	await get_tree().create_timer(0.2).timeout

	# 3. Check Destination
	_sim_output.append_text("[color=#80d8ff][ขั้นตอนที่ 3/4][/color] ตรวจสอบปลายทางบันทึกไฟล์: %s...\n" % dest)
	await get_tree().create_timer(0.25).timeout

	if dest != SEPARATE_DESTINATION:
		_sim_output.append_text("[color=#ff9900][STORAGE RISK]: กู้คืนลงไดรฟ์เดิมที่เสี่ยงปนเปื้อน!\nตามกฎ 3-2-1 ต้องกู้คืนลงไดรฟ์สำรองแยกต่างหาก (Separate external drive)![/color]\n")
		_sim_btn_retry.show()
		_is_simulating = false
		_submit_final_payload()
		return

	_sim_output.append_text("[color=#a8ffb2]  [OK] ผ่าน: แยกไดรฟ์กู้คืนภายนอก (D:\\External + C:\\Clean) ป้องกันการปนเปื้อน[/color]\n")
	if restore_progress_bar:
		restore_progress_bar.value = 85
	await get_tree().create_timer(0.2).timeout

	# 4. Check 3-2-1 Rule
	_sim_output.append_text("[color=#80d8ff][ขั้นตอนที่ 4/4][/color] ตรวจสอบความสอดคล้องตามกฎ 3-2-1 Backup Rule...\n")
	await get_tree().create_timer(0.2).timeout

	_sim_output.append_text("[color=#a8ffb2]  [OK] 3 Copies: Cloud Snapshot + External Drive + Clean Local Work\n  [OK] 2 Media: Cloud Storage + USB External Flash Drive\n  [OK] 1 Off-site: GG Disk Cloud Server (Off-premise)[/color]\n")
	if restore_progress_bar:
		restore_progress_bar.value = 100

	# Complete
	_sim_output.append_text("\n[color=#00e676][RESTORE COMPLETE 100%]: กู้คืนไฟล์ Report_Final.docx จากจุดเวลา 18:55 ลงไดรฟ์แยกโดยระงับ Cloud Sync สำเร็จสมบูรณ์แบบ!\nข้อมูลปลอดภัย 100%![/color]\n")
	_sim_btn_continue.show()
	_is_simulating = false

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
	if confirm_321_checkbox:
		confirm_321_checkbox.disabled = disabled
	if submit_button:
		submit_button.disabled = disabled
