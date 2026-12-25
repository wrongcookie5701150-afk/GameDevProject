class_name PhonePanelController
extends Panel

## Right-side 1/3 Gradient Pane for Task, Chat & Items [Tab] across World Scenes & TaoDam.
## Matches the gradient sidebar layout (darkest at top-right, fading down-left)
## with character Emotion Sprite avatars, structured Task cards, and Items/Manual tab.

signal opened
signal closed
signal messages_read(contact: String)
signal message_sent(contact: String, text: String)
signal unread_state_changed(has_unread_task: bool, has_unread_chat: bool)
signal items_unread_changed(has_unread_items: bool)
signal task_card_clicked(task_id: String)
signal hint_requested
signal footer_action_pressed(action_id: String)
signal panel_item_selected(item_id: String)

const FONT_THAI: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")
const FONT_THAI_REG: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Regular.ttf")
const EmotionAvatarClass = preload("res://ui/icon_emotion/character_emotion_avatar.gd")

static var saved_view_mode: String = "chat" # Persists across scene changes
var current_view_mode: String = "chat" # "task", "chat", or "items"
var current_tasks: Array = [] # [{ "id": String, "text": String, "completed": bool }]

# Legacy compatibility references (rebound to the new Gradient Pane widgets)
var toggle_btn: Button = null
var mesa_btn: Button = null
var march_btn: Button = null
var chat_name_btn: Button = null
var date_label: Label = null
var messages_label: Label = null
var scroll_container: ScrollContainer = null
var line_edit: LineEdit = null
var send_btn: Button = null

var chat_content: VBoxContainer = null
var task_content: VBoxContainer = null
var items_content: VBoxContainer = null
var task_list_label: Label = null
var task_scroll_container: ScrollContainer = null
var items_scroll_container: ScrollContainer = null

# Gradient Pane UI nodes
var _pane_root: VBoxContainer = null
var _tab_task_btn: Button = null
var _tab_chat_btn: Button = null
var _tab_items_btn: Button = null
var _task_unread_dot: Panel = null
var _chat_unread_dot: Panel = null
var _items_unread_dot: Panel = null
var _external_unread_dots: Array[Control] = []
var _has_unread_task: bool = false
var _has_unread_chat: bool = false
var _has_unread_items: bool = false
var _close_pane_btn: Button = null
var _contact_bar: HBoxContainer = null
var _status_label: Label = null
var _chat_list_vbox: VBoxContainer = null
var _task_list_vbox: VBoxContainer = null
var _items_list_vbox: VBoxContainer = null
var _expanded_item_id: String = ""
var _chat_input_row: HBoxContainer = null
var _hint_btn: Button = null
var _footer_action_btn: Button = null
var _footer_action_id: String = ""
var _pending_hint_enabled: bool = false
var _pending_hint_label: String = "ขอคำใบ้พี่มาร์ช"
var _pending_hint_tooltip: String = ""
var _pending_footer_enabled: bool = false
var _pending_footer_label: String = ""
var _pending_footer_id: String = ""

var current_contact: String = "mesa" # "mesa" or "march"
var mesa_read: bool = false
var _chime_player: AudioStreamPlayer = null
var _show_contact_switcher: bool = true
var _suppressed_hud_nodes: Array[Control] = []
var _custom_bottom_inset: float = -1.0

func set_bottom_inset(inset_px: float) -> void:
	_custom_bottom_inset = inset_px
	offset_bottom = -inset_px

func _get_pane_bottom_inset() -> float:
	if _custom_bottom_inset >= 0.0:
		return _custom_bottom_inset
	return 0.0

var mesa_messages: String = """14:33 | May
ทำส่วนไหนกันอยู่หรอ?

17:47 | Mesa
เราทำส่วนของเราเสร็จแล้ว เหลือแค่รายงานจ้า

18:48 | Mesa
ฮาโหลล มีใครอยู่มั้ย? ส่งรายงานมาได้เลยนะ"""

var march_history: String = ""

var mesa_chat_entries: Array[Dictionary] = [
	{"sender": "May", "time": "14:33", "text": "ทำส่วนไหนกันอยู่หรอ?", "emotion": "normal"},
	{"sender": "Mesa", "time": "17:47", "text": "เราทำส่วนของเราเสร็จแล้ว เหลือแค่รายงานจ้า", "emotion": "smile"},
	{"sender": "Mesa", "time": "18:48", "text": "ฮาโหลล มีใครอยู่มั้ย? ส่งรายงานมาได้เลยนะ", "emotion": "smile"}
]
var march_chat_entries: Array[Dictionary] = []

func _ready() -> void:
	_init_chime_player()
	_hydrate_from_story_state()
	_build_gradient_pane_ui()
	_setup_scrollbar()
	_connect_inventory_signals()

	# Apply persisted view mode
	switch_view_mode(saved_view_mode)

	# Initial contact view (update UI without consuming mesa_read while hidden)
	_refresh_contact_view(current_contact)
	refresh_items_view()
	if visible and current_contact == "mesa" and current_view_mode == "chat":
		mesa_read = true
		messages_read.emit("mesa")

func _exit_tree() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv:
		if inv.has_signal("panel_items_updated") and inv.panel_items_updated.is_connected(_on_panel_items_updated):
			inv.panel_items_updated.disconnect(_on_panel_items_updated)
		if inv.has_signal("panel_item_added") and inv.panel_item_added.is_connected(_on_panel_item_added):
			inv.panel_item_added.disconnect(_on_panel_item_added)

func has_items_tab() -> bool:
	return true

func _connect_inventory_signals() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if not inv:
		return
	if inv.has_signal("panel_items_updated") and not inv.panel_items_updated.is_connected(_on_panel_items_updated):
		inv.panel_items_updated.connect(_on_panel_items_updated)
	if inv.has_signal("panel_item_added") and not inv.panel_item_added.is_connected(_on_panel_item_added):
		inv.panel_item_added.connect(_on_panel_item_added)
	if inv.has_method("has_unread_panel_items") and inv.has_unread_panel_items():
		_has_unread_items = true
		_refresh_unread_dots()

func _get_story_state() -> Object:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and "playground_state" in inv and inv.playground_state:
		return inv.playground_state
	return null

func _hydrate_from_story_state() -> void:
	var st := _get_story_state()
	if not st or not st.has_method("get_chat_history"):
		return
	var saved_mesa: Array = st.call("get_chat_history", "mesa")
	if not saved_mesa.is_empty():
		mesa_chat_entries.clear()
		for item in saved_mesa:
			if item is Dictionary:
				mesa_chat_entries.append(item)
	var saved_march: Array = st.call("get_chat_history", "march")
	if not saved_march.is_empty():
		march_chat_entries.clear()
		for item in saved_march:
			if item is Dictionary:
				march_chat_entries.append(item)

func _build_gradient_pane_ui() -> void:
	# Hide any legacy children from old phone_panel.tscn without deleting nodes (safe for inherited scenes)
	for child in get_children():
		if child is CanvasItem and child.name != "GradientPaneBg" and child.name != "GradientPaneRoot":
			(child as CanvasItem).visible = false

	# Dock cleanly to the right 1/3 of the viewport (flush right, top, bottom)
	anchor_left = 0.65
	anchor_top = 0.0
	anchor_right = 1.0
	anchor_bottom = 1.0
	offset_left = 0.0
	offset_top = 0.0
	offset_right = 0.0
	offset_bottom = -_get_pane_bottom_inset()
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(310, 200)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP

	# Clear outer panel border/box so the GradientTexture2D renders cleanly edge-to-edge
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())

	if has_node("GradientPaneRoot"):
		return

	# 1. Gradient Background: darkest at top-right -> softer translucent fade toward bottom-left
	var bg_tex := GradientTexture2D.new()
	bg_tex.width = 256
	bg_tex.height = 256
	bg_tex.fill = GradientTexture2D.FILL_LINEAR
	bg_tex.fill_from = Vector2(1.0, 0.0)
	bg_tex.fill_to = Vector2(0.0, 1.0)
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.48, 1.0])
	grad.colors = PackedColorArray([
		Color(0.05, 0.06, 0.08, 0.94),
		Color(0.16, 0.18, 0.21, 0.86),
		Color(0.32, 0.34, 0.38, 0.66)
	])
	bg_tex.gradient = grad

	var bg_rect := TextureRect.new()
	bg_rect.name = "GradientPaneBg"
	bg_rect.texture = bg_tex
	bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_rect.stretch_mode = TextureRect.STRETCH_SCALE
	bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_rect)

	# 2. Main Vertical Layout
	var margin := MarginContainer.new()
	margin.name = "GradientPaneRoot"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 10)
	add_child(margin)

	_pane_root = VBoxContainer.new()
	_pane_root.add_theme_constant_override("separation", 8)
	margin.add_child(_pane_root)

	# 3. Top Tab Bar: [ Task ] | [ Chat ] | [ Items ] + subtle close [✕]
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 4)
	_pane_root.add_child(top_bar)

	_tab_task_btn = Button.new()
	_tab_task_btn.name = "TaskTabButton"
	_tab_task_btn.text = "Task"
	_tab_task_btn.tooltip_text = "ภารกิจ [Tab]"
	_tab_task_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_task_btn.custom_minimum_size = Vector2(68, 30)
	_tab_task_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_tab_task_btn.focus_mode = Control.FOCUS_NONE
	_tab_task_btn.add_theme_font_override("font", FONT_THAI)
	_tab_task_btn.add_theme_font_size_override("font_size", 14)
	_tab_task_btn.pressed.connect(func() -> void: switch_view_mode("task"))
	top_bar.add_child(_tab_task_btn)
	_task_unread_dot = _create_unread_dot(_tab_task_btn)

	_tab_chat_btn = Button.new()
	_tab_chat_btn.name = "ChatTabButton"
	_tab_chat_btn.text = "Chat"
	_tab_chat_btn.tooltip_text = "แชท [Tab]"
	_tab_chat_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_chat_btn.custom_minimum_size = Vector2(68, 30)
	_tab_chat_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_tab_chat_btn.focus_mode = Control.FOCUS_NONE
	_tab_chat_btn.add_theme_font_override("font", FONT_THAI)
	_tab_chat_btn.add_theme_font_size_override("font_size", 14)
	_tab_chat_btn.pressed.connect(func() -> void: switch_view_mode("chat"))
	top_bar.add_child(_tab_chat_btn)
	_chat_unread_dot = _create_unread_dot(_tab_chat_btn)

	_tab_items_btn = Button.new()
	_tab_items_btn.name = "ItemsTabButton"
	_tab_items_btn.text = "Items"
	_tab_items_btn.tooltip_text = "คลังไอเทม & คู่มือภาคสนาม [Tab]"
	_tab_items_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_items_btn.custom_minimum_size = Vector2(68, 30)
	_tab_items_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_tab_items_btn.focus_mode = Control.FOCUS_NONE
	_tab_items_btn.add_theme_font_override("font", FONT_THAI)
	_tab_items_btn.add_theme_font_size_override("font_size", 14)
	_tab_items_btn.pressed.connect(func() -> void: switch_view_mode("items"))
	top_bar.add_child(_tab_items_btn)
	_items_unread_dot = _create_unread_dot(_tab_items_btn)

	_close_pane_btn = Button.new()
	_close_pane_btn.name = "ClosePaneButton"
	_close_pane_btn.text = "✕"
	_close_pane_btn.tooltip_text = "ปิดแผง [Tab]"
	_close_pane_btn.custom_minimum_size = Vector2(26, 26)
	_close_pane_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_close_pane_btn.focus_mode = Control.FOCUS_NONE
	_close_pane_btn.add_theme_font_override("font", FONT_THAI)
	_close_pane_btn.add_theme_font_size_override("font_size", 12)
	var close_sb := StyleBoxFlat.new()
	close_sb.bg_color = Color(1, 1, 1, 0.08)
	close_sb.corner_radius_top_left = 4
	close_sb.corner_radius_top_right = 4
	close_sb.corner_radius_bottom_left = 4
	close_sb.corner_radius_bottom_right = 4
	var close_sb_h := close_sb.duplicate() as StyleBoxFlat
	close_sb_h.bg_color = Color(0.85, 0.25, 0.25, 0.8)
	_close_pane_btn.add_theme_stylebox_override("normal", close_sb)
	_close_pane_btn.add_theme_stylebox_override("hover", close_sb_h)
	_close_pane_btn.add_theme_stylebox_override("pressed", close_sb_h)
	_close_pane_btn.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98, 0.9))
	_close_pane_btn.pressed.connect(close_phone)
	top_bar.add_child(_close_pane_btn)

	# Thin bright horizontal divider beneath tabs (matches mockup)
	var tab_line := ColorRect.new()
	tab_line.custom_minimum_size = Vector2(0, 1)
	tab_line.color = Color(1.0, 1.0, 1.0, 0.55)
	_pane_root.add_child(tab_line)

	# 4. Chat Content Container
	chat_content = VBoxContainer.new()
	chat_content.name = "Content"
	chat_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chat_content.add_theme_constant_override("separation", 8)
	_pane_root.add_child(chat_content)

	# Contact Switcher & Typing Status Row
	_contact_bar = HBoxContainer.new()
	_contact_bar.name = "ContactBar"
	_contact_bar.add_theme_constant_override("separation", 6)
	chat_content.add_child(_contact_bar)

	mesa_btn = _create_contact_pill("Mesa")
	mesa_btn.pressed.connect(_on_mesa_btn_pressed)
	_contact_bar.add_child(mesa_btn)

	march_btn = _create_contact_pill("March")
	march_btn.pressed.connect(_on_march_btn_pressed)
	_contact_bar.add_child(march_btn)

	chat_name_btn = Button.new()
	chat_name_btn.name = "ChatName"
	chat_name_btn.flat = true
	chat_name_btn.disabled = true
	chat_name_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chat_name_btn.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	chat_name_btn.add_theme_font_override("font", FONT_THAI_REG)
	chat_name_btn.add_theme_font_size_override("font_size", 11)
	chat_name_btn.add_theme_color_override("font_disabled_color", Color(0.86, 0.9, 0.96, 0.85))
	chat_name_btn.text = "Mesa"
	_contact_bar.add_child(chat_name_btn)

	# Chat Scroll Container + Cards VBox
	scroll_container = ScrollContainer.new()
	scroll_container.name = "ScrollContainer"
	scroll_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_container.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	chat_content.add_child(scroll_container)

	_chat_list_vbox = VBoxContainer.new()
	_chat_list_vbox.name = "ChatListVBox"
	_chat_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chat_list_vbox.add_theme_constant_override("separation", 10)
	scroll_container.add_child(_chat_list_vbox)

	# On-Demand Hint Button (hidden unless enabled via set_hint_button_enabled)
	_hint_btn = Button.new()
	_hint_btn.name = "OnDemandHintButton"
	_hint_btn.text = "ขอคำใบ้พี่มาร์ช"
	_hint_btn.custom_minimum_size = Vector2(0, 30)
	_hint_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_hint_btn.focus_mode = Control.FOCUS_NONE
	_hint_btn.add_theme_font_override("font", FONT_THAI)
	_hint_btn.add_theme_font_size_override("font_size", 12)
	var hint_sb := StyleBoxFlat.new()
	hint_sb.bg_color = Color(0.18, 0.28, 0.44, 0.94)
	hint_sb.border_width_left = 1
	hint_sb.border_width_top = 1
	hint_sb.border_width_right = 1
	hint_sb.border_width_bottom = 1
	hint_sb.border_color = Color(0.45, 0.78, 1.0, 0.85)
	hint_sb.corner_radius_top_left = 6
	hint_sb.corner_radius_top_right = 6
	hint_sb.corner_radius_bottom_left = 6
	hint_sb.corner_radius_bottom_right = 6
	var hint_sb_h := hint_sb.duplicate() as StyleBoxFlat
	hint_sb_h.bg_color = Color(0.24, 0.38, 0.58, 1.0)
	_hint_btn.add_theme_stylebox_override("normal", hint_sb)
	_hint_btn.add_theme_stylebox_override("hover", hint_sb_h)
	_hint_btn.add_theme_stylebox_override("pressed", hint_sb)
	_hint_btn.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0, 1.0))
	_hint_btn.pressed.connect(func() -> void: hint_requested.emit())
	_hint_btn.hide()
	chat_content.add_child(_hint_btn)

	# Bottom Input Row (named HBoxContainer for subclass compatibility with PhonePanelTaoDam)
	_chat_input_row = HBoxContainer.new()
	_chat_input_row.name = "HBoxContainer"
	_chat_input_row.add_theme_constant_override("separation", 6)
	chat_content.add_child(_chat_input_row)

	line_edit = LineEdit.new()
	line_edit.name = "LineEdit"
	line_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line_edit.custom_minimum_size = Vector2(0, 30)
	line_edit.placeholder_text = "พิมพ์ข้อความ..."
	line_edit.add_theme_font_override("font", FONT_THAI_REG)
	line_edit.add_theme_font_size_override("font_size", 12)
	var le_sb := StyleBoxFlat.new()
	le_sb.bg_color = Color(0.11, 0.12, 0.15, 0.92)
	le_sb.corner_radius_top_left = 6
	le_sb.corner_radius_top_right = 6
	le_sb.corner_radius_bottom_left = 6
	le_sb.corner_radius_bottom_right = 6
	le_sb.content_margin_left = 8.0
	le_sb.content_margin_right = 8.0
	line_edit.add_theme_stylebox_override("normal", le_sb)
	line_edit.add_theme_stylebox_override("focus", le_sb)
	line_edit.add_theme_color_override("font_color", Color(0.96, 0.97, 0.99, 1.0))
	line_edit.add_theme_color_override("font_placeholder_color", Color(0.65, 0.68, 0.74, 0.8))
	line_edit.text_submitted.connect(_on_text_submitted)
	_chat_input_row.add_child(line_edit)

	send_btn = Button.new()
	send_btn.name = "Button"
	send_btn.text = "ส่ง"
	send_btn.custom_minimum_size = Vector2(46, 30)
	send_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	send_btn.add_theme_font_override("font", FONT_THAI)
	send_btn.add_theme_font_size_override("font_size", 12)
	var send_sb := StyleBoxFlat.new()
	send_sb.bg_color = Color(0.18, 0.52, 0.36, 0.95)
	send_sb.corner_radius_top_left = 6
	send_sb.corner_radius_top_right = 6
	send_sb.corner_radius_bottom_left = 6
	send_sb.corner_radius_bottom_right = 6
	var send_sb_h := send_sb.duplicate() as StyleBoxFlat
	send_sb_h.bg_color = Color(0.24, 0.64, 0.44, 1.0)
	send_btn.add_theme_stylebox_override("normal", send_sb)
	send_btn.add_theme_stylebox_override("hover", send_sb_h)
	send_btn.add_theme_stylebox_override("pressed", send_sb)
	send_btn.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	send_btn.pressed.connect(_on_send_pressed)
	_chat_input_row.add_child(send_btn)

	# 5. Task Content Container
	task_content = VBoxContainer.new()
	task_content.name = "TaskContent"
	task_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	task_content.add_theme_constant_override("separation", 8)
	task_content.visible = false
	_pane_root.add_child(task_content)

	task_scroll_container = ScrollContainer.new()
	task_scroll_container.name = "TaskScrollContainer"
	task_scroll_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	task_scroll_container.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	task_content.add_child(task_scroll_container)

	_task_list_vbox = VBoxContainer.new()
	_task_list_vbox.name = "TaskListVBox"
	_task_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_task_list_vbox.add_theme_constant_override("separation", 8)
	task_scroll_container.add_child(_task_list_vbox)

	var hint_lbl := Label.new()
	hint_lbl.name = "TaskHintLabel"
	hint_lbl.text = "กด [Tab] เปิด/ปิดแผง  |  คลิกแท็บด้านบนเพื่อสลับมุมมอง"
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.add_theme_font_override("font", FONT_THAI_REG)
	hint_lbl.add_theme_font_size_override("font_size", 10)
	hint_lbl.add_theme_color_override("font_color", Color(0.85, 0.88, 0.92, 0.78))
	task_content.add_child(hint_lbl)

	# 6. Items & Field Manual Content Container (3rd Tab)
	items_content = VBoxContainer.new()
	items_content.name = "ItemsContent"
	items_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	items_content.add_theme_constant_override("separation", 8)
	items_content.visible = false
	_pane_root.add_child(items_content)

	items_scroll_container = ScrollContainer.new()
	items_scroll_container.name = "ItemsScrollContainer"
	items_scroll_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	items_scroll_container.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	items_content.add_child(items_scroll_container)

	_items_list_vbox = VBoxContainer.new()
	_items_list_vbox.name = "ItemsListVBox"
	_items_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_items_list_vbox.add_theme_constant_override("separation", 8)
	items_scroll_container.add_child(_items_list_vbox)

	var items_hint_lbl := Label.new()
	items_hint_lbl.name = "ItemsHintLabel"
	items_hint_lbl.text = "คลิกการ์ดเพื่ออ่านรายละเอียด  |  กด [Tab] ปิดแผง"
	items_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	items_hint_lbl.add_theme_font_override("font", FONT_THAI_REG)
	items_hint_lbl.add_theme_font_size_override("font_size", 10)
	items_hint_lbl.add_theme_color_override("font_color", Color(0.85, 0.88, 0.92, 0.78))
	items_content.add_child(items_hint_lbl)

	# 7. Shared Footer Action Button (hidden unless enabled via set_footer_action_button)
	_footer_action_btn = Button.new()
	_footer_action_btn.name = "FooterActionButton"
	_footer_action_btn.custom_minimum_size = Vector2(0, 34)
	_footer_action_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_footer_action_btn.focus_mode = Control.FOCUS_NONE
	_footer_action_btn.add_theme_font_override("font", FONT_THAI)
	_footer_action_btn.add_theme_font_size_override("font_size", 13)
	var foot_sb := StyleBoxFlat.new()
	foot_sb.bg_color = Color(0.14, 0.48, 0.34, 0.96)
	foot_sb.border_width_left = 1
	foot_sb.border_width_top = 1
	foot_sb.border_width_right = 1
	foot_sb.border_width_bottom = 1
	foot_sb.border_color = Color(0.45, 0.92, 0.68, 0.92)
	foot_sb.corner_radius_top_left = 6
	foot_sb.corner_radius_top_right = 6
	foot_sb.corner_radius_bottom_left = 6
	foot_sb.corner_radius_bottom_right = 6
	var foot_sb_h := foot_sb.duplicate() as StyleBoxFlat
	foot_sb_h.bg_color = Color(0.18, 0.58, 0.42, 1.0)
	_footer_action_btn.add_theme_stylebox_override("normal", foot_sb)
	_footer_action_btn.add_theme_stylebox_override("hover", foot_sb_h)
	_footer_action_btn.add_theme_stylebox_override("pressed", foot_sb)
	_footer_action_btn.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	_footer_action_btn.pressed.connect(func() -> void:
		footer_action_pressed.emit(_footer_action_id)
	)
	_footer_action_btn.hide()
	_pane_root.add_child(_footer_action_btn)

	if _pending_hint_enabled:
		set_hint_button_enabled(true, _pending_hint_label, _pending_hint_tooltip)
	if _pending_footer_enabled:
		set_footer_action_button(true, _pending_footer_label, _pending_footer_id)

func _create_contact_pill(label_text: String) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(56, 22)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_override("font", FONT_THAI)
	btn.add_theme_font_size_override("font_size", 11)
	return btn

func _update_tab_styles() -> void:
	var active_sb := StyleBoxFlat.new()
	active_sb.bg_color = Color(1.0, 1.0, 1.0, 0.30)
	active_sb.corner_radius_top_left = 2
	active_sb.corner_radius_top_right = 2
	active_sb.corner_radius_bottom_left = 0
	active_sb.corner_radius_bottom_right = 0

	var inactive_sb := StyleBoxFlat.new()
	inactive_sb.bg_color = Color(1.0, 1.0, 1.0, 0.0)
	var hover_sb := StyleBoxFlat.new()
	hover_sb.bg_color = Color(1.0, 1.0, 1.0, 0.14)

	if _tab_task_btn:
		var is_t: bool = current_view_mode == "task"
		_tab_task_btn.add_theme_stylebox_override("normal", active_sb if is_t else inactive_sb)
		_tab_task_btn.add_theme_stylebox_override("hover", active_sb if is_t else hover_sb)
		_tab_task_btn.add_theme_stylebox_override("pressed", active_sb)
		_tab_task_btn.add_theme_color_override("font_color", Color(1, 1, 1, 1) if is_t else Color(0.92, 0.94, 0.98, 0.85))
	if _tab_chat_btn:
		var is_c: bool = current_view_mode == "chat"
		_tab_chat_btn.add_theme_stylebox_override("normal", active_sb if is_c else inactive_sb)
		_tab_chat_btn.add_theme_stylebox_override("hover", active_sb if is_c else hover_sb)
		_tab_chat_btn.add_theme_stylebox_override("pressed", active_sb)
		_tab_chat_btn.add_theme_color_override("font_color", Color(1, 1, 1, 1) if is_c else Color(0.92, 0.94, 0.98, 0.85))
	if _tab_items_btn:
		var is_i: bool = current_view_mode == "items"
		_tab_items_btn.add_theme_stylebox_override("normal", active_sb if is_i else inactive_sb)
		_tab_items_btn.add_theme_stylebox_override("hover", active_sb if is_i else hover_sb)
		_tab_items_btn.add_theme_stylebox_override("pressed", active_sb)
		_tab_items_btn.add_theme_color_override("font_color", Color(1, 1, 1, 1) if is_i else Color(0.92, 0.94, 0.98, 0.85))

func _update_contact_pill_styles() -> void:
	if _contact_bar:
		if mesa_btn:
			mesa_btn.visible = _show_contact_switcher
		if march_btn:
			march_btn.visible = _show_contact_switcher
	var active_sb := StyleBoxFlat.new()
	active_sb.bg_color = Color(1.0, 1.0, 1.0, 0.24)
	active_sb.corner_radius_top_left = 4
	active_sb.corner_radius_top_right = 4
	active_sb.corner_radius_bottom_left = 4
	active_sb.corner_radius_bottom_right = 4
	var idle_sb := StyleBoxFlat.new()
	idle_sb.bg_color = Color(0.12, 0.14, 0.18, 0.55)
	idle_sb.corner_radius_top_left = 4
	idle_sb.corner_radius_top_right = 4
	idle_sb.corner_radius_bottom_left = 4
	idle_sb.corner_radius_bottom_right = 4
	if mesa_btn:
		var is_m: bool = current_contact == "mesa"
		mesa_btn.add_theme_stylebox_override("normal", active_sb if is_m else idle_sb)
		mesa_btn.add_theme_stylebox_override("hover", active_sb)
		mesa_btn.add_theme_color_override("font_color", Color(1, 1, 1, 1) if is_m else Color(0.78, 0.82, 0.88, 0.85))
	if march_btn:
		var is_ma: bool = current_contact == "march"
		march_btn.add_theme_stylebox_override("normal", active_sb if is_ma else idle_sb)
		march_btn.add_theme_stylebox_override("hover", active_sb)
		march_btn.add_theme_color_override("font_color", Color(1, 1, 1, 1) if is_ma else Color(0.78, 0.82, 0.88, 0.85))

func _init_chime_player() -> void:
	if _chime_player:
		return
	_chime_player = AudioStreamPlayer.new()
	_chime_player.name = "TaskChimePlayer"
	var sfx_idx: int = AudioServer.get_bus_index("SFX")
	_chime_player.bus = "SFX" if sfx_idx != -1 else "Master"
	add_child(_chime_player)

	var sample_rate: int = 22050
	var duration: float = 0.35
	var num_samples: int = int(sample_rate * duration)
	var data: PackedByteArray = PackedByteArray()
	data.resize(num_samples * 2)

	for i in range(num_samples):
		var t: float = float(i) / float(sample_rate)
		var freq: float = 1046.50 if t < 0.12 else 1567.98
		var note_t: float = t if t < 0.12 else (t - 0.12)
		var env: float = exp(-note_t * 14.0)
		var sample_val: float = sin(note_t * freq * TAU) * env * 0.35
		var sample_int: int = int(clamp(sample_val, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, sample_int)

	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.data = data
	_chime_player.stream = wav

func play_task_chime() -> void:
	if not _chime_player:
		_init_chime_player()
	if _chime_player and _chime_player.stream:
		_chime_player.play()

func _is_blocked_by_modal() -> bool:
	if get_tree().paused:
		return true
	var p_node: Node = get_parent()
	if p_node:
		for modal_name: String in ["KSA_Evaluation_UI", "VisualCircuitBreakerPuzzle", "Puzzle_Last_Boss_Summary"]:
			var modal_node := p_node.get_node_or_null(modal_name) as CanvasItem
			if modal_node and modal_node.visible:
				return true
	var cur_scene := get_tree().current_scene
	if cur_scene:
		var nb := cur_scene.find_child("NoteBoard", true, false) as Control
		if nb and nb.visible:
			return true
	return false

func _input(event: InputEvent) -> void:
	if _is_blocked_by_modal():
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused is LineEdit or focused is TextEdit:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if not kev.alt_pressed and not kev.ctrl_pressed and (event.is_action_pressed("toggle_panel") or kev.keycode == KEY_TAB):
			toggle_phone("")
			get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if _is_blocked_by_modal():
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused is LineEdit or focused is TextEdit:
		return

	if event.is_action_pressed("Exit") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Q):
		if visible:
			close_phone()
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("Chat"):
		toggle_phone("chat")
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("Task"):
		toggle_phone("task")
		get_viewport().set_input_as_handled()
		return

func switch_view_mode(mode: String) -> void:
	if mode != "task" and mode != "chat" and mode != "items":
		mode = "chat"
	current_view_mode = mode
	saved_view_mode = mode
	_update_tab_styles()

	if mode == "task":
		if chat_content:
			chat_content.hide()
		if items_content:
			items_content.hide()
		if task_content:
			task_content.show()
		refresh_task_view()
		if visible:
			mark_task_unread(false)
	elif mode == "items":
		if chat_content:
			chat_content.hide()
		if task_content:
			task_content.hide()
		if items_content:
			items_content.show()
		refresh_items_view()
		if visible:
			mark_items_unread(false)
	else:
		if task_content:
			task_content.hide()
		if items_content:
			items_content.hide()
		if chat_content:
			chat_content.show()
		_rebuild_chat_cards()
		if visible:
			mark_chat_unread(false)
			if current_contact == "mesa":
				mesa_read = true
				messages_read.emit("mesa")
		_scroll_to_bottom()

func _create_unread_dot(target_btn: Control) -> Panel:
	var dot := Panel.new()
	dot.name = "UnreadRedDot"
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.anchor_left = 1.0
	dot.anchor_right = 1.0
	dot.anchor_top = 0.0
	dot.anchor_bottom = 0.0
	dot.offset_left = -10.0
	dot.offset_top = 2.0
	dot.offset_right = -2.0
	dot.offset_bottom = 10.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.96, 0.20, 0.24, 1.0)
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_left = 4
	sb.corner_radius_bottom_right = 4
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color(1.0, 1.0, 1.0, 0.9)
	dot.add_theme_stylebox_override("panel", sb)
	dot.visible = false
	target_btn.add_child(dot)
	return dot

func attach_unread_dot_to_button(target_btn: Control) -> Panel:
	if not is_instance_valid(target_btn):
		return null
	var existing := target_btn.get_node_or_null("UnreadRedDot") as Panel
	if existing:
		existing.visible = has_any_unread()
		return existing
	var dot := _create_unread_dot(target_btn)
	dot.visible = has_any_unread()
	_external_unread_dots.append(dot)
	return dot

func has_any_unread() -> bool:
	return _has_unread_task or _has_unread_chat or _has_unread_items

func mark_task_unread(unread: bool = true) -> void:
	if unread and visible and current_view_mode == "task":
		unread = false
	_has_unread_task = unread
	_refresh_unread_dots()

func mark_chat_unread(unread: bool = true) -> void:
	if unread and visible and current_view_mode == "chat":
		unread = false
	_has_unread_chat = unread
	_refresh_unread_dots()

func mark_items_unread(unread: bool = true) -> void:
	if unread and visible and current_view_mode == "items":
		unread = false
	_has_unread_items = unread
	_refresh_unread_dots()

func _refresh_unread_dots() -> void:
	if is_instance_valid(_task_unread_dot):
		_task_unread_dot.visible = _has_unread_task
	if is_instance_valid(_chat_unread_dot):
		_chat_unread_dot.visible = _has_unread_chat
	if is_instance_valid(_items_unread_dot):
		_items_unread_dot.visible = _has_unread_items
	var any_u: bool = has_any_unread()
	var alive: Array[Control] = []
	for d in _external_unread_dots:
		if is_instance_valid(d):
			d.visible = any_u
			alive.append(d)
	_external_unread_dots = alive
	unread_state_changed.emit(_has_unread_task, _has_unread_chat)
	items_unread_changed.emit(_has_unread_items)

# ---------------------------------------------------------------------------
# On-Demand Hint & Footer Action API (Issue #26 / V2-02)
# ---------------------------------------------------------------------------
func set_hint_button_enabled(enabled: bool, label_text: String = "ขอคำใบ้พี่มาร์ช", tooltip_msg: String = "") -> void:
	_pending_hint_enabled = enabled
	if not label_text.is_empty():
		_pending_hint_label = label_text
	if not tooltip_msg.is_empty():
		_pending_hint_tooltip = tooltip_msg
	if not is_instance_valid(_hint_btn):
		return
	if not label_text.is_empty():
		_hint_btn.text = label_text
	if not tooltip_msg.is_empty():
		_hint_btn.tooltip_text = tooltip_msg
	_hint_btn.visible = enabled

func set_footer_action_button(enabled: bool, label_text: String = "", action_id: String = "") -> void:
	_pending_footer_enabled = enabled
	_pending_footer_label = label_text
	_pending_footer_id = action_id
	if not is_instance_valid(_footer_action_btn):
		return
	_footer_action_id = action_id
	if not label_text.is_empty():
		_footer_action_btn.text = label_text
	_footer_action_btn.visible = enabled

# ---------------------------------------------------------------------------
# Items Tab & Forensic Field Manual Rendering (Issue #26 / V2-02)
# ---------------------------------------------------------------------------
func _on_panel_items_updated() -> void:
	refresh_items_view()

func _on_panel_item_added(_item_data: Dictionary) -> void:
	if not visible or current_view_mode != "items":
		mark_items_unread(true)
	refresh_items_view()

func refresh_items_view() -> void:
	if not is_instance_valid(_items_list_vbox):
		return
	for child in _items_list_vbox.get_children():
		_items_list_vbox.remove_child(child)
		child.queue_free()

	var inv = get_node_or_null("/root/InventoryManager")
	var items: Array[Dictionary] = []
	if inv and inv.has_method("get_panel_items"):
		items = inv.get_panel_items()

	if items.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "ยังไม่มีไอเทมหรือหลักฐาน"
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.add_theme_font_override("font", FONT_THAI_REG)
		empty_lbl.add_theme_font_size_override("font_size", 12)
		empty_lbl.add_theme_color_override("font_color", Color(0.78, 0.82, 0.88, 0.8))
		_items_list_vbox.add_child(empty_lbl)
		return

	for item: Dictionary in items:
		_items_list_vbox.add_child(_create_item_card(item))

func _create_item_card(item: Dictionary) -> Control:
	var item_id: String = str(item.get("id", ""))
	var title: String = str(item.get("title", item_id))
	var category: String = str(item.get("category", "หลักฐาน"))
	var body: String = str(item.get("body", ""))
	var icon_path: String = str(item.get("icon_path", ""))
	var is_unread: bool = bool(item.get("unread", false))
	var is_expanded: bool = (_expanded_item_id == item_id)

	var card := PanelContainer.new()
	card.name = "ItemCard_" + item_id
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.22, 0.30, 0.96) if is_expanded else Color(0.14, 0.15, 0.18, 0.94)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color(0.45, 0.82, 1.0, 0.92) if is_expanded else (Color(0.96, 0.42, 0.42, 0.85) if is_unread else Color(1.0, 1.0, 1.0, 0.16))
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	card.add_theme_stylebox_override("panel", sb)

	card.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_on_item_card_clicked(item_id)
	)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	card.add_child(vbox)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	vbox.add_child(hdr)

	if not icon_path.is_empty() and ResourceLoader.exists(icon_path):
		var icon_tex := load(icon_path) as Texture2D
		if icon_tex:
			var icon_rect := TextureRect.new()
			icon_rect.texture = icon_tex
			icon_rect.custom_minimum_size = Vector2(20, 20)
			icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			hdr.add_child(icon_rect)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 1)
	hdr.add_child(title_box)

	var title_lbl := Label.new()
	title_lbl.text = title
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.add_theme_font_override("font", FONT_THAI)
	title_lbl.add_theme_font_size_override("font_size", 12)
	title_lbl.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0, 1.0))
	title_box.add_child(title_lbl)

	var cat_lbl := Label.new()
	cat_lbl.text = ("• ใหม่ | " + category) if is_unread else category
	cat_lbl.add_theme_font_override("font", FONT_THAI_REG)
	cat_lbl.add_theme_font_size_override("font_size", 10)
	cat_lbl.add_theme_color_override("font_color", Color(1.0, 0.58, 0.58, 0.98) if is_unread else Color(0.68, 0.80, 0.94, 0.86))
	title_box.add_child(cat_lbl)

	var chevron := Label.new()
	chevron.text = "▼" if is_expanded else "▶"
	chevron.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chevron.add_theme_font_override("font", FONT_THAI_REG)
	chevron.add_theme_font_size_override("font_size", 10)
	chevron.add_theme_color_override("font_color", Color(0.75, 0.84, 0.96, 0.85))
	hdr.add_child(chevron)

	if is_expanded and not body.is_empty():
		var sep := ColorRect.new()
		sep.custom_minimum_size = Vector2(0, 1)
		sep.color = Color(1.0, 1.0, 1.0, 0.16)
		vbox.add_child(sep)

		var body_lbl := Label.new()
		body_lbl.text = body
		body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body_lbl.add_theme_font_override("font", FONT_THAI_REG)
		body_lbl.add_theme_font_size_override("font_size", 11)
		body_lbl.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98, 0.96))
		vbox.add_child(body_lbl)

	return card

func _on_item_card_clicked(item_id: String) -> void:
	if _expanded_item_id == item_id:
		_expanded_item_id = ""
	else:
		_expanded_item_id = item_id
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and inv.has_method("mark_panel_item_read"):
		inv.mark_panel_item_read(item_id)
	if inv and inv.has_method("has_unread_panel_items") and not inv.has_unread_panel_items():
		_has_unread_items = false
		_refresh_unread_dots()
	panel_item_selected.emit(item_id)
	refresh_items_view()

func _on_toggle_pressed() -> void:
	if current_view_mode == "chat":
		switch_view_mode("task")
	else:
		switch_view_mode("chat")

# ---------------------------------------------------------------------------
# Chat Entry Data & Card Rendering (Matches Mockup 1)
# ---------------------------------------------------------------------------
func clear_chat_entries(contact: String) -> void:
	if contact == "mesa":
		mesa_chat_entries.clear()
		mesa_messages = ""
	else:
		march_chat_entries.clear()
		march_history = ""
	if current_contact == contact:
		_rebuild_chat_cards()

func append_chat_entry(contact: String, sender: String, text: String, time_str: String = "", emotion: String = "") -> void:
	var resolved_time: String = time_str if not time_str.is_empty() else _default_chat_time()
	var resolved_emotion: String = emotion if not emotion.is_empty() else EmotionAvatarClass.infer_emotion(sender, text)
	var entry: Dictionary = {
		"sender": sender,
		"time": resolved_time,
		"text": text,
		"emotion": resolved_emotion
	}
	# Deduplicate local entries so scene re-entry never doubles messages
	var target_arr: Array[Dictionary] = mesa_chat_entries if contact == "mesa" else march_chat_entries
	for ex: Dictionary in target_arr:
		if str(ex.get("sender", "")) == sender and str(ex.get("text", "")) == text:
			return
	if contact == "mesa":
		mesa_chat_entries.append(entry)
		mesa_messages += "%s: %s\n\n" % [sender, text]
	else:
		march_chat_entries.append(entry)
		march_history += "%s: %s\n\n" % [sender, text]
	var st := _get_story_state()
	if st and st.has_method("append_chat_message"):
		st.call("append_chat_message", contact, entry)
	if current_contact == contact and _chat_list_vbox:
		_chat_list_vbox.add_child(_create_chat_card_row(entry))
		_scroll_to_bottom()
	if sender.to_lower() != "may" and (not visible or current_view_mode != "chat"):
		mark_chat_unread(true)

func _default_chat_time() -> String:
	return "19:18"

func _rebuild_chat_cards() -> void:
	if not _chat_list_vbox:
		return
	for child in _chat_list_vbox.get_children():
		_chat_list_vbox.remove_child(child)
		child.queue_free()
	var entries: Array[Dictionary] = mesa_chat_entries if current_contact == "mesa" else march_chat_entries
	for entry: Dictionary in entries:
		_chat_list_vbox.add_child(_create_chat_card_row(entry))

func _create_chat_card_row(entry: Dictionary) -> Control:
	var sender: String = str(entry.get("sender", "March"))
	var time_str: String = str(entry.get("time", "19:18"))
	var body_text: String = str(entry.get("text", ""))
	var emo: String = str(entry.get("emotion", "normal"))
	var is_may: bool = sender.to_lower() == "may"

	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 8)

	var avatar: TextureRect = EmotionAvatarClass.new(sender, emo, Vector2(48, 60))

	# Dark rounded message card matching mockup
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var card_sb := StyleBoxFlat.new()
	card_sb.bg_color = Color(0.14, 0.15, 0.17, 0.94)
	card_sb.corner_radius_top_left = 8
	card_sb.corner_radius_top_right = 8
	card_sb.corner_radius_bottom_left = 8
	card_sb.corner_radius_bottom_right = 8
	card_sb.content_margin_left = 10.0
	card_sb.content_margin_right = 10.0
	card_sb.content_margin_top = 7.0
	card_sb.content_margin_bottom = 8.0
	card.add_theme_stylebox_override("panel", card_sb)

	var card_vbox := VBoxContainer.new()
	card_vbox.add_theme_constant_override("separation", 4)
	card.add_child(card_vbox)

	# Header: Speaker left, Time right
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 6)
	card_vbox.add_child(hdr)

	var name_lbl := Label.new()
	name_lbl.text = sender
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.add_theme_font_override("font", FONT_THAI)
	name_lbl.add_theme_font_size_override("font_size", 11)
	name_lbl.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98, 0.96))
	hdr.add_child(name_lbl)

	var time_lbl := Label.new()
	time_lbl.text = time_str
	time_lbl.add_theme_font_override("font", FONT_THAI_REG)
	time_lbl.add_theme_font_size_override("font_size", 10)
	time_lbl.add_theme_color_override("font_color", Color(0.82, 0.84, 0.88, 0.82))
	hdr.add_child(time_lbl)

	# Subtle divider line inside card
	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color(1.0, 1.0, 1.0, 0.16)
	card_vbox.add_child(sep)

	# Message text
	var body_lbl := Label.new()
	body_lbl.text = body_text
	body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_lbl.add_theme_font_override("font", FONT_THAI_REG)
	body_lbl.add_theme_font_size_override("font_size", 12)
	body_lbl.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98, 1.0))
	card_vbox.add_child(body_lbl)

	# Mockup 1 layout:
	# - Other (March/Mesa): Card on left, Emotion Sprite on right
	# - May: Emotion Sprite on left, Card on right
	if is_may:
		row.add_child(avatar)
		row.add_child(card)
	else:
		row.add_child(card)
		row.add_child(avatar)

	return row

# ---------------------------------------------------------------------------
# Task Data & Card Rendering (Matches Mockup 2)
# ---------------------------------------------------------------------------
func set_tasks(tasks: Array) -> void:
	current_tasks = tasks.duplicate(true)
	refresh_task_view()

func add_task(task_id: String, text: String, play_chime: bool = true, clickable: bool = false) -> void:
	for t: Dictionary in current_tasks:
		if t.get("id", "") == task_id:
			t["text"] = text
			t["clickable"] = clickable
			refresh_task_view()
			if play_chime:
				play_task_chime()
			return
	current_tasks.append({
		"id": task_id,
		"text": text,
		"completed": false,
		"clickable": clickable
	})
	refresh_task_view()
	if not visible or current_view_mode != "task":
		mark_task_unread(true)
	if play_chime:
		play_task_chime()

func set_task_completed(task_id: String, completed: bool = true) -> void:
	for t: Dictionary in current_tasks:
		if t.get("id", "") == task_id:
			t["completed"] = completed
			break
	refresh_task_view()

func refresh_task_view() -> void:
	if not _task_list_vbox:
		return
	for child in _task_list_vbox.get_children():
		_task_list_vbox.remove_child(child)
		child.queue_free()

	if current_tasks.is_empty():
		var empty_card := _create_task_card(1, "ยังไม่มีภารกิจค้างอยู่", false)
		_task_list_vbox.add_child(empty_card)
		return

	var idx: int = 1
	for t: Dictionary in current_tasks:
		var is_comp: bool = bool(t.get("completed", false))
		var desc: String = str(t.get("text", ""))
		var tid: String = str(t.get("id", ""))
		var is_clickable: bool = bool(t.get("clickable", false))
		_task_list_vbox.add_child(_create_task_card(idx, desc, is_comp, tid, is_clickable))
		idx += 1

func _create_checkbox_badge(checked: bool) -> Control:
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(20, 20)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.18, 0.20, 0.24, 0.6) if not checked else Color(0.16, 0.26, 0.20, 0.85)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color(1.0, 1.0, 1.0, 0.92)
	sb.corner_radius_top_left = 3
	sb.corner_radius_top_right = 3
	sb.corner_radius_bottom_left = 3
	sb.corner_radius_bottom_right = 3
	box.add_theme_stylebox_override("panel", sb)

	var lbl := Label.new()
	lbl.text = "✓" if checked else ""
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", FONT_THAI)
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	box.add_child(lbl)
	return box

func _create_task_card(task_num: int, desc: String, is_completed: bool, task_id: String = "", clickable: bool = false) -> Control:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.14, 0.16, 0.90) if is_completed else (Color(0.14, 0.24, 0.38, 0.96) if clickable else Color(0.14, 0.15, 0.18, 0.94))
	if clickable and not is_completed:
		sb.border_width_left = 1
		sb.border_width_top = 1
		sb.border_width_right = 1
		sb.border_width_bottom = 1
		sb.border_color = Color(0.40, 0.78, 1.0, 0.9)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				task_card_clicked.emit(task_id)
		)
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	sb.content_margin_left = 12.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 7.0 if is_completed else 8.0
	sb.content_margin_bottom = 7.0 if is_completed else 10.0
	card.add_theme_stylebox_override("panel", sb)

	var title_code: String = "Task %02d" % task_num

	if is_completed:
		# Mockup 2 completed task: compact single row with strikethrough + [✓] on right
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var rtl := RichTextLabel.new()
		rtl.bbcode_enabled = true
		rtl.fit_content = true
		rtl.scroll_active = false
		rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rtl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rtl.add_theme_font_override("normal_font", FONT_THAI_REG)
		rtl.add_theme_font_size_override("normal_font_size", 11)
		rtl.add_theme_color_override("default_color", Color(0.78, 0.80, 0.84, 0.88))
		rtl.text = "[s]%s   %s[/s]" % [title_code, desc]
		row.add_child(rtl)

		row.add_child(_create_checkbox_badge(true))
	else:
		# Mockup 2 active task: expanded card with header + [ ] + divider + description
		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 5)
		card.add_child(vbox)

		var hdr := HBoxContainer.new()
		hdr.add_theme_constant_override("separation", 8)
		vbox.add_child(hdr)

		var title_lbl := Label.new()
		title_lbl.text = title_code
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_lbl.add_theme_font_override("font", FONT_THAI)
		title_lbl.add_theme_font_size_override("font_size", 12)
		title_lbl.add_theme_color_override("font_color", Color(0.96, 0.97, 0.99, 1.0))
		hdr.add_child(title_lbl)

		hdr.add_child(_create_checkbox_badge(false))

		var sep := ColorRect.new()
		sep.custom_minimum_size = Vector2(0, 1)
		sep.color = Color(1.0, 1.0, 1.0, 0.18)
		vbox.add_child(sep)

		var desc_lbl := Label.new()
		desc_lbl.text = desc
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_override("font", FONT_THAI_REG)
		desc_lbl.add_theme_font_size_override("font_size", 12)
		desc_lbl.add_theme_color_override("font_color", Color(0.94, 0.95, 0.98, 0.98))
		vbox.add_child(desc_lbl)

	return card

# ---------------------------------------------------------------------------
# Contact Switching & Messaging
# ---------------------------------------------------------------------------
func _refresh_contact_view(contact: String) -> void:
	current_contact = contact
	_update_contact_pill_styles()
	if contact == "mesa":
		if chat_name_btn:
			chat_name_btn.text = "Mesa"
	elif contact == "march":
		if chat_name_btn:
			chat_name_btn.text = "March (พี่มาร์ช)"
	_rebuild_chat_cards()

func switch_to_contact(contact: String) -> void:
	_refresh_contact_view(contact)
	if contact == "mesa":
		mesa_read = true
		messages_read.emit("mesa")
	_scroll_to_bottom()

func _on_mesa_btn_pressed() -> void:
	switch_view_mode("chat")
	switch_to_contact("mesa")

func _on_march_btn_pressed() -> void:
	switch_view_mode("chat")
	switch_to_contact("march")

func toggle_phone(target_mode: String = "") -> void:
	if not visible:
		open_phone(target_mode)
	else:
		if target_mode.is_empty():
			close_phone()
		elif current_view_mode == target_mode:
			close_phone()
		else:
			switch_view_mode(target_mode)

func open_phone(target_mode: String = "") -> void:
	show()
	_set_overlapping_hud_suppressed(true)
	if target_mode.is_empty():
		target_mode = saved_view_mode
	switch_view_mode(target_mode)
	opened.emit()

func close_phone() -> void:
	hide()
	_set_overlapping_hud_suppressed(false)
	closed.emit()

func _set_overlapping_hud_suppressed(suppressed: bool) -> void:
	var parent_node := get_parent()
	if not is_instance_valid(parent_node):
		return
	if suppressed:
		_suppressed_hud_nodes.clear()
		for hud_name: String in ["TaskObjective", "PhoneToggleButton"]:
			var node := parent_node.find_child(hud_name, true, false) as Control
			if node and node != self and node.visible:
				node.visible = false
				_suppressed_hud_nodes.append(node)
	else:
		for node in _suppressed_hud_nodes:
			if is_instance_valid(node):
				node.visible = true
		_suppressed_hud_nodes.clear()

func _on_send_pressed() -> void:
	if not line_edit:
		return
	var text: String = line_edit.text.strip_edges()
	if text.is_empty():
		return
	line_edit.clear()
	send_user_message(text)

func _on_text_submitted(text: String) -> void:
	var clean_text: String = text.strip_edges()
	if clean_text.is_empty():
		return
	if line_edit:
		line_edit.clear()
	send_user_message(clean_text)

func send_user_message(text: String) -> void:
	if current_contact == "mesa":
		append_chat_entry("mesa", "May", text, "18:49")
		message_sent.emit("mesa", text)
		_mesa_auto_reply()
	elif current_contact == "march":
		append_chat_entry("march", "May", text, _default_chat_time())
		message_sent.emit("march", text)
		_march_auto_reply()

func _mesa_auto_reply() -> void:
	await get_tree().create_timer(1.0).timeout
	if not is_instance_valid(self):
		return
	append_chat_entry("mesa", "Mesa", "สู้ๆ นะเมย์ รีบส่งนะ!", "18:50", "smile")

func _march_auto_reply() -> void:
	await get_tree().create_timer(1.0).timeout
	if not is_instance_valid(self):
		return
	append_chat_entry("march", "March", "รีบไปตรวจเครื่องเต่าดำเร็วเข้า อย่าเพิ่งต่อเน็ตนะ!", _default_chat_time(), "normal")

func _scroll_to_bottom() -> void:
	if scroll_container:
		await get_tree().process_frame
		if is_instance_valid(scroll_container):
			scroll_container.scroll_vertical = int(scroll_container.get_v_scroll_bar().max_value)

func _setup_scrollbar() -> void:
	_style_scroll_container(scroll_container)
	_style_scroll_container(task_scroll_container)
	_style_scroll_container(items_scroll_container)

func _style_scroll_container(sc: ScrollContainer) -> void:
	if not sc:
		return
	var vsb: VScrollBar = sc.get_v_scroll_bar()
	if not vsb:
		return
	vsb.custom_minimum_size = Vector2(4, 0)

	var track_box := StyleBoxFlat.new()
	track_box.bg_color = Color(1.0, 1.0, 1.0, 0.08)
	vsb.add_theme_stylebox_override("scroll", track_box)
	vsb.add_theme_stylebox_override("scroll_focus", track_box)

	var grabber_box := StyleBoxFlat.new()
	grabber_box.bg_color = Color(0.82, 0.86, 0.92, 0.45)
	grabber_box.corner_radius_top_left = 2
	grabber_box.corner_radius_top_right = 2
	grabber_box.corner_radius_bottom_left = 2
	grabber_box.corner_radius_bottom_right = 2
	vsb.add_theme_stylebox_override("grabber", grabber_box)

	var hl_box := grabber_box.duplicate() as StyleBoxFlat
	hl_box.bg_color = Color(0.95, 0.97, 1.0, 0.72)
	vsb.add_theme_stylebox_override("grabber_highlight", hl_box)
	vsb.add_theme_stylebox_override("grabber_pressed", hl_box)
