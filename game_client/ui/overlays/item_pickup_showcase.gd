extends Control

## Big centered item showcase popup (620x340 inside 960x540) shown when the player
## picks up an important item or clue so they see it large and understand its capability.

signal showcase_closed(item_id: String)

@onready var backdrop_dim: ColorRect = %BackdropDim
@onready var showcase_card: PanelContainer = %ShowcaseCard
@onready var header_badge_label: Label = %HeaderBadgeLabel
@onready var item_icon_frame: PanelContainer = %ItemIconFrame
@onready var item_icon_rect: TextureRect = %ItemIconRect
@onready var item_category_badge: Label = %ItemCategoryBadge
@onready var item_title_label: Label = %ItemTitleLabel
@onready var item_desc_label: Label = %ItemDescLabel
@onready var item_ability_box: PanelContainer = %ItemAbilityBox
@onready var item_ability_label: Label = %ItemAbilityLabel
@onready var btn_confirm_keep: Button = get_node_or_null("%BtnConfirmKeep") as Button

var _current_item_id: String = ""
var _is_open: bool = false
var _continue_sprite: Sprite2D = null

func _ready() -> void:
	if btn_confirm_keep and not btn_confirm_keep.pressed.is_connected(_on_confirm_pressed):
		btn_confirm_keep.pressed.connect(_on_confirm_pressed)
	var cont_node := find_child("ContinueText", true, false)
	if cont_node:
		for child in cont_node.get_children():
			if child is Sprite2D:
				_continue_sprite = child as Sprite2D
				break
	visible = _is_open

func _process(_delta: float) -> void:
	if visible and is_instance_valid(_continue_sprite) and _continue_sprite.hframes >= 2:
		var t: float = fmod(float(Time.get_ticks_msec()) * 0.001, 1.15)
		_continue_sprite.frame = 1 if ((t < 0.14) or (t >= 0.28 and t < 0.42)) else 0

func show_item(
	item_id: String,
	title: String,
	category: String,
	description: String,
	ability_text: String,
	icon_path: String = ""
) -> void:
	_current_item_id = item_id
	_is_open = true

	if header_badge_label:
		header_badge_label.text = "พบไอเทม / เบาะแสใหม่!"
	if item_category_badge:
		item_category_badge.text = category if not category.strip_edges().is_empty() else "ไอเทมหลักฐาน"
	if item_title_label:
		item_title_label.text = title if not title.strip_edges().is_empty() else item_id.capitalize()
	if item_desc_label:
		item_desc_label.text = description
	if item_ability_label:
		var clean_ability: String = ability_text.strip_edges()
		if clean_ability.is_empty():
			item_ability_label.text = "ความสามารถ / การใช้งาน: เก็บไว้อ้างอิงและตรวจสอบได้ตลอดเวลาผ่านกระเป๋า [Tab]"
		elif clean_ability.begins_with("ความสามารถ"):
			item_ability_label.text = clean_ability
		else:
			item_ability_label.text = "ความสามารถ / การใช้งาน: " + clean_ability

	if item_icon_rect:
		item_icon_rect.texture = _resolve_icon_texture(item_id, icon_path)

	var gs = get_node_or_null("/root/GlobalSettings")
	if gs and gs.has_method("play_sfx"):
		var id_low: String = item_id.to_lower()
		if id_low.begins_with("note_") or id_low in ["march_card", "field_manual", "board_checklist", "room_note"]:
			gs.call("play_sfx", "paper_rustle", 0.05, 4.5)
		else:
			gs.call("play_sfx", "notify_info", 0.04, 1.0)

	visible = true

func close_showcase() -> void:
	if not _is_open:
		return
	var closed_id: String = _current_item_id
	_is_open = false
	visible = false
	showcase_closed.emit(closed_id)

func _on_confirm_pressed() -> void:
	var gs = get_node_or_null("/root/GlobalSettings")
	if gs and gs.has_method("play_ui_click"):
		gs.call("play_ui_click")
	close_showcase()

func _input(event: InputEvent) -> void:
	if not _is_open or not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if (
			kev.keycode == KEY_SPACE
			or kev.keycode == KEY_ENTER
			or kev.keycode == KEY_KP_ENTER
			or event.is_action_pressed("interact")
			or event.is_action_pressed("ui_accept")
		):
			if get_viewport():
				get_viewport().set_input_as_handled()
			close_showcase()

func _resolve_icon_texture(item_id: String, icon_path: String) -> Texture2D:
	var clean_path: String = icon_path.strip_edges()
	if not clean_path.is_empty() and ResourceLoader.exists(clean_path):
		var loaded := load(clean_path) as Texture2D
		if loaded:
			return loaded

	var lower_id: String = item_id.to_lower()
	var fallback_path: String = "res://assets/Icon32x32/item.png"
	if "disk" in lower_id or "drive" in lower_id or "usb" in lower_id:
		fallback_path = "res://assets/Icon32x32/disk.png"
	elif "note" in lower_id or "manual" in lower_id or "book" in lower_id:
		fallback_path = "res://assets/Icon32x32/book.png"
	elif "card" in lower_id or "march" in lower_id:
		fallback_path = "res://assets/Icon32x32/dialogue_page.png"

	if ResourceLoader.exists(fallback_path):
		return load(fallback_path) as Texture2D
	return null
