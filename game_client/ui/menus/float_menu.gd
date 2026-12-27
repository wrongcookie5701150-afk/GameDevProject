extends CanvasLayer

## FloatMenu Controller: Global Pause Menu & Settings Modal Launcher

@onready var resume_button: Button = (get_node_or_null("%Resume") if get_node_or_null("%Resume") else get_node_or_null("%ResumeButton")) as Button
@onready var settings_button: Button = (get_node_or_null("%Settings") if get_node_or_null("%Settings") else get_node_or_null("%SettingsButton")) as Button
@onready var main_menu_button: Button = (get_node_or_null("%MainMenu") if get_node_or_null("%MainMenu") else get_node_or_null("%MainManu")) as Button
@onready var quit_button: Button = (get_node_or_null("%QuitButton") if get_node_or_null("%QuitButton") else (get_node_or_null("%QuitGame") if get_node_or_null("%QuitGame") else get_node_or_null("%QuitGameButton"))) as Button
@onready var menu_root: Control = $MenuRoot
@onready var settings_modal: Control = get_node_or_null("SettingsModal")

const MAIN_MENU_SCENE_PATH: String = "res://ui/menus/MainMenu.tscn"

var can_pause: bool = true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	hide_menu()
	_connect_signals()
	if OS.has_feature("web") and quit_button:
		quit_button.hide()
	var gs = get_node_or_null("/root/GlobalSettings")
	if gs and "current_language" in gs:
		apply_language(int(gs.current_language))
	elif settings_modal and "current_language_idx" in settings_modal:
		apply_language(int(settings_modal.current_language_idx))


func apply_language(idx: int) -> void:
	if idx == 1:
		if resume_button: resume_button.text = "เล่นต่อ"
		if settings_button: settings_button.text = "ตั้งค่า"
		if main_menu_button: main_menu_button.text = "หน้าหลัก"
		if quit_button: quit_button.text = "บันทึกและออก"
	else:
		if resume_button: resume_button.text = "Resume"
		if settings_button: settings_button.text = "Settings"
		if main_menu_button: main_menu_button.text = "Main Menu"
		if quit_button: quit_button.text = "Save & Quit"
	if settings_modal and settings_modal.has_method("apply_language") and "current_language_idx" in settings_modal and int(settings_modal.current_language_idx) != idx:
		settings_modal.apply_language(idx)


func _on_language_changed(idx: int) -> void:
	apply_language(idx)

func _connect_signals() -> void:
	if resume_button and not resume_button.pressed.is_connected(_on_resume_pressed):
		resume_button.pressed.connect(_on_resume_pressed)
	if settings_button and not settings_button.pressed.is_connected(_on_settings_pressed):
		settings_button.pressed.connect(_on_settings_pressed)
	if main_menu_button and not main_menu_button.pressed.is_connected(_on_main_menu_pressed):
		main_menu_button.pressed.connect(_on_main_menu_pressed)
	if quit_button and not quit_button.pressed.is_connected(_on_quit_pressed):
		quit_button.pressed.connect(_on_quit_pressed)

	if settings_modal and settings_modal.has_signal("closed") and not settings_modal.closed.is_connected(_on_settings_closed):
		settings_modal.closed.connect(_on_settings_closed)
	if settings_modal and settings_modal.has_signal("language_changed") and not settings_modal.language_changed.is_connected(_on_language_changed):
		settings_modal.language_changed.connect(_on_language_changed)
	var gs = get_node_or_null("/root/GlobalSettings")
	if gs and gs.has_signal("language_changed") and not gs.language_changed.is_connected(_on_language_changed):
		gs.language_changed.connect(_on_language_changed)

func _unhandled_input(event: InputEvent) -> void:
	if not can_pause:
		return

	var current_scene = get_tree().current_scene
	if current_scene and current_scene.scene_file_path == MAIN_MENU_SCENE_PATH:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if settings_modal and is_instance_valid(settings_modal) and settings_modal.visible:
				return

			toggle_pause()
			get_viewport().set_input_as_handled()

func toggle_pause() -> void:
	if visible and menu_root and menu_root.visible:
		resume_game()
	else:
		pause_game()

func pause_game() -> void:
	if not can_pause:
		return

	var current_scene = get_tree().current_scene
	if current_scene and current_scene.scene_file_path == MAIN_MENU_SCENE_PATH:
		return

	get_tree().paused = true
	visible = true
	if menu_root:
		menu_root.visible = true
	if resume_button:
		resume_button.call_deferred("grab_focus")

func resume_game() -> void:
	get_tree().paused = false
	hide_menu()

func hide_menu() -> void:
	visible = false
	if menu_root:
		menu_root.visible = false
	if settings_modal and is_instance_valid(settings_modal):
		settings_modal.visible = false

func _on_resume_pressed() -> void:
	resume_game()

func _on_settings_pressed() -> void:
	if settings_modal and is_instance_valid(settings_modal):
		if settings_modal.has_method("open"):
			settings_modal.open()
		else:
			settings_modal.show()

func _on_settings_closed() -> void:
	if settings_button and visible:
		settings_button.call_deferred("grab_focus")

func _on_main_menu_pressed() -> void:
	resume_game()
	if ResourceLoader.exists(MAIN_MENU_SCENE_PATH):
		get_tree().change_scene_to_file(MAIN_MENU_SCENE_PATH)
	else:
		push_error("Main Menu scene not found at path: " + MAIN_MENU_SCENE_PATH)

func _on_quit_pressed() -> void:
	if OS.has_feature("web"):
		_on_main_menu_pressed()
		return
	get_tree().quit()
