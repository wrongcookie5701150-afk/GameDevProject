extends Control

## Universal [Tab] Item Panel (760x430 centered inside 960x540).
## Opens/closes with [Tab] in any scene without chat clutter.
## Populates dynamically from InventoryManager.get_panel_items() or a passed array,
## tracks viewed item IDs, marks items read, and optionally exposes a Call March action.

signal panel_closed
signal item_inspected(item_id: String)
signal call_march_requested

const FONT_REGULAR: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Regular.ttf")
const FONT_SEMIBOLD: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")

const DEFAULT_ABILITY_BY_ID: Dictionary = {
	"field_manual": "เปิดอ่านอ้างอิงหลักการ Hash, Event Log, Typosquatting, โครงสร้าง .docx และ 3-2-1 ได้ทุกฉาก",
	"board_checklist": "เตือนลำดับงานกลุ่มและขั้นตอนรับมือเบื้องต้นเมื่อคอมรวน (ตัด Wi-Fi, หยุด Cloud Auto-Sync, เช็ก Event Viewer)",
	"march_card": "ใช้ปลดล็อกปุ่มโทรปรึกษาพี่มาร์ช (รุ่นพี่ชมรม Cybersecurity) หลังจากสำรวจเบาะแสในห้องครบแล้ว",
	"room_note": "เตือนลำดับงานกลุ่มและขั้นตอนรับมือเบื้องต้นเมื่อคอมรวน",
	"taodam_notebook": "โน้ตบุ๊กสืบสวนของชมรมในสภาพแวดล้อม Isolated (ตัดขาดอินเทอร์เน็ต) ป้องกันมัลแวร์แพร่กระจาย",
	"ev_drive": "เก็บ Forensic Image แบบ Read-Only เพื่อนำไปตรวจสอบในเครื่องแยกส่วนเต่าดำ"
}

@export var handle_tab_shortcut: bool = true

@onready var backdrop_dim: ColorRect = %BackdropDim
@onready var panel_window: PanelContainer = %PanelWindow
@onready var panel_title_label: Label = %PanelTitleLabel
@onready var inspected_progress_label: Label = get_node_or_null("%InspectedProgressLabel") as Label
@onready var btn_call_march: Button = %BtnCallMarch
@onready var btn_close_panel: Button = %BtnClosePanel
@onready var item_list_vbox: VBoxContainer = %ItemListVBox
@onready var selected_icon_rect: TextureRect = %SelectedIconRect
@onready var selected_category_label: Label = %SelectedCategoryLabel
@onready var selected_title_label: Label = %SelectedTitleLabel
@onready var selected_ability_panel: PanelContainer = %SelectedAbilityPanel
@onready var selected_ability_label: Label = %SelectedAbilityLabel
@onready var selected_body_label: Label = %SelectedBodyLabel

var _is_open: bool = false
var _items: Array[Dictionary] = []
var _selected_item_id: String = ""
var _viewed_item_ids: Array[String] = []
var _item_buttons: Dictionary = {} # item_id -> Button

func _ready() -> void:
	if btn_close_panel and not btn_close_panel.pressed.is_connected(close_panel):
		btn_close_panel.pressed.connect(close_panel)
	if btn_call_march and not btn_call_march.pressed.is_connected(_on_call_march_pressed):
		btn_call_march.pressed.connect(_on_call_march_pressed)

	var inv_mgr: Node = _get_inventory_manager()
	if inv_mgr and inv_mgr.has_signal("panel_items_updated"):
		if not inv_mgr.panel_items_updated.is_connected(_on_inventory_panel_items_updated):
			inv_mgr.panel_items_updated.connect(_on_inventory_panel_items_updated)

	visible = _is_open
	refresh_items()

func open_panel(focus_item_id: String = "") -> void:
	_is_open = true
	visible = true
	var gs = get_node_or_null("/root/GlobalSettings")
	if gs and gs.has_method("play_sfx"):
		gs.call("play_sfx", "paper_rustle", 0.05, 4.0)
	refresh_items()

	var target_id: String = focus_item_id
	if target_id.is_empty() and not _selected_item_id.is_empty() and _find_item(_selected_item_id).size() > 0:
		target_id = _selected_item_id
	elif target_id.is_empty() and not _items.is_empty():
		target_id = str(_items[0].get("id", ""))

	if not target_id.is_empty():
		_select_item(target_id)

func close_panel() -> void:
	if not _is_open:
		return
	var gs = get_node_or_null("/root/GlobalSettings")
	if gs and gs.has_method("play_sfx"):
		gs.call("play_sfx", "page_turn", 0.05, 3.0)
	_is_open = false
	visible = false
	panel_closed.emit()

func toggle_panel() -> void:
	if _is_open:
		close_panel()
	else:
		open_panel()

func refresh_items(override_items: Variant = null) -> void:
	if override_items is Array:
		_items.clear()
		for raw in (override_items as Array):
			if raw is Dictionary:
				_items.append((raw as Dictionary).duplicate(true))
	else:
		var inv_mgr: Node = _get_inventory_manager()
		if inv_mgr and inv_mgr.has_method("get_panel_items"):
			var fetched: Variant = inv_mgr.call("get_panel_items")
			_items.clear()
			if fetched is Array:
				for raw in (fetched as Array):
					if raw is Dictionary:
						_items.append((raw as Dictionary).duplicate(true))

	_rebuild_item_list()

	if _items.is_empty():
		_show_empty_detail()
	else:
		var current_entry: Dictionary = _find_item(_selected_item_id)
		if current_entry.is_empty():
			_display_item_detail(_items[0])
		else:
			_display_item_detail(current_entry)

	_update_progress_label()

func set_call_march_visible(can_call: bool, label_text: String = "โทรปรึกษาพี่มาร์ช") -> void:
	if not btn_call_march:
		return
	btn_call_march.visible = can_call
	if can_call and not label_text.strip_edges().is_empty():
		btn_call_march.text = label_text

func get_viewed_item_ids() -> Array[String]:
	return _viewed_item_ids.duplicate()

func _input(event: InputEvent) -> void:
	if not handle_tab_shortcut:
		return
	var vp := get_viewport()
	if vp:
		var focused: Control = vp.gui_get_focus_owner()
		if focused is LineEdit or focused is TextEdit:
			return

	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if not kev.alt_pressed and not kev.ctrl_pressed and (event.is_action_pressed("toggle_panel") or kev.keycode == KEY_TAB):
			toggle_panel()
			if vp:
				vp.set_input_as_handled()
			return
		if _is_open and kev.keycode == KEY_ESCAPE:
			close_panel()
			if vp:
				vp.set_input_as_handled()

func _on_inventory_panel_items_updated() -> void:
	if _is_open:
		refresh_items()

func _on_call_march_pressed() -> void:
	call_march_requested.emit()

func _rebuild_item_list() -> void:
	_item_buttons.clear()
	if not item_list_vbox:
		return

	for child in item_list_vbox.get_children():
		item_list_vbox.remove_child(child)
		child.queue_free()

	for entry: Dictionary in _items:
		var item_id: String = str(entry.get("id", ""))
		if item_id.is_empty():
			continue
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 40)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.clip_text = true
		btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		btn.add_theme_font_override("font", FONT_SEMIBOLD)
		btn.add_theme_font_size_override("font_size", 11)

		var icon_tex: Texture2D = _resolve_item_icon(entry)
		if icon_tex:
			btn.icon = icon_tex
			btn.add_theme_constant_override("icon_max_width", 20)
			btn.add_theme_constant_override("h_separation", 8)

		btn.pressed.connect(_select_item.bind(item_id))
		item_list_vbox.add_child(btn)
		_item_buttons[item_id] = btn
		_style_list_button(btn, entry, item_id == _selected_item_id)

func _select_item(item_id: String) -> void:
	var entry: Dictionary = _find_item(item_id)
	if entry.is_empty():
		return

	if _selected_item_id != item_id:
		var gs = get_node_or_null("/root/GlobalSettings")
		if gs and gs.has_method("play_sfx"):
			gs.call("play_sfx", "page_turn", 0.06, 4.0)

	_selected_item_id = item_id
	if not _viewed_item_ids.has(item_id):
		_viewed_item_ids.append(item_id)

	var inv_mgr: Node = _get_inventory_manager()
	if inv_mgr and inv_mgr.has_method("mark_panel_item_read"):
		inv_mgr.call("mark_panel_item_read", item_id)
	entry["unread"] = false

	_display_item_detail(entry)
	for id_key: String in _item_buttons.keys():
		var btn := _item_buttons[id_key] as Button
		var item_data: Dictionary = _find_item(id_key)
		if btn and not item_data.is_empty():
			_style_list_button(btn, item_data, id_key == _selected_item_id)

	_update_progress_label()
	item_inspected.emit(item_id)

func _display_item_detail(entry: Dictionary) -> void:
	var item_id: String = str(entry.get("id", ""))
	if selected_icon_rect:
		selected_icon_rect.texture = _resolve_item_icon(entry)
	if selected_category_label:
		selected_category_label.text = str(entry.get("category", "หลักฐาน"))
	if selected_title_label:
		selected_title_label.text = str(entry.get("title", item_id.capitalize()))
	if selected_ability_label:
		var ability_txt: String = str(entry.get("ability", entry.get("ability_text", ""))).strip_edges()
		if ability_txt.is_empty():
			ability_txt = str(DEFAULT_ABILITY_BY_ID.get(item_id, "ข้อมูล / อุปกรณ์สำหรับตรวจสอบและอ้างอิงระหว่างสืบสวน"))
		selected_ability_label.text = "การใช้งาน: " + ability_txt
	if selected_body_label:
		selected_body_label.text = str(entry.get("body", entry.get("description", "")))

func _show_empty_detail() -> void:
	if selected_icon_rect:
		selected_icon_rect.texture = null
	if selected_category_label:
		selected_category_label.text = "กระเป๋าว่าง"
	if selected_title_label:
		selected_title_label.text = "ยังไม่มีเอกสารหรือไอเทม"
	if selected_ability_label:
		selected_ability_label.text = "การใช้งาน: สำรวจสิ่งของในห้องหรือเก็บหลักฐานเพื่อนำมาอ่านที่นี่"
	if selected_body_label:
		selected_body_label.text = ""

func _style_list_button(btn: Button, entry: Dictionary, is_selected: bool) -> void:
	var item_id: String = str(entry.get("id", ""))
	var is_unread: bool = bool(entry.get("unread", false))
	var is_viewed: bool = _viewed_item_ids.has(item_id) or not is_unread
	var title_txt: String = str(entry.get("title", item_id))

	if is_unread:
		btn.text = "* [ใหม่] " + title_txt
	elif is_viewed:
		btn.text = "[OK] " + title_txt
	else:
		btn.text = title_txt

	var sb := StyleBoxFlat.new()
	sb.content_margin_left = 8.0
	sb.content_margin_top = 6.0
	sb.content_margin_right = 8.0
	sb.content_margin_bottom = 6.0
	sb.border_width_left = 2 if is_selected else 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.corner_radius_top_left = 5
	sb.corner_radius_top_right = 5
	sb.corner_radius_bottom_left = 5
	sb.corner_radius_bottom_right = 5

	if is_selected:
		sb.bg_color = Color(0.14, 0.25, 0.40, 0.98)
		sb.border_color = Color(0.42, 0.80, 1.0, 0.98)
		btn.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	elif is_unread:
		sb.bg_color = Color(0.17, 0.16, 0.10, 0.94)
		sb.border_color = Color(0.96, 0.78, 0.28, 0.88)
		btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72, 1.0))
	else:
		sb.bg_color = Color(0.10, 0.13, 0.19, 0.90)
		sb.border_color = Color(0.28, 0.36, 0.48, 0.72)
		btn.add_theme_color_override("font_color", Color(0.84, 0.90, 0.96, 1.0))

	btn.add_theme_stylebox_override("normal", sb)
	var hover_sb := sb.duplicate() as StyleBoxFlat
	hover_sb.bg_color = sb.bg_color.lightened(0.08)
	hover_sb.border_color = Color(0.55, 0.85, 1.0, 1.0)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", hover_sb)

func _update_progress_label() -> void:
	if not inspected_progress_label:
		return
	var total: int = _items.size()
	var read_count: int = 0
	for entry: Dictionary in _items:
		var item_id: String = str(entry.get("id", ""))
		if _viewed_item_ids.has(item_id) or not bool(entry.get("unread", false)):
			read_count += 1
	inspected_progress_label.text = "ตรวจอ่านแล้ว %d / %d" % [read_count, total]

func _find_item(item_id: String) -> Dictionary:
	if item_id.is_empty():
		return {}
	for entry: Dictionary in _items:
		if str(entry.get("id", "")) == item_id:
			return entry
	return {}

func _resolve_item_icon(entry: Dictionary) -> Texture2D:
	var icon_path: String = str(entry.get("icon_path", "")).strip_edges()
	if not icon_path.is_empty() and ResourceLoader.exists(icon_path):
		var tex := load(icon_path) as Texture2D
		if tex:
			return tex
	var item_id: String = str(entry.get("id", "")).to_lower()
	var fallback: String = "res://assets/Icon32x32/doc.png"
	if "disk" in item_id or "drive" in item_id or "usb" in item_id:
		fallback = "res://assets/Icon32x32/disk.png"
	elif "note" in item_id or "manual" in item_id or "book" in item_id:
		fallback = "res://assets/Icon32x32/book.png"
	elif "card" in item_id or "march" in item_id:
		fallback = "res://assets/Icon32x32/dialogue_page.png"
	if ResourceLoader.exists(fallback):
		return load(fallback) as Texture2D
	return null

func _get_inventory_manager() -> Node:
	var tree := get_tree()
	if tree and tree.root:
		return tree.root.get_node_or_null("InventoryManager")
	return null
