class_name Cutscene01Intro extends Node2D

## Act 0 & Act 1A Cutscene (v2.0 V2-05):
## 1. OPENING_TIME_CARD -> COLD_OPEN (21:30): Slow fade-in with centered time card, then centered spotlight dialogue so the player reads comfortably.
## 2. TIME_CARD: "3 ชั่วโมงก่อนหน้า — 18:50" banner shifts room mood to dusk magenta-purple with blue city window light.
## 3. INTRO_CHILL -> INCOMING_CALL -> DIALOGUE: May relaxes on bed, Mesa calls urging group report before deadline.
## 4. DARK_ROOM_WORK: Cut to May working at PC in a dark room with bright monitor light glowing onto her face.
## 5. FLASHBACK_WORK: Enter the PC screen (simulated OS monitor frame) showing GG Disk -> MS Word typing -> ReadMe_to_recovery.txt -> files locking one by one.
## 6. FLASHBACK_STUNNED: Cut back out of the screen to dark room, 3.0s stunned pause -> transitions to Scene_02_Tutorial (Playground tutorial).

signal cutscene_started
signal incoming_call_started
signal call_answered
signal dialogue_line_started(speaker: String, text: String)
signal dialogue_line_completed(index: int)
signal dialogue_finished
signal cutscene_completed

const SCENE_02_TUTORIAL_PATH: String = "res://scenes/world_scenes/scene_02_tutorial/Scene_02_Tutorial.tscn"
const INCOMING_CALL_MODAL_SCENE: PackedScene = preload("res://ui/overlays/incoming_call_modal.tscn")
const CUTSCENE_DIALOGUE_BOX_SCENE: PackedScene = preload("res://ui/overlays/cutscene_dialogue_box.tscn")
const EmotionAvatarClass = preload("res://ui/icon_emotion/character_emotion_avatar.gd")
const FONT_THAI: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")
const FONT_THAI_REG: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Regular.ttf")
const FONT_THAI_BOLD: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Bold.ttf")
const FONT_MONO: FontFile = preload("res://assets/fonts/Share_Tech_Mono/ShareTechMono-Regular.ttf")

const COLD_OPEN_SEQUENCE: Array[Dictionary] = [
	{
		"speaker": "เมย์",
		"character": "may",
		"emotion": "shock",
		"text": "พี่มาร์ชคะ! แย่แล้ว ไฟล์รายงานในคอมเปิดไม่ได้เลย เหมือนโดนมัลแวร์ล็อกหมดแล้ว!"
	},
	{
		"speaker": "พี่มาร์ช (แชท)",
		"character": "march",
		"emotion": "normal",
		"text": "ใจเย็นๆ น้องเมย์ อย่าเพิ่งรีบกดลบไฟล์หรือสั่งซ่อมอะไรมั่วบนเครื่องนะ!"
	},
	{
		"speaker": "พี่มาร์ช (แชท)",
		"character": "march",
		"emotion": "confuse",
		"text": "ตั้งสติแล้วเล่าให้พี่ฟังตั้งแต่ต้น ว่าตั้งแต่ช่วง 6 โมงเย็นเกิดอะไรขึ้น แล้วลองทำอะไรไปแล้วบ้าง"
	},
	{
		"speaker": "เมย์",
		"character": "may",
		"emotion": "tire",
		"text": "เอ่อ... ย้อนกลับไปเมื่อประมาณ 3 ชั่วโมงก่อน ตอนที่เมษาโทรมาตามงาน..."
	}
]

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

const WORK_BEATS: Array[Dictionary] = [
	{
		"time": "18:55",
		"title": "GG Disk — ดาวน์โหลดไฟล์งานกลุ่ม",
		"detail": "เปิดโฟลเดอร์ 'งานกลุ่ม' โหลดไฟล์ Report_Final.docx จาก mesasohot.sukj@universcity.example",
		"badge": "Cloud Auto-Sync: ON",
		"accent": Color(0.24, 0.58, 0.96, 1.0),
		"danger": false
	},
	{
		"time": "19:00",
		"title": "Microsoft Word — กด Enable Content & บันทึกงาน",
		"detail": "กด 'Enable Content' เพื่อเปิดแก้เอกสารและเรียบเรียงรายงานจนครบ แล้วกด Save",
		"badge": "Macro Enabled",
		"accent": Color(0.92, 0.66, 0.16, 1.0),
		"danger": false
	},
	{
		"time": "19:02",
		"title": "[!] พบไฟล์แปลก: ReadMe_to_recovery.txt",
		"detail": "เปิดอ่านเจอข้อความขู่: '=== SAY GOODBYE TO YOUR FILES ===' หน้าจอเริ่มกระพริบ!",
		"badge": "ALERT",
		"accent": Color(0.94, 0.24, 0.24, 1.0),
		"danger": true
	},
	{
		"time": "19:03",
		"title": "ไฟล์งานกลุ่มถูกล็อกต่อเนื่อง!",
		"detail": "Report_Final.docx [Corrupted]  •  Presentation.pptx [Corrupted]  •  Network_Diagram.png [Corrupted]",
		"badge": "CORRUPTED",
		"accent": Color(0.86, 0.12, 0.16, 1.0),
		"danger": true
	}
]

# Audio Players
var bgm_player: AudioStreamPlayer
var ringtone_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer
var typewriter_player: AudioStreamPlayer

# Scene Characters & Mood Visuals
var may_node: Node2D
var may_sprite: Sprite2D
var may_standing_sprite: Sprite2D
var music_notes_container: Node2D
var music_note_timer: float = 0.0
var surprise_badge: Label
var room_modulate: CanvasModulate

# UI Nodes
var canvas_layer: CanvasLayer
var incoming_call_modal: PanelContainer
var dialogue_box: PanelContainer
var speaker_avatar_rect: TextureRect
var speaker_name_label: Label
var dialogue_text_label: Label
var prompt_arrow: Label
var fade_overlay: ColorRect
var time_badge_pill: PanelContainer
var time_badge_label: Label
var skip_hint_label: Label
var time_card_overlay: PanelContainer
var time_card_title: Label
var time_card_sub: Label
var work_montage_panel: PanelContainer
var work_time_lbl: Label
var work_badge_lbl: Label
var work_title_lbl: Label
var work_detail_lbl: Label
var work_progress: ProgressBar

enum State { OPENING_TIME_CARD, COLD_OPEN, TIME_CARD, INTRO_CHILL, INCOMING_CALL, DIALOGUE, DARK_ROOM_WORK, FLASHBACK_WORK, FLASHBACK_STUNNED, TRANSITION }
var current_state: State = State.OPENING_TIME_CARD
var state_timer: float = 0.0

var _active_sequence: Array[Dictionary] = []
var current_dialogue_idx: int = -1
var is_typing: bool = false
var typewriter_tween: Tween
var _work_beat_idx: int = -1
var _red_flash_overlay: ColorRect
var _center_backdrop: ColorRect
var _desk_face_glow: Polygon2D
var _work_screen_clock: Label
var _work_app_title: Label
var _work_app_body: RichTextLabel
var _work_app_status: Label
var _work_app_bar: ColorRect
var _work_ransom_popup: PanelContainer
var _work_file_rows: Array[Label] = []
var _default_dialogue_offsets: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	if has_node("/root/GlobalSettings"):
		GlobalSettings.preload_scene_async(SCENE_02_TUTORIAL_PATH)

	_hide_non_flashback_props()
	_setup_audio_players()
	_setup_may_visuals()
	_setup_ui()
	_start_opening_time_card()

func _hide_non_flashback_props() -> void:
	var io_root := get_node_or_null("Map/InteractObject")
	if io_root:
		for prop_name: String in ["EVDrive", "Notebook"]:
			var prop := io_root.get_node_or_null(prop_name)
			if prop and prop is CanvasItem:
				prop.hide()
	room_modulate = get_node_or_null("Map/RoomMoodModulate") as CanvasModulate

func _apply_scene_mood(mood: String) -> void:
	var tint := Color(0.24, 0.30, 0.48, 1.0)
	if mood == "evening_warm":
		# Cool dark night atmosphere throughout
		tint = Color(0.26, 0.32, 0.50, 1.0)
	elif mood == "dark_room_pc":
		# Dark room where monitor light dominates onto May's face
		tint = Color(0.16, 0.20, 0.34, 1.0)
	elif mood == "incident_red":
		tint = Color(0.32, 0.16, 0.24, 1.0)
	if room_modulate:
		var tw := create_tween()
		tw.tween_property(room_modulate, "color", tint, 0.55)

	var desk_light := get_node_or_null("Map/Lighting/DesktopLight") as PointLight2D
	var lamp_light := get_node_or_null("Map/Lighting/LampLight") as PointLight2D
	var win_light := get_node_or_null("Map/Lighting/WindowLight") as PointLight2D
	if desk_light:
		if mood == "dark_room_pc":
			desk_light.color = Color(0.46, 0.84, 1.0, 1.0)
			desk_light.energy = 1.75
		elif mood == "incident_red":
			desk_light.color = Color(1.0, 0.32, 0.36, 1.0)
			desk_light.energy = 1.45
		elif mood == "evening_warm":
			desk_light.color = Color(0.48, 0.80, 1.0, 1.0)
			desk_light.energy = 0.95
		else:
			desk_light.color = Color(0.48, 0.80, 1.0, 1.0)
			desk_light.energy = 0.95
	if lamp_light:
		lamp_light.color = Color(0.68, 0.78, 0.96, 1.0)
		if mood == "dark_room_pc":
			lamp_light.energy = 0.08
		elif mood == "evening_warm":
			lamp_light.energy = 0.35
		else:
			lamp_light.energy = 0.30
	if win_light:
		if mood == "evening_warm":
			win_light.color = Color(0.34, 0.56, 0.98, 1.0)
			win_light.energy = 0.70
		elif mood == "dark_room_pc":
			win_light.color = Color(0.28, 0.48, 0.95, 1.0)
			win_light.energy = 0.42
		else:
			win_light.color = Color(0.34, 0.56, 0.96, 1.0)
			win_light.energy = 0.38
	if _desk_face_glow:
		_desk_face_glow.visible = (mood == "dark_room_pc" or mood == "incident_red")
		_desk_face_glow.color = Color(1.0, 0.25, 0.30, 0.24) if mood == "incident_red" else Color(0.48, 0.86, 1.0, 0.26)

func _setup_audio_players() -> void:
	bgm_player = AudioStreamPlayer.new()
	bgm_player.name = "BgmPlayer"
	bgm_player.bus = "BGM"
	bgm_player.volume_db = -12.0
	bgm_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	bgm_player.stream = _generate_lofi_bgm_stream()
	add_child(bgm_player)

	ringtone_player = AudioStreamPlayer.new()
	ringtone_player.name = "RingtonePlayer"
	ringtone_player.bus = "SFX"
	ringtone_player.volume_db = -8.0
	ringtone_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	ringtone_player.stream = _generate_ringtone_stream()
	add_child(ringtone_player)

	sfx_player = AudioStreamPlayer.new()
	sfx_player.name = "SfxPlayer"
	sfx_player.bus = "SFX"
	sfx_player.volume_db = -6.0
	sfx_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(sfx_player)

	typewriter_player = AudioStreamPlayer.new()
	typewriter_player.name = "TypewriterPlayer"
	typewriter_player.bus = "SFX"
	typewriter_player.volume_db = -18.0
	typewriter_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	typewriter_player.stream = _generate_typewriter_click()
	add_child(typewriter_player)

func _setup_may_visuals() -> void:
	may_node = get_node_or_null("MayOnBed")
	if not may_node:
		may_node = Node2D.new()
		may_node.name = "MayOnBed"
		may_node.z_index = 5
		add_child(may_node)

	var bed_node := get_node_or_null("Map/InteractObject/Bed") as Node2D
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

	# May standing in front of Desktop PC for 21:30 Cold Open & Flashback Work/Stunned beats
	may_standing_sprite = Sprite2D.new()
	may_standing_sprite.name = "MayStandingAtDesk"
	may_standing_sprite.z_index = 6
	may_standing_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	may_standing_sprite.scale = Vector2(2.0, 2.0)
	var desk_node := get_node_or_null("Map/InteractObject/Desktop") as Node2D
	if desk_node:
		may_standing_sprite.global_position = desk_node.global_position + Vector2(0.0, 56.0)
	else:
		may_standing_sprite.position = Vector2(408.0, 260.0)
	var stand_path := "res://assets/sprite/The Female Adventurer - Free/Idle/Idle_Up.png"
	if ResourceLoader.exists(stand_path):
		var atlas := AtlasTexture.new()
		atlas.atlas = load(stand_path)
		atlas.region = Rect2(11, 18, 28, 28)
		may_standing_sprite.texture = atlas
	add_child(may_standing_sprite)

	# Subtle additive glow cone from the monitor hitting May's face in dark-room scenes
	_desk_face_glow = Polygon2D.new()
	_desk_face_glow.name = "MonitorFaceGlow"
	_desk_face_glow.z_index = 7
	_desk_face_glow.visible = false
	_desk_face_glow.color = Color(0.48, 0.86, 1.0, 0.26)
	if desk_node:
		_desk_face_glow.global_position = desk_node.global_position
	else:
		_desk_face_glow.position = Vector2(204.0, 103.0)
	_desk_face_glow.polygon = PackedVector2Array([
		Vector2(-18, 6),
		Vector2(18, 6),
		Vector2(38, 68),
		Vector2(-38, 68)
	])
	add_child(_desk_face_glow)

func _setup_ui() -> void:
	canvas_layer = get_node_or_null("CanvasLayer") as CanvasLayer
	if not canvas_layer:
		canvas_layer = CanvasLayer.new()
		canvas_layer.name = "CanvasLayer"
		add_child(canvas_layer)

	var existing_call: Node = canvas_layer.get_node_or_null("Incoming_Call_UI")
	if existing_call and existing_call.get_child_count() == 0:
		canvas_layer.remove_child(existing_call)
		existing_call.queue_free()
		existing_call = null
	if existing_call is PanelContainer:
		incoming_call_modal = existing_call as PanelContainer
	else:
		incoming_call_modal = INCOMING_CALL_MODAL_SCENE.instantiate() as PanelContainer
		incoming_call_modal.name = "Incoming_Call_UI"
		canvas_layer.add_child(incoming_call_modal)
	incoming_call_modal.visible = false
	if incoming_call_modal.has_signal("answered"):
		incoming_call_modal.connect("answered", _answer_call)
	else:
		incoming_call_modal.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
				_answer_call()
		)

	var existing_dialogue: Node = canvas_layer.get_node_or_null("Dialogue_Box")
	if existing_dialogue and existing_dialogue.get_child_count() == 0:
		canvas_layer.remove_child(existing_dialogue)
		existing_dialogue.queue_free()
		existing_dialogue = null
	if existing_dialogue is PanelContainer:
		dialogue_box = existing_dialogue as PanelContainer
	else:
		dialogue_box = CUTSCENE_DIALOGUE_BOX_SCENE.instantiate() as PanelContainer
		dialogue_box.name = "Dialogue_Box"
		canvas_layer.add_child(dialogue_box)
	dialogue_box.visible = false

	speaker_avatar_rect = dialogue_box.find_child("AvatarRect", true, false) as TextureRect
	speaker_name_label = dialogue_box.find_child("SpeakerNameLabel", true, false) as Label
	dialogue_text_label = dialogue_box.find_child("DialogueTextLabel", true, false) as Label
	prompt_arrow = dialogue_box.find_child("PromptArrow", true, false) as Label

	if dialogue_box.has_signal("advance_requested"):
		dialogue_box.connect("advance_requested", _handle_advance_input)
	else:
		dialogue_box.gui_input.connect(_on_dialogue_box_gui_input)

	_default_dialogue_offsets = {
		"anchor_left": dialogue_box.anchor_left,
		"anchor_right": dialogue_box.anchor_right,
		"anchor_top": dialogue_box.anchor_top,
		"anchor_bottom": dialogue_box.anchor_bottom,
		"offset_left": dialogue_box.offset_left,
		"offset_right": dialogue_box.offset_right,
		"offset_top": dialogue_box.offset_top,
		"offset_bottom": dialogue_box.offset_bottom
	}

	_center_backdrop = ColorRect.new()
	_center_backdrop.name = "CenterFocusBackdrop"
	_center_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_center_backdrop.color = Color(0.02, 0.03, 0.08, 0.62)
	_center_backdrop.visible = false
	_center_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas_layer.add_child(_center_backdrop)
	canvas_layer.move_child(_center_backdrop, dialogue_box.get_index())

	_build_time_badge()
	_build_time_card_overlay()
	_build_work_montage_panel()

	_red_flash_overlay = ColorRect.new()
	_red_flash_overlay.name = "IncidentFlashOverlay"
	_red_flash_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_red_flash_overlay.color = Color(0.85, 0.08, 0.12, 0.0)
	_red_flash_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas_layer.add_child(_red_flash_overlay)

	fade_overlay = ColorRect.new()
	fade_overlay.name = "FadeOverlay"
	fade_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_overlay.color = Color(0, 0, 0, 1.0)
	fade_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas_layer.add_child(fade_overlay)

	var in_tween := create_tween()
	in_tween.tween_property(fade_overlay, "color:a", 0.0, 1.05).set_trans(Tween.TRANS_SINE)

func _build_time_badge() -> void:
	time_badge_pill = PanelContainer.new()
	time_badge_pill.name = "TimeBadgePill"
	time_badge_pill.anchor_left = 0.0
	time_badge_pill.anchor_top = 0.0
	time_badge_pill.offset_left = 18.0
	time_badge_pill.offset_top = 14.0
	time_badge_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.09, 0.16, 0.88)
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
	sb.content_margin_top = 5.0
	sb.content_margin_bottom = 5.0
	time_badge_pill.add_theme_stylebox_override("panel", sb)
	canvas_layer.add_child(time_badge_pill)

	time_badge_label = Label.new()
	time_badge_label.text = "ปัจจุบัน — 21:30 น."
	time_badge_label.add_theme_font_override("font", FONT_THAI_BOLD)
	time_badge_label.add_theme_font_size_override("font_size", 12)
	time_badge_label.add_theme_color_override("font_color", Color(0.94, 0.97, 1.0, 1.0))
	time_badge_pill.add_child(time_badge_label)

	skip_hint_label = Label.new()
	skip_hint_label.name = "CutsceneHintLabel"
	skip_hint_label.anchor_left = 1.0
	skip_hint_label.anchor_right = 1.0
	skip_hint_label.anchor_top = 0.0
	skip_hint_label.offset_left = -260.0
	skip_hint_label.offset_right = -18.0
	skip_hint_label.offset_top = 16.0
	skip_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	skip_hint_label.text = "[Space] ดำเนินการต่อ  •  [Tab] ข้ามไปห้องนอน"
	skip_hint_label.add_theme_font_override("font", FONT_THAI_REG)
	skip_hint_label.add_theme_font_size_override("font_size", 11)
	skip_hint_label.add_theme_color_override("font_color", Color(0.88, 0.92, 0.98, 0.78))
	skip_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas_layer.add_child(skip_hint_label)

func _build_time_card_overlay() -> void:
	time_card_overlay = PanelContainer.new()
	time_card_overlay.name = "FlashbackTimeCard"
	time_card_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	time_card_overlay.visible = false
	time_card_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.04, 0.08, 0.94)
	time_card_overlay.add_theme_stylebox_override("panel", sb)
	canvas_layer.add_child(time_card_overlay)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	time_card_overlay.add_child(cc)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	cc.add_child(vb)

	time_card_title = Label.new()
	time_card_title.text = "3 ชั่วโมงก่อนหน้า — 18:50"
	time_card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	time_card_title.add_theme_font_override("font", FONT_THAI_BOLD)
	time_card_title.add_theme_font_size_override("font_size", 26)
	time_card_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.62, 1.0))
	vb.add_child(time_card_title)

	time_card_sub = Label.new()
	time_card_sub.text = "ห้องนอนของเมย์ • ก่อนเกิดเหตุไฟล์รายงานถูกล็อก"
	time_card_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	time_card_sub.add_theme_font_override("font", FONT_THAI_REG)
	time_card_sub.add_theme_font_size_override("font_size", 14)
	time_card_sub.add_theme_color_override("font_color", Color(0.84, 0.89, 0.96, 0.88))
	vb.add_child(time_card_sub)

func _build_work_montage_panel() -> void:
	# Monitor-framed simulated OS screen so the player feels they stepped inside May's PC
	work_montage_panel = PanelContainer.new()
	work_montage_panel.name = "FlashbackWorkMontage"
	work_montage_panel.visible = false
	work_montage_panel.anchor_left = 0.06
	work_montage_panel.anchor_right = 0.94
	work_montage_panel.anchor_top = 0.08
	work_montage_panel.anchor_bottom = 0.90
	work_montage_panel.offset_left = 0.0
	work_montage_panel.offset_right = 0.0
	work_montage_panel.offset_top = 0.0
	work_montage_panel.offset_bottom = 0.0
	work_montage_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bezel := StyleBoxFlat.new()
	bezel.bg_color = Color(0.05, 0.07, 0.12, 0.98)
	bezel.border_width_left = 8
	bezel.border_width_top = 8
	bezel.border_width_right = 8
	bezel.border_width_bottom = 12
	bezel.border_color = Color(0.14, 0.18, 0.26, 1.0)
	bezel.corner_radius_top_left = 12
	bezel.corner_radius_top_right = 12
	bezel.corner_radius_bottom_left = 12
	bezel.corner_radius_bottom_right = 12
	bezel.content_margin_left = 0.0
	bezel.content_margin_right = 0.0
	bezel.content_margin_top = 0.0
	bezel.content_margin_bottom = 0.0
	bezel.shadow_size = 24
	bezel.shadow_color = Color(0.12, 0.45, 0.85, 0.35)
	work_montage_panel.add_theme_stylebox_override("panel", bezel)
	canvas_layer.add_child(work_montage_panel)

	var screen_root := VBoxContainer.new()
	screen_root.add_theme_constant_override("separation", 0)
	screen_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	screen_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	work_montage_panel.add_child(screen_root)

	# Desktop area
	var desktop_bg := ColorRect.new()
	desktop_bg.color = Color(0.10, 0.18, 0.32, 1.0)
	desktop_bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desktop_bg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	screen_root.add_child(desktop_bg)

	var desktop_hbox := HBoxContainer.new()
	desktop_hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	desktop_hbox.offset_left = 14.0
	desktop_hbox.offset_right = -14.0
	desktop_hbox.offset_top = 12.0
	desktop_hbox.offset_bottom = -12.0
	desktop_hbox.add_theme_constant_override("separation", 14)
	desktop_bg.add_child(desktop_hbox)

	# Left desktop icons strip
	var icons_col := VBoxContainer.new()
	icons_col.custom_minimum_size = Vector2(78, 0)
	icons_col.add_theme_constant_override("separation", 10)
	desktop_hbox.add_child(icons_col)
	for ic_text: String in ["[D]\nGG Disk", "[W]\nWord", "[F]\nงานกลุ่ม", "[X]\nRecycle"]:
		var ic := Label.new()
		ic.text = ic_text
		ic.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ic.add_theme_font_override("font", FONT_THAI_REG)
		ic.add_theme_font_size_override("font_size", 11)
		ic.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0, 0.9))
		icons_col.add_child(ic)

	# Active app window inside the simulated desktop
	var app_win := PanelContainer.new()
	app_win.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	app_win.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var win_sb := StyleBoxFlat.new()
	win_sb.bg_color = Color(0.95, 0.96, 0.99, 1.0)
	win_sb.border_width_left = 1
	win_sb.border_width_top = 1
	win_sb.border_width_right = 1
	win_sb.border_width_bottom = 1
	win_sb.border_color = Color(0.32, 0.62, 0.96, 0.95)
	win_sb.corner_radius_top_left = 6
	win_sb.corner_radius_top_right = 6
	win_sb.corner_radius_bottom_left = 6
	win_sb.corner_radius_bottom_right = 6
	win_sb.shadow_size = 10
	win_sb.shadow_color = Color(0, 0, 0, 0.32)
	app_win.add_theme_stylebox_override("panel", win_sb)
	desktop_hbox.add_child(app_win)

	var win_vb := VBoxContainer.new()
	win_vb.add_theme_constant_override("separation", 0)
	app_win.add_child(win_vb)

	# Window title bar
	var bar_host := PanelContainer.new()
	_work_app_bar = ColorRect.new()
	_work_app_bar.color = Color(0.18, 0.44, 0.80, 1.0)
	_work_app_bar.custom_minimum_size = Vector2(0, 30)
	bar_host.add_child(_work_app_bar)
	var bar_hb := HBoxContainer.new()
	bar_hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	bar_hb.offset_left = 10.0
	bar_hb.offset_right = -10.0
	_work_app_bar.add_child(bar_hb)

	work_title_lbl = Label.new()
	work_title_lbl.text = "GG Disk"
	work_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	work_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	work_title_lbl.add_theme_font_override("font", FONT_THAI_BOLD)
	work_title_lbl.add_theme_font_size_override("font_size", 13)
	work_title_lbl.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	bar_hb.add_child(work_title_lbl)

	work_badge_lbl = Label.new()
	work_badge_lbl.text = "Cloud Auto-Sync: ON"
	work_badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	work_badge_lbl.add_theme_font_override("font", FONT_MONO)
	work_badge_lbl.add_theme_font_size_override("font_size", 11)
	work_badge_lbl.add_theme_color_override("font_color", Color(0.92, 0.98, 1.0, 0.95))
	bar_hb.add_child(work_badge_lbl)
	win_vb.add_child(bar_host)

	# Window content
	var body_pad := MarginContainer.new()
	body_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_pad.add_theme_constant_override("margin_left", 14)
	body_pad.add_theme_constant_override("margin_right", 14)
	body_pad.add_theme_constant_override("margin_top", 12)
	body_pad.add_theme_constant_override("margin_bottom", 10)
	win_vb.add_child(body_pad)

	var body_vb := VBoxContainer.new()
	body_vb.add_theme_constant_override("separation", 8)
	body_pad.add_child(body_vb)

	work_detail_lbl = Label.new()
	work_detail_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	work_detail_lbl.add_theme_font_override("font", FONT_THAI_REG)
	work_detail_lbl.add_theme_font_size_override("font_size", 13)
	work_detail_lbl.add_theme_color_override("font_color", Color(0.14, 0.18, 0.25, 1.0))
	body_vb.add_child(work_detail_lbl)

	# File list preview inside folder / working beats
	_work_file_rows.clear()
	for fname: String in ["Report_Final.docx", "Presentation.pptx", "Network_Diagram.png"]:
		var row := Label.new()
		row.text = "  • " + fname
		row.add_theme_font_override("font", FONT_MONO)
		row.add_theme_font_size_override("font_size", 12)
		row.add_theme_color_override("font_color", Color(0.20, 0.30, 0.45, 1.0))
		body_vb.add_child(row)
		_work_file_rows.append(row)

	# Ransomware alert popup inside the screen
	_work_ransom_popup = PanelContainer.new()
	_work_ransom_popup.visible = false
	var rsb := StyleBoxFlat.new()
	rsb.bg_color = Color(0.14, 0.03, 0.05, 0.96)
	rsb.border_width_left = 2
	rsb.border_width_top = 2
	rsb.border_width_right = 2
	rsb.border_width_bottom = 2
	rsb.border_color = Color(0.95, 0.20, 0.24, 1.0)
	rsb.content_margin_left = 10.0
	rsb.content_margin_right = 10.0
	rsb.content_margin_top = 8.0
	rsb.content_margin_bottom = 8.0
	_work_ransom_popup.add_theme_stylebox_override("panel", rsb)
	var rlbl := Label.new()
	rlbl.text = "ReadMe_to_recovery.txt\n=== SAY GOODBYE TO YOUR FILES ===\nไฟล์งานกลุ่มกำลังถูกเข้ารหัสและเสียหาย!"
	rlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rlbl.add_theme_font_override("font", FONT_MONO)
	rlbl.add_theme_font_size_override("font_size", 12)
	rlbl.add_theme_color_override("font_color", Color(1.0, 0.42, 0.42, 1.0))
	_work_ransom_popup.add_child(rlbl)
	body_vb.add_child(_work_ransom_popup)

	var body_spacer := Control.new()
	body_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_vb.add_child(body_spacer)

	work_progress = ProgressBar.new()
	work_progress.min_value = 0.0
	work_progress.max_value = float(WORK_BEATS.size())
	work_progress.value = 1.0
	work_progress.show_percentage = false
	work_progress.custom_minimum_size = Vector2(0, 8)
	body_vb.add_child(work_progress)

	# Taskbar strip
	var taskbar := PanelContainer.new()
	var tb_sb := StyleBoxFlat.new()
	tb_sb.bg_color = Color(0.08, 0.11, 0.18, 0.98)
	tb_sb.content_margin_left = 12.0
	tb_sb.content_margin_right = 12.0
	tb_sb.content_margin_top = 4.0
	tb_sb.content_margin_bottom = 4.0
	taskbar.add_theme_stylebox_override("panel", tb_sb)
	screen_root.add_child(taskbar)

	var tb_hb := HBoxContainer.new()
	taskbar.add_child(tb_hb)
	var start_lbl := Label.new()
	start_lbl.text = "⊞ Start   •   Wi-Fi: ON"
	start_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start_lbl.add_theme_font_override("font", FONT_MONO)
	start_lbl.add_theme_font_size_override("font_size", 11)
	start_lbl.add_theme_color_override("font_color", Color(0.82, 0.90, 1.0, 0.95))
	tb_hb.add_child(start_lbl)

	work_time_lbl = Label.new()
	work_time_lbl.text = "18:55 น."
	work_time_lbl.add_theme_font_override("font", FONT_MONO)
	work_time_lbl.add_theme_font_size_override("font_size", 12)
	work_time_lbl.add_theme_color_override("font_color", Color(0.65, 0.88, 1.0, 1.0))
	tb_hb.add_child(work_time_lbl)

func _process(delta: float) -> void:
	state_timer += delta

	if current_state == State.INTRO_CHILL:
		music_note_timer += delta
		if music_note_timer >= 0.85:
			music_note_timer = 0.0
			_spawn_music_note()

	if prompt_arrow and prompt_arrow.visible:
		var pulse: float = (sin(Time.get_ticks_msec() / 150.0) + 1.0) * 0.5
		prompt_arrow.modulate.a = lerp(0.25, 1.0, pulse)

	match current_state:
		State.OPENING_TIME_CARD:
			if state_timer >= 2.2:
				_start_cold_open()
		State.TIME_CARD:
			if state_timer >= 2.0:
				_start_intro_chill()
		State.INTRO_CHILL:
			if state_timer >= 1.8:
				_start_incoming_call()
		State.INCOMING_CALL:
			if state_timer >= 2.1:
				_answer_call()
		State.DARK_ROOM_WORK:
			if state_timer >= 2.4:
				_start_flashback_work_montage()
		State.FLASHBACK_WORK:
			if state_timer >= 2.2:
				_advance_work_beat()
		State.FLASHBACK_STUNNED:
			if state_timer >= 3.0:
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
		State.OPENING_TIME_CARD:
			_start_cold_open()
		State.COLD_OPEN:
			_advance_dialogue()
		State.TIME_CARD:
			_start_intro_chill()
		State.INTRO_CHILL:
			_start_incoming_call()
		State.INCOMING_CALL:
			_answer_call()
		State.DIALOGUE:
			_advance_dialogue()
		State.DARK_ROOM_WORK:
			_start_flashback_work_montage()
		State.FLASHBACK_WORK:
			_advance_work_beat()
		State.FLASHBACK_STUNNED:
			_finish_scene_to_playable_flashback()

func _on_dialogue_box_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_handle_advance_input()

func _set_dialogue_centered(centered: bool) -> void:
	if not dialogue_box:
		return
	if _center_backdrop:
		_center_backdrop.visible = centered
	if centered:
		dialogue_box.anchor_left = 0.5
		dialogue_box.anchor_right = 0.5
		dialogue_box.anchor_top = 0.5
		dialogue_box.anchor_bottom = 0.5
		dialogue_box.offset_left = -226.0
		dialogue_box.offset_right = 226.0
		dialogue_box.offset_top = -52.0
		dialogue_box.offset_bottom = 52.0
	elif not _default_dialogue_offsets.is_empty():
		dialogue_box.anchor_left = float(_default_dialogue_offsets["anchor_left"])
		dialogue_box.anchor_right = float(_default_dialogue_offsets["anchor_right"])
		dialogue_box.anchor_top = float(_default_dialogue_offsets["anchor_top"])
		dialogue_box.anchor_bottom = float(_default_dialogue_offsets["anchor_bottom"])
		dialogue_box.offset_left = float(_default_dialogue_offsets["offset_left"])
		dialogue_box.offset_right = float(_default_dialogue_offsets["offset_right"])
		dialogue_box.offset_top = float(_default_dialogue_offsets["offset_top"])
		dialogue_box.offset_bottom = float(_default_dialogue_offsets["offset_bottom"])

# ---------------------------------------------------------------------------
# Act 0: Slow Fade-In Time Card -> Centered Cold Open (21:30)
# ---------------------------------------------------------------------------
func _start_opening_time_card() -> void:
	current_state = State.OPENING_TIME_CARD
	state_timer = 0.0
	_apply_scene_mood("night_tense")
	if may_node:
		may_node.visible = false
	if may_standing_sprite:
		may_standing_sprite.visible = true
	if dialogue_box:
		dialogue_box.visible = false
	if time_badge_pill:
		time_badge_pill.visible = false
	if time_card_title:
		time_card_title.text = "ปัจจุบัน — 21:30 น."
		time_card_title.add_theme_color_override("font_color", Color(0.66, 0.86, 1.0, 1.0))
	if time_card_sub:
		time_card_sub.text = "ห้องนอนของเมย์ • คืนก่อนเดดไลน์รายงานกลุ่ม"
	if time_card_overlay:
		time_card_overlay.visible = true
		time_card_overlay.modulate.a = 1.0

	var inv := get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state:
		inv.playground_state.flashback_started = true

	cutscene_started.emit()

func _start_cold_open() -> void:
	if current_state == State.COLD_OPEN or current_state == State.TRANSITION:
		return
	current_state = State.COLD_OPEN
	state_timer = 0.0
	_apply_scene_mood("night_tense")
	if time_card_overlay:
		time_card_overlay.visible = false
	if time_badge_pill:
		time_badge_pill.visible = true
	if time_badge_label:
		time_badge_label.text = "ปัจจุบัน — 21:30 น."
	if may_node:
		may_node.visible = false
	if may_standing_sprite:
		may_standing_sprite.visible = true
	if dialogue_box:
		_set_dialogue_centered(true)
		dialogue_box.visible = true
		dialogue_box.modulate.a = 1.0

	_active_sequence = COLD_OPEN_SEQUENCE
	current_dialogue_idx = -1
	_advance_dialogue()

func _start_time_card_flashback() -> void:
	if current_state != State.COLD_OPEN:
		return
	current_state = State.TIME_CARD
	state_timer = 0.0
	_set_dialogue_centered(false)
	if dialogue_box:
		dialogue_box.visible = false
	if time_card_title:
		time_card_title.text = "3 ชั่วโมงก่อนหน้า — 18:50 น."
		time_card_title.add_theme_color_override("font_color", Color(0.66, 0.84, 1.0, 1.0))
	if time_card_sub:
		time_card_sub.text = "ค่ำมืด • ห้องนอนของเมย์ก่อนเกิดเหตุไฟล์รายงานถูกล็อก"
	if time_card_overlay:
		time_card_overlay.visible = true
		time_card_overlay.modulate.a = 1.0
	_apply_scene_mood("evening_warm")

# ---------------------------------------------------------------------------
# Act 1A: 18:50 Relaxing on Bed -> Mesa Calls -> Work & Virus Montage
# ---------------------------------------------------------------------------
func _start_intro_chill() -> void:
	if current_state == State.INTRO_CHILL or current_state == State.TRANSITION:
		return
	current_state = State.INTRO_CHILL
	state_timer = 0.0
	if time_card_overlay:
		time_card_overlay.visible = false
	if time_badge_label:
		time_badge_label.text = "ย้อนอดีต — 18:50 น."
	if may_standing_sprite:
		may_standing_sprite.visible = false
	if may_node:
		may_node.visible = true
	if may_sprite:
		may_sprite.frame = 0
	if bgm_player and not bgm_player.playing:
		bgm_player.volume_db = -12.0
		bgm_player.play()

func _spawn_music_note() -> void:
	if not music_notes_container or not may_node or not may_node.visible:
		return
	var note_lbl := Label.new()
	var symbols: Array[String] = ["♪", "♫", "♬"]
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

	if incoming_call_modal:
		incoming_call_modal.visible = true
		incoming_call_modal.modulate.a = 1.0

func _answer_call() -> void:
	if current_state != State.INCOMING_CALL:
		return
	current_state = State.DIALOGUE
	state_timer = 0.0
	call_answered.emit()

	if ringtone_player:
		ringtone_player.stop()

	_play_beep(880.0, 0.08)

	if may_sprite:
		may_sprite.frame = 4
	if surprise_badge:
		surprise_badge.visible = false
	if incoming_call_modal:
		incoming_call_modal.visible = false
	if dialogue_box:
		dialogue_box.visible = true
		dialogue_box.modulate.a = 1.0

	_active_sequence = DIALOGUE_SEQUENCE
	current_dialogue_idx = -1
	_advance_dialogue()

func _advance_dialogue() -> void:
	if is_typing:
		if typewriter_tween and typewriter_tween.is_valid():
			typewriter_tween.kill()
		if dialogue_text_label:
			dialogue_text_label.visible_ratio = 1.0
		_on_typing_finished()
		return

	current_dialogue_idx += 1
	if current_dialogue_idx >= _active_sequence.size():
		if current_state == State.COLD_OPEN:
			_start_time_card_flashback()
		elif current_state == State.DIALOGUE:
			_start_dark_room_work()
		return

	_show_dialogue_line(current_dialogue_idx)

func _show_dialogue_line(index: int) -> void:
	var item: Dictionary = _active_sequence[index]
	is_typing = true
	if prompt_arrow:
		prompt_arrow.visible = false

	var speaker_name: String = item.get("sub_name", item.get("speaker", ""))
	if speaker_name_label:
		speaker_name_label.text = speaker_name

	if speaker_avatar_rect:
		speaker_avatar_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		speaker_avatar_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		speaker_avatar_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		speaker_avatar_rect.custom_minimum_size = Vector2(68, 68)
		var avatar_panel := speaker_avatar_rect.get_parent() as Control
		if avatar_panel:
			avatar_panel.custom_minimum_size = Vector2(74, 74)
		var char_id: String = str(item.get("character", ""))
		var emo: String = str(item.get("emotion", "normal"))
		var tex: Texture2D = EmotionAvatarClass.get_emotion_texture(char_id, emo)
		if tex:
			speaker_avatar_rect.texture = tex
		else:
			var port_path: String = item.get("portrait", "")
			if ResourceLoader.exists(port_path):
				speaker_avatar_rect.texture = load(port_path)

	var text_content: String = item.get("text", "")
	if dialogue_text_label:
		dialogue_text_label.text = text_content
		dialogue_text_label.visible_ratio = 0.0

		var speed_mult: float = 1.0
		var global_settings = get_node_or_null("/root/GlobalSettings")
		if global_settings:
			speed_mult = global_settings.text_speed_multiplier

		if speed_mult <= 0.0:
			dialogue_text_label.visible_ratio = 1.0
			_on_typing_finished()
			dialogue_line_started.emit(item.get("speaker", ""), text_content)
			return

		var duration: float = clampf(float(text_content.length()) * 0.03 * speed_mult, 0.08, 2.8)
		if typewriter_tween and typewriter_tween.is_valid():
			typewriter_tween.kill()

		typewriter_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_STOP)
		typewriter_tween.tween_property(dialogue_text_label, "visible_ratio", 1.0, duration)
		typewriter_tween.finished.connect(_on_typing_finished)
		_play_typewriter_sound_loop(text_content.length(), duration)

	dialogue_line_started.emit(item.get("speaker", ""), text_content)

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
	if prompt_arrow:
		prompt_arrow.visible = true
	dialogue_line_completed.emit(current_dialogue_idx)

func _start_dark_room_work() -> void:
	if current_state != State.DIALOGUE:
		return
	current_state = State.DARK_ROOM_WORK
	state_timer = 0.0
	_set_dialogue_centered(false)
	_apply_scene_mood("dark_room_pc")
	if time_badge_label:
		time_badge_label.text = "ย้อนอดีต — 18:54 น."
	if may_node:
		may_node.visible = false
	if may_standing_sprite:
		may_standing_sprite.visible = true
	if dialogue_box:
		dialogue_box.visible = true
		dialogue_box.modulate.a = 1.0
	if speaker_name_label:
		speaker_name_label.text = "เมย์"
	if speaker_avatar_rect:
		var tex := EmotionAvatarClass.get_emotion_texture("may", "normal")
		if tex:
			speaker_avatar_rect.texture = tex
	if dialogue_text_label:
		dialogue_text_label.text = "เมย์นั่งทำงานในห้องมืด โดยมีแสงจากจอคอมพิวเตอร์ส่องกระทบหน้า..."
		dialogue_text_label.visible_ratio = 1.0
	if prompt_arrow:
		prompt_arrow.visible = true

func _start_flashback_work_montage() -> void:
	if current_state != State.DARK_ROOM_WORK and current_state != State.DIALOGUE:
		return
	current_state = State.FLASHBACK_WORK
	state_timer = 0.0
	_work_beat_idx = -1
	_play_beep(440.0, 0.1)
	if dialogue_box:
		dialogue_box.visible = false
	if may_node:
		may_node.visible = false
	if may_standing_sprite:
		may_standing_sprite.visible = true
	if _work_ransom_popup:
		_work_ransom_popup.visible = false
	if work_montage_panel:
		work_montage_panel.visible = true
		work_montage_panel.scale = Vector2(0.86, 0.86)
		work_montage_panel.pivot_offset = work_montage_panel.size * 0.5
		var ztw := create_tween()
		ztw.tween_property(work_montage_panel, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_advance_work_beat()

func _advance_work_beat() -> void:
	if current_state != State.FLASHBACK_WORK:
		return
	_work_beat_idx += 1
	state_timer = 0.0
	if _work_beat_idx >= WORK_BEATS.size():
		_start_stunned_pause()
		return

	var beat: Dictionary = WORK_BEATS[_work_beat_idx]
	if time_badge_label:
		time_badge_label.text = "หน้าจอคอมพ์ — %s น." % str(beat["time"])
	if work_time_lbl:
		work_time_lbl.text = "%s น." % str(beat["time"])
	if work_badge_lbl:
		work_badge_lbl.text = str(beat["badge"])
		work_badge_lbl.add_theme_color_override("font_color", Color(1.0, 0.55, 0.55, 1.0) if bool(beat["danger"]) else Color(0.86, 0.96, 1.0, 0.98))
	if work_title_lbl:
		work_title_lbl.text = str(beat["title"])
	if work_detail_lbl:
		work_detail_lbl.text = str(beat["detail"])
	if work_progress:
		work_progress.value = float(_work_beat_idx + 1)
	if _work_app_bar:
		_work_app_bar.color = beat["accent"]
	if _work_ransom_popup:
		_work_ransom_popup.visible = bool(beat["danger"])

	var file_names: Array[String] = ["Report_Final.docx", "Presentation.pptx", "Network_Diagram.png"]
	for i in range(_work_file_rows.size()):
		var row := _work_file_rows[i]
		if _work_beat_idx == 0:
			row.text = "  ↓ " + file_names[i] + ("  [กำลังดาวน์โหลด...]" if i == 0 else "  [รอซิงค์]")
			row.add_theme_color_override("font_color", Color(0.14, 0.42, 0.72, 1.0))
		elif _work_beat_idx == 1:
			row.text = "  ✎ " + file_names[i] + ("  [กำลังพิมพ์ & กด Save ✓]" if i == 0 else "  [พร้อมใช้งาน]")
			row.add_theme_color_override("font_color", Color(0.16, 0.46, 0.24, 1.0))
		elif _work_beat_idx == 2:
			row.text = "  ! " + file_names[i] + ("  [ถูกแก้ไขผิดปกติ!]" if i == 0 else "  [กำลังตรวจสอบ...]")
			row.add_theme_color_override("font_color", Color(0.78, 0.16, 0.16, 1.0))
		else:
			row.text = "  ✕ " + file_names[i] + "  [LOCKED / Corrupted]"
			row.add_theme_color_override("font_color", Color(0.84, 0.08, 0.12, 1.0))

	if bool(beat["danger"]):
		_apply_scene_mood("incident_red" if _work_beat_idx == 2 else "dark_room_pc")
		_play_beep(240.0, 0.16)
		if _red_flash_overlay:
			_red_flash_overlay.color.a = 0.35
			var tw := create_tween()
			tw.tween_property(_red_flash_overlay, "color:a", 0.0, 0.45)

func _start_stunned_pause() -> void:
	if current_state == State.FLASHBACK_STUNNED or current_state == State.TRANSITION:
		return
	current_state = State.FLASHBACK_STUNNED
	state_timer = 0.0
	if work_montage_panel:
		work_montage_panel.visible = false
	if _work_ransom_popup:
		_work_ransom_popup.visible = false
	if _center_backdrop:
		_center_backdrop.visible = false
	_apply_scene_mood("dark_room_pc")
	if time_badge_label:
		time_badge_label.text = "ย้อนอดีต — 19:03 น. (เกิดเหตุ)"

	dialogue_finished.emit()
	TelemetryManager.track_quick_event("Scene_01", "dialogue_completed", {"dialogue_lines": COLD_OPEN_SEQUENCE.size() + DIALOGUE_SEQUENCE.size()})

	# Show May shocked for 3.0s stunned silence before handing control in Scene 02
	if dialogue_box:
		dialogue_box.visible = true
		dialogue_box.modulate.a = 1.0
	_active_sequence = [{
		"speaker": "เมย์",
		"character": "may",
		"emotion": "shock",
		"text": "...เดี๋ยวนะ!? ไฟล์งานกลุ่มโดนล็อกเสียหายหมดเลย...!"
	}]
	current_dialogue_idx = 0
	is_typing = false
	if speaker_name_label:
		speaker_name_label.text = "เมย์"
	if speaker_avatar_rect:
		var tex := EmotionAvatarClass.get_emotion_texture("may", "shock")
		if tex:
			speaker_avatar_rect.texture = tex
	if dialogue_text_label:
		dialogue_text_label.text = "...เดี๋ยวนะ!? ไฟล์งานกลุ่มโดนล็อกเสียหายหมดเลย...!"
		dialogue_text_label.visible_ratio = 1.0
	if prompt_arrow:
		prompt_arrow.visible = false

func _finish_scene_to_playable_flashback() -> void:
	if current_state == State.TRANSITION:
		return
	current_state = State.TRANSITION
	if dialogue_box:
		dialogue_box.visible = false
	if work_montage_panel:
		work_montage_panel.visible = false
	if time_card_overlay:
		time_card_overlay.visible = false
	if _center_backdrop:
		_center_backdrop.visible = false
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
	if bgm_player:
		bgm_player.stop()
	if ringtone_player:
		ringtone_player.stop()
	if dialogue_box:
		dialogue_box.visible = false
	if incoming_call_modal:
		incoming_call_modal.visible = false
	if work_montage_panel:
		work_montage_panel.visible = false
	if time_card_overlay:
		time_card_overlay.visible = false
	if _center_backdrop:
		_center_backdrop.visible = false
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
