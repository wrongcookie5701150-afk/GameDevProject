# res://scenes/initial/BaseWorldScene.gd
class_name BaseWorldScene
extends Node2D

signal tutorial_completed
signal room_mood_changed(mood_name: String)
signal lamp_toggled(is_on: bool)
signal speaker_bgm_toggled(is_playing: bool)

const BARK_FONT: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Medium.ttf")
const NIGHT_CRICKETS_PATH: String = "res://assets/audio/ambient/night_crickets.ogg"
const DISTANT_CAR_PATH: String = "res://assets/audio/ambient/distant_car_pass.ogg"

const MOOD_PRESETS: Dictionary = {
	"evening_warm": {
		"modulate": Color(0.84, 0.78, 0.72, 1.0),
		"window_color": Color(1.0, 0.75, 0.48, 1.0),
		"window_energy": 0.55,
		"desktop_energy": 0.78,
		"lamp_energy": 1.05
	},
	"night_tense": {
		"modulate": Color(0.48, 0.54, 0.72, 1.0),
		"window_color": Color(0.44, 0.66, 1.0, 1.0),
		"window_energy": 0.70,
		"desktop_energy": 1.05,
		"lamp_energy": 1.15
	},
	"morning_warm": {
		"modulate": Color(0.98, 0.94, 0.88, 1.0),
		"window_color": Color(1.0, 0.95, 0.80, 1.0),
		"window_energy": 0.90,
		"desktop_energy": 0.35,
		"lamp_energy": 0.45
	}
}

@export var player_node: BasePlayer
var note_board_ui: Control

var _room_mood_modulate: CanvasModulate = null
var _desktop_light: PointLight2D = null
var _lamp_light: PointLight2D = null
var _window_light: PointLight2D = null
var _current_room_mood: String = "evening_warm"
var _lamp_on: bool = true
var _speaker_bgm_enabled: bool = true
var _mood_tween: Tween = null

var _ambience_player: AudioStreamPlayer = null
var _ambience_tween: Tween = null
var _car_ambient_player: AudioStreamPlayer = null
var _car_ambient_timer: float = 14.0
var _speaker_bgm_player: AudioStreamPlayer = null
var _bark_layer: CanvasLayer = null
var _bark_panel: PanelContainer = null
var _bark_label: Label = null
var _bark_tween: Tween = null
var _bark_anchor_offset: Vector2 = Vector2(28.0, -54.0)

var _last_breather_frame: int = -1
var _last_breather_obj: InteractObject = null
var _fallback_bark_idx: Dictionary = {}

func _ready() -> void:
	setup_scene()

func _process(delta: float) -> void:
	if is_instance_valid(_bark_panel) and _bark_panel.visible and is_instance_valid(player_node):
		var od := player_node.get_node_or_null("ObjectDatail") as CanvasItem
		if od and od.visible:
			od.hide()
		_position_bark_panel()
	if is_instance_valid(_car_ambient_player):
		_car_ambient_timer -= delta
		if _car_ambient_timer <= 0.0:
			_car_ambient_timer = randf_range(12.0, 24.0)
			if not _car_ambient_player.playing:
				_car_ambient_player.pitch_scale = randf_range(0.92, 1.08)
				_car_ambient_player.volume_db = -4.5 if not _speaker_bgm_enabled else -18.0
				_car_ambient_player.play()

func _exit_tree() -> void:
	if _mood_tween and _mood_tween.is_valid():
		_mood_tween.kill()
	if _bark_tween and _bark_tween.is_valid():
		_bark_tween.kill()
	if _ambience_tween and _ambience_tween.is_valid():
		_ambience_tween.kill()

func setup_scene() -> void:
	if not player_node:
		player_node = find_child("Player", true, false) as BasePlayer

	if player_node and not player_node.interaction_requested.is_connected(_on_player_interacted):
		player_node.interaction_requested.connect(_on_player_interacted)

	_setup_inventory_ui()
	_setup_room_atmosphere()
	_ensure_player_drop_shadow()
	_setup_room_audio()
	_connect_breather_props()

func _setup_room_atmosphere() -> void:
	_room_mood_modulate = find_child("RoomMoodModulate", true, false) as CanvasModulate
	_desktop_light = find_child("DesktopLight", true, false) as PointLight2D
	_lamp_light = find_child("LampLight", true, false) as PointLight2D
	_window_light = find_child("WindowLight", true, false) as PointLight2D

	if not _room_mood_modulate:
		var room_node: Node = find_child("Room", true, false)
		var host: Node = room_node if room_node else self
		_room_mood_modulate = CanvasModulate.new()
		_room_mood_modulate.name = "RoomMoodModulate"
		host.add_child(_room_mood_modulate)

	var inv = get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state:
		var st: Object = inv.playground_state
		if "room_mood" in st and not str(st.room_mood).is_empty():
			_current_room_mood = str(st.room_mood)
		if "lamp_on" in st:
			_lamp_on = bool(st.lamp_on)
		if "speaker_bgm_enabled" in st:
			_speaker_bgm_enabled = bool(st.speaker_bgm_enabled)

	set_room_mood(_current_room_mood, true)
	_apply_lamp_state(_lamp_on, true)

func set_room_mood(mood: String, instant: bool = false) -> void:
	var key: String = mood if MOOD_PRESETS.has(mood) else "evening_warm"
	_current_room_mood = key
	var preset: Dictionary = MOOD_PRESETS[key]

	var inv = get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state and "room_mood" in inv.playground_state:
		inv.playground_state.room_mood = key

	if _mood_tween and _mood_tween.is_valid():
		_mood_tween.kill()
		_mood_tween = null

	var target_mod: Color = preset["modulate"]
	var target_win_col: Color = preset["window_color"]
	var target_win_e: float = float(preset["window_energy"])
	var target_desk_e: float = float(preset["desktop_energy"])
	var target_lamp_e: float = float(preset["lamp_energy"]) if _lamp_on else 0.0

	if instant or not is_inside_tree():
		if is_instance_valid(_room_mood_modulate):
			_room_mood_modulate.color = target_mod
		if is_instance_valid(_window_light):
			_window_light.color = target_win_col
			_window_light.energy = target_win_e
		if is_instance_valid(_desktop_light):
			_desktop_light.energy = target_desk_e
		if is_instance_valid(_lamp_light):
			_lamp_light.enabled = _lamp_on
			_lamp_light.energy = target_lamp_e
	else:
		_mood_tween = create_tween().set_parallel(true)
		if is_instance_valid(_room_mood_modulate):
			_mood_tween.tween_property(_room_mood_modulate, "color", target_mod, 0.55)
		if is_instance_valid(_window_light):
			_mood_tween.tween_property(_window_light, "color", target_win_col, 0.55)
			_mood_tween.tween_property(_window_light, "energy", target_win_e, 0.55)
		if is_instance_valid(_desktop_light):
			_mood_tween.tween_property(_desktop_light, "energy", target_desk_e, 0.55)
		if is_instance_valid(_lamp_light):
			_lamp_light.enabled = _lamp_on
			_mood_tween.tween_property(_lamp_light, "energy", target_lamp_e, 0.35)

	room_mood_changed.emit(key)

func get_room_mood() -> String:
	return _current_room_mood

func is_lamp_on() -> bool:
	return _lamp_on

func is_speaker_bgm_enabled() -> bool:
	return _speaker_bgm_enabled

func toggle_lamp() -> void:
	set_lamp_enabled(not _lamp_on, true)

func set_lamp_enabled(enabled: bool, show_bark: bool = false) -> void:
	_lamp_on = enabled
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state and "lamp_on" in inv.playground_state:
		inv.playground_state.lamp_on = enabled
	_apply_lamp_state(enabled, false)
	var gs = get_node_or_null("/root/GlobalSettings")
	if gs and gs.has_method("play_sfx"):
		gs.call("play_sfx", "light_switch", 0.05, 3.5)
	lamp_toggled.emit(enabled)
	if show_bark:
		show_floating_bark("เปิดโคมไฟแล้ว แสงอุ่นขึ้นเยอะเลย" if enabled else "ปิดโคมไฟพักสายตาสักแป๊บดีกว่า")

func _apply_lamp_state(enabled: bool, instant: bool) -> void:
	var preset: Dictionary = MOOD_PRESETS.get(_current_room_mood, MOOD_PRESETS["evening_warm"])
	var target_e: float = float(preset["lamp_energy"]) if enabled else 0.0
	if is_instance_valid(_lamp_light):
		_lamp_light.enabled = enabled
		if instant or not is_inside_tree():
			_lamp_light.energy = target_e
		else:
			var tw := create_tween()
			tw.tween_property(_lamp_light, "energy", target_e, 0.20)
	for node in find_children("*", "InteractObject", true, false):
		var obj := node as InteractObject
		if obj and obj.object_id.to_lower() == "lamp" and obj.has_method("set_lamp_visual"):
			obj.set_lamp_visual(enabled)

func toggle_speaker_bgm() -> void:
	set_speaker_bgm_enabled(not _speaker_bgm_enabled, true)

func set_speaker_bgm_enabled(enabled: bool, show_bark: bool = false) -> void:
	_speaker_bgm_enabled = enabled
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state and "speaker_bgm_enabled" in inv.playground_state:
		inv.playground_state.speaker_bgm_enabled = enabled
	var gs = get_node_or_null("/root/GlobalSettings")
	if gs and gs.has_method("play_bgm") and gs.has_method("stop_bgm"):
		if enabled:
			gs.call("play_bgm", "bedroom_chill", 0.0, 0.85)
		else:
			gs.call("stop_bgm", 0.5)
	elif is_instance_valid(_speaker_bgm_player):
		if enabled:
			if not _speaker_bgm_player.playing:
				_speaker_bgm_player.play()
		else:
			_speaker_bgm_player.stop()
	_update_night_ambience_level(enabled)
	if not enabled:
		_car_ambient_timer = minf(_car_ambient_timer, 1.6)
	for node in find_children("*", "InteractObject", true, false):
		var obj := node as InteractObject
		if obj and obj.object_id.to_lower() == "speaker" and obj.has_method("set_speaker_visual"):
			obj.set_speaker_visual(enabled)
	if gs and gs.has_method("play_sfx"):
		gs.call("play_sfx", "mouse_click", 0.04, 3.0)
	speaker_bgm_toggled.emit(enabled)
	if show_bark:
		show_floating_bark("เปิดเพลงโลไฟเบาๆ ช่วยให้ตั้งสติได้ดีขึ้น" if enabled else "ปิดเพลงลำโพงแล้ว ฟังเสียงจิ้งหรีดกับรถด้านนอกสักพัก")

func _ensure_player_drop_shadow() -> void:
	if not is_instance_valid(player_node):
		return
	if player_node.has_node("DropShadow"):
		return
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.02, 0.03, 0.06, 0.58), Color(0.02, 0.03, 0.06, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 48
	tex.height = 24
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)

	var shadow := Sprite2D.new()
	shadow.name = "DropShadow"
	shadow.texture = tex
	shadow.position = Vector2(29, 76)
	shadow.scale = Vector2(1.15, 0.55)
	shadow.z_index = -1
	shadow.light_mask = 31
	player_node.add_child(shadow)

func _update_night_ambience_level(bgm_playing: bool, instant: bool = false) -> void:
	if not is_instance_valid(_ambience_player):
		return
	var target_db: float = -22.0 if bgm_playing else -5.5
	if _ambience_tween and _ambience_tween.is_valid():
		_ambience_tween.kill()
		_ambience_tween = null
	if instant or not is_inside_tree():
		_ambience_player.volume_db = target_db
	else:
		_ambience_tween = create_tween()
		_ambience_tween.tween_property(_ambience_player, "volume_db", target_db, 0.65)

func _setup_room_audio() -> void:
	var bus_idx: int = AudioServer.get_bus_index("BGM")
	var target_bus: String = "BGM" if bus_idx != -1 else "Master"
	var sfx_bus: String = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"

	if not _ambience_player:
		_ambience_player = AudioStreamPlayer.new()
		_ambience_player.name = "NightAmbiencePlayer"
		_ambience_player.bus = sfx_bus
		var crick_stream: AudioStream = null
		if ResourceLoader.exists(NIGHT_CRICKETS_PATH):
			crick_stream = load(NIGHT_CRICKETS_PATH) as AudioStream
		if crick_stream is AudioStreamOggVorbis:
			(crick_stream as AudioStreamOggVorbis).loop = true
		_ambience_player.stream = crick_stream if crick_stream else _generate_night_ambience_stream()
		add_child(_ambience_player)
		_update_night_ambience_level(_speaker_bgm_enabled, true)
		_ambience_player.play()

	if not _car_ambient_player and ResourceLoader.exists(DISTANT_CAR_PATH):
		var car_stream := load(DISTANT_CAR_PATH) as AudioStream
		if car_stream:
			_car_ambient_player = AudioStreamPlayer.new()
			_car_ambient_player.name = "DistantCarAmbientPlayer"
			_car_ambient_player.bus = sfx_bus
			_car_ambient_player.stream = car_stream
			_car_ambient_player.volume_db = -9.5 if not _speaker_bgm_enabled else -20.0
			add_child(_car_ambient_player)
			_car_ambient_timer = randf_range(9.0, 16.0)

	var gs = get_node_or_null("/root/GlobalSettings")
	if gs and gs.has_method("play_bgm") and gs.has_method("stop_bgm"):
		if _speaker_bgm_enabled:
			gs.call("play_bgm", "bedroom_chill", 0.0, 0.85)
		else:
			gs.call("stop_bgm", 0.4)
	elif not _speaker_bgm_player:
		_speaker_bgm_player = AudioStreamPlayer.new()
		_speaker_bgm_player.name = "SpeakerBGMPlayer"
		_speaker_bgm_player.bus = target_bus
		_speaker_bgm_player.volume_db = -14.0
		_speaker_bgm_player.stream = _generate_lofi_bgm_stream()
		add_child(_speaker_bgm_player)
		if _speaker_bgm_enabled:
			_speaker_bgm_player.play()
	for node in find_children("*", "InteractObject", true, false):
		var obj := node as InteractObject
		if obj and obj.object_id.to_lower() == "speaker" and obj.has_method("set_speaker_visual"):
			obj.set_speaker_visual(_speaker_bgm_enabled)

func _generate_night_ambience_stream() -> AudioStreamWAV:
	var sample_rate: int = 22050
	var duration: float = 4.0
	var num_samples: int = int(sample_rate * duration)
	var data: PackedByteArray = PackedByteArray()
	data.resize(num_samples * 2)

	var filtered: float = 0.0
	for i in range(num_samples):
		var t: float = float(i) / float(sample_rate)
		# Soft low-frequency room hum + gentle filtered air breeze (integer cycles over 4s for seamless loop)
		var hum: float = sin(t * 55.0 * TAU) * 0.14 + sin(t * 110.0 * TAU) * 0.07
		var breeze_mod: float = 0.55 + 0.45 * sin(t * 0.25 * TAU)
		var white: float = randf_range(-1.0, 1.0)
		filtered = filtered * 0.94 + white * 0.06
		var sample_val: float = (hum + filtered * 0.35 * breeze_mod) * 0.16
		var sample_int: int = int(clamp(sample_val, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, sample_int)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = num_samples
	wav.data = data
	return wav

func _generate_lofi_bgm_stream() -> AudioStreamWAV:
	var sample_rate: int = 22050
	var duration: float = 8.0
	var num_samples: int = int(sample_rate * duration)
	var data: PackedByteArray = PackedByteArray()
	data.resize(num_samples * 2)

	# 4 cozy warm chords (2 seconds each): Cmaj7 -> Am7 -> Fmaj7 -> G6
	var chords: Array = [
		[261.63, 329.63, 392.00, 493.88],
		[220.00, 261.63, 329.63, 392.00],
		[174.61, 220.00, 261.63, 329.63],
		[196.00, 246.94, 293.66, 329.63]
	]
	for i in range(num_samples):
		var t: float = float(i) / float(sample_rate)
		var chord_idx: int = mini(int(t / 2.0), 3)
		var local_t: float = fmod(t, 2.0)
		var env: float = sin(clampf(local_t / 0.18, 0.0, 1.0) * PI * 0.5) * exp(-local_t * 1.15)
		var chord: Array = chords[chord_idx]
		var sum_val: float = 0.0
		for freq in chord:
			sum_val += sin(t * float(freq) * TAU)
		var sample_val: float = (sum_val / float(chord.size())) * env * 0.28
		var sample_int: int = int(clamp(sample_val, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, sample_int)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = num_samples
	wav.data = data
	return wav

func _connect_breather_props() -> void:
	for node in find_children("*", "InteractObject", true, false):
		var obj := node as InteractObject
		if not obj:
			continue
		var oid: String = obj.object_id.to_lower()
		var cname: String = String(obj.name).to_lower()
		if obj.is_breather_prop or oid in ["lamp", "speaker", "book", "plant_pot", "toy"] or cname in ["lamp", "lampon", "speaker", "book", "plantpot", "plant_pot"]:
			if not obj.interaction_requested.is_connected(_on_breather_prop_interacted):
				obj.interaction_requested.connect(_on_breather_prop_interacted)

func _on_breather_prop_interacted(interact_object: InteractObject) -> void:
	if not is_instance_valid(interact_object):
		return
	var cur_frame: int = Engine.get_process_frames()
	if cur_frame == _last_breather_frame and _last_breather_obj == interact_object:
		return
	_last_breather_frame = cur_frame
	_last_breather_obj = interact_object

	var kind: String = interact_object.breather_kind.to_lower()
	if kind.is_empty():
		kind = interact_object.object_id.to_lower()
	if kind == "object" or kind.is_empty():
		kind = String(interact_object.name).to_lower()

	match kind:
		"lamp", "lampon":
			toggle_lamp()
		"speaker":
			toggle_speaker_bgm()
		"book":
			var msg: String = interact_object.get_next_bark()
			if msg.is_empty():
				msg = _next_fallback_bark("book", [
					"หนังสือไซเบอร์เล่มโปรด... พี่มาร์ชเคยแนะนำให้อ่านตอนปี 1",
					"หน้าที่คั่นไว้เขียนว่า 'อย่าไว้ใจไฟล์แนบก่อนตรวจแหล่งที่มา'",
					"พักสายตาจากหน้าจอสักนิด แล้วค่อยคิดต่อ!"
				])
			show_floating_bark(msg)
		"plant_pot", "plantpot":
			var msg: String = interact_object.get_next_bark()
			if msg.is_empty():
				msg = _next_fallback_bark("plant_pot", [
					"เจ้าต้นไม้มุมห้องยังเขียวสดใสอยู่เลย",
					"พักหายใจลึกๆ แล้วค่อยคิดทีละขั้นนะเมย์"
				])
			show_floating_bark(msg)
		"toy":
			var msg: String = interact_object.get_next_bark()
			if msg.is_empty():
				msg = "ของเล่นเก่าบนโต๊ะ... มองทีไรก็นึกถึงตอนปิดเทอม"
			show_floating_bark(msg)
		_:
			if interact_object.is_breather_prop:
				var msg: String = interact_object.get_next_bark()
				if not msg.is_empty():
					show_floating_bark(msg)

func _next_fallback_bark(key: String, lines: Array[String]) -> String:
	if lines.is_empty():
		return ""
	var idx: int = int(_fallback_bark_idx.get(key, 0))
	var chosen: String = lines[idx % lines.size()]
	_fallback_bark_idx[key] = (idx + 1) % lines.size()
	return chosen

func show_floating_bark(text: String, duration: float = 2.8) -> void:
	if text.is_empty() or not is_instance_valid(player_node):
		return

	# Hide static ObjectDatail label while live 1-line bark is shown
	var od := player_node.get_node_or_null("ObjectDatail") as CanvasItem
	if od:
		od.hide()
		od.call_deferred("hide")

	if not is_instance_valid(_bark_layer):
		_bark_layer = CanvasLayer.new()
		_bark_layer.name = "FloatingBarkLayer"
		_bark_layer.layer = 25
		add_child(_bark_layer)

	if not is_instance_valid(_bark_panel):
		_bark_panel = PanelContainer.new()
		_bark_panel.name = "FloatingBarkBubble"
		_bark_panel.z_as_relative = false
		_bark_panel.z_index = 45
		_bark_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bark_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_bark_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN

		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.11, 0.17, 0.94)
		sb.border_width_left = 1
		sb.border_width_top = 1
		sb.border_width_right = 1
		sb.border_width_bottom = 1
		sb.border_color = Color(0.45, 0.78, 1.0, 0.88)
		sb.corner_radius_top_left = 8
		sb.corner_radius_top_right = 8
		sb.corner_radius_bottom_left = 8
		sb.corner_radius_bottom_right = 8
		sb.content_margin_left = 10.0
		sb.content_margin_right = 10.0
		sb.content_margin_top = 4.0
		sb.content_margin_bottom = 4.0
		_bark_panel.add_theme_stylebox_override("panel", sb)

		_bark_label = Label.new()
		_bark_label.name = "BarkLabel"
		_bark_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_bark_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_bark_label.add_theme_font_override("font", BARK_FONT)
		_bark_label.add_theme_font_size_override("font_size", 13)
		_bark_label.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0, 1.0))
		_bark_panel.add_child(_bark_label)
		_bark_layer.add_child(_bark_panel)

	if is_instance_valid(_bark_label):
		_bark_label.text = text
	_bark_panel.reset_size()
	_position_bark_panel()
	_bark_panel.modulate = Color(1, 1, 1, 1)
	_bark_panel.show()

	if _bark_tween and _bark_tween.is_valid():
		_bark_tween.kill()
	if is_inside_tree():
		_bark_tween = create_tween()
		_bark_tween.tween_interval(maxf(0.8, duration - 0.35))
		_bark_tween.tween_property(_bark_panel, "modulate:a", 0.0, 0.35)
		_bark_tween.tween_callback(func() -> void:
			if is_instance_valid(_bark_panel):
				_bark_panel.hide()
		)

func _position_bark_panel() -> void:
	if not is_instance_valid(_bark_panel) or not is_instance_valid(player_node):
		return
	var screen_anchor: Vector2 = player_node.get_global_transform_with_canvas().origin + _bark_anchor_offset
	var pos_x: float = screen_anchor.x - _bark_panel.size.x * 0.5
	var pos_y: float = screen_anchor.y
	var vp := get_viewport()
	if vp:
		var vp_rect: Rect2 = vp.get_visible_rect()
		pos_x = clampf(pos_x, 8.0, maxf(8.0, vp_rect.size.x - _bark_panel.size.x - 8.0))
		pos_y = clampf(pos_y, 8.0, maxf(8.0, vp_rect.size.y - _bark_panel.size.y - 8.0))
	var bark_rect := Rect2(Vector2(pos_x, pos_y), _bark_panel.size)
	for hud_name: String in ["InspectHint", "PhoneToggleButton"]:
		var hud := find_child(hud_name, true, false) as Control
		if hud and hud.visible:
			var hud_rect := hud.get_global_rect()
			if bark_rect.intersects(hud_rect):
				pos_y = minf(pos_y, hud_rect.position.y - _bark_panel.size.y - 6.0)
				bark_rect.position.y = pos_y
	_bark_panel.position = Vector2(pos_x, maxf(8.0, pos_y))

func open_note_board() -> void:
	if not note_board_ui:
		var nb_controls: Array[Node] = find_children("NoteBoard", "Control", true, false)
		if not nb_controls.is_empty():
			note_board_ui = nb_controls[0] as Control
	if not note_board_ui:
		var nb_scene = load("res://scenes/initial/note_board.tscn")
		if nb_scene:
			note_board_ui = nb_scene.instantiate() as Control
	if note_board_ui:
		var nb_canvas := get_node_or_null("NoteBoardCanvas") as CanvasLayer
		if not nb_canvas:
			nb_canvas = CanvasLayer.new()
			nb_canvas.name = "NoteBoardCanvas"
			nb_canvas.layer = 26
			add_child(nb_canvas)
		if note_board_ui.get_parent() != nb_canvas:
			if note_board_ui.get_parent():
				note_board_ui.get_parent().remove_child(note_board_ui)
			nb_canvas.add_child(note_board_ui)
		note_board_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
		note_board_ui.offset_left = 0.0
		note_board_ui.offset_top = 0.0
		note_board_ui.offset_right = 0.0
		note_board_ui.offset_bottom = 0.0
		note_board_ui.z_index = 40
		if note_board_ui.has_signal("closed") and not note_board_ui.closed.is_connected(_on_note_board_closed):
			note_board_ui.closed.connect(_on_note_board_closed)
		var inv = get_node_or_null("/root/InventoryManager")
		if inv:
			inv.hide_inventory()
		if note_board_ui.has_method("open_board"):
			note_board_ui.open_board()
		else:
			note_board_ui.show()

func _on_note_board_closed() -> void:
	if find_child("UniversalItemPanel", true, false) != null:
		return
	var inv = get_node_or_null("/root/InventoryManager")
	if inv:
		inv.show_inventory()

func _setup_inventory_ui() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and inv.has_method("show_inventory"):
		inv.show_inventory()
	for pp_name: String in ["PhonePanel", "DesktopPhonePanel"]:
		var pp = find_child(pp_name, true, false)
		if pp and pp.has_method("has_items_tab") and pp.call("has_items_tab"):
			return
	if find_child("InventoryBar", true, false):
		return
	var inv_scene: PackedScene = load("res://ui/overlays/inventory_bar.tscn")
	if not inv_scene:
		return
	var inv_ui: Control = inv_scene.instantiate() as Control
	if not inv_ui:
		return
	inv_ui.name = "InventoryBar"
	var canvas = find_child("CanvasLayer", true, false)
	if canvas:
		canvas.add_child(inv_ui)
	else:
		var new_canvas: CanvasLayer = CanvasLayer.new()
		new_canvas.name = "InventoryCanvas"
		add_child(new_canvas)
		new_canvas.add_child(inv_ui)

func trigger_event(event_id: StringName) -> void:
	if event_id == &"tutorial_finish":
		tutorial_completed.emit()

func _on_player_interacted(_player: BasePlayer) -> void:
	# Override ฟังก์ชั่นนี้ในฉากย่อยเพื่อเช็กการโต้ตอบ
	pass

# ---------------------------------------------------------------------------
# OOP Playground State Persistence Hooks
# ---------------------------------------------------------------------------
func get_world_state_id() -> String:
	return scene_file_path if not scene_file_path.is_empty() else name

func capture_world_state() -> Dictionary:
	var data: Dictionary = {}
	if is_instance_valid(player_node):
		data["player_position"] = player_node.global_position
		if "last_direction" in player_node:
			data["player_facing"] = player_node.last_direction
	var custom: Dictionary = _capture_custom_world_state()
	for k in custom.keys():
		data[k] = custom[k]
	return data

func apply_world_state(state: Dictionary) -> void:
	if state.is_empty():
		return
	if is_instance_valid(player_node) and state.has("player_position"):
		var saved_pos: Variant = state["player_position"]
		if saved_pos is Vector2:
			player_node.global_position = saved_pos
	if is_instance_valid(player_node) and state.has("player_facing") and "last_direction" in player_node:
		player_node.last_direction = state["player_facing"]
	_apply_custom_world_state(state)

func save_playground_state() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state:
		inv.playground_state.save_world(get_world_state_id(), capture_world_state())

func restore_playground_state() -> bool:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state:
		var key: String = get_world_state_id()
		if inv.playground_state.has_world(key):
			apply_world_state(inv.playground_state.load_world(key))
			return true
	return false

func _capture_custom_world_state() -> Dictionary:
	return {}

func _apply_custom_world_state(_state: Dictionary) -> void:
	pass
