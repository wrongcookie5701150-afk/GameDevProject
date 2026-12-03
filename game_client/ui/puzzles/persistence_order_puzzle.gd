extends BaseSequencePuzzle

const FONT_THAI: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")
const FONT_THAI_REG: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Regular.ttf")
const FONT_MONO: FontFile = preload("res://assets/fonts/Share_Tech_Mono/ShareTechMono-Regular.ttf")
const SIM_CONSOLE_MODAL_SCENE: PackedScene = preload("res://ui/overlays/sim_console_modal.tscn")
const DragCardClass = preload("res://ui/puzzles/components/persistence_drag_card.gd")

const CORRECT_SEQUENCE: Array[String] = [
	"safe_mode",
	"disable_task",
	"quarantine_helper",
	"check_persistence",
	"confirm_stopped",
	"pause_cloud_sync",
	"restore_backup"
]

const STEP_LABELS: Dictionary = {
	"safe_mode": "บูตเข้า Safe Mode เพื่อไม่ให้มัลแวร์รันเบื้องหลัง (Start in Safe Mode)",
	"disable_task": "ปิดการทำงาน Scheduled Task: Office_Update_Helper (Disable Task)",
	"quarantine_helper": "กักกันไฟล์ Office_Update_Helper.dat (Quarantine Helper)",
	"check_persistence": "ตรวจและลบจุดฝังตัวทั้งหมดออก (Remove Persistence Entry)",
	"confirm_stopped": "ยืนยันว่าโปรเซสมัลแวร์ไม่สตาร์ทซ้ำ (Confirm Helper Stopped)",
	"pause_cloud_sync": "คงการระงับ Cloud Auto-Sync ไว้ก่อน (Keep Cloud Sync Paused)",
	"restore_backup": "กู้คืนจากเวอร์ชันสะอาดตามกฎ 3-2-1 (Restore Clean Backup)"
}

const INITIAL_SCRAMBLED_ORDER: Array[String] = [
	"restore_backup",
	"quarantine_helper",
	"safe_mode",
	"pause_cloud_sync",
	"disable_task",
	"confirm_stopped",
	"check_persistence"
]

@onready var panel_box: Panel = $Panel
@onready var content_vbox: VBoxContainer = $Panel/Content
@onready var title_label: Label = $Panel/Content/TitleLabel
@onready var step_selector: OptionButton = $Panel/Content/StepSelector
@onready var sequence_list: ItemList = $Panel/Content/SequenceList
@onready var add_button: Button = $Panel/Content/AddButton
@onready var remove_button: Button = $Panel/Content/RemoveButton
@onready var submit_button: Button = $Panel/Content/SubmitButton
@onready var feedback_label: Label = $Panel/Content/FeedbackLabel

var _cards_vbox: VBoxContainer = null
var _card_nodes: Array = []
var _selected_swap_index: int = -1
var _sim_panel: PanelContainer = null
var _sim_output: RichTextLabel = null
var _sim_btn_retry: Button = null
var _sim_btn_continue: Button = null
var _is_simulating: bool = false
var _pass_sfx_player: AudioStreamPlayer = null
var _fail_sfx_player: AudioStreamPlayer = null
var _drag_overlay_layer: CanvasLayer = null
var _floating_drag_card: PanelContainer = null
var _drag_grab_offset: Vector2 = Vector2.ZERO

func _ready() -> void:
	hint_tier_1 = "ก่อนกู้คืนไฟล์ ต้องหยุดการทำงานของมัลแวร์และวงจรฝังตัว (Persistence) ให้สนิทก่อน"
	hint_tier_2 = "เริ่มจากเข้า Safe Mode -> ปิด Scheduled Task -> กักกัน Helper.dat -> ลบจุดฝังตัว -> ยืนยันหยุดทำงาน -> ปิด Cloud Sync -> แล้วจึงกู้คืนไฟล์"
	hint_tier_3 = "ลำดับที่ถูกต้อง: 1. Safe Mode -> 2. Disable Task -> 3. Quarantine -> 4. Remove Persistence -> 5. Confirm Stopped -> 6. Pause Cloud Sync -> 7. Restore Backup"
	super._ready()

	_init_feedback_sfx()
	_ensure_drag_overlay_layer()
	_build_drag_swap_ui()
	_reset_scrambled_order()

	if submit_button and not submit_button.pressed.is_connected(_on_submit_pressed):
		submit_button.pressed.connect(_on_submit_pressed)

func _ensure_drag_overlay_layer() -> void:
	if is_instance_valid(_drag_overlay_layer):
		return
	_drag_overlay_layer = CanvasLayer.new()
	_drag_overlay_layer.name = "PersistenceDragOverlay"
	_drag_overlay_layer.layer = 120
	add_child(_drag_overlay_layer)

func _process(_delta: float) -> void:
	if not is_instance_valid(_floating_drag_card):
		return
	if not visible or not get_viewport().gui_is_dragging():
		_clear_floating_drag_card()
		return
	_floating_drag_card.position = get_viewport().get_mouse_position() - _drag_grab_offset - Vector2(0.0, 6.0)

func _clear_floating_drag_card() -> void:
	if is_instance_valid(_floating_drag_card):
		_floating_drag_card.queue_free()
	_floating_drag_card = null

func _on_card_drag_started(_slot_idx: int, display_text: String, grab_offset: Vector2, card_size: Vector2) -> void:
	_ensure_drag_overlay_layer()
	_clear_floating_drag_card()

	var w: float = maxf(card_size.x, 420.0)
	var h: float = maxf(card_size.y, 36.0)
	var card := PanelContainer.new()
	card.name = "FloatingDragCard"
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.custom_minimum_size = Vector2(w, h)
	card.size = Vector2(w, h)
	card.pivot_offset = Vector2(w * 0.5, h * 0.5)
	card.rotation_degrees = -1.2
	card.scale = Vector2(1.03, 1.03)

	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.16, 0.44, 0.76, 0.98)
	psb.border_width_left = 2
	psb.border_width_top = 2
	psb.border_width_right = 2
	psb.border_width_bottom = 2
	psb.border_color = Color(0.62, 0.95, 1.0, 1.0)
	psb.corner_radius_top_left = 7
	psb.corner_radius_top_right = 7
	psb.corner_radius_bottom_left = 7
	psb.corner_radius_bottom_right = 7
	psb.content_margin_left = 10.0
	psb.content_margin_right = 12.0
	psb.content_margin_top = 6.0
	psb.content_margin_bottom = 6.0
	psb.shadow_size = 18
	psb.shadow_color = Color(0.0, 0.0, 0.0, 0.62)
	psb.shadow_offset = Vector2(0, 10)
	card.add_theme_stylebox_override("panel", psb)

	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = "  ::   %s" % display_text
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.clip_text = true
	lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lbl.add_theme_font_override("font", FONT_THAI)
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	card.add_child(lbl)

	_drag_grab_offset = Vector2(clampf(grab_offset.x, 24.0, w - 24.0), clampf(grab_offset.y, 10.0, h - 10.0))
	card.position = get_viewport().get_mouse_position() - _drag_grab_offset - Vector2(0.0, 6.0)
	_drag_overlay_layer.add_child(card)
	_floating_drag_card = card

	if has_node("/root/GlobalSettings"):
		GlobalSettings.play_sfx("window_click", 0.05, -6.0)

func _on_card_drag_ended() -> void:
	_clear_floating_drag_card()

func _build_drag_swap_ui() -> void:
	# Hide legacy spam-clickable dropdown/add/remove controls (kept intact for .tscn compatibility)
	if step_selector: step_selector.hide()
	if add_button: add_button.hide()
	if sequence_list: sequence_list.hide()
	if remove_button: remove_button.hide()

	if panel_box:
		panel_box.set_anchors_preset(Control.PRESET_TOP_LEFT)
		panel_box.grow_horizontal = Control.GROW_DIRECTION_END
		panel_box.grow_vertical = Control.GROW_DIRECTION_END
		var vp: Vector2 = get_viewport_rect().size
		if vp.x < 400.0:
			vp = Vector2(960.0, 540.0)
		var w: float = 566.0
		var h: float = 420.0
		panel_box.custom_minimum_size = Vector2(w, h)
		panel_box.size = Vector2(w, h)
		panel_box.position = Vector2(clampf(56.0, 20.0, vp.x - w - 20.0), 40.0)

	if content_vbox:
		content_vbox.offset_left = 14.0
		content_vbox.offset_top = 10.0
		content_vbox.offset_right = -14.0
		content_vbox.offset_bottom = -10.0
		content_vbox.add_theme_constant_override("separation", 6)

	# Add header row with close button
	if content_vbox and title_label and not content_vbox.has_node("HeaderRow"):
		var hdr := HBoxContainer.new()
		hdr.name = "HeaderRow"
		content_vbox.add_child(hdr)
		content_vbox.move_child(hdr, 0)
		title_label.reparent(hdr)
		title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		title_label.text = "[6/6] แผนตัดวงจร Persistence 7 ขั้นตอน (ลากสลับตำแหน่ง)"
		title_label.add_theme_font_override("font", FONT_THAI)
		title_label.add_theme_font_size_override("font_size", 13)

		var close_btn := Button.new()
		close_btn.name = "CloseWindowBtn"
		close_btn.text = "✕"
		close_btn.flat = true
		close_btn.custom_minimum_size = Vector2(26, 24)
		close_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		close_btn.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0, 1.0))
		close_btn.add_theme_color_override("font_hover_color", Color(1.0, 0.45, 0.45, 1.0))
		close_btn.pressed.connect(func() -> void: hide())
		hdr.add_child(close_btn)

		var sub_lbl := Label.new()
		sub_lbl.name = "SubHintLabel"
		sub_lbl.text = "ลากการ์ดไปวางทับอีกใบเพื่อสลับตำแหน่ง (หรือคลิก 2 ใบเพื่อสลับ) ให้เรียงลำดับจาก 1 ถึง 7 อย่างปลอดภัย"
		sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub_lbl.add_theme_font_override("font", FONT_THAI_REG)
		sub_lbl.add_theme_font_size_override("font_size", 11)
		sub_lbl.add_theme_color_override("font_color", Color(0.74, 0.84, 0.96, 1.0))
		content_vbox.add_child(sub_lbl)
		content_vbox.move_child(sub_lbl, 1)

	if content_vbox and not content_vbox.has_node("DragCardsVBox"):
		_cards_vbox = VBoxContainer.new()
		_cards_vbox.name = "DragCardsVBox"
		_cards_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_cards_vbox.add_theme_constant_override("separation", 5)
		content_vbox.add_child(_cards_vbox)
		content_vbox.move_child(_cards_vbox, 2)

	if submit_button:
		submit_button.text = "ตรวจสอบและส่งแผนให้พี่มาร์ช (Submit)"
		submit_button.custom_minimum_size = Vector2(0, 32)
		submit_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		submit_button.add_theme_font_override("font", FONT_THAI)
		submit_button.add_theme_font_size_override("font_size", 12)
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = Color(0.11, 0.44, 0.78, 1.0)
		bsb.corner_radius_top_left = 5
		bsb.corner_radius_top_right = 5
		bsb.corner_radius_bottom_left = 5
		bsb.corner_radius_bottom_right = 5
		var bsb_h := bsb.duplicate() as StyleBoxFlat
		bsb_h.bg_color = Color(0.16, 0.54, 0.90, 1.0)
		submit_button.add_theme_stylebox_override("normal", bsb)
		submit_button.add_theme_stylebox_override("hover", bsb_h)
		submit_button.add_theme_stylebox_override("pressed", bsb)
		submit_button.add_theme_color_override("font_color", Color(1, 1, 1, 1))
		submit_button.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))

	if feedback_label:
		feedback_label.add_theme_font_override("font", FONT_THAI_REG)
		feedback_label.add_theme_font_size_override("font_size", 11)
		feedback_label.text = "ลากสลับตำแหน่งทั้ง 7 ขั้นตอนให้ปลอดภัย แล้วกดปุ่มทดสอบแผนด้านบน"

func _reset_scrambled_order() -> void:
	submitted_steps.clear()
	for sid: String in INITIAL_SCRAMBLED_ORDER:
		submitted_steps.append(sid)
	_selected_swap_index = -1
	_rebuild_cards()

func _rebuild_cards(flash_indices: Array[int] = []) -> void:
	_clear_floating_drag_card()
	if not _cards_vbox:
		return
	for ch in _cards_vbox.get_children():
		ch.queue_free()
	_card_nodes.clear()

	for i: int in range(submitted_steps.size()):
		var sid: String = str(submitted_steps[i])
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 8)
		_cards_vbox.add_child(row)

		# Locked external step number badge (NEVER moves when dragging boxes!)
		var num_badge := PanelContainer.new()
		num_badge.custom_minimum_size = Vector2(32, 34)
		num_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var nsb := StyleBoxFlat.new()
		nsb.bg_color = Color(0.11, 0.34, 0.24, 0.96) if is_resolved else Color(0.10, 0.16, 0.26, 0.98)
		nsb.border_width_left = 1
		nsb.border_width_top = 1
		nsb.border_width_right = 1
		nsb.border_width_bottom = 1
		nsb.border_color = Color(0.32, 0.88, 0.54, 0.95) if is_resolved else Color(0.32, 0.68, 0.95, 0.85)
		nsb.corner_radius_top_left = 6
		nsb.corner_radius_top_right = 6
		nsb.corner_radius_bottom_left = 6
		nsb.corner_radius_bottom_right = 6
		num_badge.add_theme_stylebox_override("panel", nsb)
		row.add_child(num_badge)

		var num_lbl := Label.new()
		num_lbl.text = str(i + 1)
		num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		num_lbl.add_theme_font_override("font", FONT_MONO)
		num_lbl.add_theme_font_size_override("font_size", 13)
		num_lbl.add_theme_color_override("font_color", Color(0.55, 0.98, 0.70, 1.0) if is_resolved else Color(0.62, 0.88, 1.0, 1.0))
		num_badge.add_child(num_lbl)

		var card: Button = DragCardClass.new() as Button
		card.configure(i, sid, str(STEP_LABELS.get(sid, sid)), i == _selected_swap_index, is_resolved)
		card.connect("swap_requested", _on_cards_swap_requested)
		card.connect("card_clicked", _on_card_clicked)
		card.connect("drag_started", _on_card_drag_started)
		card.connect("drag_ended", _on_card_drag_ended)
		row.add_child(card)
		_card_nodes.append(card)
		if flash_indices.has(i) and card.has_method("flash_swapped"):
			card.call("flash_swapped")

func _on_cards_swap_requested(from_idx: int, to_idx: int) -> void:
	if is_resolved or _is_simulating:
		return
	if from_idx < 0 or to_idx < 0 or from_idx >= submitted_steps.size() or to_idx >= submitted_steps.size():
		return
	if from_idx == to_idx:
		return
	mark_decision_started()
	var tmp: String = str(submitted_steps[from_idx])
	submitted_steps[from_idx] = submitted_steps[to_idx]
	submitted_steps[to_idx] = tmp
	_selected_swap_index = -1
	if has_node("/root/GlobalSettings"):
		GlobalSettings.play_sfx("window_click", 0.06, -4.0)
	_rebuild_cards([from_idx, to_idx])
	if feedback_label:
		feedback_label.text = "ย้ายสลับลำดับข้อ %d <-> %d แล้ว กด 'ทดสอบแผนตัดวงจร' เมื่อพร้อม" % [from_idx + 1, to_idx + 1]

func _on_card_clicked(idx: int) -> void:
	if is_resolved or _is_simulating:
		return
	if _selected_swap_index == -1:
		_selected_swap_index = idx
		if has_node("/root/GlobalSettings"):
			GlobalSettings.play_sfx("window_click", 0.04, -6.0)
		_rebuild_cards()
		if feedback_label:
			feedback_label.text = "เลือกข้อ [%d] ไว้แล้ว — คลิกอีก 1 ข้อเพื่อสลับตำแหน่ง (หรือลากวางได้ทันที)" % (idx + 1)
	elif _selected_swap_index == idx:
		_selected_swap_index = -1
		_rebuild_cards()
	else:
		_on_cards_swap_requested(_selected_swap_index, idx)

func validate_answer(answer: Variant) -> bool:
	if not answer is Array:
		return false
	var steps: Array = answer
	if steps.size() != CORRECT_SEQUENCE.size():
		return false
	for index: int in range(CORRECT_SEQUENCE.size()):
		if str(steps[index]) != CORRECT_SEQUENCE[index]:
			return false
	return true

func on_solve_success() -> void:
	_play_pass_sfx()
	if feedback_label:
		feedback_label.text = "[ผ่าน] ทดสอบสำเร็จ: ตัดวงจร Persistence ครบทั้ง 7 ขั้นตอนอย่างปลอดภัย! ส่งสรุปลงแชทพี่มาร์ชแล้ว"
		feedback_label.add_theme_color_override("font_color", Color(0.45, 0.96, 0.62, 1.0))
	if submit_button:
		submit_button.hide()
	_rebuild_cards()

func on_solve_failed() -> void:
	_play_fail_sfx()
	if feedback_label:
		feedback_label.add_theme_color_override("font_color", Color(1.0, 0.50, 0.48, 1.0))
	var restore_idx: int = submitted_steps.find("restore_backup")
	var disable_idx: int = submitted_steps.find("disable_task")
	var quarantine_idx: int = submitted_steps.find("quarantine_helper")
	var sync_idx: int = submitted_steps.find("pause_cloud_sync")

	if submitted_steps.is_empty() or submitted_steps[0] != "safe_mode":
		feedback_label.text = "[ไม่ผ่าน] ไม่ได้เริ่มใน Safe Mode! โปรเซสมัลแวร์เบื้องหลังบล็อกไม่ให้แก้ไข Task หรือไฟล์ได้"
		return
	if restore_idx != -1 and disable_idx != -1 and restore_idx < disable_idx:
		feedback_label.text = "[ไม่ผ่าน] กู้คืนไฟล์ก่อนปิด Scheduled Task! มัลแวร์กลับมาทำงานซ้ำทันที"
		return
	if restore_idx != -1 and quarantine_idx != -1 and restore_idx < quarantine_idx:
		feedback_label.text = "[ไม่ผ่าน] กู้คืนไฟล์ก่อนกักกัน Helper.dat! ไฟล์มัลแวร์ยังทำลายไฟล์ซ้ำได้"
		return
	if restore_idx != -1 and sync_idx != -1 and restore_idx < sync_idx:
		feedback_label.text = "[ไม่ผ่าน] กู้คืนไฟล์โดยยังไม่คงการปิด Cloud Sync! ไฟล์เสียเสี่ยงซิงค์ทับ"
		return

	for idx: int in range(CORRECT_SEQUENCE.size()):
		if idx < submitted_steps.size() and str(submitted_steps[idx]) != CORRECT_SEQUENCE[idx]:
			feedback_label.text = "[ไม่ผ่าน] ลำดับขั้นที่ %d ยังไม่ปลอดภัย ลองลากสลับตำแหน่งแล้วทดสอบอีกครั้ง" % (idx + 1)
			return

func _on_submit_pressed() -> void:
	mark_decision_started()
	if _is_simulating:
		return
	_build_or_show_sim_console()
	_run_simulation_sequence()

# ---------------------------------------------------------------------------
# Distinct Pass / Fail Procedural SFX
# ---------------------------------------------------------------------------
func _init_feedback_sfx() -> void:
	var bus_name: String = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"
	_pass_sfx_player = AudioStreamPlayer.new()
	_pass_sfx_player.bus = bus_name
	_pass_sfx_player.stream = _synth_tone_sequence([523.25, 659.25, 783.99, 1046.50], 0.11, false)
	add_child(_pass_sfx_player)

	_fail_sfx_player = AudioStreamPlayer.new()
	_fail_sfx_player.bus = bus_name
	_fail_sfx_player.stream = _synth_tone_sequence([240.0, 175.0], 0.18, true)
	add_child(_fail_sfx_player)

func _synth_tone_sequence(freqs: Array, note_dur: float, harsh: bool) -> AudioStreamWAV:
	var sample_rate: int = 22050
	var total_samples: int = int(sample_rate * note_dur * float(freqs.size()))
	var data := PackedByteArray()
	data.resize(total_samples * 2)
	var samples_per_note: int = int(sample_rate * note_dur)
	for n_idx: int in range(freqs.size()):
		var f: float = float(freqs[n_idx])
		for i: int in range(samples_per_note):
			var idx: int = n_idx * samples_per_note + i
			if idx >= total_samples:
				break
			var t: float = float(i) / float(sample_rate)
			var env: float = exp(-t * (8.0 if harsh else 10.0))
			var wave: float = sin(t * f * TAU)
			if harsh:
				wave = clampf(wave * 1.6 + sin(t * f * 2.0 * TAU) * 0.45, -1.0, 1.0)
			var s_int: int = int(clampf(wave * env * 0.34, -1.0, 1.0) * 32767.0)
			data.encode_s16(idx * 2, s_int)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.data = data
	return wav

func _play_pass_sfx() -> void:
	if _pass_sfx_player and _pass_sfx_player.stream:
		_pass_sfx_player.play()

func _play_fail_sfx() -> void:
	if _fail_sfx_player and _fail_sfx_player.stream:
		_fail_sfx_player.play()

# ---------------------------------------------------------------------------
# Live Trial-and-Error Simulation Console (T12)
# ---------------------------------------------------------------------------
func _build_or_show_sim_console() -> void:
	if not _sim_panel:
		_sim_panel = SIM_CONSOLE_MODAL_SCENE.instantiate() as PanelContainer
		if not _sim_panel:
			return
		_sim_panel.name = "LiveSimulationConsole"
		add_child(_sim_panel)
		if _sim_panel.has_method("configure"):
			_sim_panel.call(
				"configure",
				"Live Simulation Console: จำลองการรันแผนตัดวงจร Persistence ทีละขั้นตอน",
				"กลับไปลากสลับลำดับใหม่ (Try Again)"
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
				submit_sequence(submitted_steps)
			)

	if _sim_panel.has_method("open_console"):
		_sim_panel.call("open_console")
	else:
		_sim_panel.show()
		_sim_panel.move_to_front()
		if _sim_output: _sim_output.clear()
		if _sim_btn_retry: _sim_btn_retry.hide()
		if _sim_btn_continue: _sim_btn_continue.hide()

func _run_simulation_sequence() -> void:
	_is_simulating = true
	submit_button.disabled = true

	_sim_output.append_text("[color=#00e676]> เริ่มต้นจำลองการรันแผนตัดวงจร Persistence (7 ขั้นตอน)...[/color]\n")
	await get_tree().create_timer(0.18).timeout

	var has_failed: bool = false
	var fail_msg: String = ""

	for idx: int in range(submitted_steps.size()):
		var step_id: String = str(submitted_steps[idx])
		var step_label: String = str(STEP_LABELS.get(step_id, step_id))
		_sim_output.append_text("[color=#80d8ff][ขั้นที่ %d][/color] %s\n" % [idx + 1, step_label])
		await get_tree().create_timer(0.16).timeout

		if idx == 0 and step_id != "safe_mode":
			has_failed = true
			fail_msg = "[FAIL] เครื่องไม่ได้เริ่มใน Safe Mode! โปรเซส Office_Update_Helper บล็อกสิทธิ์การแก้ไขระบบ!"
			break

		if step_id == "restore_backup":
			var dis_idx: int = submitted_steps.find("disable_task")
			if dis_idx == -1 or dis_idx > idx:
				has_failed = true
				fail_msg = "[DISASTER] กู้คืนไฟล์ก่อนปิด Scheduled Task! มัลแวร์ถูกสั่งรันซ้ำและลบไฟล์ที่กู้คืนทันที!"
				break
			var q_idx: int = submitted_steps.find("quarantine_helper")
			if q_idx == -1 or q_idx > idx:
				has_failed = true
				fail_msg = "[RE-INFECTION] กู้คืนไฟล์ก่อนกักกัน Office_Update_Helper.dat! มัลแวร์ยังคงทำลายไฟล์ซ้ำ!"
				break
			var s_idx: int = submitted_steps.find("pause_cloud_sync")
			if s_idx == -1 or s_idx > idx:
				has_failed = true
				fail_msg = "[OVERWRITE] กู้คืนไฟล์โดยยังไม่คงการปิด Cloud Sync! ไฟล์เสียจากคลาวด์ซิงค์ลงมาทับ!"
				break

		if idx < CORRECT_SEQUENCE.size() and step_id != CORRECT_SEQUENCE[idx]:
			has_failed = true
			fail_msg = "[OUT OF ORDER] ลำดับขั้นที่ %d ยังไม่เหมาะสมในสถานการณ์จริง ลองคิดลำดับก่อน-หลังใหม่อีกครั้ง" % (idx + 1)
			break

		_sim_output.append_text("[color=#a8ffb2]  [OK] ผ่านเงื่อนไขความปลอดภัย[/color]\n")
		await get_tree().create_timer(0.10).timeout

	if has_failed:
		_play_fail_sfx()
		_sim_output.append_text("\n[color=#ff5252]%s[/color]\n" % fail_msg)
		_sim_output.append_text("[color=#ffe066]คำแนะนำ: กลับไปลากสลับตำแหน่งการ์ดแล้วทดสอบแผนใหม่อีกครั้ง[/color]\n")
		_sim_btn_retry.show()
		_is_simulating = false
		submit_sequence(submitted_steps)
		return

	_play_pass_sfx()
	_sim_output.append_text("\n[color=#00e676][SUCCESS 100%%] ตัดวงจร Persistence ครบทั้ง 7 ขั้นตอนอย่างปลอดภัย!\nกำลังส่งสรุปแผนลงแชทพี่มาร์ชอัตโนมัติ...[/color]\n")
	if _sim_btn_continue:
		_sim_btn_continue.hide()
	await get_tree().create_timer(0.95).timeout
	if not is_instance_valid(self):
		return
	if _sim_panel:
		_sim_panel.hide()
	_is_simulating = false
	submit_sequence(submitted_steps)
