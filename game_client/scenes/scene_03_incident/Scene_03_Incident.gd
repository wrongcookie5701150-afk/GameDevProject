extends DesktopScreenController

## Act 1B Flashback Self-Triage Desktop (v2.1 Light Theme + Universal [Tab] Item Panel):
## - Lets May freely explore the 19:08 compromised PC (Wi-Fi tray, GG Disk Activity & Auto-Sync,
##   Event Viewer Lite, Corrupted Folder) and return to bedroom anytime.
## - [Tab] opens/closes UniversalItemPanel anytime on May's PC!
## - "โทรปรึกษาพี่มาร์ช" only unlocks if March's business card has been found & unlocked.
## - Time-based MayThoughtBubble provides gentle self-reflection if stuck for >20s.

const SCENE_02_PATH: String = "res://scenes/world_scenes/scene_02_tutorial/Scene_02_Tutorial.tscn"
const SCENE_04_PATH: String = "res://scenes/world_scenes/scene_04_investigation_intro/Scene_04_Investigation_Intro.tscn"
const EVENT_VIEWER_LITE_SCRIPT: Script = preload("res://ui/os_simulation/Application/event_viewer_lite.gd")
const UNIVERSAL_ITEM_PANEL_SCENE: PackedScene = preload("res://ui/overlays/universal_item_panel.tscn")
const MAY_THOUGHT_BUBBLE_SCENE: PackedScene = preload("res://ui/overlays/may_thought_bubble.tscn")

const FONT_THAI_REG: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Regular.ttf")
const FONT_THAI_SEMIBOLD: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")
const ICON_MAGNIFIER: Texture2D = preload("res://assets/Icon32x32/magnifier.png")
const ICON_ITEM: Texture2D = preload("res://assets/Icon32x32/item.png")

@onready var ransom_note: PanelContainer = %RansomNote
@onready var ransom_minimize_btn: Button = get_node_or_null("%MinimizeButton") as Button
@onready var ransom_close_btn: Button = get_node_or_null("%CloseButton") as Button
@onready var march_chat_panel: Panel = get_node_or_null("MarchChatPanel") as Panel
@onready var skip_button: Button = %SkipCutsceneButton
@onready var glitch_overlay: ColorRect = %GlitchOverlay
@onready var notification_panel: Panel = get_node_or_null("NotificationPanel") as Panel

var _event_viewer_btn: Button = null
var _menu_event_viewer_btn: Button = null
var _event_viewer_window: Control = null
var _items_tray_btn: Button = null
var _talk_to_march_btn: Button = null
var _overlay_layer: CanvasLayer = null
var _universal_item_panel: Control = null
var _may_thought_bubble: Control = null

var _initializing_state: bool = false
var _autosync_paused: bool = false
var _is_exiting: bool = false
var _baseline_telemetry_sent: bool = false
var _idle_timer: float = 0.0
var _idle_bubble_shown: bool = false


func _ready() -> void:
	super._ready()
	_hide_legacy_cutscene_overlays()
	_setup_flashback_post_attack_state()
	_setup_event_viewer_lite()
	_setup_triage_connections()
	_restore_triage_session_state()
	_setup_universal_overlays()
	_setup_taskbar_navigation_buttons()

	if has_node("/root/GlobalSettings"):
		GlobalSettings.preload_scene_async(SCENE_02_PATH)
		GlobalSettings.preload_scene_async(SCENE_04_PATH)
		if GlobalSettings.has_method("play_bgm"):
			GlobalSettings.play_bgm("tense_cyber", -1.0, 0.85)

	_show_toast("19:08 น. | คอมพ์เพิ่งโดนมัลแวร์ล็อกไฟล์! ตรวจอาการได้ตามอิสระ [กด Tab เปิดกระเป๋าไอเทม]")


func _process(delta: float) -> void:
	if _is_exiting:
		return
	if _universal_item_panel and _universal_item_panel.visible:
		_idle_timer = 0.0
		return
	_idle_timer += delta
	if _idle_timer >= 20.0 and not _idle_bubble_shown:
		_idle_bubble_shown = true
		if is_wifi_connected or not _autosync_paused:
			_show_may_thought("ตอนไฟล์โดนล็อกเมื่อกี้ Auto-Sync กำลังอัปโหลดไฟล์พังขึ้น Cloud ด้วย... เราน่าจะตัด Wi-Fi กับหยุด Auto-Sync ใน GG Disk ไว้ก่อนนะ!", "shock")
		else:
			_show_may_thought("ตัดเน็ตกับหยุดซิงค์ไว้แล้ว... ลองเปิดดู Event Viewer หรือกด 'ออก' กลับไปสำรวจของในห้องต่อดีกว่า", "normal")


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_idle_timer = 0.0


func _setup_universal_overlays() -> void:
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.name = "Scene03OverlayLayer"
	_overlay_layer.layer = 32
	add_child(_overlay_layer)

	if MAY_THOUGHT_BUBBLE_SCENE:
		_may_thought_bubble = MAY_THOUGHT_BUBBLE_SCENE.instantiate() as Control
		_overlay_layer.add_child(_may_thought_bubble)

	if UNIVERSAL_ITEM_PANEL_SCENE:
		_universal_item_panel = UNIVERSAL_ITEM_PANEL_SCENE.instantiate() as Control
		_overlay_layer.add_child(_universal_item_panel)
		var can_call: bool = _can_call_march_now()
		if _universal_item_panel.has_method("set_call_march_visible"):
			_universal_item_panel.call("set_call_march_visible", can_call, "📞 โทรปรึกษาพี่มาร์ช (เล่าเหตุการณ์)")
		if _universal_item_panel.has_signal("call_march_requested"):
			_universal_item_panel.connect("call_march_requested", _on_talk_to_march_pressed)


func _can_call_march_now() -> bool:
	var inv := get_node_or_null("/root/InventoryManager")
	var has_card: bool = inv != null and inv.has_method("has_panel_item") and bool(inv.call("has_panel_item", "march_card"))
	if not has_card:
		return false
	var st: Object = _get_story_state()
	if st and st.has_method("get_story_flag"):
		return bool(st.call("get_story_flag", "flashback_can_call_march", false))
	return false


func _show_may_thought(text: String, emotion: String = "confuse") -> void:
	if _may_thought_bubble and _may_thought_bubble.has_method("show_thought"):
		_may_thought_bubble.call("show_thought", text, 6.5, emotion)


func _hide_legacy_cutscene_overlays() -> void:
	if notification_panel:
		notification_panel.hide()
	if march_chat_panel:
		march_chat_panel.hide()
	if ransom_note:
		ransom_note.hide()
	if glitch_overlay:
		glitch_overlay.hide()
	if skip_button:
		skip_button.hide()


func _setup_flashback_post_attack_state() -> void:
	story_time_string = "19:08"
	_update_clock()

	is_folder_downloaded = true
	is_ransomware_triggered = true

	if folder_btn:
		folder_btn.visible = true
	if menu_files:
		menu_files.visible = true

	var st: Object = _get_story_state()
	if st and st.has_method("set_story_flag"):
		st.call("set_story_flag", "flashback_pc_visited", true)

	_apply_corrupted_folder_state()


func _apply_corrupted_folder_state() -> void:
	if not downloaded_folder_window:
		return

	var report_panel := downloaded_folder_window.find_child("MSWordReport", true, false) as Control
	if not report_panel:
		report_panel = downloaded_folder_window.find_child("PanelContainer", true, false) as Control
	if report_panel:
		var rep_lbl := report_panel.find_child("FileName", true, false) as Label
		if rep_lbl:
			rep_lbl.text = "Report_Final.docx [Locked]"
			rep_lbl.add_theme_color_override("font_color", Color(0.95, 0.2, 0.2, 1.0))

	var alert_panel := downloaded_folder_window.find_child("AlertFile", true, false) as Control
	if alert_panel:
		alert_panel.visible = true

	var title_lbl := downloaded_folder_window.find_child("Label", true, false) as Label
	if title_lbl:
		title_lbl.text = "งานกลุ่ม (ไฟล์เสียหาย)"
		title_lbl.add_theme_color_override("font_color", Color(0.92, 0.20, 0.20, 1.0))

	var pp_panel := downloaded_folder_window.find_child("PPPresentation", true, false) as Control
	if pp_panel:
		var pp_lbl := pp_panel.find_child("FileName", true, false) as Label
		if pp_lbl:
			pp_lbl.text = "Presentation.pptx [Corrupted]"
			pp_lbl.add_theme_color_override("font_color", Color(0.95, 0.2, 0.2, 1.0))

	var png_panel := downloaded_folder_window.find_child("PNGNetworkDiagram", true, false) as Control
	if png_panel:
		var png_lbl := png_panel.find_child("FileName", true, false) as Label
		if png_lbl:
			png_lbl.text = "Network_Diagram.png [Corrupted]"
			png_lbl.add_theme_color_override("font_color", Color(0.95, 0.2, 0.2, 1.0))


func _setup_event_viewer_lite() -> void:
	var icons_vbox: VBoxContainer = null
	if icons_container:
		icons_vbox = icons_container.get_node_or_null("VBoxContainer") as VBoxContainer
	if icons_vbox and not icons_vbox.has_node("EventViewerIcon"):
		_event_viewer_btn = Button.new()
		_event_viewer_btn.name = "EventViewerIcon"
		_event_viewer_btn.text = "Event Viewer"
		_event_viewer_btn.icon = ICON_MAGNIFIER
		_event_viewer_btn.custom_minimum_size = Vector2(64, 54)
		_event_viewer_btn.theme_type_variation = &"DesktopIconButton"
		_event_viewer_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_event_viewer_btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		_event_viewer_btn.focus_mode = Control.FOCUS_NONE
		_event_viewer_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if ggdisk_btn:
			for st_key: String in ["normal", "hover", "pressed"]:
				var sb: StyleBox = ggdisk_btn.get_theme_stylebox(st_key)
				if sb:
					_event_viewer_btn.add_theme_stylebox_override(st_key, sb)
			_event_viewer_btn.add_theme_color_override("font_color", Color(1, 1, 1, 1))
			_event_viewer_btn.add_theme_color_override("font_outline_color", Color(0.17, 0.17, 0.17, 0.76))
		_event_viewer_btn.pressed.connect(_on_event_viewer_icon_pressed)
		icons_vbox.add_child(_event_viewer_btn)

	if start_menu_popup:
		var start_vbox := start_menu_popup.find_child("VBoxContainer", true, false) as VBoxContainer
		if start_vbox and not start_vbox.has_node("MenuEventViewer"):
			_menu_event_viewer_btn = Button.new()
			_menu_event_viewer_btn.name = "MenuEventViewer"
			_menu_event_viewer_btn.text = "Event Viewer (Triage)"
			_menu_event_viewer_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			_menu_event_viewer_btn.focus_mode = Control.FOCUS_NONE
			_menu_event_viewer_btn.add_theme_font_override("font", FONT_THAI_REG)
			_menu_event_viewer_btn.add_theme_font_size_override("font_size", 11)
			if menu_gg_disk:
				for st_key: String in ["normal", "hover", "pressed"]:
					var msb: StyleBox = menu_gg_disk.get_theme_stylebox(st_key)
					if msb:
						_menu_event_viewer_btn.add_theme_stylebox_override(st_key, msb)
				_menu_event_viewer_btn.add_theme_color_override("font_color", Color(0.11, 0.14, 0.19, 1.0))
				_menu_event_viewer_btn.add_theme_color_override("font_hover_color", Color(0.0, 0.404, 0.753, 1.0))
			_menu_event_viewer_btn.pressed.connect(_on_event_viewer_icon_pressed)
			start_vbox.add_child(_menu_event_viewer_btn)
			if start_menu_leave_btn and start_menu_leave_btn.get_parent() == start_vbox:
				start_vbox.move_child(_menu_event_viewer_btn, start_menu_leave_btn.get_index())

	if window_container and not window_container.has_node("EventViewerLite"):
		_event_viewer_window = EVENT_VIEWER_LITE_SCRIPT.new() as Control
		if _event_viewer_window:
			_event_viewer_window.name = "EventViewerLite"
			_event_viewer_window.hide()
			window_container.add_child(_event_viewer_window)
			if _event_viewer_window.has_signal("logs_inspected"):
				_event_viewer_window.connect("logs_inspected", _on_event_viewer_logs_inspected)
			if _event_viewer_window.has_signal("minimize_requested"):
				_event_viewer_window.connect("minimize_requested", func() -> void:
					_minimize_app_window(_event_viewer_window)
				)
			if _event_viewer_window.has_signal("close_requested"):
				_event_viewer_window.connect("close_requested", func() -> void:
					_close_app_window(_event_viewer_window)
				)


func _setup_triage_connections() -> void:
	if not ransom_close_btn and ransom_note:
		ransom_close_btn = ransom_note.find_child("CloseButton", true, false) as Button
	if not ransom_minimize_btn and ransom_note:
		ransom_minimize_btn = ransom_note.find_child("MinimizeButton", true, false) as Button
	if ransom_close_btn and not ransom_close_btn.pressed.is_connected(_on_ransom_dismissed):
		ransom_close_btn.pressed.connect(_on_ransom_dismissed)
	if ransom_minimize_btn and not ransom_minimize_btn.pressed.is_connected(_on_ransom_dismissed):
		ransom_minimize_btn.pressed.connect(_on_ransom_dismissed)

	if not wifi_toggled.is_connected(_on_triage_wifi_toggled):
		wifi_toggled.connect(_on_triage_wifi_toggled)

	if gg_disk_window:
		if gg_disk_window.has_signal("triage_activity_opened") and not gg_disk_window.is_connected("triage_activity_opened", _on_gg_disk_activity_opened):
			gg_disk_window.connect("triage_activity_opened", _on_gg_disk_activity_opened)
		if gg_disk_window.has_signal("autosync_paused_toggled") and not gg_disk_window.is_connected("autosync_paused_toggled", _on_gg_disk_autosync_toggled):
			gg_disk_window.connect("autosync_paused_toggled", _on_gg_disk_autosync_toggled)


func _restore_triage_session_state() -> void:
	var st: Object = _get_story_state()
	var init_wifi_off: bool = false
	var init_autosync_paused: bool = false
	if st and st.has_method("has_self_initiated_action"):
		init_wifi_off = st.call("has_self_initiated_action", "wifi_off") == true
		init_autosync_paused = st.call("has_self_initiated_action", "autosync_paused") == true

	_initializing_state = true
	if init_wifi_off:
		set_wifi_connected(false)
	_autosync_paused = init_autosync_paused
	_initializing_state = false

	if gg_disk_window and gg_disk_window.has_method("set_flashback_triage_mode"):
		gg_disk_window.call("set_flashback_triage_mode", true, _autosync_paused)

	_update_cloud_sync_tray_label()


func _setup_taskbar_navigation_buttons() -> void:
	if leave_pc_button:
		leave_pc_button.text = "ออก"
		leave_pc_button.tooltip_text = "ลุกจากคอมพ์กลับห้องนอนได้ตลอดเวลา (กด Q หรือ Exit)"

		var tray_parent: Node = leave_pc_button.get_parent()
		if tray_parent and not tray_parent.has_node("PCItemBagButton"):
			_items_tray_btn = Button.new()
			_items_tray_btn.name = "PCItemBagButton"
			_items_tray_btn.text = "ไอเทม [Tab]"
			_items_tray_btn.icon = ICON_ITEM
			_items_tray_btn.expand_icon = true
			_items_tray_btn.add_theme_constant_override("icon_max_width", 14)
			_items_tray_btn.focus_mode = Control.FOCUS_NONE
			_items_tray_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			_items_tray_btn.add_theme_font_override("font", FONT_THAI_SEMIBOLD)
			_items_tray_btn.add_theme_font_size_override("font_size", 10)
			var ib_sb := StyleBoxFlat.new()
			ib_sb.bg_color = Color(0.84, 0.88, 0.94, 0.98)
			ib_sb.border_color = Color(0.58, 0.68, 0.82, 1.0)
			ib_sb.set_border_width_all(1)
			ib_sb.set_corner_radius_all(4)
			ib_sb.content_margin_left = 7.0
			ib_sb.content_margin_right = 7.0
			_items_tray_btn.add_theme_stylebox_override("normal", ib_sb)
			_items_tray_btn.add_theme_stylebox_override("hover", ib_sb)
			_items_tray_btn.add_theme_stylebox_override("pressed", ib_sb)
			_items_tray_btn.add_theme_color_override("font_color", Color(0.09, 0.14, 0.22, 1.0))
			_items_tray_btn.add_theme_color_override("font_hover_color", Color(0.07, 0.26, 0.56, 1.0))
			_items_tray_btn.pressed.connect(func() -> void:
				if _universal_item_panel and _universal_item_panel.has_method("toggle_panel"):
					_universal_item_panel.call("toggle_panel")
			)
			tray_parent.add_child(_items_tray_btn)
			tray_parent.move_child(_items_tray_btn, leave_pc_button.get_index())

		if tray_parent and _can_call_march_now() and not tray_parent.has_node("TalkToMarchButton"):
			_talk_to_march_btn = Button.new()
			_talk_to_march_btn.name = "TalkToMarchButton"
			_talk_to_march_btn.text = "📞 โทรหาพี่มาร์ช"
			_talk_to_march_btn.focus_mode = Control.FOCUS_NONE
			_talk_to_march_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			_talk_to_march_btn.add_theme_font_override("font", FONT_THAI_SEMIBOLD)
			_talk_to_march_btn.add_theme_font_size_override("font_size", 10)
			var norm := StyleBoxFlat.new()
			norm.bg_color = Color(0.14, 0.45, 0.26, 0.96)
			norm.set_corner_radius_all(4)
			norm.content_margin_left = 8.0
			norm.content_margin_right = 8.0
			var hov := norm.duplicate() as StyleBoxFlat
			hov.bg_color = Color(0.18, 0.56, 0.34, 1.0)
			_talk_to_march_btn.add_theme_stylebox_override("normal", norm)
			_talk_to_march_btn.add_theme_stylebox_override("hover", hov)
			_talk_to_march_btn.add_theme_stylebox_override("pressed", hov)
			_talk_to_march_btn.add_theme_color_override("font_color", Color(1, 1, 1, 1))
			_talk_to_march_btn.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
			_talk_to_march_btn.pressed.connect(_on_talk_to_march_pressed)
			tray_parent.add_child(_talk_to_march_btn)
			tray_parent.move_child(_talk_to_march_btn, leave_pc_button.get_index())


func _update_cloud_sync_tray_label() -> void:
	if not wifi_cloud_sync_label:
		return
	if _autosync_paused:
		wifi_cloud_sync_label.text = "GG Disk Auto-Sync: หยุดชั่วคราวแล้ว"
		wifi_cloud_sync_label.add_theme_color_override("font_color", Color(0.20, 0.78, 0.45, 1.0))
	elif not is_wifi_connected:
		wifi_cloud_sync_label.text = "GG Disk Auto-Sync: รอการเชื่อมต่อ (Offline)"
		wifi_cloud_sync_label.add_theme_color_override("font_color", Color(0.85, 0.78, 0.40, 1.0))
	else:
		wifi_cloud_sync_label.text = "GG Disk Auto-Sync: กำลังทำงาน"
		wifi_cloud_sync_label.add_theme_color_override("font_color", Color(0.95, 0.45, 0.40, 1.0))


func _on_event_viewer_icon_pressed() -> void:
	_on_app_activated("event_viewer")


func _on_app_activated(app_id: String) -> void:
	_idle_timer = 0.0
	if start_menu_popup:
		start_menu_popup.visible = false
	if wifi_popup:
		wifi_popup.visible = false

	match app_id:
		"event_viewer":
			if _event_viewer_window:
				_open_app_window(_event_viewer_window, "Event Viewer")
				if _event_viewer_window.has_method("open_triage_logs"):
					_event_viewer_window.call("open_triage_logs")
			return
		"ms_word":
			_show_toast("เมย์: เปิด Microsoft Word ไม่ได้แล้ว... Report_Final.docx ถูกล็อกตั้งแต่ 19:02 น.")
			return
		"discord":
			_show_toast("เมย์: ตอนเกิดเหตุยังไม่ได้ทักใครเลย ลองกลับไปดูเบาะแสในห้องก่อนดีกว่า")
			return
	super._on_app_activated(app_id)


func _open_app_window(win: Control, tab_title: String) -> void:
	if win == ms_word_window:
		_show_toast("เมย์: เปิด Microsoft Word ไม่ได้แล้ว... Report_Final.docx ถูกล็อกตั้งแต่ 19:02 น.")
		return
	super._open_app_window(win, tab_title)


func _on_file_opened_from_folder(file_name: String) -> void:
	var low: String = file_name.to_lower()
	if low.contains("readme") or low.contains("alert"):
		if ransom_note:
			ransom_note.show()
			ransom_note.move_to_front()
		return
	_show_toast("เมย์: เปิด %s ไม่ได้... ข้อมูลถูกมัลแวร์เขียนทับตั้งแต่ตอน 19:02 น." % file_name)


func _on_ransom_dismissed() -> void:
	if ransom_note:
		ransom_note.hide()


func _on_triage_wifi_toggled(connected: bool) -> void:
	_idle_timer = 0.0
	_update_cloud_sync_tray_label()
	if _initializing_state:
		return
	var wifi_off_state: bool = not connected
	_record_self_action("wifi_off", wifi_off_state)
	if wifi_off_state:
		_show_toast("เมย์: ตัด Wi-Fi แล้ว... จะได้กันไม่ให้มันส่งข้อมูลหรือซิงค์ไฟล์พังออกเพิ่ม!")
	else:
		_show_toast("เมย์: ต่อ Wi-Fi กลับเข้าไปแล้ว... ยังเสี่ยงซิงค์ไฟล์เสียอยู่เลย")


func _on_gg_disk_activity_opened() -> void:
	_idle_timer = 0.0
	var st: Object = _get_story_state()
	if st and st.has_method("mark_triage_log_checked"):
		st.call("mark_triage_log_checked", "drive_activity", true)
	_record_self_action("drive_checked", true)
	_show_toast("เมย์: ใน Activity บอกว่าไฟล์ถูกโหลดตอน 18:58... จำชื่อผู้ส่งไว้เล่าให้พี่มาร์ชดีกว่า")


func _on_gg_disk_autosync_toggled(is_paused: bool) -> void:
	_idle_timer = 0.0
	_autosync_paused = is_paused
	_update_cloud_sync_tray_label()
	if _initializing_state:
		return
	_record_self_action("autosync_paused", is_paused)
	if is_paused:
		_show_toast("เมย์: หยุด Cloud Auto-Sync ชั่วคราวแล้ว... ไฟล์เสียจะได้ไม่ซิงค์ทับงานบนคลาวด์!")
	else:
		_show_toast("เมย์: เปิด Cloud Auto-Sync อีกครั้งแล้ว (ไฟล์เสียหายอาจอัปโหลดขึ้นคลาวด์)")


func _on_event_viewer_logs_inspected() -> void:
	_idle_timer = 0.0
	var st: Object = _get_story_state()
	if st and st.has_method("mark_triage_log_checked"):
		st.call("mark_triage_log_checked", "event_viewer_lite", true)
	_record_self_action("event_checked", true)
	_show_toast("เมย์: Event Viewer แสดงว่าหลังเปิด Word ตอน 19:02 มีสคริปต์แปลกๆ รันขึ้นมาก่อนไฟล์เสีย!")


func _record_self_action(action_key: String, active: bool) -> void:
	var st: Object = _get_story_state()
	if not st:
		return
	if st.has_method("record_self_initiated_action"):
		st.call("record_self_initiated_action", action_key, active)
	if st.has_method("set_story_flag"):
		st.call("set_story_flag", "flashback_pc_visited", true)


func _emit_baseline_telemetry() -> void:
	if _baseline_telemetry_sent:
		return
	_baseline_telemetry_sent = true

	var st: Object = _get_story_state()
	if st and st.has_method("get_story_flag") and bool(st.call("get_story_flag", "flashback_baseline_emitted", false)):
		return
	if st and st.has_method("set_story_flag"):
		st.call("set_story_flag", "flashback_baseline_emitted", true)

	var actions: Array[String] = []
	var baseline: int = 0
	if st:
		if st.has_method("get_self_initiated_actions"):
			var raw_actions: Variant = st.call("get_self_initiated_actions")
			if raw_actions is Dictionary:
				var act_dict := raw_actions as Dictionary
				for item in act_dict.keys():
					if act_dict[item] == true:
						actions.append(str(item))
		if st.has_method("get_baseline_score"):
			baseline = int(st.call("get_baseline_score"))
		if "pretest_score" in st:
			st.pretest_score = baseline

	TelemetryManager.pretest_score = baseline
	TelemetryManager.track_event(
		"Scene_02",
		"T02",
		"self_triage_pc",
		0.0,
		true,
		1,
		false,
		{
			"actions": actions,
			"baseline_score": baseline
		}
	)
	TelemetryManager.track_event(
		"Scene_02",
		"T03",
		"containment_triage",
		0.0,
		not actions.is_empty(),
		1,
		false,
		{
			"wifi_off": actions.has("wifi_off"),
			"autosync_paused": actions.has("autosync_paused"),
			"event_checked": actions.has("event_checked"),
			"drive_checked": actions.has("drive_checked")
		}
	)
	TelemetryManager.track_event(
		"Scene_02",
		"T04",
		"puzzle_submitted",
		0.0,
		true,
		1,
		false,
		{
			"wpm": 0.0,
			"accuracy": float(baseline * 10),
			"pretest_score": baseline,
			"self_initiated_actions": actions
		}
	)


func _on_leave_pc_pressed() -> void:
	if _is_exiting:
		return
	_is_exiting = true
	closed.emit()
	_emit_baseline_telemetry()
	var result: Error = GlobalSettings.change_scene_preloaded(get_tree(), SCENE_02_PATH) if has_node("/root/GlobalSettings") else get_tree().change_scene_to_file(SCENE_02_PATH)
	if result != OK:
		push_error("Unable to return to Scene 2: %s (error %d)" % [SCENE_02_PATH, result])


func _on_talk_to_march_pressed() -> void:
	if _is_exiting or not _can_call_march_now():
		return
	_is_exiting = true
	var st: Object = _get_story_state()
	if st and "flashback_completed" in st:
		st.flashback_completed = true
	closed.emit()
	_emit_baseline_telemetry()
	var result: Error = GlobalSettings.change_scene_preloaded(get_tree(), SCENE_04_PATH) if has_node("/root/GlobalSettings") else get_tree().change_scene_to_file(SCENE_04_PATH)
	if result != OK:
		push_error("Unable to load Scene 4: %s (error %d)" % [SCENE_04_PATH, result])


func _get_story_state() -> Object:
	var inv := get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state:
		return inv.playground_state
	return null
