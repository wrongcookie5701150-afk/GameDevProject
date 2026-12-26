extends Control

## Tutorial prompt overlay for Scene 2 controls (W A S D, Spacebar, Tab).
## Highlights the active uncompleted control card, dims/checkmarks completed steps,
## and smoothly hides %PromptAnchor once all 3 steps are done.

const WALK_BASE_TEXT: String = "เดินสำรวจห้อง"
const INTERACT_BASE_TEXT: String = "สำรวจสิ่งของ / ใช้คอมพิวเตอร์"
const TAB_BASE_TEXT: String = "เปิดกระเป๋าไอเทม & เอกสาร"

@onready var prompt_anchor: Control = %PromptAnchor

@onready var step_walk_node: PanelContainer = %StepWalkNode
@onready var walk_key_badge: Label = %WalkKeyBadge
@onready var walk_label: Label = %WalkLabel

@onready var step_interact_node: PanelContainer = %StepInteractNode
@onready var interact_key_badge: Label = %InteractKeyBadge
@onready var interact_label: Label = %InteractLabel

@onready var step_tab_item_node: PanelContainer = %StepTabItemNode
@onready var tab_key_badge: Label = %TabKeyBadge
@onready var tab_label: Label = %TabLabel

var _hide_tween: Tween = null
var _all_done: bool = false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_tutorial_state(false, false, false, false, false)

func set_tutorial_state(
	walk_done: bool,
	interact_done: bool,
	tab_done: bool,
	near_interactable: bool,
	has_unread_item: bool
) -> void:
	var walk_active: bool = not walk_done
	var interact_active: bool = (not interact_done) and (near_interactable or walk_done)
	var tab_active: bool = (not tab_done) and (has_unread_item or (walk_done and interact_done))

	_apply_card_state(
		step_walk_node,
		walk_key_badge,
		walk_label,
		WALK_BASE_TEXT,
		walk_done,
		walk_active,
		false
	)
	_apply_card_state(
		step_interact_node,
		interact_key_badge,
		interact_label,
		INTERACT_BASE_TEXT,
		interact_done,
		interact_active,
		near_interactable and not interact_done
	)
	_apply_card_state(
		step_tab_item_node,
		tab_key_badge,
		tab_label,
		TAB_BASE_TEXT,
		tab_done,
		tab_active,
		has_unread_item and not tab_done
	)

	var done_all: bool = walk_done and interact_done and tab_done
	_update_anchor_visibility(done_all)

func _apply_card_state(
	card: PanelContainer,
	badge: Label,
	text_lbl: Label,
	base_text: String,
	is_done: bool,
	is_active: bool,
	is_urgent: bool
) -> void:
	if text_lbl:
		text_lbl.text = ("✓ " + base_text) if is_done else base_text

	if not card:
		return

	var sb := StyleBoxFlat.new()
	sb.content_margin_left = 8.0
	sb.content_margin_top = 5.0
	sb.content_margin_right = 8.0
	sb.content_margin_bottom = 5.0
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6

	if is_done:
		sb.bg_color = Color(0.06, 0.14, 0.11, 0.72)
		sb.border_color = Color(0.28, 0.65, 0.45, 0.55)
		card.modulate = Color(0.72, 0.78, 0.76, 0.62)
		if text_lbl:
			text_lbl.add_theme_color_override("font_color", Color(0.62, 0.90, 0.72, 1.0))
		if badge:
			badge.add_theme_color_override("font_color", Color(0.62, 0.90, 0.72, 1.0))
	elif is_urgent:
		sb.bg_color = Color(0.11, 0.18, 0.28, 0.96)
		sb.border_color = Color(0.98, 0.80, 0.30, 0.98)
		sb.shadow_color = Color(0.98, 0.80, 0.30, 0.22)
		sb.shadow_size = 5
		card.modulate = Color(1.0, 1.0, 1.0, 1.0)
		if text_lbl:
			text_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.82, 1.0))
		if badge:
			badge.add_theme_color_override("font_color", Color(1.0, 0.86, 0.38, 1.0))
	elif is_active:
		sb.bg_color = Color(0.09, 0.14, 0.23, 0.95)
		sb.border_color = Color(0.38, 0.76, 0.98, 0.95)
		sb.shadow_color = Color(0.28, 0.68, 0.96, 0.20)
		sb.shadow_size = 4
		card.modulate = Color(1.0, 1.0, 1.0, 1.0)
		if text_lbl:
			text_lbl.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0, 1.0))
		if badge:
			badge.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0, 1.0))
	else:
		sb.bg_color = Color(0.07, 0.10, 0.16, 0.84)
		sb.border_color = Color(0.30, 0.38, 0.52, 0.65)
		card.modulate = Color(0.86, 0.90, 0.96, 0.85)
		if text_lbl:
			text_lbl.add_theme_color_override("font_color", Color(0.82, 0.87, 0.94, 1.0))
		if badge:
			badge.add_theme_color_override("font_color", Color(0.75, 0.85, 0.96, 1.0))

	card.add_theme_stylebox_override("panel", sb)

func _update_anchor_visibility(done_all: bool) -> void:
	if not prompt_anchor:
		return
	if done_all == _all_done and (not done_all or not prompt_anchor.visible):
		return
	_all_done = done_all

	if _hide_tween and _hide_tween.is_valid():
		_hide_tween.kill()
		_hide_tween = null

	if done_all:
		if is_inside_tree():
			_hide_tween = create_tween()
			_hide_tween.tween_property(prompt_anchor, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			_hide_tween.tween_callback(func() -> void:
				if is_instance_valid(prompt_anchor) and _all_done:
					prompt_anchor.visible = false
			)
		else:
			prompt_anchor.modulate.a = 0.0
			prompt_anchor.visible = false
	else:
		prompt_anchor.visible = true
		if is_inside_tree():
			_hide_tween = create_tween()
			_hide_tween.tween_property(prompt_anchor, "modulate:a", 1.0, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		else:
			prompt_anchor.modulate.a = 1.0
