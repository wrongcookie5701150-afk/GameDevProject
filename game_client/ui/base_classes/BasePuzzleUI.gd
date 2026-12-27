class_name BasePuzzleUI
extends Control

signal puzzle_submitted(is_correct: bool, attempt_count: int)
signal puzzle_resolved
signal idle_highlight_triggered(puzzle: BasePuzzleUI)

@export var scene_id: String = ""
@export var task_id: StringName
@export var puzzle_id: StringName
@export var hint_delay_seconds: float = 30.0
@export var idle_highlight_seconds: float = 30.0

@export_group("Adaptive Scaffolding")
@export_multiline var hint_tier_1: String = ""
@export_multiline var hint_tier_2: String = ""
@export_multiline var hint_tier_3: String = ""

var attempt_count: int = 0
var is_resolved: bool = false
var hint_used: bool = false
var current_hint_tier: int = 0
var decision_history: Array[Dictionary] = []

var _task_started: bool = false
var _analysis_start_msec: int = 0
var _decision_start_msec: int = 0
var _first_decision_recorded: bool = false
var _hint_button_node: Button = null
var _hint_banner_panel: PanelContainer = null
var _hint_banner_label: Label = null
var _idle_elapsed_seconds: float = 0.0
var _idle_highlight_active: bool = false
var _idle_highlight_tween: Tween = null
var _idle_highlight_target: Control = null

func _ready() -> void:
	if visible:
		start_puzzle()
	if get_tree().current_scene == self:
		_setup_standalone_back_button()
	_setup_scaffolding_ui()
	_setup_draggable_window()

func _setup_draggable_window() -> void:
	var global_settings = get_node_or_null("/root/GlobalSettings")
	if not global_settings or not global_settings.has_method("make_window_draggable"):
		return

	var window_node: Control = null
	var candidate_windows: Array[String] = ["Panel", "MainWindow", "TaskObjective", "WordWindow", "WindowPanel", "ContentPanel", "MainPanel"]
	for win_name in candidate_windows:
		var node = find_child(win_name, true, false) as Control
		if node and node != self:
			window_node = node
			break

	if not window_node:
		for child in get_children():
			if child is Panel or (child is Control and child.get_child_count() > 0 and not (child is Button)):
				window_node = child
				break

	if not window_node:
		return

	var header_node: Control = null
	var candidate_headers: Array[String] = ["TopHeaderBar", "TitleBar", "HeaderBar", "TitleLabel", "Header", "Title"]
	for head_name in candidate_headers:
		var node = window_node.find_child(head_name, true, false) as Control
		if node:
			header_node = node
			break

	if not header_node:
		for child in window_node.get_children():
			if child is Label:
				header_node = child
				break
			elif child is Container:
				for sub_child in child.get_children():
					if sub_child is Label:
						header_node = sub_child
						break
				if header_node:
					break

	if window_node and header_node:
		global_settings.make_window_draggable(window_node, header_node)

func _setup_standalone_back_button() -> void:
	var back_btn := Button.new()
	back_btn.text = "<- Main Menu [Q]"
	back_btn.name = "StandaloneBackButton"
	back_btn.position = Vector2(6, 6)
	back_btn.z_index = 50
	back_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	back_btn.add_theme_font_size_override("font_size", 10)
	back_btn.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://ui/menus/MainMenu.tscn")
	)
	add_child(back_btn)

func _setup_scaffolding_ui() -> void:
	# ซ่อนปุ่ม HintButton เดิม (เปลี่ยนไปใช้ระบบจับเวลา 30 วินาที + Highlight กระพริบแทน เพื่อไม่ให้บัง UI เช่นปุ่มซ่อน Checklist)
	_hint_button_node = find_child("HintButton", true, false) as Button
	if _hint_button_node:
		_hint_button_node.hide()


func _process(delta: float) -> void:
	if not visible or is_resolved or idle_highlight_seconds <= 0.0:
		return
	if _idle_highlight_active:
		return
	_idle_elapsed_seconds += delta
	if _idle_elapsed_seconds >= idle_highlight_seconds:
		_idle_highlight_active = true
		idle_highlight_triggered.emit(self)
		_on_idle_highlight_triggered()


func reset_idle_highlight_timer() -> void:
	_idle_elapsed_seconds = 0.0
	if _idle_highlight_active:
		stop_idle_highlight()


func get_highlight_target() -> Control:
	var btn := find_child("SubmitButton", true, false) as Control
	if btn and btn.visible:
		return btn
	return null


func _on_idle_highlight_triggered() -> void:
	var target: Control = get_highlight_target()
	if target and is_instance_valid(target):
		start_highlight_pulse(target)


func start_highlight_pulse(target: Control) -> void:
	stop_idle_highlight()
	if not target or not is_instance_valid(target):
		return
	_idle_highlight_target = target
	_idle_highlight_active = true
	_idle_highlight_tween = create_tween().set_loops()
	_idle_highlight_tween.tween_property(target, "modulate", Color(1.35, 1.25, 0.55, 1.0), 0.45).set_trans(Tween.TRANS_SINE)
	_idle_highlight_tween.tween_property(target, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.45).set_trans(Tween.TRANS_SINE)


func stop_idle_highlight() -> void:
	_idle_highlight_active = false
	if _idle_highlight_tween and _idle_highlight_tween.is_valid():
		_idle_highlight_tween.kill()
	_idle_highlight_tween = null
	if _idle_highlight_target and is_instance_valid(_idle_highlight_target):
		_idle_highlight_target.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_idle_highlight_target = null


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed and not event.echo):
		reset_idle_highlight_timer()

	var focused: Control = get_viewport().gui_get_focus_owner()
	var in_text_input: bool = focused and (focused is LineEdit or focused is TextEdit)

	if get_tree().current_scene == self:
		if event.is_action_pressed("Exit") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Q):
			if not in_text_input:
				get_tree().change_scene_to_file("res://ui/menus/MainMenu.tscn")
				get_viewport().set_input_as_handled()
				return

func start_puzzle() -> void:
	if _task_started or is_resolved:
		return
	if not String(task_id).is_empty() and not TelemetryManager.active_timers.has(String(task_id)):
		TelemetryManager.start_task_timer(String(task_id))
		_task_started = true
	_analysis_start_msec = Time.get_ticks_msec()
	_decision_start_msec = 0
	_first_decision_recorded = false
	decision_history.clear()

## บันทึกจุดเริ่มต้นของการตัดสินใจ (เมื่อเริ่มเลือกตัวเลือก พิมพ์คำตอบ หรือคลิก)
func mark_decision_started() -> void:
	reset_idle_highlight_timer()
	if not _first_decision_recorded:
		_first_decision_recorded = true
		_decision_start_msec = Time.get_ticks_msec()

## คำนวณระดับคำใบ้ที่เหมาะสมตามคลัสเตอร์ของผู้เล่น (Adaptive Scaffolding)
func get_adaptive_hint_tier() -> int:
	var cluster: String = TelemetryManager.current_player_cluster
	var is_adaptive: bool = TelemetryManager.is_adaptive_hint_enabled
	if cluster == "Beginner" or is_adaptive:
		if attempt_count == 0:
			return 1
		elif attempt_count == 1:
			return 2
		else:
			return 3
	else:
		# กลุ่ม Expert: ให้ลองคิดเองก่อน
		if attempt_count <= 1:
			return 1
		elif attempt_count == 2:
			return 2
		else:
			return 3

## ขอรับคำใบ้ตามระดับทักษะและแสดงผล
func request_scaffolding_hint() -> String:
	hint_used = true
	var target_tier: int = maxi(current_hint_tier + 1, get_adaptive_hint_tier())
	current_hint_tier = clampi(target_tier, 1, 3)

	var hint_text: String = ""
	match current_hint_tier:
		1:
			hint_text = hint_tier_1 if not hint_tier_1.is_empty() else hint_tier_2
		2:
			hint_text = hint_tier_2 if not hint_tier_2.is_empty() else hint_tier_1
		3:
			hint_text = hint_tier_3 if not hint_tier_3.is_empty() else hint_tier_2

	if hint_text.is_empty():
		hint_text = "สังเกตความผิดปกติของหลักฐานและเปรียบเทียบข้อมูลที่เกี่ยวข้อง"

	var full_msg: String = "[คำใบ้ Tier %d/3]: %s" % [current_hint_tier, hint_text]
	_display_scaffolding_hint(full_msg)
	
	if _hint_button_node:
		_hint_button_node.text = "Hint (%d/3)" % current_hint_tier

	return full_msg

func _on_scaffolding_hint_pressed() -> void:
	request_scaffolding_hint()

func _display_scaffolding_hint(msg: String) -> void:
	var feedback_lbl = find_child("FeedbackLabel", true, false) as Label
	if feedback_lbl:
		feedback_lbl.text = msg
	else:
		_show_hint_banner(msg)

func _show_hint_banner(msg: String) -> void:
	if not _hint_banner_panel:
		_hint_banner_panel = PanelContainer.new()
		_hint_banner_panel.name = "ScaffoldingHintBanner"
		_hint_banner_panel.z_index = 60
		_hint_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hint_banner_label = Label.new()
		_hint_banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_hint_banner_label.add_theme_font_size_override("font_size", 13)
		_hint_banner_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.4, 1.0))
		_hint_banner_panel.add_child(_hint_banner_label)
		add_child(_hint_banner_panel)
		_hint_banner_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		_hint_banner_panel.offset_left = 10
		_hint_banner_panel.offset_right = -10
		_hint_banner_panel.offset_bottom = -6
		_hint_banner_panel.offset_top = -34

	if _hint_banner_label:
		_hint_banner_label.text = msg
	if _hint_banner_panel:
		_hint_banner_panel.show()

func submit_puzzle(answer: Variant = null) -> void:
	if is_resolved:
		return

	mark_decision_started()
	attempt_count += 1
	var is_correct: bool = validate_answer(answer)
	var duration_seconds: float = 0.0
	if _task_started:
		duration_seconds = TelemetryManager.stop_task_timer(String(task_id))
		_task_started = false

	# คำนวณเวลาแยกส่วน Analysis vs Decision
	var now_msec: int = Time.get_ticks_msec()
	var analysis_seconds: float = float(_decision_start_msec - _analysis_start_msec) / 1000.0
	var decision_seconds: float = float(now_msec - _decision_start_msec) / 1000.0
	if _analysis_start_msec <= 0:
		analysis_seconds = 0.0
		decision_seconds = duration_seconds
	
	decision_history.append({
		"attempt": attempt_count,
		"answer": str(answer),
		"is_correct": is_correct,
		"duration_seconds": duration_seconds,
		"hint_tier": current_hint_tier
	})

	var metrics: Dictionary = {}
	metrics.merge(get_submission_metrics(), true)
	if not String(puzzle_id).is_empty():
		metrics["puzzle_id"] = String(puzzle_id)
	
	metrics["analysis_time_seconds"] = maxf(0.0, analysis_seconds)
	metrics["decision_time_seconds"] = maxf(0.0, decision_seconds)
	metrics["decision_history"] = decision_history.duplicate(true)
	metrics["scenario_id"] = TelemetryManager.get_scenario_for_task(String(task_id))
	metrics["hint_tier_reached"] = current_hint_tier

	TelemetryManager.track_param(_build_telemetry_param(is_correct, duration_seconds, metrics))
	puzzle_submitted.emit(is_correct, attempt_count)

	if is_correct:
		is_resolved = true
		puzzle_resolved.emit()
		on_solve_success()
	else:
		on_solve_failed()
		if not String(task_id).is_empty():
			TelemetryManager.start_task_timer(String(task_id))
			_task_started = true

func validate_answer(_answer: Variant) -> bool:
	return false

func get_submission_metrics() -> Dictionary:
	return {}

func _build_telemetry_param(
	is_correct: bool,
	duration_seconds: float,
	metrics: Dictionary
) -> BaseTelemetryParam:
	var param: BaseTelemetryParam = BaseTelemetryParam.new()
	param.scene_id = scene_id
	param.task_id = String(task_id)
	param.event_type = "puzzle_submitted"
	param.duration_seconds = duration_seconds
	param.is_correct = is_correct
	param.attempt_count = attempt_count
	param.hint_used = hint_used
	param.metrics = metrics.duplicate(true)
	return param

func on_solve_success() -> void:
	pass

func on_solve_failed() -> void:
	pass
