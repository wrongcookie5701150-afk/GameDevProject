class_name Cutscene01Intro extends Node2D

## Act 0 & Act 1A Cutscene (v2.0 Upgrade):
## 1. COLD_OPEN (21:30 น.): Epic cyber-thriller ColdOpenIntro overlay (system trace, May panic, March triage, 21:30 -> 20:15 -> 18:50 rewind).
## 2. INTRO_CHILL -> INCOMING_CALL -> DIALOGUE (18:50 น.): May relaxes on bed, Mesa calls urging report before deadline.
## 3. WALK_TO_DESK (18:54 น.): May gets off bed and walks across bedroom (98, 280) -> right -> up to Desktop PC.
## 4. FLASHBACK_WORK (18:55 -> 19:03 น.): Real desktop_screen.tscn + ms_word.tscn with VirtualMouseCursor:
##    - 18:55: GG Disk -> highlight Wi-Fi & Auto-Sync -> Download 'งานกลุ่ม'
##    - 18:58: DownloadedFolder -> double-click Report_Final.docx (from mesasohot.sukj@universcity.example)
##    - 19:00: MsWord -> Enable Macro -> auto-type & format report -> Save
##    - 19:02-19:03: Red glitch -> MsWord locks/closes -> ReadMe_to_recovery.txt pops open -> files flip [LOCKED!] ->
##      Cloud Sync & Network Danger Banner (12%..38%..64%) + May gasps in shock!
## 5. FLASHBACK_STUNNED (2.5s): Dark bedroom glowing red/blue monitor on May -> Scene_02_Tutorial.tscn.

signal cutscene_started
signal incoming_call_started
signal call_answered
signal dialogue_line_started(speaker: String, text: String)
signal dialogue_line_completed(index: int)
signal dialogue_finished
signal cutscene_completed

const SCENE_02_TUTORIAL_PATH: String = "res://scenes/scene_02_tutorial/Scene_02_Tutorial.tscn"
const DESKTOP_SCREEN_SCENE: PackedScene = preload("res://ui/os_simulation/desktop_screen.tscn")
const PLAYER_SCENE: PackedScene = preload("res://scenes/initial/player/Player.tscn")
const PLAYER_WALK_SCALE: Vector2 = Vector2(3.642857, 3.642857)
const ICON_TXT: Texture2D = preload("res://assets/Icon32x32/txt.png")
const ICON_WARN: Texture2D = preload("res://assets/Icon32x32/warning.png")
const FONT_THAI: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")
const FONT_THAI_REG: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Regular.ttf")
const FONT_THAI_BOLD: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Bold.ttf")
const FONT_MONO: FontFile = preload("res://assets/fonts/Share_Tech_Mono/ShareTechMono-Regular.ttf")

const DIALOGUE_SEQUENCE: Array[Dictionary] = [
	{
		"speaker": "เมษา (โทรศัพท์)",
		"sub_name": "เมษา (โทรศัพท์)",
		"character": "mesa",
		"emotion": "normal",
		"text": "เมย์ เธอยังไม่ได้ส่งงานเลยนะ พรุ่งนี้จะเดดไลน์แล้ว",
		"expression": "serious"
	},
	{
		"speaker": "เมย์",
		"sub_name": "เมย์",
		"character": "may",
		"emotion": "shock",
		"text": "โอ๊ะ ! ลืมดูเวลาเลย",
		"expression": "surprised"
	},
	{
		"speaker": "เมษา (โทรศัพท์)",
		"sub_name": "เมษา (โทรศัพท์)",
		"character": "mesa",
		"emotion": "tired",
		"text": "ฉันส่งไฟล์ร่างล่าสุดใน GG Disk ให้แล้วนะ รีบปั่นให้เสร็จคืนนี้เลย",
		"expression": "serious"
	},
	{
		"speaker": "เมย์",
		"sub_name": "เมย์",
		"character": "may",
		"emotion": "tire",
		"text": "เดี๋ยวส่งไป~ ลุกไปเปิดคอมทำงานเลยละกัน",
		"expression": "sigh"
	}
]

const COLD_OPEN_DIALOGUE: Array[Dictionary] = [
	{
		"speaker": "พี่มาร์ช",
		"character": "march",
		"emotion": "normal",
		"text": "ฮัลโหลครับ"
	},
	{
		"speaker": "เมย์",
		"character": "may",
		"emotion": "shout",
		"text": "พี่มาร์ช!! คอมหนูอยู่ๆ ก็กดเข้าไฟล์ไม่ได้เลยค่ะ"
	},
	{
		"speaker": "พี่มาร์ช",
		"character": "march",
		"emotion": "confuse",
		"text": "ยังไงนะ ขออีกทีนึง"
	},
	{
		"speaker": "เมย์",
		"character": "may",
		"emotion": "tire",
		"text": "คือแบบนี้ค่ะ ตอน 6 โมง ..."
	}
]

const SFX_MOUSE_CLICK_PATH: String = "res://assets/audio/sfx/mouse_click.ogg"
const SFX_PHONE_OUTGOING_PATH: String = "res://assets/audio/sfx/phone_outgoing_ringback.wav"
const SFX_PHONE_INCOMING_PATH: String = "res://assets/audio/sfx/phone_incoming_marimba.wav"
const SFX_KEY_SPACE_PATH: String = "res://assets/audio/sfx/key_space.ogg"
const SFX_KEY_ENTER_PATH: String = "res://assets/audio/sfx/key_enter.ogg"
const SFX_KEY_TYPE_PATHS: Array[String] = [
	"res://assets/audio/sfx/key_type_1.ogg",
	"res://assets/audio/sfx/key_type_2.ogg",
	"res://assets/audio/sfx/key_type_3.ogg",
	"res://assets/audio/sfx/key_type_4.ogg",
	"res://assets/audio/sfx/key_type_5.ogg",
	"res://assets/audio/sfx/key_type_6.ogg"
]

const MAY_GASP_TEXT: String = "แย่แล้ว!! ไฟล์รายงานโดนล็อกหมดเลย แถม Wi-Fi ก็ยังต่ออยู่ด้วย! ต้องรีบหาทางทำอะไรสักอย่างเดี๋ยวนี้!"

enum State {
	COLD_OPEN,
	INTRO_CHILL,
	INCOMING_CALL,
	DIALOGUE,
	WALK_TO_DESK,
	FLASHBACK_WORK,
	FLASHBACK_STUNNED,
	TRANSITION
}

var current_state: State = State.COLD_OPEN
var state_timer: float = 0.0

# Audio Players
var bgm_player: AudioStreamPlayer
var outgoing_call_player: AudioStreamPlayer
var ringtone_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer
var click_sfx_player: AudioStreamPlayer
var typewriter_player: AudioStreamPlayer
var _mouse_click_stream: AudioStream = null
var _key_type_streams: Array[AudioStream] = []
var _key_space_stream: AudioStream = null
var _key_enter_stream: AudioStream = null
var _key_stroke_counter: int = 0

# Scene Characters & Mood Visuals
var may_node: Node2D
var may_sprite: Sprite2D
var may_walk_sprite: AnimatedSprite2D
var music_notes_container: Node2D
var music_note_timer: float = 0.0
var surprise_badge: Label
var room_modulate: CanvasModulate
var _desk_face_glow: Polygon2D

# Core UI Nodes
var canvas_layer: CanvasLayer
var scene_dialogue_layer: CanvasLayer
var dialogue_rtl: RichTextLabel
var _cold_open_overlay: CanvasLayer
var _calling_state: Control
var _calling_dots: Array[Control] = []
var _active_wave_state: Control
var _wave_bars: Array[Control] = []
var _rewind_card: Control
var _rewind_card_layer: Control
var _dialogue_continue_sprite: Sprite2D = null
var fade_overlay: ColorRect
var time_badge_pill: PanelContainer
var time_badge_label: Label
var skip_hint_label: Label
var _red_flash_overlay: ColorRect

# Dialogue State
var _active_sequence: Array[Dictionary] = []
var current_dialogue_idx: int = -1
var is_typing: bool = false
var typewriter_tween: Tween
var _cold_open_phase: int = 0 # 0=ringing, 1=4-line March call, 2=brief 18:50 rewind card
var _cold_open_line_idx: int = -1
var _cursor_arc_sign: float = 1.0

# Walk State
var _walk_tween: Tween
var _walk_step_timer: float = 0.0
var _walk_step_toggle: bool = false
var _walk_is_moving: bool = false

# Monitor Flashback (Real Desktop + MS Word + Virtual Mouse)
var _monitor_overlay: Control
var _monitor_bezel: PanelContainer
var _scaled_desktop_root: Control
var _desktop_instance: DesktopScreenController
var _virtual_cursor: Control
var _click_ripple: Panel
var _gg_autosync_pill: PanelContainer
var _tray_highlight_box: Panel
var _word_paper_scroll: ScrollContainer
var _word_paper_rtl: RichTextLabel
var _ransom_notepad: PanelContainer
var _cloud_danger_banner: PanelContainer
var _cloud_danger_label: Label
var _cloud_danger_bar: ProgressBar
var _screen_glitch_rect: ColorRect
var _word_title_label: Label
var _word_status_label: Label
var _word_count_label: Label

var _work_beat_idx: int = -1
var _beat_token: int = 0
var _beat_tween: Tween
var _type_char_timer: float = 0.0
var _word_typing_active: bool = false
var _stunned_pulse_timer: float = 0.0
var _stunned_red_phase: bool = true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	if has_node("/root/GlobalSettings"):
		if GlobalSettings.has_method("unlock_story_scene"):
			GlobalSettings.unlock_story_scene(1)
		if GlobalSettings.has_method("stop_bgm"):
			GlobalSettings.stop_bgm(0.2)
		GlobalSettings.preload_scene_async(SCENE_02_TUTORIAL_PATH)

	_hide_non_flashback_props()
	_setup_audio_players()
	_setup_may_visuals()
	_setup_ui()
	_start_cold_open()

func _get_room_root() -> Node:
	var r := get_node_or_null("Room")
	return r if r else get_node_or_null("Map")

func _hide_non_flashback_props() -> void:
	var room_root := _get_room_root()
	if not room_root:
		return
	var io_root := room_root.get_node_or_null("InteractObject")
	if io_root:
		for prop_name: String in ["EVDrive", "Notebook"]:
			var prop := io_root.get_node_or_null(prop_name)
			if prop and prop is CanvasItem:
				prop.hide()
	room_modulate = get_node_or_null("RoomMoodModulate") as CanvasModulate
	if not room_modulate and room_root:
		room_modulate = room_root.get_node_or_null("RoomMoodModulate") as CanvasModulate

func _apply_scene_mood(mood: String) -> void:
	var tint := Color(0.24, 0.30, 0.48, 1.0)
	if mood == "evening_warm":
		tint = Color(0.28, 0.32, 0.50, 1.0)
	elif mood == "dark_room_pc":
		tint = Color(0.15, 0.20, 0.36, 1.0)
	elif mood == "incident_red":
		tint = Color(0.34, 0.14, 0.22, 1.0)
	if room_modulate:
		var tw := create_tween()
		tw.tween_property(room_modulate, "color", tint, 0.45)

	var room_root := _get_room_root()
	var desk_light := room_root.get_node_or_null("Lighting/DesktopLight") as PointLight2D if room_root else null
	var lamp_light := room_root.get_node_or_null("Lighting/LampLight") as PointLight2D if room_root else null
	var win_light := room_root.get_node_or_null("Lighting/WindowLight") as PointLight2D if room_root else null
	if desk_light:
		if mood == "dark_room_pc":
			desk_light.color = Color(0.46, 0.84, 1.0, 1.0)
			desk_light.energy = 1.85
		elif mood == "incident_red":
			desk_light.color = Color(1.0, 0.26, 0.30, 1.0)
			desk_light.energy = 1.75
		else:
			desk_light.color = Color(0.48, 0.80, 1.0, 1.0)
			desk_light.energy = 0.95
	if lamp_light:
		lamp_light.color = Color(0.76, 0.80, 0.96, 1.0)
		lamp_light.energy = 0.08 if (mood == "dark_room_pc" or mood == "incident_red") else 0.42
	if win_light:
		win_light.color = Color(0.34, 0.56, 0.98, 1.0)
		win_light.energy = 0.40 if (mood == "dark_room_pc" or mood == "incident_red") else 0.72
	if _desk_face_glow:
		_desk_face_glow.visible = (mood == "dark_room_pc" or mood == "incident_red")
		_desk_face_glow.color = Color(1.0, 0.22, 0.28, 0.30) if mood == "incident_red" else Color(0.46, 0.86, 1.0, 0.26)

func _load_looping_wav(res_path: String) -> AudioStream:
	var stream: AudioStream = null
	if ResourceLoader.exists(res_path):
		stream = load(res_path) as AudioStream
	if stream == null and not OS.has_feature("web"):
		var abs_path: String = ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_path):
			stream = AudioStreamWAV.load_from_file(abs_path)
	# Only set manual loop bounds on uncompressed PCM WAVs; compressed (QOA/IMA-ADPCM) loops via finished signal
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		if wav.format == AudioStreamWAV.FORMAT_16_BITS and wav.data.size() > 0:
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = int(wav.data.size() / 2)
	return stream


func _setup_audio_players() -> void:
	bgm_player = AudioStreamPlayer.new()
	bgm_player.name = "BgmPlayer"
	bgm_player.bus = "BGM"
	bgm_player.volume_db = -12.0
	bgm_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(bgm_player)

	outgoing_call_player = AudioStreamPlayer.new()
	outgoing_call_player.name = "OutgoingCallPlayer"
	outgoing_call_player.bus = "SFX"
	outgoing_call_player.volume_db = 4.0
	outgoing_call_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	outgoing_call_player.stream = _load_looping_wav(SFX_PHONE_OUTGOING_PATH)
	outgoing_call_player.finished.connect(func() -> void:
		if current_state == State.COLD_OPEN and _cold_open_phase == 0 and is_instance_valid(outgoing_call_player):
			outgoing_call_player.play()
	)
	add_child(outgoing_call_player)

	ringtone_player = AudioStreamPlayer.new()
	ringtone_player.name = "RingtonePlayer"
	ringtone_player.bus = "SFX"
	ringtone_player.volume_db = 4.0
	ringtone_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	var ring_stream: AudioStream = _load_looping_wav(SFX_PHONE_INCOMING_PATH)
	if ring_stream != null:
		ringtone_player.stream = ring_stream
	ringtone_player.finished.connect(func() -> void:
		if current_state == State.INCOMING_CALL and is_instance_valid(ringtone_player):
			ringtone_player.play()
	)
	add_child(ringtone_player)

	sfx_player = AudioStreamPlayer.new()
	sfx_player.name = "SfxPlayer"
	sfx_player.bus = "SFX"
	sfx_player.volume_db = -6.0
	sfx_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(sfx_player)

	click_sfx_player = AudioStreamPlayer.new()
	click_sfx_player.name = "ClickSfxPlayer"
	click_sfx_player.bus = "SFX"
	click_sfx_player.volume_db = -4.0
	click_sfx_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	if ResourceLoader.exists(SFX_MOUSE_CLICK_PATH):
		_mouse_click_stream = load(SFX_MOUSE_CLICK_PATH) as AudioStream
	click_sfx_player.stream = _mouse_click_stream
	add_child(click_sfx_player)

	_key_type_streams.clear()
	for kp in SFX_KEY_TYPE_PATHS:
		if ResourceLoader.exists(kp):
			var st := load(kp) as AudioStream
			if st:
				_key_type_streams.append(st)
	if ResourceLoader.exists(SFX_KEY_SPACE_PATH):
		_key_space_stream = load(SFX_KEY_SPACE_PATH) as AudioStream
	if ResourceLoader.exists(SFX_KEY_ENTER_PATH):
		_key_enter_stream = load(SFX_KEY_ENTER_PATH) as AudioStream

	typewriter_player = AudioStreamPlayer.new()
	typewriter_player.name = "TypewriterPlayer"
	typewriter_player.bus = "SFX"
	typewriter_player.volume_db = -8.0
	typewriter_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	typewriter_player.stream = _key_type_streams[0] if not _key_type_streams.is_empty() else _generate_typewriter_click()
	add_child(typewriter_player)

func _play_mouse_click_sfx() -> void:
	if click_sfx_player and _mouse_click_stream:
		click_sfx_player.pitch_scale = randf_range(0.95, 1.06)
		click_sfx_player.play()
	else:
		_play_beep(960.0, 0.04)

func _play_keyboard_key_sfx(is_space: bool = false, is_enter: bool = false) -> void:
	if not typewriter_player:
		return
	var chosen: AudioStream = null
	if is_enter and _key_enter_stream:
		chosen = _key_enter_stream
	elif is_space and _key_space_stream:
		chosen = _key_space_stream
	elif not _key_type_streams.is_empty():
		chosen = _key_type_streams[randi() % _key_type_streams.size()]
	if chosen:
		typewriter_player.stream = chosen
	typewriter_player.pitch_scale = randf_range(0.94, 1.07)
	typewriter_player.play()

func _setup_may_visuals() -> void:
	may_node = get_node_or_null("MayOnBed")
	if not may_node:
		may_node = Node2D.new()
		may_node.name = "MayOnBed"
		may_node.z_index = 5
		add_child(may_node)

	var room_root := _get_room_root()
	var bed_node := room_root.get_node_or_null("InteractObject/Bed") as Node2D if room_root else null
	if bed_node:
		may_node.global_position = bed_node.global_position + Vector2(2.0, -4.0)
	else:
		may_node.position = Vector2(98.0, 280.0)
	may_node.scale = Vector2(2.0, 2.0)

	may_sprite = may_node.get_node_or_null("Sprite") as Sprite2D
	if not may_sprite:
		may_sprite = Sprite2D.new()
		may_sprite.name = "Sprite"
		may_node.add_child(may_sprite)

	may_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var lying_path := "res://assets/sprite/may_bed_lying.png"
	if ResourceLoader.exists(lying_path):
		may_sprite.texture = load(lying_path)
		may_sprite.hframes = 5
		may_sprite.frame = 0

	surprise_badge = may_node.get_node_or_null("SurpriseBadge") as Label
	if not surprise_badge:
		surprise_badge = Label.new()
		surprise_badge.name = "SurpriseBadge"
		surprise_badge.text = "!"
		surprise_badge.add_theme_font_size_override("font_size", 14)
		surprise_badge.add_theme_color_override("font_color", Color(1.0, 0.2, 0.2, 1.0))
		surprise_badge.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
		surprise_badge.add_theme_constant_override("shadow_offset_x", 1)
		surprise_badge.add_theme_constant_override("shadow_offset_y", 1)
		surprise_badge.position = Vector2(8, -26)
		surprise_badge.visible = false
		may_node.add_child(surprise_badge)

	music_notes_container = may_node.get_node_or_null("MusicNotes") as Node2D
	if not music_notes_container:
		music_notes_container = Node2D.new()
		music_notes_container.name = "MusicNotes"
		music_notes_container.position = Vector2(0, -10)
		may_node.add_child(music_notes_container)

	# Animated walk sprite for May walking from bed to computer desk
	may_walk_sprite = get_node_or_null("MayWalkSprite") as AnimatedSprite2D
	if not may_walk_sprite:
		may_walk_sprite = AnimatedSprite2D.new()
		may_walk_sprite.name = "MayWalkSprite"
		may_walk_sprite.z_index = 6
		may_walk_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(may_walk_sprite)
	may_walk_sprite.scale = PLAYER_WALK_SCALE
	may_walk_sprite.visible = false
	may_walk_sprite.sprite_frames = _load_player_sprite_frames()

	var desk_light_node := room_root.get_node_or_null("Lighting/DesktopLight") as Node2D if room_root else null
	var desk_node := room_root.get_node_or_null("InteractObject/Desktop") as Node2D if room_root else null
	_desk_face_glow = Polygon2D.new()
	_desk_face_glow.name = "MonitorFaceGlow"
	_desk_face_glow.z_index = 7
	_desk_face_glow.visible = false
	_desk_face_glow.color = Color(0.48, 0.86, 1.0, 0.26)
	if desk_light_node:
		_desk_face_glow.global_position = desk_light_node.global_position
	elif desk_node:
		_desk_face_glow.global_position = desk_node.global_position + Vector2(0.0, -7.0)
	else:
		_desk_face_glow.position = Vector2(204.0, 96.0)
	_desk_face_glow.polygon = PackedVector2Array([
		Vector2(-18, 0),
		Vector2(18, 0),
		Vector2(40, 64),
		Vector2(-40, 64)
	])
	add_child(_desk_face_glow)

func _load_player_sprite_frames() -> SpriteFrames:
	var temp_player: Node = PLAYER_SCENE.instantiate()
	var frames: SpriteFrames = null
	if temp_player:
		var anim := temp_player.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if anim and anim.sprite_frames:
			frames = anim.sprite_frames.duplicate() as SpriteFrames
		temp_player.free()
	return frames

func _get_desk_stand_position() -> Vector2:
	var room_root := _get_room_root()
	var desk_node := room_root.get_node_or_null("InteractObject/Desktop") as Node2D if room_root else null
	if desk_node:
		return desk_node.global_position + Vector2(0.0, 56.0)
	return Vector2(408.0, 262.0)

func _setup_ui() -> void:
	canvas_layer = get_node_or_null("CanvasLayer") as CanvasLayer
	if not canvas_layer:
		canvas_layer = CanvasLayer.new()
		canvas_layer.name = "CanvasLayer"
		canvas_layer.layer = 10
		add_child(canvas_layer)

	_build_monitor_flashback_overlay()
	_build_time_badge()

	scene_dialogue_layer = get_node_or_null("Dialogue_Box") as CanvasLayer
	if scene_dialogue_layer:
		scene_dialogue_layer.layer = 20
		scene_dialogue_layer.visible = false
		dialogue_rtl = Playground.get_dialogue_rich_text(scene_dialogue_layer)
		var bg_panel := scene_dialogue_layer.get_node_or_null("background") as Control
		if bg_panel:
			bg_panel.mouse_filter = Control.MOUSE_FILTER_STOP
			if not bg_panel.gui_input.is_connected(_on_dialogue_box_gui_input):
				bg_panel.gui_input.connect(_on_dialogue_box_gui_input)
		var cont_node := scene_dialogue_layer.find_child("ContinueText", true, false)
		if cont_node:
			for child in cont_node.get_children():
				if child is Sprite2D:
					_dialogue_continue_sprite = child as Sprite2D
					break

	_cold_open_overlay = get_node_or_null("ColdOpenOverlay") as CanvasLayer
	if _cold_open_overlay:
		_cold_open_overlay.visible = false
		_calling_state = _cold_open_overlay.find_child("CallingState", true, false) as Control
		_active_wave_state = _cold_open_overlay.find_child("ActiveWaveState", true, false) as Control
		_rewind_card = _cold_open_overlay.find_child("RewindCard", true, false) as Control
		_calling_dots.clear()
		for i in range(1, 4):
			var d := _cold_open_overlay.find_child("Dot%d" % i, true, false) as Control
			if d:
				_calling_dots.append(d)
		_wave_bars.clear()
		for i in range(1, 10):
			var wb := _cold_open_overlay.find_child("WaveBar%d" % i, true, false) as Control
			if wb:
				_wave_bars.append(wb)

	_rewind_card_layer = null

	_red_flash_overlay = ColorRect.new()
	_red_flash_overlay.name = "IncidentFlashOverlay"
	_red_flash_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_red_flash_overlay.color = Color(0.88, 0.08, 0.12, 0.0)
	_red_flash_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas_layer.add_child(_red_flash_overlay)

	fade_overlay = ColorRect.new()
	fade_overlay.name = "FadeOverlay"
	fade_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_overlay.color = Color(0, 0, 0, 1.0)
	fade_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas_layer.add_child(fade_overlay)

	var in_tween := create_tween()
	in_tween.tween_property(fade_overlay, "color:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE)

func _build_time_badge() -> void:
	time_badge_pill = PanelContainer.new()
	time_badge_pill.name = "TimeBadgePill"
	time_badge_pill.anchor_left = 0.0
	time_badge_pill.anchor_top = 0.0
	time_badge_pill.offset_left = 18.0
	time_badge_pill.offset_top = 10.0
	time_badge_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.09, 0.16, 0.90)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color(0.42, 0.70, 0.98, 0.85)
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	time_badge_pill.add_theme_stylebox_override("panel", sb)
	canvas_layer.add_child(time_badge_pill)

	time_badge_label = Label.new()
	time_badge_label.text = "ปัจจุบัน - 21:30 น."
	time_badge_label.add_theme_font_override("font", FONT_THAI_BOLD)
	time_badge_label.add_theme_font_size_override("font_size", 12)
	time_badge_label.add_theme_color_override("font_color", Color(0.94, 0.97, 1.0, 1.0))
	time_badge_pill.add_child(time_badge_label)

	skip_hint_label = Label.new()
	skip_hint_label.name = "CutsceneHintLabel"
	skip_hint_label.anchor_left = 1.0
	skip_hint_label.anchor_right = 1.0
	skip_hint_label.anchor_top = 0.0
	skip_hint_label.offset_left = -280.0
	skip_hint_label.offset_right = -18.0
	skip_hint_label.offset_top = 12.0
	skip_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	skip_hint_label.text = "[Space] ดำเนินการต่อ  |  [Tab] ข้ามไปห้องนอน"
	skip_hint_label.add_theme_font_override("font", FONT_THAI_REG)
	skip_hint_label.add_theme_font_size_override("font_size", 11)
	skip_hint_label.add_theme_color_override("font_color", Color(0.88, 0.92, 0.98, 0.85))
	skip_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas_layer.add_child(skip_hint_label)

func _build_monitor_flashback_overlay() -> void:
	_monitor_overlay = Control.new()
	_monitor_overlay.name = "MonitorFlashbackOverlay"
	_monitor_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_monitor_overlay.visible = false
	_monitor_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas_layer.add_child(_monitor_overlay)

	var dim_bg := ColorRect.new()
	dim_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim_bg.color = Color(0.015, 0.022, 0.048, 0.88)
	dim_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_monitor_overlay.add_child(dim_bg)

	# 818.4 x 465.6 monitor bezel housing native 960x540 desktop scaled by 0.84
	_monitor_bezel = PanelContainer.new()
	_monitor_bezel.name = "MonitorBezel"
	_monitor_bezel.position = Vector2(71.0, 42.0)
	_monitor_bezel.size = Vector2(818.0, 466.0)
	_monitor_bezel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bezel_sb := StyleBoxFlat.new()
	bezel_sb.bg_color = Color(0.05, 0.07, 0.11, 1.0)
	bezel_sb.border_width_left = 6
	bezel_sb.border_width_top = 6
	bezel_sb.border_width_right = 6
	bezel_sb.border_width_bottom = 6
	bezel_sb.border_color = Color(0.15, 0.20, 0.30, 1.0)
	bezel_sb.corner_radius_top_left = 10
	bezel_sb.corner_radius_top_right = 10
	bezel_sb.corner_radius_bottom_left = 10
	bezel_sb.corner_radius_bottom_right = 10
	bezel_sb.content_margin_left = 6.0
	bezel_sb.content_margin_top = 6.0
	bezel_sb.content_margin_right = 6.0
	bezel_sb.content_margin_bottom = 6.0
	bezel_sb.shadow_size = 24
	bezel_sb.shadow_color = Color(0.16, 0.56, 0.96, 0.34)
	_monitor_bezel.add_theme_stylebox_override("panel", bezel_sb)
	_monitor_overlay.add_child(_monitor_bezel)

	var screen_clip := Control.new()
	screen_clip.name = "ScreenClipHost"
	screen_clip.clip_contents = true
	screen_clip.custom_minimum_size = Vector2(806.4, 453.6)
	screen_clip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	screen_clip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	screen_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_monitor_bezel.add_child(screen_clip)

	_scaled_desktop_root = Control.new()
	_scaled_desktop_root.name = "ScaledDesktopRoot"
	_scaled_desktop_root.position = Vector2.ZERO
	_scaled_desktop_root.size = Vector2(960.0, 540.0)
	_scaled_desktop_root.scale = Vector2(0.84, 0.84)
	_scaled_desktop_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_clip.add_child(_scaled_desktop_root)

	# Instantiate real desktop_screen.tscn (disable player input during cutscene)
	_desktop_instance = DESKTOP_SCREEN_SCENE.instantiate() as DesktopScreenController
	_desktop_instance.name = "CutsceneDesktopScreen"
	_desktop_instance.visible = false
	_scaled_desktop_root.add_child(_desktop_instance)
	_desktop_instance.set_process_input(false)
	_desktop_instance.set_process_unhandled_input(false)

	# Prevent Scene_02 telemetry & Pre-test quiz during Scene 1 cutscene
	if _desktop_instance.gg_disk_window:
		var gg := _desktop_instance.gg_disk_window
		if gg.has_signal("folder_downloaded") and gg.is_connected("folder_downloaded", Callable(_desktop_instance, "_on_folder_downloaded_from_disk")):
			gg.disconnect("folder_downloaded", Callable(_desktop_instance, "_on_folder_downloaded_from_disk"))
		_customize_gg_disk_for_cutscene(gg)

	if _desktop_instance.downloaded_folder_window:
		var df := _desktop_instance.downloaded_folder_window
		if df.has_signal("file_opened") and df.is_connected("file_opened", Callable(_desktop_instance, "_on_file_opened_from_folder")):
			df.disconnect("file_opened", Callable(_desktop_instance, "_on_file_opened_from_folder"))
		_customize_folder_for_cutscene(df)

	if _desktop_instance.ms_word_window:
		_customize_ms_word_for_cutscene(_desktop_instance.ms_word_window)

	# Input blocker over desktop_screen so player cannot interact manually
	var input_shield := Control.new()
	input_shield.name = "DesktopInputShield"
	input_shield.set_anchors_preset(Control.PRESET_FULL_RECT)
	input_shield.z_index = 35
	input_shield.mouse_filter = Control.MOUSE_FILTER_STOP
	input_shield.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_handle_advance_input()
	)
	_scaled_desktop_root.add_child(input_shield)

	# Tray highlight box (for Wi-Fi & Auto-Sync callout)
	_tray_highlight_box = Panel.new()
	_tray_highlight_box.name = "TrayHighlightBox"
	_tray_highlight_box.visible = false
	_tray_highlight_box.z_index = 40
	_tray_highlight_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var th_sb := StyleBoxFlat.new()
	th_sb.bg_color = Color(0.18, 0.72, 1.0, 0.14)
	th_sb.border_width_left = 2
	th_sb.border_width_top = 2
	th_sb.border_width_right = 2
	th_sb.border_width_bottom = 2
	th_sb.border_color = Color(0.24, 0.86, 1.0, 1.0)
	th_sb.corner_radius_top_left = 6
	th_sb.corner_radius_top_right = 6
	th_sb.corner_radius_bottom_left = 6
	th_sb.corner_radius_bottom_right = 6
	_tray_highlight_box.add_theme_stylebox_override("panel", th_sb)
	_scaled_desktop_root.add_child(_tray_highlight_box)

	_build_ransom_notepad_overlay()
	_build_cloud_danger_banner()

	_screen_glitch_rect = ColorRect.new()
	_screen_glitch_rect.name = "ScreenGlitchRect"
	_screen_glitch_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen_glitch_rect.z_index = 48
	_screen_glitch_rect.visible = false
	_screen_glitch_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_glitch_rect.color = Color(0.92, 0.10, 0.14, 0.35)
	_scaled_desktop_root.add_child(_screen_glitch_rect)

	_build_virtual_mouse_cursor()

func _customize_gg_disk_for_cutscene(gg: Control) -> void:
	var title_lbl := gg.find_child("Label", true, false) as Label
	if title_lbl:
		title_lbl.text = "(GG Disk) แชร์กับฉัน / งานกลุ่ม"
	var rep_card := gg.find_child("PanelContainer", true, false) as Control
	if rep_card:
		var fn := rep_card.find_child("FileName", true, false) as Label
		if fn:
			fn.text = "Report_Final.docx"
	var pp_card := gg.find_child("PanelContainer2", true, false) as Control
	if pp_card:
		var fn := pp_card.find_child("FileName", true, false) as Label
		if fn:
			fn.text = "Presentation.pptx"
	var png_card := gg.find_child("PanelContainer3", true, false) as Control
	if png_card:
		var fn := png_card.find_child("FileName", true, false) as Label
		if fn:
			fn.text = "Network_Diagram.png"

	var util_hbox := gg.get_node_or_null("ColorRect/VBoxContainer/Utility/IconBar") as HBoxContainer
	if util_hbox:
		_gg_autosync_pill = PanelContainer.new()
		_gg_autosync_pill.name = "CutsceneAutoSyncPill"
		var psb := StyleBoxFlat.new()
		psb.bg_color = Color(0.86, 0.94, 1.0, 1.0)
		psb.border_width_left = 1
		psb.border_width_top = 1
		psb.border_width_right = 1
		psb.border_width_bottom = 1
		psb.border_color = Color(0.24, 0.56, 0.92, 0.95)
		psb.corner_radius_top_left = 4
		psb.corner_radius_top_right = 4
		psb.corner_radius_bottom_left = 4
		psb.corner_radius_bottom_right = 4
		psb.content_margin_left = 8.0
		psb.content_margin_right = 8.0
		psb.content_margin_top = 3.0
		psb.content_margin_bottom = 3.0
		_gg_autosync_pill.add_theme_stylebox_override("panel", psb)
		var lbl := Label.new()
		lbl.text = "Wi-Fi: เชื่อมต่ออยู่ (Online)"
		lbl.add_theme_font_override("font", FONT_THAI)
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color(0.06, 0.34, 0.68, 1.0))
		_gg_autosync_pill.add_child(lbl)
		util_hbox.add_child(_gg_autosync_pill)
		util_hbox.move_child(_gg_autosync_pill, 0)

func _customize_folder_for_cutscene(df: Control) -> void:
	var title_lbl := df.find_child("Label", true, false) as Label
	if title_lbl:
		title_lbl.text = "งานกลุ่ม (C:/Users/May/Downloads/งานกลุ่ม)"
	var rep_panel := df.find_child("MSWordReport", true, false) as Control
	if rep_panel:
		var rep_lbl := rep_panel.find_child("FileName", true, false) as Label
		if rep_lbl:
			rep_lbl.text = "Report_Final.docx  (แชร์จาก: mesasohot.sukj@universcity.example)"
	var pp_panel := df.find_child("PPPresentation", true, false) as Control
	if pp_panel:
		var pp_lbl := pp_panel.find_child("FileName", true, false) as Label
		if pp_lbl:
			pp_lbl.text = "Presentation.pptx"
	var png_panel := df.find_child("PNGNetworkDiagram", true, false) as Control
	if png_panel:
		var png_lbl := png_panel.find_child("FileName", true, false) as Label
		if png_lbl:
			png_lbl.text = "Network_Diagram.png"

func _customize_ms_word_for_cutscene(ms_word: Control) -> void:
	var enable_btn := ms_word.find_child("EnableButton", true, false) as Button
	if enable_btn and enable_btn.pressed.is_connected(Callable(ms_word, "_on_enable_content_pressed")):
		enable_btn.pressed.disconnect(Callable(ms_word, "_on_enable_content_pressed"))

	var typing_puzzle := ms_word.find_child("TypingPuzzle", true, false) as Control
	if typing_puzzle:
		typing_puzzle.hide()
		typing_puzzle.process_mode = Node.PROCESS_MODE_DISABLED

	_word_title_label = ms_word.get_node_or_null("ColorRect/VBoxContainer/AppHeader/MarginContainer/HBoxContainer2/Label") as Label
	if _word_title_label:
		_word_title_label.text = "(Ms Word) งานกลุ่ม/Report_Final.docx"
	_word_status_label = ms_word.find_child("StatusLabel", true, false) as Label
	_word_count_label = ms_word.find_child("WordCountLabel", true, false) as Label

	var ws_margin := ms_word.get_node_or_null("ColorRect/VBoxContainer/Workspace/MarginContainer") as MarginContainer
	if ws_margin:
		_word_paper_scroll = ScrollContainer.new()
		_word_paper_scroll.name = "CutsceneWordPaperScroll"
		_word_paper_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_word_paper_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_word_paper_scroll.visible = false
		ws_margin.add_child(_word_paper_scroll)

		var page_margin := MarginContainer.new()
		page_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page_margin.add_theme_constant_override("margin_left", 36)
		page_margin.add_theme_constant_override("margin_right", 36)
		page_margin.add_theme_constant_override("margin_top", 10)
		page_margin.add_theme_constant_override("margin_bottom", 14)
		_word_paper_scroll.add_child(page_margin)

		var paper := PanelContainer.new()
		paper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var p_sb := StyleBoxFlat.new()
		p_sb.bg_color = Color(1.0, 1.0, 1.0, 1.0)
		p_sb.border_width_left = 1
		p_sb.border_width_top = 1
		p_sb.border_width_right = 1
		p_sb.border_width_bottom = 1
		p_sb.border_color = Color(0.84, 0.87, 0.92, 1.0)
		p_sb.content_margin_left = 24.0
		p_sb.content_margin_right = 24.0
		p_sb.content_margin_top = 18.0
		p_sb.content_margin_bottom = 22.0
		p_sb.shadow_size = 6
		p_sb.shadow_color = Color(0, 0, 0, 0.08)
		paper.add_theme_stylebox_override("panel", p_sb)
		page_margin.add_child(paper)

		_word_paper_rtl = RichTextLabel.new()
		_word_paper_rtl.bbcode_enabled = true
		_word_paper_rtl.fit_content = true
		_word_paper_rtl.scroll_active = false
		_word_paper_rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_word_paper_rtl.add_theme_font_override("normal_font", FONT_THAI_REG)
		_word_paper_rtl.add_theme_font_override("bold_font", FONT_THAI_BOLD)
		_word_paper_rtl.add_theme_font_size_override("normal_font_size", 13)
		_word_paper_rtl.add_theme_font_size_override("bold_font_size", 15)
		_word_paper_rtl.add_theme_color_override("default_color", Color(0.10, 0.14, 0.22, 1.0))
		paper.add_child(_word_paper_rtl)

func _build_ransom_notepad_overlay() -> void:
	_ransom_notepad = PanelContainer.new()
	_ransom_notepad.name = "CutsceneRansomNote"
	_ransom_notepad.visible = false
	_ransom_notepad.z_index = 44
	_ransom_notepad.position = Vector2(36.0, 34.0)
	_ransom_notepad.size = Vector2(370.0, 210.0)
	_ransom_notepad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r_sb := StyleBoxFlat.new()
	r_sb.bg_color = Color(0.99, 0.96, 0.96, 0.98)
	r_sb.border_width_left = 2
	r_sb.border_width_top = 2
	r_sb.border_width_right = 2
	r_sb.border_width_bottom = 2
	r_sb.border_color = Color(0.90, 0.14, 0.18, 1.0)
	r_sb.corner_radius_top_left = 6
	r_sb.corner_radius_top_right = 6
	r_sb.corner_radius_bottom_left = 6
	r_sb.corner_radius_bottom_right = 6
	r_sb.shadow_size = 14
	r_sb.shadow_color = Color(0.75, 0.05, 0.08, 0.35)
	_ransom_notepad.add_theme_stylebox_override("panel", r_sb)
	_scaled_desktop_root.add_child(_ransom_notepad)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	_ransom_notepad.add_child(vb)

	var bar := PanelContainer.new()
	var b_sb := StyleBoxFlat.new()
	b_sb.bg_color = Color(0.86, 0.14, 0.18, 1.0)
	b_sb.content_margin_left = 8.0
	b_sb.content_margin_right = 8.0
	b_sb.content_margin_top = 4.0
	b_sb.content_margin_bottom = 4.0
	bar.add_theme_stylebox_override("panel", b_sb)
	vb.add_child(bar)

	var bar_hb := HBoxContainer.new()
	bar_hb.add_theme_constant_override("separation", 6)
	bar.add_child(bar_hb)
	var icon_tr := TextureRect.new()
	icon_tr.texture = ICON_TXT
	icon_tr.custom_minimum_size = Vector2(14, 14)
	icon_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bar_hb.add_child(icon_tr)
	var title_lbl := Label.new()
	title_lbl.text = "ReadMe_to_recovery.txt - Notepad"
	title_lbl.add_theme_font_override("font", FONT_MONO)
	title_lbl.add_theme_font_size_override("font_size", 11)
	title_lbl.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	bar_hb.add_child(title_lbl)

	var body := MarginContainer.new()
	body.add_theme_constant_override("margin_left", 12)
	body.add_theme_constant_override("margin_right", 12)
	body.add_theme_constant_override("margin_top", 10)
	body.add_theme_constant_override("margin_bottom", 10)
	vb.add_child(body)

	var body_vb := VBoxContainer.new()
	body_vb.add_theme_constant_override("separation", 6)
	body.add_child(body_vb)

	var hdr := Label.new()
	hdr.text = "=== SAY GOODBYE TO YOUR FILES ==="
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_override("font", FONT_MONO)
	hdr.add_theme_font_size_override("font_size", 13)
	hdr.add_theme_color_override("font_color", Color(0.84, 0.08, 0.12, 1.0))
	body_vb.add_child(hdr)

	var msg := Label.new()
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.text = "Too late. Everything in this folder has been encrypted and locked.\n\nDo not try to recover them yourself. Clock is ticking..."
	msg.add_theme_font_override("font", FONT_MONO)
	msg.add_theme_font_size_override("font_size", 11)
	msg.add_theme_color_override("font_color", Color(0.14, 0.14, 0.18, 1.0))
	body_vb.add_child(msg)

func _build_cloud_danger_banner() -> void:
	_cloud_danger_banner = PanelContainer.new()
	_cloud_danger_banner.name = "CloudSyncDangerBanner"
	_cloud_danger_banner.visible = false
	_cloud_danger_banner.z_index = 46
	_cloud_danger_banner.position = Vector2(406.0, 392.0)
	_cloud_danger_banner.size = Vector2(540.0, 102.0)
	_cloud_danger_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c_sb := StyleBoxFlat.new()
	c_sb.bg_color = Color(0.16, 0.03, 0.05, 0.97)
	c_sb.border_width_left = 3
	c_sb.border_width_top = 2
	c_sb.border_width_right = 2
	c_sb.border_width_bottom = 2
	c_sb.border_color = Color(1.0, 0.24, 0.24, 1.0)
	c_sb.corner_radius_top_left = 8
	c_sb.corner_radius_top_right = 8
	c_sb.corner_radius_bottom_left = 8
	c_sb.corner_radius_bottom_right = 8
	c_sb.content_margin_left = 12.0
	c_sb.content_margin_right = 12.0
	c_sb.content_margin_top = 8.0
	c_sb.content_margin_bottom = 8.0
	c_sb.shadow_size = 16
	c_sb.shadow_color = Color(0.95, 0.12, 0.16, 0.45)
	_cloud_danger_banner.add_theme_stylebox_override("panel", c_sb)
	_scaled_desktop_root.add_child(_cloud_danger_banner)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	_cloud_danger_banner.add_child(vb)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	vb.add_child(hb)

	var warn_ic := TextureRect.new()
	warn_ic.texture = ICON_WARN
	warn_ic.custom_minimum_size = Vector2(22, 22)
	warn_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	warn_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	warn_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb.add_child(warn_ic)

	_cloud_danger_label = Label.new()
	_cloud_danger_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cloud_danger_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cloud_danger_label.add_theme_font_override("font", FONT_THAI_BOLD)
	_cloud_danger_label.add_theme_font_size_override("font_size", 12)
	_cloud_danger_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.88, 1.0))
	_cloud_danger_label.text = "[!] อันตราย! Wi-Fi ยังเชื่อมต่ออยู่ - มัลแวร์กำลังล็อกไฟล์และเชื่อมต่อเครือข่าย (12%)!"
	hb.add_child(_cloud_danger_label)

	_cloud_danger_bar = ProgressBar.new()
	_cloud_danger_bar.min_value = 0.0
	_cloud_danger_bar.max_value = 100.0
	_cloud_danger_bar.value = 12.0
	_cloud_danger_bar.show_percentage = false
	_cloud_danger_bar.custom_minimum_size = Vector2(0, 10)
	var bg_bar := StyleBoxFlat.new()
	bg_bar.bg_color = Color(0.28, 0.08, 0.10, 1.0)
	bg_bar.corner_radius_top_left = 4
	bg_bar.corner_radius_top_right = 4
	bg_bar.corner_radius_bottom_left = 4
	bg_bar.corner_radius_bottom_right = 4
	var fill_bar := StyleBoxFlat.new()
	fill_bar.bg_color = Color(0.98, 0.24, 0.24, 1.0)
	fill_bar.corner_radius_top_left = 4
	fill_bar.corner_radius_top_right = 4
	fill_bar.corner_radius_bottom_left = 4
	fill_bar.corner_radius_bottom_right = 4
	_cloud_danger_bar.add_theme_stylebox_override("background", bg_bar)
	_cloud_danger_bar.add_theme_stylebox_override("fill", fill_bar)
	vb.add_child(_cloud_danger_bar)

func _build_virtual_mouse_cursor() -> void:
	_virtual_cursor = Control.new()
	_virtual_cursor.name = "VirtualMouseCursor"
	_virtual_cursor.z_index = 60
	_virtual_cursor.visible = false
	_virtual_cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scaled_desktop_root.add_child(_virtual_cursor)
	_virtual_cursor.owner = self
	_virtual_cursor.unique_name_in_owner = true

	_click_ripple = Panel.new()
	_click_ripple.name = "ClickRipple"
	_click_ripple.position = Vector2(-18, -18)
	_click_ripple.size = Vector2(36, 36)
	_click_ripple.pivot_offset = Vector2(18, 18)
	_click_ripple.visible = false
	_click_ripple.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rip_sb := StyleBoxFlat.new()
	rip_sb.bg_color = Color(0.24, 0.80, 1.0, 0.25)
	rip_sb.border_width_left = 2
	rip_sb.border_width_top = 2
	rip_sb.border_width_right = 2
	rip_sb.border_width_bottom = 2
	rip_sb.border_color = Color(0.24, 0.88, 1.0, 0.95)
	rip_sb.corner_radius_top_left = 18
	rip_sb.corner_radius_top_right = 18
	rip_sb.corner_radius_bottom_left = 18
	rip_sb.corner_radius_bottom_right = 18
	_click_ripple.add_theme_stylebox_override("panel", rip_sb)
	_virtual_cursor.add_child(_click_ripple)

	var shadow := Polygon2D.new()
	shadow.position = Vector2(-1, -1)
	shadow.color = Color(0.06, 0.08, 0.14, 0.92)
	shadow.polygon = PackedVector2Array([
		Vector2(0, 0),
		Vector2(0, 22),
		Vector2(5.5, 17),
		Vector2(9.5, 25),
		Vector2(13, 23),
		Vector2(8.8, 15.2),
		Vector2(16, 15)
	])
	_virtual_cursor.add_child(shadow)

	var arrow := Polygon2D.new()
	arrow.color = Color(1.0, 1.0, 1.0, 1.0)
	arrow.polygon = PackedVector2Array([
		Vector2(1, 2),
		Vector2(1, 19),
		Vector2(5.2, 15),
		Vector2(9.2, 22.8),
		Vector2(11.6, 21.4),
		Vector2(7.6, 13.8),
		Vector2(13.8, 13.8)
	])
	_virtual_cursor.add_child(arrow)

# ---------------------------------------------------------------------------
# Process & Input
# ---------------------------------------------------------------------------
func _process(delta: float) -> void:
	state_timer += delta

	if scene_dialogue_layer and scene_dialogue_layer.visible and is_instance_valid(_dialogue_continue_sprite) and _dialogue_continue_sprite.hframes >= 2:
		var hb_t: float = fmod(float(Time.get_ticks_msec()) * 0.001, 1.15)
		_dialogue_continue_sprite.frame = 1 if ((hb_t < 0.14) or (hb_t >= 0.28 and hb_t < 0.42)) else 0

	if current_state == State.INTRO_CHILL:
		music_note_timer += delta
		if music_note_timer >= 0.85:
			music_note_timer = 0.0
			_spawn_music_note()

	if current_state == State.WALK_TO_DESK and _walk_is_moving:
		_walk_step_timer -= delta
		if _walk_step_timer <= 0.0:
			_walk_step_timer = 0.28
			_walk_step_toggle = not _walk_step_toggle
			var gs = get_node_or_null("/root/GlobalSettings")
			if gs and gs.has_method("play_sfx"):
				gs.call("play_sfx", "footstep_1" if _walk_step_toggle else "footstep_2", 0.08, -8.0)

	if current_state == State.FLASHBACK_WORK and _word_typing_active:
		_type_char_timer -= delta
		if _type_char_timer <= 0.0:
			_type_char_timer = randf_range(0.055, 0.095)
			_key_stroke_counter += 1
			var is_enter: bool = (_key_stroke_counter % 24 == 0)
			var is_space: bool = (not is_enter) and (_key_stroke_counter % 6 == 0)
			_play_keyboard_key_sfx(is_space, is_enter)

	if current_state == State.COLD_OPEN:
		var now_sec: float = float(Time.get_ticks_msec()) * 0.001
		if _cold_open_phase == 0 and not _calling_dots.is_empty():
			var active_dot: int = int(floor(now_sec * 3.0)) % _calling_dots.size()
			for idx in range(_calling_dots.size()):
				var d: Control = _calling_dots[idx]
				if is_instance_valid(d):
					d.modulate.a = 1.0 if idx == active_dot else 0.28
		elif _cold_open_phase == 1 and not _wave_bars.is_empty():
			var amp_scale: float = 1.0 if is_typing else 0.42
			for idx in range(_wave_bars.size()):
				var bar: Control = _wave_bars[idx]
				if is_instance_valid(bar):
					var phase: float = now_sec * 8.5 + float(idx) * 0.65
					var h: float = 14.0 + (sin(phase) * 0.5 + 0.5) * 44.0 * amp_scale
					bar.custom_minimum_size.y = h

	if current_state == State.FLASHBACK_STUNNED:
		_stunned_pulse_timer += delta
		if _stunned_pulse_timer >= 0.45:
			_stunned_pulse_timer = 0.0
			_stunned_red_phase = not _stunned_red_phase
			_apply_scene_mood("incident_red" if _stunned_red_phase else "dark_room_pc")

	if _cloud_danger_banner and _cloud_danger_banner.visible:
		var dp: float = (sin(Time.get_ticks_msec() / 110.0) + 1.0) * 0.5
		_cloud_danger_banner.modulate = Color(1.0, lerpf(0.76, 1.0, dp), lerpf(0.76, 1.0, dp), 1.0)

	if _tray_highlight_box and _tray_highlight_box.visible:
		var tp: float = (sin(Time.get_ticks_msec() / 130.0) + 1.0) * 0.5
		_tray_highlight_box.modulate.a = lerpf(0.45, 1.0, tp)

	match current_state:
		State.COLD_OPEN:
			if _cold_open_phase == 0 and state_timer >= 3.0:
				_begin_cold_open_dialogue()
			elif _cold_open_phase == 2 and state_timer >= 3.0:
				_on_cold_open_finished()
		State.INTRO_CHILL:
			if state_timer >= 1.8:
				_start_incoming_call()
		State.INCOMING_CALL:
			if state_timer >= 2.1:
				_answer_call()
		State.FLASHBACK_STUNNED:
			if state_timer >= 2.0:
				_finish_scene_to_playable_flashback()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB:
			_on_skip_pressed()
			return
		if event.keycode in [KEY_SPACE, KEY_ENTER]:
			_handle_advance_input()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_handle_advance_input()

func _handle_advance_input() -> void:
	match current_state:
		State.COLD_OPEN:
			_advance_cold_open_input()
		State.INTRO_CHILL:
			_start_incoming_call()
		State.INCOMING_CALL:
			_answer_call()
		State.DIALOGUE:
			_advance_dialogue()
		State.WALK_TO_DESK:
			_fast_complete_walk_to_desk()
		State.FLASHBACK_WORK:
			_skip_or_advance_work_beat()
		State.FLASHBACK_STUNNED:
			_finish_scene_to_playable_flashback()

func _on_dialogue_box_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_handle_advance_input()

# ---------------------------------------------------------------------------
# Act 0: Cold Open (Phone Call to March -> Rewind -> 18:50)
# ---------------------------------------------------------------------------
func _start_cold_open() -> void:
	current_state = State.COLD_OPEN
	state_timer = 0.0
	_cold_open_phase = 0
	_cold_open_line_idx = -1
	_apply_scene_mood("dark_room_pc")
	if may_node:
		may_node.visible = false
	if may_walk_sprite:
		may_walk_sprite.visible = false
	if scene_dialogue_layer:
		scene_dialogue_layer.visible = false
	if time_badge_pill:
		time_badge_pill.visible = false
	if skip_hint_label:
		skip_hint_label.visible = true
	if _cold_open_overlay:
		_cold_open_overlay.visible = true
	if _calling_state:
		_calling_state.visible = true
	if _active_wave_state:
		_active_wave_state.visible = false
	if _rewind_card:
		_rewind_card.visible = false

	if outgoing_call_player:
		outgoing_call_player.play()

	var inv := get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state:
		inv.playground_state.flashback_started = true

	cutscene_started.emit()

func _begin_cold_open_dialogue() -> void:
	if current_state != State.COLD_OPEN or _cold_open_phase != 0:
		return
	_cold_open_phase = 1
	state_timer = 0.0
	if outgoing_call_player:
		outgoing_call_player.stop()
	if ringtone_player:
		ringtone_player.stop()
	_play_beep(880.0, 0.08)
	if _calling_state:
		_calling_state.visible = false
	if _active_wave_state:
		_active_wave_state.visible = true
	if _rewind_card:
		_rewind_card.visible = false
	_show_next_cold_open_line()

func _show_next_cold_open_line() -> void:
	_cold_open_line_idx += 1
	if _cold_open_line_idx >= COLD_OPEN_DIALOGUE.size():
		_show_cold_open_rewind_card()
		return
	var line: Dictionary = COLD_OPEN_DIALOGUE[_cold_open_line_idx]
	if scene_dialogue_layer:
		Playground.apply_dialogue_box_line(scene_dialogue_layer, line)
		scene_dialogue_layer.visible = true
	is_typing = true
	var full_text: String = str(line.get("text", ""))
	if dialogue_rtl:
		dialogue_rtl.visible_ratio = 0.0
		if typewriter_tween and typewriter_tween.is_valid():
			typewriter_tween.kill()
		var speed_mult: float = 1.0
		var gs := get_node_or_null("/root/GlobalSettings")
		if gs:
			speed_mult = gs.text_speed_multiplier
		if speed_mult <= 0.0:
			dialogue_rtl.visible_ratio = 1.0
			_on_typing_finished()
		else:
			var dur: float = clampf(float(full_text.length()) * 0.028 * speed_mult, 0.18, 1.6)
			typewriter_tween = create_tween()
			typewriter_tween.tween_property(dialogue_rtl, "visible_ratio", 1.0, dur)
			typewriter_tween.finished.connect(_on_typing_finished)
			_play_typewriter_sound_loop(full_text.length(), dur)
	dialogue_line_started.emit(str(line.get("speaker", "")), full_text)

func _show_cold_open_rewind_card() -> void:
	_cold_open_phase = 2
	state_timer = 0.0
	if scene_dialogue_layer:
		scene_dialogue_layer.visible = false
	if _cold_open_overlay:
		_cold_open_overlay.visible = true
	if _calling_state:
		_calling_state.visible = false
	if _active_wave_state:
		_active_wave_state.visible = false
	if _rewind_card:
		_rewind_card.visible = true

func _advance_cold_open_input() -> void:
	if current_state != State.COLD_OPEN:
		return
	if _cold_open_phase == 0:
		_begin_cold_open_dialogue()
		return
	if _cold_open_phase == 1:
		if is_typing:
			if typewriter_tween and typewriter_tween.is_valid():
				typewriter_tween.kill()
			if dialogue_rtl:
				dialogue_rtl.visible_ratio = 1.0
			_on_typing_finished()
			return
		_show_next_cold_open_line()
		return
	_on_cold_open_finished()

func _on_cold_open_finished() -> void:
	if current_state != State.COLD_OPEN:
		return
	if outgoing_call_player:
		outgoing_call_player.stop()
	if ringtone_player:
		ringtone_player.stop()
	if scene_dialogue_layer:
		scene_dialogue_layer.visible = false
	if _cold_open_overlay:
		_cold_open_overlay.visible = false
	_start_intro_chill()

func _start_intro_chill() -> void:
	if current_state == State.INTRO_CHILL or current_state == State.TRANSITION:
		return
	current_state = State.INTRO_CHILL
	state_timer = 0.0
	_apply_scene_mood("evening_warm")
	if _cold_open_overlay:
		_cold_open_overlay.visible = false
	if time_badge_pill:
		time_badge_pill.visible = true
	if skip_hint_label:
		skip_hint_label.visible = true
	if time_badge_label:
		time_badge_label.text = "ย้อนอดีต - 18:50 น."
	if may_walk_sprite:
		may_walk_sprite.visible = false
	if may_node:
		may_node.visible = true
	if may_sprite:
		may_sprite.frame = 0

func _spawn_music_note() -> void:
	if not music_notes_container or not may_node or not may_node.visible:
		return
	var note_lbl := Label.new()
	var symbols: Array[String] = ["~", "~", "~"]
	note_lbl.text = symbols[randi() % symbols.size()]
	note_lbl.add_theme_font_size_override("font_size", 13)
	note_lbl.add_theme_color_override("font_color", Color(0.65, 0.85, 1.0, 0.9))
	var start_x: float = randf_range(-8.0, 12.0)
	note_lbl.position = Vector2(start_x, 0.0)
	music_notes_container.add_child(note_lbl)

	var tween := create_tween()
	var target_pos := Vector2(start_x + randf_range(-12.0, 12.0), -26.0)
	tween.tween_property(note_lbl, "position", target_pos, 1.3).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(note_lbl, "modulate:a", 0.0, 1.3)
	tween.finished.connect(note_lbl.queue_free)

func _start_incoming_call() -> void:
	if current_state != State.INTRO_CHILL:
		return
	current_state = State.INCOMING_CALL
	state_timer = 0.0
	incoming_call_started.emit()

	if bgm_player and bgm_player.playing:
		var fade_bgm := create_tween()
		fade_bgm.tween_property(bgm_player, "volume_db", -40.0, 0.45)
		fade_bgm.finished.connect(bgm_player.stop)

	if ringtone_player:
		ringtone_player.play()

	if surprise_badge:
		surprise_badge.visible = true
		var t := create_tween()
		t.tween_property(surprise_badge, "scale", Vector2(1.2, 1.2), 0.15)
		t.tween_property(surprise_badge, "scale", Vector2(1.0, 1.0), 0.15)

	if scene_dialogue_layer:
		Playground.apply_dialogue_box_line(scene_dialogue_layer, {
			"speaker": "สายเข้า: เมษา",
			"character": "mesa",
			"emotion": "nomal",
			"text": "โทรศัพท์กำลังดัง... เมษาโทรเข้ามา!"
		})
		if dialogue_rtl:
			dialogue_rtl.visible_ratio = 1.0
		scene_dialogue_layer.visible = true

func _answer_call() -> void:
	if current_state != State.INCOMING_CALL:
		return
	current_state = State.DIALOGUE
	state_timer = 0.0
	call_answered.emit()

	if ringtone_player:
		ringtone_player.stop()

	if may_sprite:
		may_sprite.frame = 4
	if surprise_badge:
		surprise_badge.visible = false
	if scene_dialogue_layer:
		scene_dialogue_layer.visible = true

	_active_sequence = DIALOGUE_SEQUENCE
	current_dialogue_idx = -1
	_advance_dialogue()

func _advance_dialogue() -> void:
	if is_typing:
		if typewriter_tween and typewriter_tween.is_valid():
			typewriter_tween.kill()
		if dialogue_rtl:
			dialogue_rtl.visible_ratio = 1.0
		_on_typing_finished()
		return

	current_dialogue_idx += 1
	if current_dialogue_idx >= _active_sequence.size():
		if current_state == State.DIALOGUE:
			_start_walk_to_desk()
		return

	_show_dialogue_line(current_dialogue_idx)

func _show_dialogue_line(index: int) -> void:
	var item: Dictionary = _active_sequence[index]
	is_typing = true

	var text_content: String = str(item.get("text", ""))
	if scene_dialogue_layer:
		Playground.apply_dialogue_box_line(scene_dialogue_layer, {
			"speaker": str(item.get("sub_name", item.get("speaker", ""))),
			"character": str(item.get("character", "may")),
			"emotion": str(item.get("emotion", "normal")),
			"text": text_content
		})
		scene_dialogue_layer.visible = true

	if dialogue_rtl:
		dialogue_rtl.visible_ratio = 0.0
		var speed_mult: float = 1.0
		var global_settings = get_node_or_null("/root/GlobalSettings")
		if global_settings:
			speed_mult = global_settings.text_speed_multiplier

		if speed_mult <= 0.0:
			dialogue_rtl.visible_ratio = 1.0
			_on_typing_finished()
			dialogue_line_started.emit(str(item.get("speaker", "")), text_content)
			return

		var duration: float = clampf(float(text_content.length()) * 0.03 * speed_mult, 0.08, 2.8)
		if typewriter_tween and typewriter_tween.is_valid():
			typewriter_tween.kill()

		typewriter_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_STOP)
		typewriter_tween.tween_property(dialogue_rtl, "visible_ratio", 1.0, duration)
		typewriter_tween.finished.connect(_on_typing_finished)
		_play_typewriter_sound_loop(text_content.length(), duration)

	dialogue_line_started.emit(str(item.get("speaker", "")), text_content)

func _play_typewriter_sound_loop(total_chars: int, duration: float) -> void:
	var step: float = duration / maxf(1.0, float(total_chars))
	var self_ref: WeakRef = weakref(self)
	for i in range(mini(total_chars, 24)):
		get_tree().create_timer(i * step, false).timeout.connect(func() -> void:
			var inst := self_ref.get_ref() as Cutscene01Intro
			if inst and inst.is_typing and inst.typewriter_player and not inst.get_tree().paused:
				inst.typewriter_player.play()
		)

func _on_typing_finished() -> void:
	is_typing = false
	dialogue_line_completed.emit(current_dialogue_idx)

# ---------------------------------------------------------------------------
# Step A: Animated Bedroom Walk from Bed (98, 280) -> Right -> Up to Desktop
# ---------------------------------------------------------------------------
func _start_walk_to_desk() -> void:
	if current_state != State.DIALOGUE:
		return
	current_state = State.WALK_TO_DESK
	state_timer = 0.0
	_walk_is_moving = true
	_walk_step_timer = 0.05

	if scene_dialogue_layer:
		scene_dialogue_layer.visible = false
	if may_node:
		may_node.visible = false
	if time_badge_label:
		time_badge_label.text = "ย้อนอดีต - 18:54 น."

	var desk_target: Vector2 = _get_desk_stand_position()
	var start_pos := Vector2(98.0, 280.0)
	var corner_pos := Vector2(desk_target.x, 280.0)

	if may_walk_sprite:
		may_walk_sprite.position = start_pos
		may_walk_sprite.visible = true
		if may_walk_sprite.sprite_frames and may_walk_sprite.sprite_frames.has_animation(&"Walk_Right"):
			may_walk_sprite.play(&"Walk_Right")

	if _walk_tween and _walk_tween.is_valid():
		_walk_tween.kill()
	_walk_tween = create_tween()
	if may_walk_sprite:
		_walk_tween.tween_property(may_walk_sprite, "position", corner_pos, 1.25).set_trans(Tween.TRANS_LINEAR)
		_walk_tween.tween_callback(func() -> void:
			if may_walk_sprite and may_walk_sprite.sprite_frames and may_walk_sprite.sprite_frames.has_animation(&"Walk_Up"):
				may_walk_sprite.play(&"Walk_Up")
		)
		_walk_tween.tween_property(may_walk_sprite, "position", desk_target, 0.35).set_trans(Tween.TRANS_LINEAR)
		_walk_tween.tween_callback(func() -> void:
			_walk_is_moving = false
			if may_walk_sprite and may_walk_sprite.sprite_frames and may_walk_sprite.sprite_frames.has_animation(&"Idle_Up"):
				may_walk_sprite.play(&"Idle_Up")
			_apply_scene_mood("dark_room_pc")
			_play_beep(520.0, 0.08)
		)
		_walk_tween.tween_interval(0.55)
		_walk_tween.tween_callback(_start_flashback_work)

func _fast_complete_walk_to_desk() -> void:
	if _walk_tween and _walk_tween.is_valid():
		_walk_tween.kill()
	_walk_is_moving = false
	if may_walk_sprite:
		may_walk_sprite.position = _get_desk_stand_position()
		may_walk_sprite.visible = true
		if may_walk_sprite.sprite_frames and may_walk_sprite.sprite_frames.has_animation(&"Idle_Up"):
			may_walk_sprite.play(&"Idle_Up")
	_apply_scene_mood("dark_room_pc")
	_start_flashback_work()

# ---------------------------------------------------------------------------
# Step B: Real Desktop + Virtual Mouse + MS Word + Infection & Cloud Danger
# ---------------------------------------------------------------------------
func _start_flashback_work() -> void:
	if current_state == State.FLASHBACK_WORK or current_state == State.TRANSITION:
		return
	current_state = State.FLASHBACK_WORK
	state_timer = 0.0
	_work_beat_idx = -1
	_word_typing_active = false
	_apply_scene_mood("dark_room_pc")

	if scene_dialogue_layer:
		scene_dialogue_layer.visible = false
	if may_node:
		may_node.visible = false
	if may_walk_sprite:
		may_walk_sprite.visible = true

	if _monitor_overlay:
		_monitor_overlay.visible = true
		if _monitor_bezel:
			_monitor_bezel.scale = Vector2(0.90, 0.90)
			_monitor_bezel.pivot_offset = _monitor_bezel.size * 0.5
			var ztw := create_tween()
			ztw.tween_property(_monitor_bezel, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if _desktop_instance:
		_desktop_instance.visible = true
		_desktop_instance._hide_all_windows()
		_desktop_instance.is_folder_downloaded = false
		if _desktop_instance.folder_btn:
			_desktop_instance.folder_btn.visible = false
		if _desktop_instance.menu_files:
			_desktop_instance.menu_files.visible = false
		if _desktop_instance.gg_disk_window:
			_desktop_instance.gg_disk_window.set("_is_downloaded", false)
			if _desktop_instance.gg_disk_window.download_button:
				_desktop_instance.gg_disk_window.download_button.disabled = false
	if _virtual_cursor:
		_virtual_cursor.visible = true
		_virtual_cursor.position = Vector2(480.0, 270.0)
	if _ransom_notepad:
		_ransom_notepad.visible = false
	if _cloud_danger_banner:
		_cloud_danger_banner.visible = false
	if _tray_highlight_box:
		_tray_highlight_box.visible = false
	if _screen_glitch_rect:
		_screen_glitch_rect.visible = false

	_advance_work_beat()

func _skip_or_advance_work_beat() -> void:
	if current_state != State.FLASHBACK_WORK:
		return
	if _work_beat_idx == 3 and is_typing:
		if typewriter_tween and typewriter_tween.is_valid():
			typewriter_tween.kill()
		if dialogue_rtl:
			dialogue_rtl.visible_ratio = 1.0
		_on_typing_finished()
		return
	if _beat_tween and _beat_tween.is_valid():
		_beat_tween.kill()
	_word_typing_active = false
	_finalize_work_beat_state(_work_beat_idx)
	_advance_work_beat()

func _finalize_work_beat_state(idx: int) -> void:
	if not _desktop_instance:
		return
	match idx:
		0:
			_simulate_cutscene_download()
			if _tray_highlight_box:
				_tray_highlight_box.visible = false
		1:
			_simulate_cutscene_download()
			if _desktop_instance.gg_disk_window:
				_desktop_instance._close_app_window(_desktop_instance.gg_disk_window)
			if _desktop_instance.downloaded_folder_window:
				_desktop_instance._open_app_window(_desktop_instance.downloaded_folder_window, "งานกลุ่ม")
		2:
			_simulate_cutscene_download()
			if _desktop_instance.ms_word_window:
				_desktop_instance._open_app_window(_desktop_instance.ms_word_window, "MS Word")
				var mb := _desktop_instance.ms_word_window.find_child("MacroBanner", true, false) as Control
				if mb:
					mb.hide()
				if _word_paper_scroll:
					_word_paper_scroll.visible = true
				if _word_paper_rtl:
					_word_paper_rtl.text = _get_full_report_bbcode()
					_word_paper_rtl.visible_ratio = 1.0
				if _word_count_label:
					_word_count_label.text = "184 words"

func _advance_work_beat() -> void:
	if current_state != State.FLASHBACK_WORK:
		return
	_work_beat_idx += 1
	_beat_token += 1
	state_timer = 0.0
	_word_typing_active = false

	if _beat_tween and _beat_tween.is_valid():
		_beat_tween.kill()

	if _work_beat_idx >= 4:
		_start_stunned_pause()
		return

	match _work_beat_idx:
		0:
			_play_work_beat_0_ggdisk(_beat_token)
		1:
			_play_work_beat_1_folder(_beat_token)
		2:
			_play_work_beat_2_msword(_beat_token)
		3:
			_play_work_beat_3_infection(_beat_token)

func _get_ctrl_center_in_desktop(ctrl: Control, fallback: Vector2) -> Vector2:
	if not ctrl or not _scaled_desktop_root or not ctrl.is_visible_in_tree():
		return fallback
	if ctrl.size == Vector2.ZERO:
		return fallback
	var glob_center: Vector2 = ctrl.get_global_rect().get_center()
	return _scaled_desktop_root.get_global_transform().affine_inverse() * glob_center

func _tween_cursor_to(tw: Tween, ctrl: Control, fallback: Vector2, duration: float) -> void:
	if not _virtual_cursor:
		return
	var arc_sign: float = _cursor_arc_sign
	_cursor_arc_sign = -_cursor_arc_sign
	tw.tween_method(func(t: float) -> void:
		if not is_instance_valid(_virtual_cursor):
			return
		var target := _get_ctrl_center_in_desktop(ctrl, fallback)
		var start_pos: Vector2 = _virtual_cursor.get_meta("_drag_start", _virtual_cursor.position)
		if t <= 0.01:
			_virtual_cursor.set_meta("_drag_start", _virtual_cursor.position)
			start_pos = _virtual_cursor.position
		# Human-like variable speed (smoothstep + subtle organic cadence) along a gentle arc
		var smooth_t: float = t * t * (3.0 - 2.0 * t)
		var organic_t: float = clampf(smooth_t + 0.032 * sin(t * TAU), 0.0, 1.0)
		var delta_vec: Vector2 = target - start_pos
		var dist: float = delta_vec.length()
		var perp: Vector2 = Vector2(-delta_vec.y, delta_vec.x).normalized() if dist > 1.0 else Vector2.ZERO
		var arc_offset: float = clampf(dist * 0.16, 10.0, 46.0) * arc_sign
		var ctrl_pt: Vector2 = start_pos.lerp(target, 0.48) + perp * arc_offset
		var inv_u: float = 1.0 - organic_t
		_virtual_cursor.position = (inv_u * inv_u) * start_pos + (2.0 * inv_u * organic_t) * ctrl_pt + (organic_t * organic_t) * target
		if t >= 0.99:
			_virtual_cursor.position = target
			_virtual_cursor.remove_meta("_drag_start")
	, 0.0, 1.0, duration)

func _trigger_click_ripple(double_click: bool = false) -> void:
	_play_mouse_click_sfx()
	if not _click_ripple:
		return
	_click_ripple.visible = true
	_click_ripple.scale = Vector2(0.35, 0.35)
	_click_ripple.modulate.a = 0.95
	var rtw := create_tween()
	rtw.tween_property(_click_ripple, "scale", Vector2(1.45, 1.45), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	rtw.parallel().tween_property(_click_ripple, "modulate:a", 0.0, 0.28)
	if double_click:
		rtw.tween_callback(func() -> void:
			_play_mouse_click_sfx()
			if is_instance_valid(_click_ripple):
				_click_ripple.scale = Vector2(0.35, 0.35)
				_click_ripple.modulate.a = 0.95
		)
		rtw.tween_property(_click_ripple, "scale", Vector2(1.55, 1.55), 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		rtw.parallel().tween_property(_click_ripple, "modulate:a", 0.0, 0.26)
	rtw.tween_callback(func() -> void:
		if is_instance_valid(_click_ripple):
			_click_ripple.visible = false
	)

func _set_desktop_clock(clock_str: String, badge_str: String) -> void:
	if _desktop_instance:
		_desktop_instance.story_time_string = clock_str
		_desktop_instance._update_clock()
	if time_badge_label:
		time_badge_label.text = badge_str

func _simulate_cutscene_download() -> void:
	if not _desktop_instance:
		return
	_desktop_instance.is_folder_downloaded = true
	if _desktop_instance.folder_btn:
		_desktop_instance.folder_btn.visible = true
	if _desktop_instance.menu_files:
		_desktop_instance.menu_files.visible = true
	if _desktop_instance.gg_disk_window:
		_desktop_instance.gg_disk_window.set("_is_downloaded", true)
		if _desktop_instance.gg_disk_window.download_button:
			_desktop_instance.gg_disk_window.download_button.disabled = true

# Beat 0 (18:55): GG Disk -> Download 'งานกลุ่ม' with calm, human-paced cursor
func _play_work_beat_0_ggdisk(token: int) -> void:
	_set_desktop_clock("18:55", "หน้าจอคอมพ์ - 18:55 น.")
	var gg_icon: Control = _desktop_instance.ggdisk_btn if _desktop_instance else null
	var gg_win: Control = _desktop_instance.gg_disk_window if _desktop_instance else null
	var dl_btn: Control = gg_win.get("download_button") as Control if gg_win else null

	_beat_tween = create_tween()
	_beat_tween.tween_interval(0.35)
	_tween_cursor_to(_beat_tween, gg_icon, Vector2(40.0, 35.0), 0.85)
	_beat_tween.tween_interval(0.22)
	_beat_tween.tween_callback(func() -> void:
		if _beat_token != token:
			return
		_trigger_click_ripple(false)
		if _desktop_instance:
			_desktop_instance._on_gg_disk_icon_pressed()
	)
	_beat_tween.tween_interval(0.65)
	_tween_cursor_to(_beat_tween, dl_btn, Vector2(692.0, 128.0), 0.90)
	_beat_tween.tween_interval(0.25)
	_beat_tween.tween_callback(func() -> void:
		if _beat_token != token:
			return
		_trigger_click_ripple(false)
		_simulate_cutscene_download()
		if _desktop_instance:
			_desktop_instance._show_toast("GG Disk: ดาวน์โหลดโฟลเดอร์ 'งานกลุ่ม' ลง Desktop สำเร็จ!")
	)
	_beat_tween.tween_interval(1.15)
	_beat_tween.tween_callback(func() -> void:
		if _beat_token == token:
			_advance_work_beat()
	)

# Beat 1 (18:58): DownloadedFolder opens -> double-click Report_Final.docx
func _play_work_beat_1_folder(token: int) -> void:
	_set_desktop_clock("18:58", "หน้าจอคอมพ์ - 18:58 น.")
	if _desktop_instance and _desktop_instance.gg_disk_window:
		_desktop_instance._close_app_window(_desktop_instance.gg_disk_window)
	var folder_icon: Control = _desktop_instance.folder_btn if _desktop_instance else null
	var folder_win: Control = _desktop_instance.downloaded_folder_window if _desktop_instance else null
	var rep_card: Control = folder_win.find_child("MSWordReport", true, false) as Control if folder_win else null

	_beat_tween = create_tween()
	_beat_tween.tween_interval(0.25)
	_tween_cursor_to(_beat_tween, folder_icon, Vector2(40.0, 224.0), 0.82)
	_beat_tween.tween_interval(0.20)
	_beat_tween.tween_callback(func() -> void:
		if _beat_token != token:
			return
		_trigger_click_ripple(true)
		if _desktop_instance:
			_desktop_instance._on_app_activated("files")
	)
	_beat_tween.tween_interval(0.70)
	_tween_cursor_to(_beat_tween, rep_card, Vector2(480.0, 178.0), 0.88)
	_beat_tween.tween_interval(0.22)
	_beat_tween.tween_callback(func() -> void:
		if _beat_token != token:
			return
		_trigger_click_ripple(true)
	)
	_beat_tween.tween_interval(0.65)
	_beat_tween.tween_callback(func() -> void:
		if _beat_token == token:
			_advance_work_beat()
	)

func _get_existing_report_bbcode() -> String:
	return (
		"[b][color=#185ABD]รายงานกลุ่ม: การวิเคราะห์ภัยคุกคามไซเบอร์และวิธีรับมือ[/color][/b]\n"
		+ "[color=#4b5563]ผู้จัดทำ: เมย์ และสมาชิกกลุ่มที่ 8  |  รายวิชา Cybersecurity Fundamentals[/color]\n"
		+ "--------------------------------------------------------\n\n"
		+ "[b][color=#0f3d7a]บทนำ: ความสำคัญของความมั่นคงปลอดภัยไซเบอร์[/color][/b]\n"
		+ "    ในยุคที่การทำงานกลุ่มและเอกสารสำคัญส่วนใหญ่ถูกจัดเก็บไว้ทั้งบนเครื่องคอมพิวเตอร์ส่วนตัวและระบบคลาวด์ ความเสี่ยงจากการโจมตีทางไซเบอร์จึงส่งผลกระทบโดยตรงต่อความต่อเนื่องของงาน\n\n"
		+ "[b][color=#0f3d7a]1. กลไกการโจมตีด้วย Phishing และ Macro Malware[/color][/b]\n"
		+ "    ผู้โจมตีมักปลอมชื่อโดเมนอีเมลให้คล้ายของจริง (Typosquatting) เพื่อส่งไฟล์เอกสารที่ฝังสคริปต์อัตโนมัติ เมื่อผู้ใช้กดปุ่ม Enable Content มาโครจะรันคำสั่งเบื้องหลังทันทีโดยที่ผู้ใช้ไม่ทันสังเกต\n\n"
	)

func _get_added_report_bbcode() -> String:
	return (
		"[b][color=#0f3d7a]2. การกักกันเครื่องและกฎการสำรองข้อมูล 3-2-1[/color][/b]\n"
		+ "    หากตรวจพบไฟล์เสียหายหรือถูกเข้ารหัส ควรตัดการเชื่อมต่อ Wi-Fi ทันทีเพื่อป้องกันการแพร่กระจาย จากนั้นเก็บสำเนาหลักฐานแบบ Read-Only ก่อนตรวจสอบหาต้นตอ และกู้คืนจากสำเนาสำรองที่สะอาดตามหลัก 3-2-1\n\n"
		+ "[b][color=#0f3d7a]สรุปแนวทางปฏิบัติ[/color][/b]\n"
		+ "    การตรวจสอบแหล่งที่มาของไฟล์และสำรองงานอย่างสม่ำเสมอช่วยลดความเสียหายได้อย่างมีประสิทธิภาพ"
	)

func _get_full_report_bbcode() -> String:
	return _get_existing_report_bbcode() + _get_added_report_bbcode()

# Beat 2 (19:00): MsWord opens with half-written report -> scroll down -> paused time-lapse typing + bottom-right notification -> Save
func _play_work_beat_2_msword(token: int) -> void:
	_set_desktop_clock("19:00", "หน้าจอคอมพ์ - 19:00 น.")
	var ms_word: Control = _desktop_instance.ms_word_window if _desktop_instance else null
	if _desktop_instance and ms_word:
		_desktop_instance._open_app_window(ms_word, "MS Word")
		var mb := ms_word.find_child("MacroBanner", true, false) as Control
		if mb:
			mb.show()
		if _word_paper_scroll:
			_word_paper_scroll.visible = false
		if _word_title_label:
			_word_title_label.text = "(Ms Word) งานกลุ่ม/Report_Final.docx"
			_word_title_label.add_theme_color_override("font_color", Color(1, 1, 1, 1))
		if _word_count_label:
			_word_count_label.text = "94 words"

	var enable_btn: Control = ms_word.find_child("EnableButton", true, false) as Control if ms_word else null
	var save_btn: Control = ms_word.find_child("SaveButton", true, false) as Control if ms_word else null

	var existing_text: String = _get_existing_report_bbcode()
	var full_text: String = _get_full_report_bbcode()
	var existing_plain_len: int = existing_text.length()
	var full_plain_len: int = maxi(full_text.length(), 1)
	var base_ratio: float = clampf(float(existing_plain_len) / float(full_plain_len), 0.45, 0.65)
	var burst1_end: float = lerpf(base_ratio, 1.0, 0.34)
	var burst2_end: float = lerpf(base_ratio, 1.0, 0.72)

	var apply_typing_ratio := func(r: float) -> void:
		if _beat_token != token or not _word_paper_rtl:
			return
		_word_paper_rtl.visible_ratio = r
		if _word_count_label:
			_word_count_label.text = "%d words" % int(roundf(r * 184.0))
		if _word_paper_scroll:
			var vbar := _word_paper_scroll.get_v_scroll_bar()
			if vbar and vbar.max_value > 0.0:
				var scroll_r: float = clampf((r - base_ratio) / maxf(1.0 - base_ratio, 0.01), 0.0, 1.0)
				_word_paper_scroll.scroll_vertical = int(lerpf(vbar.max_value * 0.48, vbar.max_value, scroll_r))

	_beat_tween = create_tween()
	_beat_tween.tween_interval(0.35)
	_tween_cursor_to(_beat_tween, enable_btn, Vector2(675.0, 90.0), 0.80)
	_beat_tween.tween_interval(0.22)
	_beat_tween.tween_callback(func() -> void:
		if _beat_token != token:
			return
		_trigger_click_ripple(false)
		if ms_word:
			var mb := ms_word.find_child("MacroBanner", true, false) as Control
			if mb:
				mb.hide()
		if _word_status_label:
			_word_status_label.text = "Macros enabled."
		if _word_paper_scroll and _word_paper_rtl:
			_word_paper_scroll.visible = true
			_word_paper_scroll.scroll_vertical = 0
			_word_paper_rtl.text = full_text
			_word_paper_rtl.visible_ratio = base_ratio
	)
	# Scroll down slowly reading existing half-written report until last line sits near middle
	_beat_tween.tween_interval(0.55)
	_tween_cursor_to(_beat_tween, _word_paper_scroll, Vector2(490.0, 260.0), 0.75)
	_beat_tween.tween_method(func(t: float) -> void:
		if _beat_token != token or not _word_paper_scroll:
			return
		var vbar := _word_paper_scroll.get_v_scroll_bar()
		if vbar and vbar.max_value > 0.0:
			var smooth_t: float = t * t * (3.0 - 2.0 * t)
			_word_paper_scroll.scroll_vertical = int(smooth_t * vbar.max_value * 0.48)
	, 0.0, 1.0, 1.25)
	_beat_tween.tween_interval(0.35)
	# Burst 1: typing begins
	_beat_tween.tween_callback(func() -> void:
		if _beat_token == token:
			_trigger_click_ripple(false)
			_word_typing_active = true
	)
	_beat_tween.tween_method(apply_typing_ratio, base_ratio, burst1_end, 1.35)
	# Pause 1: short time-lapse pause (May pauses / thinks briefly)
	_beat_tween.tween_callback(func() -> void:
		if _beat_token == token:
			_word_typing_active = false
			_set_desktop_clock("19:01", "หน้าจอคอมพ์ - 19:01 น.")
	)
	_beat_tween.tween_interval(0.85)
	# Burst 2: slower typing + silent bottom-right notification pops up
	_beat_tween.tween_callback(func() -> void:
		if _beat_token == token:
			_word_typing_active = true
	)
	_beat_tween.tween_method(apply_typing_ratio, burst1_end, lerpf(burst1_end, burst2_end, 0.45), 0.75)
	_beat_tween.tween_callback(func() -> void:
		if _beat_token != token:
			return
		_play_beep(520.0, 0.07)
		if _desktop_instance:
			_desktop_instance._show_toast("[!] ระบบแจ้งเตือน: Office_Update_Helper กำลังทำงานเบื้องหลัง...")
	)
	_beat_tween.tween_method(apply_typing_ratio, lerpf(burst1_end, burst2_end, 0.45), burst2_end, 0.95)
	# Pause 2: second brief pause before finishing
	_beat_tween.tween_callback(func() -> void:
		if _beat_token == token:
			_word_typing_active = false
	)
	_beat_tween.tween_interval(0.80)
	# Burst 3: finish typing final paragraph
	_beat_tween.tween_callback(func() -> void:
		if _beat_token == token:
			_word_typing_active = true
	)
	_beat_tween.tween_method(apply_typing_ratio, burst2_end, 1.0, 1.20)
	_beat_tween.tween_callback(func() -> void:
		_word_typing_active = false
	)
	_beat_tween.tween_interval(0.35)
	_tween_cursor_to(_beat_tween, save_btn, Vector2(110.0, 92.0), 0.85)
	_beat_tween.tween_interval(0.20)
	_beat_tween.tween_callback(func() -> void:
		if _beat_token != token:
			return
		_trigger_click_ripple(false)
		if _word_count_label:
			_word_count_label.text = "Saved [OK] | 184 words"
		if _desktop_instance:
			_desktop_instance._show_toast("Microsoft Word: บันทึก Report_Final.docx เรียบร้อย")
	)
	_beat_tween.tween_interval(0.65)
	_beat_tween.tween_callback(func() -> void:
		if _beat_token == token:
			_advance_work_beat()
	)

# Beat 3 (19:02 -> 19:03): Clean, eerie file locking (no flashy progress bar) -> wait 2s -> cut to Scene 2
func _play_work_beat_3_infection(token: int) -> void:
	_set_desktop_clock("19:02", "หน้าจอคอมพ์ - 19:02 น.")
	_apply_scene_mood("dark_room_pc")

	var ms_word: Control = _desktop_instance.ms_word_window if _desktop_instance else null
	var folder_win: Control = _desktop_instance.downloaded_folder_window if _desktop_instance else null

	if _cloud_danger_banner:
		_cloud_danger_banner.visible = false
	if _tray_highlight_box:
		_tray_highlight_box.visible = false
	if _ransom_notepad:
		_ransom_notepad.visible = false

	_beat_tween = create_tween()
	_beat_tween.tween_interval(0.35)
	_beat_tween.tween_callback(func() -> void:
		if _beat_token != token:
			return
		if _desktop_instance and ms_word:
			_desktop_instance._close_app_window(ms_word)
		if _desktop_instance and folder_win:
			_desktop_instance._open_app_window(folder_win, "งานกลุ่ม")
			var alert_panel := folder_win.find_child("AlertFile", true, false) as Control
			if alert_panel:
				alert_panel.visible = true
	)
	_beat_tween.tween_interval(0.55)
	_beat_tween.tween_callback(func() -> void:
		if _beat_token != token:
			return
		_lock_folder_file(folder_win, "MSWordReport", "Report_Final.docx  ->  [LOCKED!]")
	)
	_beat_tween.tween_interval(0.55)
	_beat_tween.tween_callback(func() -> void:
		if _beat_token != token:
			return
		_lock_folder_file(folder_win, "PPPresentation", "Presentation.pptx  ->  [LOCKED!]")
	)
	_beat_tween.tween_interval(0.55)
	_beat_tween.tween_callback(func() -> void:
		if _beat_token != token:
			return
		_lock_folder_file(folder_win, "PNGNetworkDiagram", "Network_Diagram.png  ->  [LOCKED!]")
		_set_desktop_clock("19:03", "หน้าจอคอมพ์ - 19:03 น.")
	)
	# Hold 2 seconds on the locked folder, then cut straight out to Scene 2 (Idle_down + bubble + tutorial)
	_beat_tween.tween_interval(2.0)
	_beat_tween.tween_callback(func() -> void:
		if _beat_token == token:
			_finish_scene_to_playable_flashback()
	)

func _lock_folder_file(folder_win: Control, panel_name: String, locked_text: String) -> void:
	_play_beep(240.0, 0.12)
	if not folder_win:
		return
	var panel := folder_win.find_child(panel_name, true, false) as PanelContainer
	if panel:
		var lbl := panel.find_child("FileName", true, false) as Label
		if lbl:
			lbl.text = locked_text
			lbl.add_theme_color_override("font_color", Color(0.90, 0.10, 0.14, 1.0))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1.0, 0.91, 0.91, 1.0)
		sb.border_width_left = 2
		sb.border_width_top = 1
		sb.border_width_right = 1
		sb.border_width_bottom = 1
		sb.border_color = Color(0.92, 0.18, 0.20, 1.0)
		sb.corner_radius_top_left = 4
		sb.corner_radius_top_right = 4
		sb.corner_radius_bottom_left = 4
		sb.corner_radius_bottom_right = 4
		sb.content_margin_left = 4.0
		sb.content_margin_right = 4.0
		sb.content_margin_top = 3.0
		sb.content_margin_bottom = 3.0
		panel.add_theme_stylebox_override("panel", sb)

func _update_cloud_danger_pct(pct: int) -> void:
	if _cloud_danger_label:
		_cloud_danger_label.text = "[!] อันตราย! Wi-Fi ยังเชื่อมต่ออยู่ - มัลแวร์กำลังล็อกไฟล์และเชื่อมต่อเครือข่าย (%d%%)!" % pct
	if _cloud_danger_bar:
		_cloud_danger_bar.value = float(pct)

func _trigger_red_glitch_pulse() -> void:
	if _screen_glitch_rect:
		_screen_glitch_rect.visible = true
		_screen_glitch_rect.color.a = 0.42
		var gtw := create_tween()
		gtw.tween_property(_screen_glitch_rect, "color:a", 0.0, 0.40)
		gtw.tween_callback(func() -> void:
			if is_instance_valid(_screen_glitch_rect):
				_screen_glitch_rect.visible = false
		)
	if _red_flash_overlay:
		_red_flash_overlay.color.a = 0.34
		var rtw := create_tween()
		rtw.tween_property(_red_flash_overlay, "color:a", 0.0, 0.42)

func _show_may_gasp_dialogue() -> void:
	if not scene_dialogue_layer:
		return
	Playground.apply_dialogue_box_line(scene_dialogue_layer, {
		"speaker": "เมย์",
		"character": "may",
		"emotion": "shout",
		"text": MAY_GASP_TEXT
	})
	scene_dialogue_layer.visible = true
	is_typing = true
	if dialogue_rtl:
		dialogue_rtl.visible_ratio = 0.0
		if typewriter_tween and typewriter_tween.is_valid():
			typewriter_tween.kill()
		var speed_mult: float = 1.0
		var gs = get_node_or_null("/root/GlobalSettings")
		if gs:
			speed_mult = gs.text_speed_multiplier
		if speed_mult <= 0.0:
			dialogue_rtl.visible_ratio = 1.0
			_on_typing_finished()
		else:
			var dur: float = clampf(float(MAY_GASP_TEXT.length()) * 0.022 * speed_mult, 0.15, 2.1)
			typewriter_tween = create_tween()
			typewriter_tween.tween_property(dialogue_rtl, "visible_ratio", 1.0, dur)
			typewriter_tween.finished.connect(_on_typing_finished)
			_play_typewriter_sound_loop(MAY_GASP_TEXT.length(), dur)
	dialogue_line_started.emit("เมย์", MAY_GASP_TEXT)

# ---------------------------------------------------------------------------
# Cut back to dark bedroom in front of glowing red/blue monitor (2.5s) -> Scene 2
# ---------------------------------------------------------------------------
func _start_stunned_pause() -> void:
	if current_state == State.FLASHBACK_STUNNED or current_state == State.TRANSITION:
		return
	current_state = State.FLASHBACK_STUNNED
	state_timer = 0.0
	_word_typing_active = false
	_stunned_pulse_timer = 0.0
	_stunned_red_phase = true

	if _beat_tween and _beat_tween.is_valid():
		_beat_tween.kill()
	if _monitor_overlay:
		_monitor_overlay.visible = false
	if _desktop_instance:
		_desktop_instance.visible = false
	if scene_dialogue_layer:
		scene_dialogue_layer.visible = false
	if may_walk_sprite:
		may_walk_sprite.position = _get_desk_stand_position()
		may_walk_sprite.visible = true
		if may_walk_sprite.sprite_frames and may_walk_sprite.sprite_frames.has_animation(&"Idle_Up"):
			may_walk_sprite.play(&"Idle_Up")

	_apply_scene_mood("incident_red")
	if time_badge_label:
		time_badge_label.text = "ย้อนอดีต - 19:03 น. (เกิดเหตุ)"

	dialogue_finished.emit()
	TelemetryManager.track_quick_event("Scene_01", "dialogue_completed", {"dialogue_lines": 3 + DIALOGUE_SEQUENCE.size() + 1})

func _finish_scene_to_playable_flashback() -> void:
	if current_state == State.TRANSITION:
		return
	current_state = State.TRANSITION
	if _beat_tween and _beat_tween.is_valid():
		_beat_tween.kill()
	if _walk_tween and _walk_tween.is_valid():
		_walk_tween.kill()
	if _cold_open_overlay:
		_cold_open_overlay.visible = false
	if scene_dialogue_layer:
		scene_dialogue_layer.visible = false
	if _monitor_overlay:
		_monitor_overlay.visible = false
	if _desktop_instance:
		_desktop_instance.visible = false
	if _desk_face_glow:
		_desk_face_glow.visible = false

	var inv := get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state:
		inv.playground_state.flashback_started = true
		inv.playground_state.set_room_atmosphere("night_tense", inv.playground_state.lamp_on, inv.playground_state.speaker_bgm_enabled)

	fade_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var fade_tween := create_tween()
	fade_tween.tween_property(fade_overlay, "color:a", 1.0, 0.4)
	fade_tween.finished.connect(func() -> void:
		cutscene_completed.emit()
		_switch_to_next_scene()
	)

func _on_skip_pressed() -> void:
	if current_state == State.TRANSITION:
		return
	current_state = State.TRANSITION
	_word_typing_active = false
	_walk_is_moving = false
	if _beat_tween and _beat_tween.is_valid():
		_beat_tween.kill()
	if _walk_tween and _walk_tween.is_valid():
		_walk_tween.kill()
	if _cold_open_overlay:
		_cold_open_overlay.visible = false
	if bgm_player:
		bgm_player.stop()
	if outgoing_call_player:
		outgoing_call_player.stop()
	if ringtone_player:
		ringtone_player.stop()
	if scene_dialogue_layer:
		scene_dialogue_layer.visible = false
	if _monitor_overlay:
		_monitor_overlay.visible = false
	if _desktop_instance:
		_desktop_instance.visible = false
	if _desk_face_glow:
		_desk_face_glow.visible = false

	var inv := get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state:
		inv.playground_state.flashback_started = true
		inv.playground_state.set_room_atmosphere("night_tense", inv.playground_state.lamp_on, inv.playground_state.speaker_bgm_enabled)

	fade_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var fade_tween := create_tween()
	fade_tween.tween_property(fade_overlay, "color:a", 1.0, 0.25)
	fade_tween.finished.connect(func() -> void:
		cutscene_completed.emit()
		_switch_to_next_scene()
	)

func _switch_to_next_scene() -> void:
	if ResourceLoader.exists(SCENE_02_TUTORIAL_PATH):
		get_tree().change_scene_to_file(SCENE_02_TUTORIAL_PATH)
	else:
		push_error("Scene 2 Tutorial scene not found: " + SCENE_02_TUTORIAL_PATH)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		if canvas_layer:
			canvas_layer.visible = false
	elif what == NOTIFICATION_UNPAUSED:
		if canvas_layer:
			canvas_layer.visible = true

# --- Procedural Audio Synthesizers ---
func _generate_lofi_bgm_stream() -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = 22050
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	var sample_count: int = 22050 * 4
	var data := PackedByteArray()
	data.resize(sample_count)
	var notes: Array[float] = [261.63, 329.63, 392.00, 493.88, 220.00, 261.63, 329.63, 392.00]
	for i in range(sample_count):
		var t: float = float(i) / 22050.0
		var freq: float = notes[int(t * 2.0) % notes.size()]
		var val: float = sin(2.0 * PI * freq * t) * 0.4 + sin(2.0 * PI * (freq * 0.5) * t) * 0.2
		var env: float = clampf(sin(PI * fmod(t * 2.0, 1.0)), 0.1, 1.0)
		data[i] = int(clampf(128.0 + (val * env * 45.0), 0.0, 255.0))
	wav.data = data
	wav.loop_begin = 0
	wav.loop_end = sample_count
	return wav

func _generate_ringtone_stream() -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = 22050
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	var sample_count: int = int(22050 * 2.0)
	var data := PackedByteArray()
	data.resize(sample_count)
	for i in range(sample_count):
		var t: float = float(i) / 22050.0
		var byte_val: int = 128
		if t < 1.0:
			var wave: float = sin(2.0 * PI * 750.0 * t) * 0.4 + sin(2.0 * PI * 850.0 * t) * 0.4
			var pulse: float = sin(2.0 * PI * 20.0 * t)
			byte_val = int(clampf(128.0 + (wave * pulse * 50.0), 0.0, 255.0))
		data[i] = byte_val
	wav.data = data
	wav.loop_begin = 0
	wav.loop_end = sample_count
	return wav

func _generate_typewriter_click() -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = 22050
	var sample_count: int = int(22050 * 0.02)
	var data := PackedByteArray()
	data.resize(sample_count)
	for i in range(sample_count):
		var t: float = float(i) / float(sample_count)
		var decay: float = 1.0 - t
		var wave: float = sin(2.0 * PI * 1400.0 * (float(i) / 22050.0)) * decay
		data[i] = int(clampf(128.0 + (wave * 35.0), 0.0, 255.0))
	wav.data = data
	return wav

func _play_beep(freq: float, duration: float) -> void:
	if not sfx_player:
		return
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = 22050
	var sample_count: int = int(22050 * duration)
	var data := PackedByteArray()
	data.resize(sample_count)
	for i in range(sample_count):
		var t: float = float(i) / 22050.0
		var decay: float = 1.0 - (float(i) / float(sample_count))
		var wave: float = sin(2.0 * PI * freq * t) * decay
		data[i] = int(clampf(128.0 + (wave * 45.0), 0.0, 255.0))
	wav.data = data
	sfx_player.stream = wav
	sfx_player.play()
