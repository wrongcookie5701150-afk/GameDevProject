extends Control

## Epic, mysterious, high-tension Cold Open (21:30 น.) for Scene 1.
## Plays 3 suspenseful beats with pulsing alert LED, scanlines, glitch timestamp,
## and procedural heartbeat/drone audio, then rewinds 21:30 -> 20:15 -> 18:50.

signal beat_started(index: int, speaker: String, text: String)
signal beat_completed(index: int)
signal rewind_started
signal cold_open_finished
signal skip_requested

const EmotionAvatarClass = preload("res://ui/icon_emotion/character_emotion_avatar.gd")
const ICON_ALERT: Texture2D = preload("res://assets/Icon32x32/warning.png")
const FONT_THAI_BOLD: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Bold.ttf")
const FONT_THAI_SEMIBOLD: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")
const FONT_MONO: FontFile = preload("res://assets/fonts/Share_Tech_Mono/ShareTechMono-Regular.ttf")

const COLD_OPEN_BEATS: Array[Dictionary] = [
	{
		"speaker": "SYSTEM TRACE MONITOR",
		"character": "system",
		"emotion": "alert",
		"timestamp": "21:30:04 — SYSTEM BREACH DETECTED",
		"headline": "ตรวจพบความผิดปกติขั้นวิกฤตบนเครื่องของเมย์ (21:30 น.)",
		"trace": "> PID 4812: Office_Update_Helper.exe [ACTIVE]  |  CloudSync: UPLOADING CORRUPTED DATA...",
		"accent": Color(0.95, 0.22, 0.26, 1.0),
		"text": "[ALERT] พบโปรเซสไม่ทราบชื่อกำลังเขียนทับข้อมูล... และกำลังซิงค์ไฟล์เสียหายขึ้น Cloud ไม่หยุด"
	},
	{
		"speaker": "เมย์ (โทรหาพี่มาร์ช)",
		"character": "may",
		"emotion": "shock",
		"timestamp": "21:30:19 — EMERGENCY CALL CONNECTED",
		"headline": "สายด่วนฉุกเฉิน • เมย์กำลังตื่นตระหนกหน้าคอมพิวเตอร์",
		"trace": "> ReadMe_to_recovery.txt [OPEN]  |  Report_Final.docx [LOCKED]  |  Wi-Fi: CONNECTED",
		"accent": Color(1.0, 0.45, 0.32, 1.0),
		"text": "พี่มาร์ชคะ! ช่วยด้วย... อยู่ดีๆ จอคอมก็กระพริบแดง ไฟล์รายงานพรุ่งนี้โดนล็อกเกลี้ยงเลย แถมข้อความขู่ยังเด้งเต็มจอ!"
	},
	{
		"speaker": "พี่มาร์ช (สายสนทนา)",
		"character": "march",
		"emotion": "confuse",
		"timestamp": "21:30:36 — INCIDENT TRIAGE INITIATED",
		"headline": "ตั้งสติ... ก่อนที่จะสายเกินไป",
		"trace": "> TRACEBACK: -02:40:00  |  RECONSTRUCTING TIMELINE FROM 18:50...",
		"accent": Color(0.28, 0.80, 0.96, 1.0),
		"text": "ตั้งสติก่อนเมย์! อย่าเพิ่งกดลบหรือรีสตาร์ทมั่วเด็ดขาด ค่อยๆ เล่าให้พี่ฟังว่าเมื่อ 3 ชั่วโมงก่อนเกิดอะไรขึ้นบนหน้าจอคอมบ้าง..."
	}
]

@onready var scanline_bar: Control = %ScanlineBar
@onready var alert_led: Panel = %AlertLed
@onready var timestamp_label: Label = %TimestampLabel
@onready var mystery_headline_label: Label = %MysteryHeadlineLabel
@onready var suspense_text_label: Label = %SuspenseTextLabel
@onready var speaker_label: Label = %SpeakerLabel
@onready var speaker_avatar: TextureRect = %SpeakerAvatar
@onready var trace_log_label: Label = %TraceLogLabel
@onready var dialogue_card: PanelContainer = %DialogueCard
@onready var rewind_panel: PanelContainer = %RewindPanel
@onready var rewind_clock_label: Label = %RewindClockLabel
@onready var rewind_status_label: Label = %RewindStatusLabel
@onready var beat_progress_label: Label = %BeatProgressLabel
@onready var continue_hint_label: Label = %ContinueHintLabel

var _drone_player: AudioStreamPlayer
var _heartbeat_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer

var _is_active: bool = false
var _beat_index: int = -1
var _is_typing: bool = false
var _is_rewinding: bool = false
var _is_finished: bool = false
var _type_tween: Tween
var _rewind_tween: Tween

var _scanline_y: float = 0.0
var _heartbeat_timer: float = 0.0
var _glitch_timer: float = 0.0
var _base_timestamp: String = "21:30:04 — SYSTEM BREACH DETECTED"

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_gui_input)
	_setup_audio()
	if rewind_panel:
		rewind_panel.visible = false
	if dialogue_card:
		dialogue_card.visible = true

func _setup_audio() -> void:
	_drone_player = AudioStreamPlayer.new()
	_drone_player.name = "ColdOpenDronePlayer"
	_drone_player.bus = "BGM"
	_drone_player.volume_db = -17.0
	_drone_player.stream = _generate_drone_stream()
	add_child(_drone_player)

	_heartbeat_player = AudioStreamPlayer.new()
	_heartbeat_player.name = "ColdOpenHeartbeatPlayer"
	_heartbeat_player.bus = "SFX"
	_heartbeat_player.volume_db = -9.0
	_heartbeat_player.stream = _generate_heartbeat_stream()
	add_child(_heartbeat_player)

	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.name = "ColdOpenSfxPlayer"
	_sfx_player.bus = "SFX"
	_sfx_player.volume_db = -12.0
	add_child(_sfx_player)

func start_cold_open() -> void:
	_is_active = true
	_is_rewinding = false
	_is_finished = false
	_beat_index = -1
	_heartbeat_timer = 0.15
	show()
	modulate.a = 1.0
	if rewind_panel:
		rewind_panel.visible = false
	if dialogue_card:
		dialogue_card.visible = true
	if _drone_player and not _drone_player.playing:
		_drone_player.play()
	_advance_to_next_beat()

func stop_cold_open() -> void:
	_is_active = false
	_kill_active_tweens()
	if _drone_player and _drone_player.playing:
		_drone_player.stop()
	if _heartbeat_player and _heartbeat_player.playing:
		_heartbeat_player.stop()
	hide()

func advance_or_complete_beat() -> void:
	if not _is_active or _is_finished:
		return
	if _is_rewinding:
		_complete_rewind()
		return
	if _is_typing:
		if _type_tween and _type_tween.is_valid():
			_type_tween.kill()
		if suspense_text_label:
			suspense_text_label.visible_ratio = 1.0
		_finish_typing_current_beat()
		return
	_advance_to_next_beat()

func skip_cold_open() -> void:
	if _is_finished:
		return
	_is_finished = true
	stop_cold_open()
	skip_requested.emit()

func get_current_beat_index() -> int:
	return _beat_index

func is_rewinding() -> bool:
	return _is_rewinding

func is_finished() -> bool:
	return _is_finished

func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		accept_event()
		advance_or_complete_beat()

func _process(delta: float) -> void:
	if not visible or not _is_active:
		return

	var vp_h: float = size.y if size.y > 0.0 else 540.0
	if scanline_bar:
		var sweep_speed: float = 420.0 if _is_rewinding else 115.0
		_scanline_y = fmod(_scanline_y + sweep_speed * delta, vp_h + 24.0)
		scanline_bar.position.y = _scanline_y - 12.0

	if alert_led:
		var pulse_freq: float = 14.0 if _is_rewinding else 6.5
		var pulse: float = (sin(Time.get_ticks_msec() * 0.001 * pulse_freq) + 1.0) * 0.5
		alert_led.modulate.a = lerpf(0.25, 1.0, pulse)

	_glitch_timer += delta
	if timestamp_label:
		if _glitch_timer >= 2.2:
			_glitch_timer = 0.0
			timestamp_label.text = _glitch_string(_base_timestamp)
			timestamp_label.position.x = randf_range(-2.0, 2.0)
		elif _glitch_timer >= 0.09 and timestamp_label.text != _base_timestamp:
			timestamp_label.text = _base_timestamp
			timestamp_label.position.x = 0.0

	if continue_hint_label:
		var hint_pulse: float = (sin(Time.get_ticks_msec() * 0.005) + 1.0) * 0.5
		continue_hint_label.modulate.a = lerpf(0.55, 1.0, hint_pulse)

	if not _is_rewinding:
		var interval: float = 0.68 if _beat_index == 1 else 0.96
		_heartbeat_timer -= delta
		if _heartbeat_timer <= 0.0:
			_heartbeat_timer = interval
			if _heartbeat_player:
				_heartbeat_player.play()

func _advance_to_next_beat() -> void:
	_beat_index += 1
	if _beat_index >= COLD_OPEN_BEATS.size():
		_start_rewind_sequence()
		return

	var beat: Dictionary = COLD_OPEN_BEATS[_beat_index]
	var accent: Color = beat.get("accent", Color(0.95, 0.22, 0.26, 1.0))
	_base_timestamp = str(beat.get("timestamp", "21:30:04 — SYSTEM BREACH DETECTED"))

	if timestamp_label:
		timestamp_label.text = _base_timestamp
		timestamp_label.add_theme_color_override("font_color", accent)
	if mystery_headline_label:
		mystery_headline_label.text = str(beat.get("headline", ""))
	if trace_log_label:
		trace_log_label.text = str(beat.get("trace", ""))
	if speaker_label:
		speaker_label.text = str(beat.get("speaker", ""))
		speaker_label.add_theme_color_override("font_color", accent.lightened(0.28))
	if beat_progress_label:
		beat_progress_label.text = "TRACE %d / %d" % [_beat_index + 1, COLD_OPEN_BEATS.size()]

	if speaker_avatar:
		var char_id: String = str(beat.get("character", "system"))
		var emo: String = str(beat.get("emotion", "normal"))
		if char_id == "system":
			speaker_avatar.texture = ICON_ALERT
		else:
			var tex: Texture2D = EmotionAvatarClass.get_emotion_texture(char_id, emo)
			speaker_avatar.texture = tex if tex else ICON_ALERT

	_style_dialogue_card(accent)

	var text_str: String = str(beat.get("text", ""))
	_is_typing = true
	if suspense_text_label:
		suspense_text_label.text = text_str
		suspense_text_label.visible_ratio = 0.0

		var speed_mult: float = 1.0
		var gs = get_node_or_null("/root/GlobalSettings")
		if gs and "text_speed_multiplier" in gs:
			speed_mult = float(gs.text_speed_multiplier)

		if speed_mult <= 0.0:
			suspense_text_label.visible_ratio = 1.0
			_finish_typing_current_beat()
		else:
			var duration: float = clampf(float(text_str.length()) * 0.026 * speed_mult, 0.15, 2.5)
			if _type_tween and _type_tween.is_valid():
				_type_tween.kill()
			_type_tween = create_tween()
			_type_tween.tween_property(suspense_text_label, "visible_ratio", 1.0, duration)
			_type_tween.finished.connect(_finish_typing_current_beat)
			_play_blip(980.0 if _beat_index == 0 else (760.0 if _beat_index == 1 else 620.0), 0.07)

	beat_started.emit(_beat_index, str(beat.get("speaker", "")), text_str)

func _finish_typing_current_beat() -> void:
	_is_typing = false
	beat_completed.emit(_beat_index)

func _start_rewind_sequence() -> void:
	if _is_rewinding or _is_finished:
		return
	_is_rewinding = true
	_is_typing = false
	rewind_started.emit()

	if dialogue_card:
		dialogue_card.visible = false
	if rewind_panel:
		rewind_panel.visible = true
	if mystery_headline_label:
		mystery_headline_label.text = "กำลังย้อนเวลาไปยังจุดเริ่มต้นของเหตุการณ์..."
	_base_timestamp = "TIMELINE REWIND // -02:40:00"
	if timestamp_label:
		timestamp_label.text = _base_timestamp
		timestamp_label.add_theme_color_override("font_color", Color(0.45, 0.85, 1.0, 1.0))
	if beat_progress_label:
		beat_progress_label.text = "<< REWIND"
	if rewind_clock_label:
		rewind_clock_label.text = "21:30 น."
		rewind_clock_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.38, 1.0))
	if rewind_status_label:
		rewind_status_label.text = "⏪ ย้อนรอยเหตุการณ์: 3 ชั่วโมงก่อนหน้า"

	_play_rewind_whoosh()

	if _rewind_tween and _rewind_tween.is_valid():
		_rewind_tween.kill()
	_rewind_tween = create_tween()
	_rewind_tween.tween_interval(0.45)
	_rewind_tween.tween_callback(func() -> void:
		if rewind_clock_label:
			rewind_clock_label.text = "20:15 น."
			rewind_clock_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.36, 1.0))
		if rewind_status_label:
			rewind_status_label.text = "⏪ กำลังย้อนกลับไปก่อนไฟล์ถูกล็อก..."
		_play_blip(540.0, 0.06)
	)
	_rewind_tween.tween_interval(0.50)
	_rewind_tween.tween_callback(func() -> void:
		if rewind_clock_label:
			rewind_clock_label.text = "18:50 น."
			rewind_clock_label.add_theme_color_override("font_color", Color(0.52, 0.84, 1.0, 1.0))
		if rewind_status_label:
			rewind_status_label.text = "ห้องนอนของเมย์ • ก่อนเกิดเหตุ 3 ชั่วโมง"
		_play_blip(420.0, 0.08)
	)
	_rewind_tween.tween_interval(0.65)
	_rewind_tween.tween_callback(_complete_rewind)

func _complete_rewind() -> void:
	if _is_finished:
		return
	_is_finished = true
	_is_rewinding = false
	stop_cold_open()
	cold_open_finished.emit()

func _kill_active_tweens() -> void:
	if _type_tween and _type_tween.is_valid():
		_type_tween.kill()
	if _rewind_tween and _rewind_tween.is_valid():
		_rewind_tween.kill()

func _style_dialogue_card(accent: Color) -> void:
	if not dialogue_card:
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.055, 0.075, 0.135, 0.96)
	sb.border_width_left = 3
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = accent
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 12.0
	sb.content_margin_bottom = 12.0
	dialogue_card.add_theme_stylebox_override("panel", sb)

func _glitch_string(src: String) -> String:
	if src.length() < 6:
		return src
	var glitch_chars := ["#", "%", "@", "!", "0", "X"]
	var idx: int = randi() % mini(src.length(), 18)
	return src.substr(0, idx) + glitch_chars[randi() % glitch_chars.size()] + src.substr(idx + 1)

# --- Procedural Audio ---
func _generate_drone_stream() -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = 22050
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	var sample_count: int = 22050 * 2
	var data := PackedByteArray()
	data.resize(sample_count)
	for i in range(sample_count):
		var t: float = float(i) / 22050.0
		var lfo: float = 0.65 + 0.35 * sin(2.0 * PI * 0.5 * t)
		var wave: float = (
			sin(2.0 * PI * 55.0 * t) * 0.55
			+ sin(2.0 * PI * 82.41 * t) * 0.25
			+ sin(2.0 * PI * 110.0 * t) * 0.15
		) * lfo
		data[i] = int(clampf(128.0 + wave * 42.0, 0.0, 255.0))
	wav.data = data
	wav.loop_begin = 0
	wav.loop_end = sample_count
	return wav

func _generate_heartbeat_stream() -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = 22050
	var sample_count: int = int(22050 * 0.42)
	var data := PackedByteArray()
	data.resize(sample_count)
	for i in range(sample_count):
		var t: float = float(i) / 22050.0
		var pulse1: float = exp(-t * 24.0) * sin(2.0 * PI * 58.0 * t)
		var dt2: float = maxf(0.0, t - 0.16)
		var pulse2: float = (exp(-dt2 * 28.0) * sin(2.0 * PI * 48.0 * dt2)) if t >= 0.16 else 0.0
		var wave: float = pulse1 * 0.85 + pulse2 * 0.65
		data[i] = int(clampf(128.0 + wave * 68.0, 0.0, 255.0))
	wav.data = data
	return wav

func _play_blip(freq: float, duration: float) -> void:
	if not _sfx_player:
		return
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = 22050
	var sample_count: int = int(22050 * duration)
	var data := PackedByteArray()
	data.resize(sample_count)
	for i in range(sample_count):
		var t: float = float(i) / 22050.0
		var env: float = 1.0 - (float(i) / float(sample_count))
		var wave: float = sin(2.0 * PI * freq * t) * env
		data[i] = int(clampf(128.0 + wave * 42.0, 0.0, 255.0))
	wav.data = data
	_sfx_player.stream = wav
	_sfx_player.play()

func _play_rewind_whoosh() -> void:
	if not _sfx_player:
		return
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = 22050
	var sample_count: int = int(22050 * 0.55)
	var data := PackedByteArray()
	data.resize(sample_count)
	var phase: float = 0.0
	for i in range(sample_count):
		var p: float = float(i) / float(sample_count)
		var freq: float = lerpf(560.0, 110.0, p)
		phase += 2.0 * PI * freq / 22050.0
		var env: float = sin(PI * p)
		var wave: float = sin(phase) * env
		data[i] = int(clampf(128.0 + wave * 52.0, 0.0, 255.0))
	wav.data = data
	_sfx_player.stream = wav
	_sfx_player.play()
