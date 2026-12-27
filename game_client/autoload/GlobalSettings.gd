extends Node

## GlobalSettings: ระบบจัดการและปรับแต่งค่าภาพ/เสียงกลางของโปรเจกต์

signal language_changed(index: int)
signal text_speed_changed(speed_multiplier: float)

const SETTINGS_FILE_PATH: String = "user://settings.cfg"

# รายการความละเอียดหน้าจอ (ตรงกับใน SettingsModal)
const RESOLUTIONS: Array[Dictionary] = [
	{"label": "960 x 540 (2x)", "size": Vector2i(960, 540)},
	{"label": "1280 x 720 (16:9)", "size": Vector2i(1280, 720)},
	{"label": "1600 x 900 (16:9)", "size": Vector2i(1600, 900)},
	{"label": "1920 x 1080 (FHD)", "size": Vector2i(1920, 1080)},
]

# --- Variable States ---
var is_fullscreen: bool = false
var is_vsync: bool = true
var resolution_index: int = 1

var current_language: int = 1
var highest_unlocked_scene: int = 1
var text_speed_index: int = 0
var text_speed_multiplier: float = 1.0

var master_volume: float = 80.0
var bgm_volume: float = 80.0
var sfx_volume: float = 80.0
var is_mute_all: bool = false
var pending_decoder_task: String = ""
var _window_stacks: Dictionary = {} # current_scene_id -> OSWindowStack

func get_window_stack(ref_node: Node = null) -> OSWindowStack:
	var scene_node: Node = null
	if is_instance_valid(ref_node) and ref_node.get_tree():
		scene_node = ref_node.get_tree().current_scene
	elif get_tree():
		scene_node = get_tree().current_scene
	var key: int = scene_node.get_instance_id() if is_instance_valid(scene_node) else 0
	# Prune stale scene stacks
	var stale: Array = []
	for k in _window_stacks.keys():
		if k != key:
			stale.append(k)
	for k in stale:
		_window_stacks.erase(k)
	if not _window_stacks.has(key):
		_window_stacks[key] = OSWindowStack.new()
	return _window_stacks[key] as OSWindowStack

func _resolve_stack_window(win: Control) -> Control:
	if not is_instance_valid(win):
		return null
	if win.has_meta("_os_stack_root"):
		var root_ref: Variant = win.get_meta("_os_stack_root")
		if root_ref is Control and is_instance_valid(root_ref):
			return root_ref as Control
	var p := win.get_parent()
	if p is Control and (win.name == "ColorRect" or win.name == "WindowPanel" or win.name == "Panel"):
		if p.has_meta("_os_stack_registered"):
			return p as Control
	return win

func _tag_stack_children(win: Control) -> void:
	if not is_instance_valid(win):
		return
	win.set_meta("_os_stack_registered", true)
	for child_name: String in ["ColorRect", "WindowPanel", "Panel"]:
		var inner := win.get_node_or_null(child_name) as Control
		if inner:
			inner.set_meta("_os_stack_root", win)
			# Ensure outer full-rect wrapper never swallows clicks intended for windows underneath
			if win.mouse_filter == Control.MOUSE_FILTER_STOP and inner.mouse_filter != Control.MOUSE_FILTER_IGNORE:
				win.mouse_filter = Control.MOUSE_FILTER_IGNORE

func os_focus_window(win: Control) -> void:
	var target := _resolve_stack_window(win)
	if not is_instance_valid(target):
		return
	_tag_stack_children(target)
	get_window_stack(target).bring_to_front(target)

func os_hide_window(win: Control) -> void:
	var target := _resolve_stack_window(win)
	if not is_instance_valid(target):
		return
	get_window_stack(target).hide_window(target)

func os_toggle_window(
	win: Control,
	tabs_container: HBoxContainer = null,
	title: String = "",
	icon_tex: Texture2D = null,
	on_open: Callable = Callable(),
	on_hide: Callable = Callable()
) -> bool:
	var target := _resolve_stack_window(win)
	if not is_instance_valid(target):
		return false
	_tag_stack_children(target)
	var stack := get_window_stack(target)
	if is_instance_valid(tabs_container):
		stack.bind_taskbar(tabs_container)
	var opened: bool = stack.toggle_window(target, on_open, on_hide)
	if opened and is_instance_valid(tabs_container) and not title.is_empty():
		register_taskbar_tab(tabs_container, target, title, icon_tex, on_open, on_hide)
	return opened

var _kept_fonts: Array[Font] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_configure_global_font_fallbacks()
	load_settings()

func _configure_global_font_fallbacks() -> void:
	var thai_reg: Font = load("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Regular.ttf") as Font
	var thai_semi: Font = load("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf") as Font
	var dejavu: Font = load("res://assets/fonts/DejaVuSans.ttf") as Font if ResourceLoader.exists("res://assets/fonts/DejaVuSans.ttf") else null
	if thai_reg:
		_kept_fonts.append(thai_reg)
	if thai_semi:
		_kept_fonts.append(thai_semi)
	if dejavu:
		_kept_fonts.append(dejavu)

	# 1. Attach Thai + Symbol fallbacks to English-only monospace/pixel fonts (fixes CMD [0E04] tofu on Web!)
	var mono_paths: Array[String] = [
		"res://assets/fonts/Share_Tech_Mono/ShareTechMono-Regular.ttf",
		"res://assets/fonts/Press_Start_2P/PressStart2P-Regular.ttf"
	]
	for p: String in mono_paths:
		if not ResourceLoader.exists(p):
			continue
		var f: FontFile = load(p) as FontFile
		if f:
			var fbs: Array[Font] = []
			if thai_reg:
				fbs.append(thai_reg)
			if dejavu:
				fbs.append(dejavu)
			f.fallbacks = fbs
			_kept_fonts.append(f)

	# 2. Attach DejaVuSans symbol fallback to all Thai fonts (fixes □, •, ✕, ✓ on Web!)
	if dejavu:
		var thai_paths: Array[String] = [
			"res://assets/fonts/Noto_Sans_Thai/NotoSansThai-VariableFont_wdth,wght.ttf",
			"res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Regular.ttf",
			"res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Medium.ttf",
			"res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf",
			"res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Bold.ttf",
			"res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai_Condensed-SemiBold.ttf",
			"res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai_ExtraCondensed-Bold.ttf"
		]
		for tp: String in thai_paths:
			if not ResourceLoader.exists(tp):
				continue
			var tf: FontFile = load(tp) as FontFile
			if tf:
				tf.fallbacks = [dejavu]
				_kept_fonts.append(tf)

func _input(event: InputEvent) -> void:
	if is_mute_all or sfx_volume <= 0.0:
		return
	var vp := get_viewport()
	if not vp:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var hovered: Control = vp.gui_get_hovered_control()
			if hovered and (hovered is BaseButton or hovered is ItemList or hovered is TabBar):
				play_ui_click()
	elif event is InputEventKey:
		var kev := event as InputEventKey
		if kev.pressed and not kev.alt_pressed and not kev.ctrl_pressed:
			var focused: Control = vp.gui_get_focus_owner()
			if focused and (focused is LineEdit or focused is TextEdit):
				var kc: Key = kev.keycode
				var pkc: Key = kev.physical_keycode
				var is_enter: bool = kc in [KEY_ENTER, KEY_KP_ENTER]
				var is_space: bool = kc == KEY_SPACE
				var is_erase: bool = kc in [KEY_BACKSPACE, KEY_DELETE]
				var is_printable: bool = (
					kev.unicode > 0
					or (pkc >= KEY_A and pkc <= KEY_Z)
					or (pkc >= KEY_0 and pkc <= KEY_9)
					or kc in [KEY_TAB, KEY_MINUS, KEY_EQUAL, KEY_PERIOD, KEY_COMMA, KEY_SLASH, KEY_SEMICOLON, KEY_APOSTROPHE, KEY_BRACKETLEFT, KEY_BRACKETRIGHT]
				)
				if is_enter:
					play_key_type(2.6, "enter", kev.echo)
				elif is_space:
					play_key_type(2.0, "space", kev.echo)
				elif is_erase:
					play_key_type(1.4, "backspace", kev.echo)
				elif is_printable:
					play_key_type(2.0, "char", kev.echo)

func play_ui_click(volume_db_offset: float = 3.5) -> void:
	var now: int = Time.get_ticks_msec()
	if now - _last_ui_click_msec < 55:
		return
	_last_ui_click_msec = now
	play_sfx("mouse_click", 0.06, volume_db_offset)

func play_key_type(volume_db_offset: float = 2.0, kind: String = "char", is_echo: bool = false) -> void:
	var now: int = Time.get_ticks_msec()
	var min_gap_ms: int = 58 if is_echo else 18
	if not OS.has_feature("movie") and kind != "enter" and now - _last_key_type_msec < min_gap_ms:
		return
	_last_key_type_msec = now
	match kind:
		"enter":
			play_sfx("key_enter", 0.025, volume_db_offset + 0.5)
		"space":
			play_sfx("key_space", 0.03, volume_db_offset + 0.2)
		"backspace":
			play_sfx("key_space", 0.03, volume_db_offset - 0.4, 1.09)
		_:
			var next_idx: int = randi() % 6
			if next_idx == _last_key_type_idx:
				next_idx = (next_idx + 1 + (randi() % 5)) % 6
			_last_key_type_idx = next_idx
			play_sfx("key_type_%d" % (next_idx + 1), 0.035, volume_db_offset)

func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_FILE_PATH) != OK:
		apply_all_settings()
		return
		
	# Load Video Settings
	is_fullscreen = config.get_value("video", "fullscreen", false)
	is_vsync = config.get_value("video", "vsync", true)
	resolution_index = config.get_value("video", "resolution_index", 1)
	
	# Load General Settings
	current_language = config.get_value("general", "language", 1)
	text_speed_index = config.get_value("general", "text_speed", 0)
	_update_text_speed_multiplier(text_speed_index)
	
	# Load Audio Settings
	master_volume = config.get_value("audio", "master_volume", 80.0)
	bgm_volume = config.get_value("audio", "bgm_volume", 80.0)
	sfx_volume = config.get_value("audio", "sfx_volume", 80.0)
	is_mute_all = config.get_value("audio", "mute_all", false)
	highest_unlocked_scene = maxi(1, int(config.get_value("progress", "highest_unlocked_scene", 1)))
	
	apply_all_settings()

func save_settings() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_FILE_PATH)
	
	config.set_value("video", "fullscreen", is_fullscreen)
	config.set_value("video", "vsync", is_vsync)
	config.set_value("video", "resolution_index", resolution_index)
	
	config.set_value("general", "language", current_language)
	config.set_value("general", "text_speed", text_speed_index)
	
	config.set_value("audio", "master_volume", master_volume)
	config.set_value("audio", "bgm_volume", bgm_volume)
	config.set_value("audio", "sfx_volume", sfx_volume)
	config.set_value("audio", "mute_all", is_mute_all)
	config.set_value("progress", "highest_unlocked_scene", highest_unlocked_scene)
	
	config.save(SETTINGS_FILE_PATH)

func unlock_story_scene(scene_idx: int) -> void:
	if scene_idx > highest_unlocked_scene:
		highest_unlocked_scene = scene_idx
		save_settings()

func apply_all_settings() -> void:
	# Never call desktop window_set_size/mode/position on HTML5 Web: it desyncs canvas & mouse click coordinates!
	if not OS.has_feature("movie") and not OS.has_feature("web"):
		set_fullscreen(is_fullscreen)
		set_vsync(is_vsync)
		if not is_fullscreen:
			set_resolution_by_index(resolution_index)
		
	_update_bus("Master", master_volume, is_mute_all)
	_update_bus("BGM", bgm_volume, is_mute_all)
	_update_bus("SFX", sfx_volume, is_mute_all)

# --- Video Setting Functions ---
func set_fullscreen(fullscreen_on: bool) -> void:
	is_fullscreen = fullscreen_on
	if OS.has_feature("web"):
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen_on else DisplayServer.WINDOW_MODE_WINDOWED
		)
		return
	var win := get_window()
	if not win:
		return

	if fullscreen_on:
		# Use EXCLUSIVE_FULLSCREEN for Windows (required for proper fullscreen)
		win.mode = Window.MODE_EXCLUSIVE_FULLSCREEN
	else:
		win.mode = Window.MODE_WINDOWED
		# Re-apply resolution when exiting fullscreen
		set_resolution_by_index(resolution_index)

func set_vsync(vsync_on: bool) -> void:
	is_vsync = vsync_on
	if OS.has_feature("web"):
		return
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if vsync_on else DisplayServer.VSYNC_DISABLED
	)

func set_resolution_by_index(idx: int) -> void:
	if idx < 0 or idx >= RESOLUTIONS.size():
		return
	resolution_index = idx
	if OS.has_feature("web"):
		return

	var win := get_window()
	if not win:
		return

	# Only apply resolution in windowed mode
	if not is_fullscreen:
		# Ensure we're in windowed mode
		win.mode = Window.MODE_WINDOWED
		var target_size: Vector2i = RESOLUTIONS[idx]["size"]
		win.size = target_size
		_center_window(target_size)

func _center_window(target_size: Vector2i) -> void:
	var screen_idx: int = DisplayServer.window_get_current_screen()
	var rect: Rect2i = DisplayServer.screen_get_usable_rect(screen_idx)
	if rect.size.x <= 0 or rect.size.y <= 0:
		rect = Rect2i(Vector2i.ZERO, DisplayServer.screen_get_size(screen_idx))
	if rect.size.x > 0 and rect.size.y > 0:
		var target_pos: Vector2i = rect.position + (rect.size - target_size) / 2
		target_pos.x = maxi(target_pos.x, rect.position.x)
		target_pos.y = maxi(target_pos.y, rect.position.y)
		DisplayServer.window_set_position(target_pos)

func set_text_speed(idx: int) -> void:
	text_speed_index = idx
	_update_text_speed_multiplier(idx)
	text_speed_changed.emit(text_speed_multiplier)

func _update_text_speed_multiplier(idx: int) -> void:
	match idx:
		0: text_speed_multiplier = 1.0
		1: text_speed_multiplier = 1.8
		2: text_speed_multiplier = 0.5
		3: text_speed_multiplier = 0.0

func set_language(idx: int) -> void:
	current_language = idx
	language_changed.emit(idx)

func _update_bus(bus_name: String, vol_pct: float, mute: bool) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx != -1:
		if mute or vol_pct <= 0.0:
			AudioServer.set_bus_mute(idx, true)
		else:
			AudioServer.set_bus_mute(idx, false)
			AudioServer.set_bus_volume_db(idx, linear_to_db(vol_pct / 100.0))

const SFX_PATHS: Dictionary = {
	"notify_info": "res://assets/audio/os_notify_info.wav",
	"notify_chat": "res://assets/audio/os_notify_chat.wav",
	"notify_alert": "res://assets/audio/os_notify_alert.wav",
	"file_lock": "res://assets/audio/os_file_lock.wav",
	"window_click": "res://assets/audio/sfx/mouse_click.ogg",
	"mouse_click": "res://assets/audio/sfx/mouse_click.ogg",
	"ui_click": "res://assets/audio/sfx/mouse_click.ogg",
	"key_type_1": "res://assets/audio/sfx/key_type_1.ogg",
	"key_type_2": "res://assets/audio/sfx/key_type_2.ogg",
	"key_type_3": "res://assets/audio/sfx/key_type_3.ogg",
	"key_type_4": "res://assets/audio/sfx/key_type_4.ogg",
	"key_type_5": "res://assets/audio/sfx/key_type_5.ogg",
	"key_type_6": "res://assets/audio/sfx/key_type_6.ogg",
	"key_space": "res://assets/audio/sfx/key_space.ogg",
	"key_enter": "res://assets/audio/sfx/key_enter.ogg",
	"light_switch": "res://assets/audio/sfx/light_switch.ogg",
	"paper_rustle": "res://assets/audio/sfx/paper_rustle.ogg",
	"page_turn": "res://assets/audio/sfx/page_turn.ogg",
	"footstep_1": "res://assets/audio/sfx/footstep_wood_1.ogg",
	"footstep_2": "res://assets/audio/sfx/footstep_wood_2.ogg",
	"distant_car": "res://assets/audio/ambient/distant_car_pass.ogg",
	"phone_ringtone": "res://assets/audio/sfx/phone_incoming_marimba.wav",
}

const BGM_PATHS: Dictionary = {
	"main_menu": "res://assets/audio/bgm/bgm_tense_cyber.ogg",
	"bedroom_chill": "res://assets/audio/bgm/bgm_bedroom_chill.ogg",
	"lofi_bedroom": "res://assets/audio/bgm/bgm_bedroom_chill.ogg",
	"tense_cyber": "res://assets/audio/bgm/bgm_tense_cyber.ogg",
	"investigation": "res://assets/audio/bgm/bgm_investigation.ogg",
	"ending_warm": "res://assets/audio/bgm/bgm_ending_warm.ogg",
}

var _sfx_cache: Dictionary = {}
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_pool_idx: int = 0
var _last_ui_click_msec: int = 0
var _last_key_type_msec: int = 0
var _last_key_type_idx: int = -1
var _bgm_cache: Dictionary = {}
var _bgm_player_a: AudioStreamPlayer = null
var _bgm_player_b: AudioStreamPlayer = null
var _bgm_active_is_a: bool = true
var _current_bgm_key: String = ""
var _bgm_tween: Tween = null
var _preloaded_scene_requests: Dictionary = {}


func _ensure_bgm_players() -> void:
	var bus_name: String = "BGM" if AudioServer.get_bus_index("BGM") != -1 else "Master"
	if not is_instance_valid(_bgm_player_a):
		_bgm_player_a = AudioStreamPlayer.new()
		_bgm_player_a.name = "GlobalBGMPlayerA"
		_bgm_player_a.bus = bus_name
		_bgm_player_a.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(_bgm_player_a)
	if not is_instance_valid(_bgm_player_b):
		_bgm_player_b = AudioStreamPlayer.new()
		_bgm_player_b.name = "GlobalBGMPlayerB"
		_bgm_player_b.bus = bus_name
		_bgm_player_b.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(_bgm_player_b)


const BGM_MIX_TRIM_DB: float = -7.0

func play_bgm(track_key: String, target_volume_db: float = 0.0, fade_sec: float = 0.85) -> void:
	var effective_db: float = target_volume_db + BGM_MIX_TRIM_DB
	var path: String = str(BGM_PATHS.get(track_key, ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return

	_ensure_bgm_players()
	var active_player: AudioStreamPlayer = _bgm_player_a if _bgm_active_is_a else _bgm_player_b
	var next_player: AudioStreamPlayer = _bgm_player_b if _bgm_active_is_a else _bgm_player_a

	if _current_bgm_key == track_key and active_player.playing:
		if _bgm_tween and _bgm_tween.is_valid():
			_bgm_tween.kill()
		if is_inside_tree() and fade_sec > 0.05:
			_bgm_tween = create_tween()
			_bgm_tween.tween_property(active_player, "volume_db", effective_db, fade_sec)
		else:
			active_player.volume_db = effective_db
		return

	var stream: AudioStream = _bgm_cache.get(track_key, null) as AudioStream
	if not stream:
		stream = load(path) as AudioStream
		if not stream:
			return
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		elif stream is AudioStreamMP3:
			(stream as AudioStreamMP3).loop = true
		_bgm_cache[track_key] = stream

	_current_bgm_key = track_key
	_bgm_active_is_a = not _bgm_active_is_a

	if _bgm_tween and _bgm_tween.is_valid():
		_bgm_tween.kill()
		_bgm_tween = null

	next_player.stream = stream
	next_player.volume_db = -36.0 if (is_inside_tree() and fade_sec > 0.05) else effective_db
	next_player.play()

	if is_inside_tree() and fade_sec > 0.05:
		_bgm_tween = create_tween().set_parallel(true)
		_bgm_tween.tween_property(next_player, "volume_db", effective_db, fade_sec)
		if active_player.playing:
			var old_player: AudioStreamPlayer = active_player
			_bgm_tween.tween_property(old_player, "volume_db", -40.0, fade_sec)
			_bgm_tween.chain().tween_callback(func() -> void:
				if is_instance_valid(old_player) and old_player != (_bgm_player_a if _bgm_active_is_a else _bgm_player_b):
					old_player.stop()
			)
	else:
		if active_player.playing:
			active_player.stop()


func stop_bgm(fade_sec: float = 0.55) -> void:
	_current_bgm_key = ""
	if _bgm_tween and _bgm_tween.is_valid():
		_bgm_tween.kill()
		_bgm_tween = null
	var players: Array[AudioStreamPlayer] = []
	if is_instance_valid(_bgm_player_a) and _bgm_player_a.playing:
		players.append(_bgm_player_a)
	if is_instance_valid(_bgm_player_b) and _bgm_player_b.playing:
		players.append(_bgm_player_b)
	if players.is_empty():
		return
	if is_inside_tree() and fade_sec > 0.05:
		_bgm_tween = create_tween().set_parallel(true)
		for p in players:
			_bgm_tween.tween_property(p, "volume_db", -40.0, fade_sec)
		_bgm_tween.chain().tween_callback(func() -> void:
			if _current_bgm_key.is_empty():
				for p in players:
					if is_instance_valid(p):
						p.stop()
		)
	else:
		for p in players:
			p.stop()


func get_current_bgm_key() -> String:
	return _current_bgm_key


func play_sfx(sfx_key: String, pitch_variance: float = 0.0, volume_db_offset: float = 0.0, base_pitch: float = 1.0) -> void:
	if is_mute_all or sfx_volume <= 0.0:
		return
	var path: String = str(SFX_PATHS.get(sfx_key, ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	var stream: AudioStream = _sfx_cache.get(sfx_key, null) as AudioStream
	if not stream:
		stream = load(path) as AudioStream
		if not stream:
			return
		_sfx_cache[sfx_key] = stream

	if _sfx_pool.is_empty():
		var bus_name: String = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"
		for _i in range(10):
			var p := AudioStreamPlayer.new()
			p.bus = bus_name
			p.process_mode = Node.PROCESS_MODE_ALWAYS
			add_child(p)
			_sfx_pool.append(p)

	var player: AudioStreamPlayer = _sfx_pool[_sfx_pool_idx]
	_sfx_pool_idx = (_sfx_pool_idx + 1) % _sfx_pool.size()
	player.stream = stream
	player.volume_db = volume_db_offset
	player.pitch_scale = base_pitch + (randf_range(-pitch_variance, pitch_variance) if pitch_variance > 0.0 else 0.0)
	player.play()


func play_notification_sfx_for_message(message: String) -> void:
	var low := message.to_lower()
	if "[!]" in message or "!" in message or "" in message or ".locked" in low or "corrupted" in low or "เสียหาย" in message or "ransomware" in low or "breach" in low or "alert" in low or "ไม่สามารถ" in message:
		play_sfx("notify_alert")
	elif "" in message or "discord" in low or "แชท" in message or "roblox" in low:
		play_sfx("notify_chat")
	else:
		play_sfx("notify_info")


func preload_scene_async(scene_path: String) -> void:
	if scene_path.is_empty():
		return
	if _preloaded_scene_requests.has(scene_path):
		return
	if ResourceLoader.exists(scene_path):
		var err: Error = ResourceLoader.load_threaded_request(scene_path, "", false)
		if err == OK:
			_preloaded_scene_requests[scene_path] = true


func change_scene_preloaded(tree: SceneTree, scene_path: String) -> Error:
	if not tree:
		return ERR_INVALID_PARAMETER
	if _preloaded_scene_requests.has(scene_path):
		var status := ResourceLoader.load_threaded_get_status(scene_path)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			var packed := ResourceLoader.load_threaded_get(scene_path) as PackedScene
			_preloaded_scene_requests.erase(scene_path)
			if packed:
				return tree.change_scene_to_packed(packed)
		elif status != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_preloaded_scene_requests.erase(scene_path)
	return tree.change_scene_to_file(scene_path)


## ทำให้หน้าต่างเป้าหมายสามารถคลิกลากย้ายตำแหน่ง, (และถ้า resizable=true) ดับเบิลคลิกขยาย/ย่อ และลากขอบปรับขนาดได้เหมือน Windows
func make_window_draggable(target_window: Control, header_node: Control, resizable: bool = true) -> void:
	if not target_window or not header_node:
		return
	if header_node.has_meta("_os_drag_bound"):
		return
	header_node.set_meta("_os_drag_bound", true)
	target_window.clip_contents = true

	header_node.mouse_filter = Control.MOUSE_FILTER_STOP
	header_node.mouse_default_cursor_shape = Control.CURSOR_MOVE

	for child in header_node.get_children():
		if not (child is BaseButton):
			if child is Control:
				child.mouse_filter = Control.MOUSE_FILTER_PASS

	var bring_to_front := func() -> void:
		if not is_instance_valid(target_window):
			return
		os_focus_window(target_window)

	var detach_anchors_preserve_rect := func() -> void:
		var gp: Vector2 = target_window.global_position
		var sz: Vector2 = target_window.size
		target_window.grow_horizontal = Control.GROW_DIRECTION_END
		target_window.grow_vertical = Control.GROW_DIRECTION_END
		target_window.set_anchors_preset(Control.PRESET_TOP_LEFT)
		target_window.global_position = gp
		if sz.x > 0 and sz.y > 0:
			target_window.size = sz

	var vp_now: Vector2 = target_window.get_viewport_rect().size
	if vp_now.x < 400.0 or vp_now.y < 240.0:
		vp_now = Vector2(960, 540)
	var min_w: float = target_window.custom_minimum_size.x
	var min_h: float = target_window.custom_minimum_size.y
	if resizable:
		min_w = clampf(min_w, 220.0, vp_now.x - 40.0)
		min_h = clampf(min_h, 140.0, vp_now.y - 60.0)
		if target_window.custom_minimum_size.x < min_w or target_window.custom_minimum_size.y < min_h:
			target_window.custom_minimum_size = Vector2(min_w, min_h)

	var win_state := {
		"dragging": false,
		"mouse_offset": Vector2.ZERO,
		"maximized": false,
		"restore_pos": Vector2.ZERO,
		"restore_size": Vector2.ZERO,
		"resizing": false,
		"resize_dir": Vector2i.ZERO,
		"resize_start_mouse": Vector2.ZERO,
		"resize_start_pos": Vector2.ZERO,
		"resize_start_size": Vector2.ZERO,
	}

	var toggle_maximize := func() -> void:
		if not is_instance_valid(target_window):
			return
		var vp_size: Vector2 = target_window.get_viewport_rect().size
		if vp_size == Vector2.ZERO:
			vp_size = Vector2(960, 540)
		var taskbar_h: float = 30.0
		detach_anchors_preserve_rect.call()
		if not win_state["maximized"]:
			win_state["restore_pos"] = target_window.global_position
			win_state["restore_size"] = target_window.size
			target_window.global_position = Vector2.ZERO
			target_window.size = Vector2(vp_size.x, maxf(min_h, vp_size.y - taskbar_h))
			win_state["maximized"] = true
		else:
			target_window.global_position = win_state["restore_pos"]
			target_window.size = win_state["restore_size"]
			win_state["maximized"] = false
		bring_to_front.call()

	# Focus window when clicked
	target_window.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			bring_to_front.call()
	)

	# Titlebar drag + optional double-click maximize
	header_node.gui_input.connect(func(event: InputEvent) -> void:
		if not is_instance_valid(target_window):
			return
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if resizable and event.double_click and event.pressed:
				win_state["dragging"] = false
				toggle_maximize.call()
				return
			if event.pressed:
				bring_to_front.call()
				if resizable and win_state["maximized"]:
					toggle_maximize.call()
				detach_anchors_preserve_rect.call()
				win_state["dragging"] = true
				win_state["mouse_offset"] = target_window.get_global_mouse_position() - target_window.global_position
			else:
				win_state["dragging"] = false
		elif event is InputEventMouseMotion and win_state["dragging"]:
			var vp_size: Vector2 = target_window.get_viewport_rect().size
			if vp_size == Vector2.ZERO:
				vp_size = Vector2(960, 540)
			var win_size: Vector2 = target_window.size
			if win_size.x <= 0:
				win_size.x = min_w
			if win_size.y <= 0:
				win_size.y = min_h

			var new_pos: Vector2 = target_window.get_global_mouse_position() - win_state["mouse_offset"]
			new_pos.x = clampf(new_pos.x, -(win_size.x - 48.0), vp_size.x - 48.0)
			new_pos.y = clampf(new_pos.y, 0.0, vp_size.y - 34.0)
			target_window.global_position = new_pos
	)

	# Never attach resize handles directly to a Container (e.g. PanelContainer),
	# because Containers force all direct children to fill 100% of the rect and swallow button clicks!
	if not resizable or target_window is Container or target_window.has_meta("_os_resize_handles_bound"):
		return
	target_window.set_meta("_os_resize_handles_bound", true)

	# 8-direction Windows-like resize handles
	var edge_thick: float = 5.0
	var corner_size: float = 9.0
	var handle_specs: Array[Dictionary] = [
		{"name": "ResizeLeft", "dir": Vector2i(-1, 0), "cursor": Control.CURSOR_HSIZE, "anchors": [0.0, 0.0, 0.0, 1.0], "offsets": [0.0, corner_size, edge_thick, -corner_size]},
		{"name": "ResizeRight", "dir": Vector2i(1, 0), "cursor": Control.CURSOR_HSIZE, "anchors": [1.0, 0.0, 1.0, 1.0], "offsets": [-edge_thick, corner_size, 0.0, -corner_size]},
		{"name": "ResizeTop", "dir": Vector2i(0, -1), "cursor": Control.CURSOR_VSIZE, "anchors": [0.0, 0.0, 1.0, 0.0], "offsets": [corner_size, 0.0, -corner_size, edge_thick]},
		{"name": "ResizeBottom", "dir": Vector2i(0, 1), "cursor": Control.CURSOR_VSIZE, "anchors": [0.0, 1.0, 1.0, 1.0], "offsets": [corner_size, -edge_thick, -corner_size, 0.0]},
		{"name": "ResizeTL", "dir": Vector2i(-1, -1), "cursor": Control.CURSOR_FDIAGSIZE, "anchors": [0.0, 0.0, 0.0, 0.0], "offsets": [0.0, 0.0, corner_size, corner_size]},
		{"name": "ResizeTR", "dir": Vector2i(1, -1), "cursor": Control.CURSOR_BDIAGSIZE, "anchors": [1.0, 0.0, 1.0, 0.0], "offsets": [-corner_size, 0.0, 0.0, corner_size]},
		{"name": "ResizeBL", "dir": Vector2i(-1, 1), "cursor": Control.CURSOR_BDIAGSIZE, "anchors": [0.0, 1.0, 0.0, 1.0], "offsets": [0.0, -corner_size, corner_size, 0.0]},
		{"name": "ResizeBR", "dir": Vector2i(1, 1), "cursor": Control.CURSOR_FDIAGSIZE, "anchors": [1.0, 1.0, 1.0, 1.0], "offsets": [-corner_size, -corner_size, 0.0, 0.0]},
	]

	for spec: Dictionary in handle_specs:
		var handle := Control.new()
		handle.name = str(spec["name"])
		handle.mouse_filter = Control.MOUSE_FILTER_STOP
		handle.mouse_default_cursor_shape = int(spec["cursor"])
		handle.z_index = 0
		var anc: Array = spec["anchors"]
		var off: Array = spec["offsets"]
		handle.anchor_left = float(anc[0])
		handle.anchor_top = float(anc[1])
		handle.anchor_right = float(anc[2])
		handle.anchor_bottom = float(anc[3])
		handle.offset_left = float(off[0])
		handle.offset_top = float(off[1])
		handle.offset_right = float(off[2])
		handle.offset_bottom = float(off[3])

		var dir: Vector2i = spec["dir"]
		handle.gui_input.connect(func(event: InputEvent) -> void:
			if not is_instance_valid(target_window):
				return
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
				if event.pressed:
					bring_to_front.call()
					win_state["maximized"] = false
					detach_anchors_preserve_rect.call()
					win_state["resizing"] = true
					win_state["resize_dir"] = dir
					win_state["resize_start_mouse"] = target_window.get_global_mouse_position()
					win_state["resize_start_pos"] = target_window.global_position
					win_state["resize_start_size"] = target_window.size
				else:
					win_state["resizing"] = false
			elif event is InputEventMouseMotion and win_state["resizing"]:
				var vp_size: Vector2 = target_window.get_viewport_rect().size
				if vp_size == Vector2.ZERO:
					vp_size = Vector2(960, 540)
				var delta: Vector2 = target_window.get_global_mouse_position() - win_state["resize_start_mouse"]
				var pos: Vector2 = win_state["resize_start_pos"]
				var sz: Vector2 = win_state["resize_start_size"]
				var rdir: Vector2i = win_state["resize_dir"]

				if rdir.x == 1:
					sz.x = clampf(sz.x + delta.x, min_w, vp_size.x - pos.x)
				elif rdir.x == -1:
					var right_edge: float = pos.x + sz.x
					var new_left: float = clampf(pos.x + delta.x, 0.0, right_edge - min_w)
					pos.x = new_left
					sz.x = right_edge - new_left

				if rdir.y == 1:
					sz.y = clampf(sz.y + delta.y, min_h, vp_size.y - 26.0 - pos.y)
				elif rdir.y == -1:
					var bottom_edge: float = pos.y + sz.y
					var new_top: float = clampf(pos.y + delta.y, 0.0, bottom_edge - min_h)
					pos.y = new_top
					sz.y = bottom_edge - new_top

				target_window.global_position = pos
				target_window.size = sz
		)
		target_window.add_child(handle)

func _build_taskbar_tab_style(is_active: bool, is_hover: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.content_margin_left = 6.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	sb.corner_radius_top_left = 0
	sb.corner_radius_top_right = 0
	sb.corner_radius_bottom_left = 0
	sb.corner_radius_bottom_right = 0
	if is_active:
		sb.bg_color = Color(0.18, 0.42, 0.74, 0.96) if not is_hover else Color(0.24, 0.5, 0.84, 1.0)
		sb.border_width_bottom = 0
		sb.border_color = Color(0.55, 0.86, 1.0, 1.0)
	else:
		sb.bg_color = Color(0.76, 0.79, 0.84, 0.95) if not is_hover else Color(0.68, 0.74, 0.82, 1.0)
		sb.border_width_left = 0
		sb.border_width_top = 0
		sb.border_width_right = 0
		sb.border_width_bottom = 0
		sb.border_color = Color(0.45, 0.5, 0.58, 0.8)
	return sb

func register_taskbar_tab(
	tabs_container: HBoxContainer,
	win: Control,
	title: String,
	icon_tex: Texture2D = null,
	on_restore: Callable = Callable(),
	on_minimize: Callable = Callable()
) -> Button:
	if not is_instance_valid(tabs_container) or not is_instance_valid(win):
		return null
	_tag_stack_children(win)
	var stack := get_window_stack(win)
	stack.bind_taskbar(tabs_container)
	stack.register_window(win)
	var tab_name: String = "WinTab_" + str(win.get_instance_id())
	var tab: Button = tabs_container.get_node_or_null(tab_name) as Button
	if not tab:
		tab = Button.new()
		tab.name = tab_name
		tab.theme_type_variation = &"TaskbarButton"
		tab.text = title
		tab.tooltip_text = title
		if icon_tex:
			tab.icon = icon_tex
			tab.expand_icon = true
		tab.alignment = HORIZONTAL_ALIGNMENT_LEFT
		tab.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		tab.clip_text = true
		tab.custom_minimum_size = Vector2(106, 24)
		tab.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tab.set_meta("target_window", win)
		tab.pressed.connect(func() -> void:
			if not is_instance_valid(win):
				if is_instance_valid(tab):
					tab.queue_free()
				return
			var cur_stack := get_window_stack(win)
			cur_stack.bind_taskbar(tabs_container)
			cur_stack.toggle_window(win, on_restore, on_minimize)
			play_sfx("window_click", 0.05, -4.0)
		)
		tabs_container.add_child(tab)
	if win.visible:
		stack.bring_to_front(win)
	else:
		set_taskbar_tab_active(tabs_container, stack.get_top_visible_window())
	return tab

func set_taskbar_tab_active(tabs_container: HBoxContainer, active_win: Control) -> void:
	if not is_instance_valid(tabs_container):
		return
	var sb_active := _build_taskbar_tab_style(true, false)
	var sb_active_h := _build_taskbar_tab_style(true, true)
	var sb_inactive := _build_taskbar_tab_style(false, false)
	var sb_inactive_h := _build_taskbar_tab_style(false, true)
	for child in tabs_container.get_children():
		if child is Button:
			var btn := child as Button
			if not btn.has_meta("target_window"):
				continue
			var w: Variant = btn.get_meta("target_window")
			var is_cur: bool = (active_win != null and w == active_win and is_instance_valid(active_win) and active_win.visible)
			btn.set_meta("is_active_tab", is_cur)
			if is_cur:
				btn.add_theme_stylebox_override("normal", sb_active)
				btn.add_theme_stylebox_override("hover", sb_active_h)
				btn.add_theme_stylebox_override("pressed", sb_active)
				btn.add_theme_color_override("font_color", Color(1, 1, 1, 1))
				btn.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
			else:
				btn.add_theme_stylebox_override("normal", sb_inactive)
				btn.add_theme_stylebox_override("hover", sb_inactive_h)
				btn.add_theme_stylebox_override("pressed", sb_inactive)
				btn.add_theme_color_override("font_color", Color(0.12, 0.16, 0.22, 1))
				btn.add_theme_color_override("font_hover_color", Color(0.05, 0.08, 0.14, 1))

func remove_taskbar_tab(tabs_container: HBoxContainer, win: Control) -> void:
	if not is_instance_valid(tabs_container) or not is_instance_valid(win):
		return
	var tab_name: String = "WinTab_" + str(win.get_instance_id())
	var tab: Node = tabs_container.get_node_or_null(tab_name)
	if tab:
		tab.queue_free()
	var stack := get_window_stack(win)
	stack.bind_taskbar(tabs_container)
	stack.unregister_window(win)
