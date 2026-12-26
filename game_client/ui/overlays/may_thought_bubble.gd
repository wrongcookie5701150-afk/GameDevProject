extends Control

## Reusable non-blocking thought bubble from May for gentle, time-based hints
## during quiet gameplay. Fades in/out smoothly and never blocks movement or clicks.

const EmotionAvatarClass = preload("res://ui/icon_emotion/character_emotion_avatar.gd")
const FALLBACK_AVATAR_PATH: String = "res://assets/Icon32x32/dialogue_page.png"

@onready var bubble_anchor: Control = %BubbleAnchor
@onready var bubble_panel: PanelContainer = %BubblePanel
@onready var may_mini_avatar: TextureRect = %MayMiniAvatar
@onready var thought_label: Label = %ThoughtLabel
@onready var btn_dismiss: Button = %BtnDismiss

var _active_tween: Tween = null
var _display_serial: int = 0
var _is_showing: bool = false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if bubble_anchor:
		bubble_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if bubble_panel:
		bubble_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if btn_dismiss and not btn_dismiss.pressed.is_connected(hide_thought):
		btn_dismiss.pressed.connect(hide_thought)

	_apply_avatar("confuse")
	if not _is_showing:
		visible = false
		if bubble_anchor:
			bubble_anchor.modulate.a = 0.0

func set_top_left_mode(enabled: bool) -> void:
	if not bubble_anchor:
		return
	if enabled:
		bubble_anchor.anchor_top = 0.0
		bubble_anchor.anchor_bottom = 0.0
		bubble_anchor.offset_left = 14.0
		bubble_anchor.offset_top = 12.0
		bubble_anchor.offset_right = 454.0
		bubble_anchor.offset_bottom = 96.0
		bubble_anchor.grow_vertical = Control.GROW_DIRECTION_END
		if bubble_panel:
			bubble_panel.anchor_top = 0.0
			bubble_panel.anchor_bottom = 0.0
			bubble_panel.offset_top = 0.0
			bubble_panel.offset_bottom = 58.0
			bubble_panel.grow_vertical = Control.GROW_DIRECTION_END
	else:
		bubble_anchor.anchor_top = 1.0
		bubble_anchor.anchor_bottom = 1.0
		bubble_anchor.offset_left = 14.0
		bubble_anchor.offset_top = -126.0
		bubble_anchor.offset_right = 454.0
		bubble_anchor.offset_bottom = -44.0
		bubble_anchor.grow_vertical = Control.GROW_DIRECTION_BEGIN
		if bubble_panel:
			bubble_panel.anchor_top = 1.0
			bubble_panel.anchor_bottom = 1.0
			bubble_panel.offset_top = -58.0
			bubble_panel.offset_bottom = 0.0
			bubble_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN

func show_thought(text: String, duration_sec: float = 6.5, emotion: String = "confuse") -> void:
	_display_serial += 1
	var my_serial: int = _display_serial
	_is_showing = true

	if _active_tween and _active_tween.is_valid():
		_active_tween.kill()
		_active_tween = null

	if thought_label:
		thought_label.text = text
	_apply_avatar(emotion)

	visible = true
	if bubble_anchor:
		bubble_anchor.visible = true

	if is_inside_tree() and bubble_anchor:
		if bubble_anchor.modulate.a <= 0.01:
			bubble_anchor.modulate.a = 0.0
		_active_tween = create_tween()
		_active_tween.tween_property(bubble_anchor, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		if duration_sec > 0.0:
			_active_tween.tween_interval(duration_sec)
			_active_tween.tween_property(bubble_anchor, "modulate:a", 0.0, 0.30).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			_active_tween.tween_callback(func() -> void:
				if my_serial == _display_serial:
					_is_showing = false
					visible = false
					if is_instance_valid(bubble_anchor):
						bubble_anchor.visible = false
			)
	elif bubble_anchor:
		bubble_anchor.modulate.a = 1.0

func hide_thought(instant: bool = false) -> void:
	_display_serial += 1
	var my_serial: int = _display_serial
	_is_showing = false

	if _active_tween and _active_tween.is_valid():
		_active_tween.kill()
		_active_tween = null

	if not instant and is_inside_tree() and visible and bubble_anchor:
		_active_tween = create_tween()
		_active_tween.tween_property(bubble_anchor, "modulate:a", 0.0, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_active_tween.tween_callback(func() -> void:
			if my_serial == _display_serial:
				visible = false
				if is_instance_valid(bubble_anchor):
					bubble_anchor.visible = false
		)
	else:
		visible = false
		if bubble_anchor:
			bubble_anchor.modulate.a = 0.0
			bubble_anchor.visible = false

func _apply_avatar(emotion: String) -> void:
	if not may_mini_avatar:
		return
	var tex: Texture2D = EmotionAvatarClass.get_emotion_texture("may", emotion)
	if tex == null and ResourceLoader.exists(FALLBACK_AVATAR_PATH):
		tex = load(FALLBACK_AVATAR_PATH) as Texture2D
	may_mini_avatar.texture = tex
