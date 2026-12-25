extends BasePuzzleUI

## Visual Circuit Breaker Post-Test (Act 4C — T14 / P09).
## Replaces the long written Post-test with a 5-node causal incident circuit board.
## Intentionally omits global class_name to avoid parallel class-cache conflicts.

signal circuit_completed(posttest_score: int, metrics: Dictionary)

const NODE_SPECS: Array[Dictionary] = [
	{
		"id": "entry_vector",
		"step_num": "01",
		"title": "1. ช่องทางเข้า & พาหะ",
		"subtitle": "@universcity.example + Macro AutoOpen()",
		"action_text": "บล็อกโดเมนปลอม & ปิดกั้น Macro"
	},
	{
		"id": "safe_mode",
		"step_num": "02",
		"title": "2. โหมดการทำงานระบบ",
		"subtitle": "Normal Mode: โปรเซสมัลแวร์รันล็อกไฟล์",
		"action_text": "รีบูตเข้า Safe Mode"
	},
	{
		"id": "scheduled_task",
		"step_num": "03",
		"title": "3. ตัวปลุกฝังตัว (Persistence)",
		"subtitle": "Task Scheduler: Office_Update_Helper",
		"action_text": "ปิดและลบ Scheduled Task"
	},
	{
		"id": "payload_sync",
		"step_num": "04",
		"title": "4. เพย์โหลด & คลาวด์ซิงก์",
		"subtitle": "Helper.dat [FILE_WIPE] + Auto-Sync",
		"action_text": "กักกันไฟล์ร้าย & คงปิด Auto-Sync"
	},
	{
		"id": "clean_restore",
		"step_num": "05",
		"title": "5. กู้คืนข้อมูลตามกฎ 3-2-1",
		"subtitle": "เกิดเหตุ 19:02 | Snapshot v2: 18:55",
		"action_text": "กู้คืนเวอร์ชันสะอาด (18:55)"
	}
]

const MSG_PROMPT_DEFAULT: String = "วิเคราะห์เส้นทางมัลแวร์ แล้วกดตัดวงจรทีละจุดตามลำดับเหตุและผล"
const MSG_ERR_NORMAL_MODE: String = "ตัดไม่ได้! ใน Normal Mode โปรเซสมัลแวร์ยังทำงานล็อกระบบอยู่ ต้องรีบูตเข้า Safe Mode ก่อน"
const MSG_ERR_TASK_REMAINING: String = "ระวัง! ตัวตั้งเวลาใน Task Scheduler ยังค้างอยู่ ต้องปิด/ลบ Scheduled Task ก่อนกักกันไฟล์เพย์โหลด"
const MSG_ERR_RESTORE_BEFORE_CONTAINMENT: String = "อันตราย! วงจรมัลแวร์ยังไม่ถูกตัดขาด ขืนกู้ไฟล์ตอนนี้ โหมด FILE_WIPE จะทำลายไฟล์ซ้ำทันที"
const MSG_ERR_RESTORE_ENTRY_OPEN: String = "อันตราย! วงจรมัลแวร์ยังไม่ถูกตัดขาด ช่องทางเข้าโดเมนปลอมและ Macro ยังเปิดเสี่ยงติดเชื้อซ้ำทันที"

const WIRE_COLOR_INFECTED: Color = Color(0.95, 0.25, 0.24, 0.92)
const WIRE_COLOR_UPSTREAM_CUT: Color = Color(0.24, 0.72, 0.78, 0.90)
const WIRE_COLOR_SAFE: Color = Color(0.18, 0.84, 0.56, 0.96)
const WIRE_COLOR_FLASH_ERROR: Color = Color(1.0, 0.42, 0.22, 1.0)

@export var auto_route_wires_to_cards: bool = false

var wrong_attempts: int = 0
var misconception_log: Array[String] = []
var isolated_order: Array[String] = []
var posttest_score: int = 0
var is_all_isolated: bool = false

var _nodes_by_id: Dictionary = {}
var _isolated_map: Dictionary = {}
var _telemetry_dispatched: bool = false
var _last_completion_metrics: Dictionary = {}
var _started_at_msec: int = 0
var _first_click_msec: int = 0

var _banner_style_neutral: StyleBoxFlat = null
var _banner_style_ok: StyleBoxFlat = null
var _banner_style_error: StyleBoxFlat = null
var _banner_style_complete: StyleBoxFlat = null
var _wire_tweens: Dictionary = {}

@onready var backdrop_dim: ColorRect = %BackdropDim
@onready var main_window_panel: PanelContainer = %MainWindowPanel
@onready var header_title_label: Label = %HeaderTitleLabel
@onready var header_subtitle_label: Label = %HeaderSubtitleLabel
@onready var progress_counter_label: Label = %ProgressCounterLabel
@onready var circuit_canvas: Control = %CircuitCanvas
@onready var links_container: Control = %LinksContainer

@onready var wire_1_to_2: Line2D = %Wire1To2
@onready var wire_2_to_3: Line2D = %Wire2To3
@onready var wire_3_to_4: Line2D = %Wire3To4
@onready var wire_4_to_5: Line2D = %Wire4To5

@onready var node_1_entry_vector: Control = %Node1EntryVector
@onready var node_2_safe_mode: Control = %Node2SafeMode
@onready var node_3_scheduled_task: Control = %Node3ScheduledTask
@onready var node_4_payload_and_sync: Control = %Node4PayloadAndSync
@onready var node_5_clean_restore: Control = %Node5CleanRestore

@onready var feedback_banner: PanelContainer = %FeedbackBanner
@onready var feedback_label: Label = %FeedbackLabel
@onready var btn_finish_continue: Button = %BtnFinishContinue


func _ready() -> void:
	if scene_id.is_empty():
		scene_id = "Scene_06"
	if String(task_id).is_empty():
		task_id = &"T14"
	if String(puzzle_id).is_empty():
		puzzle_id = &"P09"
	# Core v2.0 rule: no auto-blinking / idle auto-hints on post-test
	idle_highlight_seconds = 0.0

	_init_banner_styles()
	_bind_circuit_nodes()
	if btn_finish_continue and not btn_finish_continue.pressed.is_connected(_on_finish_continue_pressed):
		btn_finish_continue.pressed.connect(_on_finish_continue_pressed)

	super._ready()
	_reset_internal_state(visible)


func _setup_draggable_window() -> void:
	# Keep centered modal layout stable; do not attach OS window drag handles to the modal overlay.
	pass


func start_puzzle() -> void:
	super.start_puzzle()
	if _started_at_msec <= 0:
		_started_at_msec = Time.get_ticks_msec()


func start_circuit_puzzle() -> void:
	show()
	reset_puzzle()


func reset_puzzle() -> void:
	if _task_started and not String(task_id).is_empty():
		TelemetryManager.stop_task_timer(String(task_id))
		_task_started = false
	is_resolved = false
	attempt_count = 0
	hint_used = false
	current_hint_tier = 0
	decision_history.clear()
	_reset_internal_state(true)


func is_node_isolated(p_node_id: String) -> bool:
	return bool(_isolated_map.get(p_node_id, false))


func trigger_node_action(p_node_id: String) -> bool:
	return _handle_node_action(p_node_id)


func complete_and_proceed() -> bool:
	if not is_all_isolated:
		return false
	if not _telemetry_dispatched:
		_finalize_scoring_and_telemetry()
	if is_resolved:
		return true
	is_resolved = true
	on_solve_success()
	circuit_completed.emit(posttest_score, _last_completion_metrics.duplicate(true))
	puzzle_resolved.emit()
	return true


func validate_answer(_answer: Variant) -> bool:
	return is_all_isolated


func get_submission_metrics() -> Dictionary:
	return _last_completion_metrics.duplicate(true)


func _build_telemetry_param(
	p_is_correct: bool,
	duration_seconds: float,
	metrics: Dictionary
) -> BaseTelemetryParam:
	var param: AssessmentTelemetryParam = AssessmentTelemetryParam.new()
	param.scene_id = scene_id
	param.task_id = String(task_id)
	param.event_type = "puzzle_submitted"
	param.duration_seconds = duration_seconds
	param.is_correct = p_is_correct
	param.attempt_count = maxi(1, attempt_count)
	param.hint_used = hint_used
	param.metrics = metrics.duplicate(true)
	param.assessment_type = "posttest"
	param.sync_metrics()
	return param


func on_solve_success() -> void:
	if btn_finish_continue:
		btn_finish_continue.disabled = true
		btn_finish_continue.text = "✓ บันทึกผลเรียบร้อย"


func _unhandled_input(event: InputEvent) -> void:
	super._unhandled_input(event)
	if not visible or not is_all_isolated or is_resolved:
		return
	if event.is_action_pressed("interact") or (
		event is InputEventKey
		and event.pressed
		and not event.echo
		and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]
	):
		complete_and_proceed()
		get_viewport().set_input_as_handled()


func _bind_circuit_nodes() -> void:
	_nodes_by_id = {
		"entry_vector": node_1_entry_vector,
		"safe_mode": node_2_safe_mode,
		"scheduled_task": node_3_scheduled_task,
		"payload_sync": node_4_payload_and_sync,
		"clean_restore": node_5_clean_restore
	}

	for spec: Dictionary in NODE_SPECS:
		var nid: String = str(spec["id"])
		var card: Control = _nodes_by_id.get(nid, null) as Control
		if not card:
			continue
		if card.has_method("configure"):
			card.call(
				"configure",
				nid,
				str(spec["step_num"]),
				str(spec["title"]),
				str(spec["subtitle"]),
				str(spec["action_text"])
			)
		if card.has_signal("action_pressed") and not card.is_connected("action_pressed", _on_card_action_pressed):
			card.connect("action_pressed", _on_card_action_pressed)

	if auto_route_wires_to_cards:
		_auto_route_wires()


func _reset_internal_state(restart_timer: bool) -> void:
	wrong_attempts = 0
	misconception_log.clear()
	isolated_order.clear()
	posttest_score = 0
	is_all_isolated = false
	_telemetry_dispatched = false
	_last_completion_metrics.clear()
	_started_at_msec = Time.get_ticks_msec()
	_first_click_msec = 0

	_isolated_map.clear()
	for spec: Dictionary in NODE_SPECS:
		var nid: String = str(spec["id"])
		_isolated_map[nid] = false
		var card: Control = _nodes_by_id.get(nid, null) as Control
		if card and card.has_method("set_isolated"):
			card.call("set_isolated", false)

	if btn_finish_continue:
		btn_finish_continue.hide()
		btn_finish_continue.disabled = false
		btn_finish_continue.text = "✓ ระบบปลอดภัย — ดำเนินการต่อ ›"

	_update_progress_counter()
	_refresh_all_wires(false)
	_set_feedback(MSG_PROMPT_DEFAULT, "neutral")

	if restart_timer:
		start_puzzle()


func _on_card_action_pressed(p_node_id: String) -> void:
	_handle_node_action(p_node_id)


func _handle_node_action(p_node_id: String) -> bool:
	if is_resolved or is_all_isolated:
		return false
	if not _nodes_by_id.has(p_node_id):
		return false
	if is_node_isolated(p_node_id):
		return false

	if _started_at_msec <= 0:
		_started_at_msec = Time.get_ticks_msec()
	if _first_click_msec <= 0:
		_first_click_msec = Time.get_ticks_msec()
	mark_decision_started()

	# Evaluate causal prerequisites
	match p_node_id:
		"entry_vector":
			_isolate_node("entry_vector", "ตัดช่องทางเข้าสำเร็จ: บล็อกโดเมนปลอม @universcity.example และปิดกั้น Macro แล้ว")
			return true

		"safe_mode":
			_isolate_node("safe_mode", "รีบูตเข้า Safe Mode สำเร็จ: ระงับโปรเซสมัลแวร์เบื้องหลัง พร้อมถอนจุดฝังตัวแล้ว")
			return true

		"scheduled_task":
			if not is_node_isolated("safe_mode"):
				_reject_action(
					p_node_id,
					"cleanup_in_normal_mode",
					MSG_ERR_NORMAL_MODE,
					[wire_2_to_3]
				)
				return false
			_isolate_node("scheduled_task", "ปิดและลบ Scheduled Task สำเร็จ: ถอนตัวปลุก Office_Update_Helper ออกจากระบบแล้ว")
			return true

		"payload_sync":
			if not is_node_isolated("safe_mode"):
				_reject_action(
					p_node_id,
					"cleanup_in_normal_mode",
					MSG_ERR_NORMAL_MODE,
					[wire_2_to_3, wire_3_to_4]
				)
				return false
			if not is_node_isolated("scheduled_task"):
				_reject_action(
					p_node_id,
					"quarantine_before_task_removal",
					MSG_ERR_TASK_REMAINING,
					[wire_3_to_4]
				)
				return false
			_isolate_node("payload_sync", "กักกันเพย์โหลดสำเร็จ: ล็อกไฟล์ Helper.dat [FILE_WIPE] และคงปิด Auto-Sync แล้ว")
			return true

		"clean_restore":
			if not (
				is_node_isolated("entry_vector")
				and is_node_isolated("safe_mode")
				and is_node_isolated("scheduled_task")
				and is_node_isolated("payload_sync")
			):
				var err_wires: Array[Line2D] = [wire_4_to_5]
				var err_msg: String = MSG_ERR_RESTORE_BEFORE_CONTAINMENT
				if (
					is_node_isolated("safe_mode")
					and is_node_isolated("scheduled_task")
					and is_node_isolated("payload_sync")
					and not is_node_isolated("entry_vector")
				):
					err_wires.append(wire_1_to_2)
					err_msg = MSG_ERR_RESTORE_ENTRY_OPEN
				_reject_action(
					p_node_id,
					"restore_before_containment",
					err_msg,
					err_wires
				)
				return false
			_isolate_node("clean_restore", "ตัดวงจรมัลแวร์ครบทั้ง 5 จุดแล้ว! กู้คืนไฟล์สะอาด (18:55) ตามกฎ 3-2-1 สำเร็จปลอดภัย")
			return true

	return false


func _isolate_node(p_node_id: String, success_msg: String) -> void:
	_isolated_map[p_node_id] = true
	isolated_order.append(p_node_id)
	attempt_count += 1

	var now_sec: float = maxf(0.0, float(Time.get_ticks_msec() - _started_at_msec) / 1000.0)
	decision_history.append({
		"attempt": attempt_count,
		"node_id": p_node_id,
		"is_correct": true,
		"elapsed_sec": now_sec
	})

	var card: Control = _nodes_by_id.get(p_node_id, null) as Control
	if card and card.has_method("set_isolated"):
		card.call("set_isolated", true)

	if has_node("/root/GlobalSettings"):
		GlobalSettings.play_sfx("notify_info", 0.04, -3.0)

	_update_progress_counter()
	_refresh_all_wires(true)

	if isolated_order.size() >= NODE_SPECS.size():
		is_all_isolated = true
		_set_feedback(success_msg, "complete")
		_finalize_scoring_and_telemetry()
		if btn_finish_continue:
			btn_finish_continue.show()
			btn_finish_continue.disabled = false
			if is_inside_tree():
				btn_finish_continue.grab_focus()
	else:
		_set_feedback(success_msg, "ok")


func _reject_action(
	p_node_id: String,
	misconception_code: String,
	reason_text: String,
	wires_to_flash: Array
) -> void:
	wrong_attempts += 1
	attempt_count += 1
	misconception_log.append(misconception_code)

	var now_sec: float = maxf(0.0, float(Time.get_ticks_msec() - _started_at_msec) / 1000.0)
	decision_history.append({
		"attempt": attempt_count,
		"node_id": p_node_id,
		"is_correct": false,
		"misconception": misconception_code,
		"elapsed_sec": now_sec
	})

	var card: Control = _nodes_by_id.get(p_node_id, null) as Control
	if card and card.has_method("flash_error"):
		card.call("flash_error")

	for w_variant in wires_to_flash:
		var wire := w_variant as Line2D
		if wire:
			_flash_wire_error(wire)

	if has_node("/root/GlobalSettings"):
		GlobalSettings.play_sfx("notify_alert", 0.03, -2.0)

	_set_feedback(reason_text, "error")


func _finalize_scoring_and_telemetry() -> void:
	if _telemetry_dispatched:
		return
	_telemetry_dispatched = true

	posttest_score = maxi(4, 10 - wrong_attempts * 2)
	TelemetryManager.posttest_score = posttest_score

	var duration_seconds: float = 0.0
	if _task_started and not String(task_id).is_empty():
		duration_seconds = TelemetryManager.stop_task_timer(String(task_id))
		_task_started = false
	if duration_seconds <= 0.0 and _started_at_msec > 0:
		duration_seconds = maxf(0.05, float(Time.get_ticks_msec() - _started_at_msec) / 1000.0)

	var analysis_sec: float = 0.0
	if _first_click_msec > _started_at_msec and _started_at_msec > 0:
		analysis_sec = maxf(0.0, float(_first_click_msec - _started_at_msec) / 1000.0)
	var decision_sec: float = maxf(0.0, duration_seconds - analysis_sec)
	var conclusions_pct: int = int(round(float(posttest_score) / 10.0 * 100.0))
	var total_attempts_made: int = maxi(NODE_SPECS.size() + wrong_attempts, attempt_count)

	var report_answers_dict: Dictionary = {}
	for idx: int in range(isolated_order.size()):
		report_answers_dict["step_%d" % (idx + 1)] = isolated_order[idx]

	_last_completion_metrics = {
		"puzzle_id": String(puzzle_id),
		"assessment_type": "posttest",
		"conclusions_score": conclusions_pct,
		"posttest_score": posttest_score,
		"max_score": 10,
		"correct_count": isolated_order.size(),
		"total_nodes": NODE_SPECS.size(),
		"report_answers": report_answers_dict,
		"isolated_sequence": isolated_order.duplicate(),
		"attempts": total_attempts_made,
		"wrong_order_attempts": wrong_attempts,
		"misconception_log": misconception_log.duplicate(),
		"completion_time_sec": duration_seconds,
		"analysis_time_seconds": analysis_sec,
		"decision_time_seconds": decision_sec,
		"analysis_duration_seconds": analysis_sec,
		"decision_duration_seconds": decision_sec,
		"decision_history": decision_history.duplicate(true),
		"scenario_id": TelemetryManager.get_scenario_for_task(String(task_id)),
		"hint_tier_reached": current_hint_tier
	}

	var param: BaseTelemetryParam = _build_telemetry_param(true, duration_seconds, _last_completion_metrics)
	TelemetryManager.track_param(param)
	puzzle_submitted.emit(true, total_attempts_made)


func _on_finish_continue_pressed() -> void:
	complete_and_proceed()


func _update_progress_counter() -> void:
	if progress_counter_label:
		progress_counter_label.text = "ตัดวงจรแล้ว %d / %d" % [isolated_order.size(), NODE_SPECS.size()]
		if isolated_order.size() >= NODE_SPECS.size():
			progress_counter_label.add_theme_color_override("font_color", Color(0.36, 0.98, 0.68, 1.0))
		else:
			progress_counter_label.add_theme_color_override("font_color", Color(0.78, 0.90, 1.0, 1.0))


func _refresh_all_wires(animate: bool) -> void:
	var n1: bool = is_node_isolated("entry_vector")
	var n2: bool = is_node_isolated("safe_mode")
	var n3: bool = is_node_isolated("scheduled_task")
	var n4: bool = is_node_isolated("payload_sync")
	var n5: bool = is_node_isolated("clean_restore")

	var c12: Color = WIRE_COLOR_SAFE if (n1 and n2) else (WIRE_COLOR_UPSTREAM_CUT if n1 else WIRE_COLOR_INFECTED)
	var c23: Color = WIRE_COLOR_SAFE if (n2 and n3) else (WIRE_COLOR_UPSTREAM_CUT if n2 else WIRE_COLOR_INFECTED)
	var c34: Color = WIRE_COLOR_SAFE if (n3 and n4) else (WIRE_COLOR_UPSTREAM_CUT if n3 else WIRE_COLOR_INFECTED)
	var c45: Color = WIRE_COLOR_SAFE if n5 else (
		WIRE_COLOR_UPSTREAM_CUT if (n1 and n2 and n3 and n4) else WIRE_COLOR_INFECTED
	)

	_set_wire_color(wire_1_to_2, c12, animate)
	_set_wire_color(wire_2_to_3, c23, animate)
	_set_wire_color(wire_3_to_4, c34, animate)
	_set_wire_color(wire_4_to_5, c45, animate)


func _set_wire_color(wire: Line2D, target_color: Color, animate: bool) -> void:
	if not wire:
		return
	var key: int = wire.get_instance_id()
	if _wire_tweens.has(key):
		var prev_tw: Tween = _wire_tweens[key] as Tween
		if prev_tw and prev_tw.is_valid():
			prev_tw.kill()
		_wire_tweens.erase(key)

	if animate and is_inside_tree():
		var tw := create_tween()
		tw.tween_property(wire, "default_color", target_color, 0.22).set_trans(Tween.TRANS_SINE)
		_wire_tweens[key] = tw
	else:
		wire.default_color = target_color


func _flash_wire_error(wire: Line2D) -> void:
	if not wire:
		return
	var key: int = wire.get_instance_id()
	if _wire_tweens.has(key):
		var prev_tw: Tween = _wire_tweens[key] as Tween
		if prev_tw and prev_tw.is_valid():
			prev_tw.kill()
		_wire_tweens.erase(key)

	var base_w: float = 4.0
	wire.default_color = WIRE_COLOR_FLASH_ERROR
	wire.width = base_w + 2.5
	if is_inside_tree():
		var tw := create_tween()
		tw.tween_property(wire, "width", base_w, 0.24)
		tw.parallel().tween_property(wire, "default_color", WIRE_COLOR_INFECTED, 0.26)
		tw.tween_callback(func() -> void: _refresh_all_wires(false))
		_wire_tweens[key] = tw
	else:
		wire.width = base_w
		_refresh_all_wires(false)


func _auto_route_wires() -> void:
	if node_1_entry_vector and node_2_safe_mode and wire_1_to_2:
		wire_1_to_2.points = PackedVector2Array([
			Vector2(node_1_entry_vector.position.x + node_1_entry_vector.size.x, node_1_entry_vector.position.y + node_1_entry_vector.size.y * 0.5),
			Vector2(node_2_safe_mode.position.x, node_2_safe_mode.position.y + node_2_safe_mode.size.y * 0.5)
		])
	if node_2_safe_mode and node_3_scheduled_task and wire_2_to_3:
		wire_2_to_3.points = PackedVector2Array([
			Vector2(node_2_safe_mode.position.x + node_2_safe_mode.size.x, node_2_safe_mode.position.y + node_2_safe_mode.size.y * 0.5),
			Vector2(node_3_scheduled_task.position.x, node_3_scheduled_task.position.y + node_3_scheduled_task.size.y * 0.5)
		])
	if node_3_scheduled_task and node_4_payload_and_sync and wire_3_to_4:
		var p_start := Vector2(node_3_scheduled_task.position.x + node_3_scheduled_task.size.x * 0.5, node_3_scheduled_task.position.y + node_3_scheduled_task.size.y)
		var p_end := Vector2(node_4_payload_and_sync.position.x + node_4_payload_and_sync.size.x * 0.5, node_4_payload_and_sync.position.y)
		var mid_y: float = (p_start.y + p_end.y) * 0.5
		wire_3_to_4.points = PackedVector2Array([
			p_start,
			Vector2(p_start.x, mid_y),
			Vector2(p_end.x, mid_y),
			p_end
		])
	if node_4_payload_and_sync and node_5_clean_restore and wire_4_to_5:
		wire_4_to_5.points = PackedVector2Array([
			Vector2(node_4_payload_and_sync.position.x + node_4_payload_and_sync.size.x, node_4_payload_and_sync.position.y + node_4_payload_and_sync.size.y * 0.5),
			Vector2(node_5_clean_restore.position.x, node_5_clean_restore.position.y + node_5_clean_restore.size.y * 0.5)
		])


func _set_feedback(msg: String, mode: String) -> void:
	_init_banner_styles()
	if feedback_label:
		feedback_label.text = msg
		match mode:
			"error":
				feedback_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.78, 1.0))
			"ok":
				feedback_label.add_theme_color_override("font_color", Color(0.76, 0.98, 0.88, 1.0))
			"complete":
				feedback_label.add_theme_color_override("font_color", Color(0.58, 1.0, 0.78, 1.0))
			_:
				feedback_label.add_theme_color_override("font_color", Color(0.84, 0.90, 0.98, 1.0))

	if feedback_banner:
		match mode:
			"error":
				feedback_banner.add_theme_stylebox_override("panel", _banner_style_error)
			"ok":
				feedback_banner.add_theme_stylebox_override("panel", _banner_style_ok)
			"complete":
				feedback_banner.add_theme_stylebox_override("panel", _banner_style_complete)
			_:
				feedback_banner.add_theme_stylebox_override("panel", _banner_style_neutral)


func _init_banner_styles() -> void:
	if _banner_style_neutral != null:
		return
	_banner_style_neutral = _make_banner_style(Color(0.07, 0.11, 0.18, 0.96), Color(0.28, 0.48, 0.72, 0.80))
	_banner_style_ok = _make_banner_style(Color(0.06, 0.16, 0.15, 0.96), Color(0.20, 0.76, 0.54, 0.88))
	_banner_style_error = _make_banner_style(Color(0.24, 0.07, 0.09, 0.98), Color(0.96, 0.34, 0.34, 0.96))
	_banner_style_complete = _make_banner_style(Color(0.06, 0.22, 0.16, 0.98), Color(0.26, 0.92, 0.62, 1.0))


static func _make_banner_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = 2
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_right = 6
	sb.corner_radius_bottom_left = 6
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	return sb
