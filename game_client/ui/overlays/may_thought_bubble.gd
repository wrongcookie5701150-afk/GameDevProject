extends Control

## Reusable non-blocking thought bubble from May for gentle, time-based hints
## during quiet gameplay. Fades in/out smoothly and never blocks movement or clicks.

const EmotionAvatarClass = preload("res://ui/icon_emotion/character_emotion_avatar.gd")
const FALLBACK_AVATAR_PATH: String = "res://assets/Icon32x32/dialogue_page.png"
const BUBBLE_FONT: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-Regular.ttf")
const MAX_STACKED_BUBBLES: int = 3

@onready var bubble_anchor: Control = %BubbleAnchor
@onready var bubble_panel: PanelContainer = %BubblePanel
@onready var may_mini_avatar: TextureRect = %MayMiniAvatar
@onready var thought_label: Label = %ThoughtLabel
@onready var btn_dismiss: Button = %BtnDismiss

var _stack_box: VBoxContainer = null
var _is_showing: bool = false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if bubble_anchor:
		bubble_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bubble_anchor.offset_top = -240.0
	if bubble_panel:
		bubble_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bubble_panel.visible = false
	if btn_dismiss and not btn_dismiss.pressed.is_connected(hide_thought):
		btn_dismiss.pressed.connect(hide_thought)

	_ensure_stack_box()
	_apply_avatar("confuse")
	if not _is_showing:
		visible = false

func _ensure_stack_box() -> void:
	if _stack_box and is_instance_valid(_stack_box):
		return
	if not bubble_anchor:
		return
	_stack_box = bubble_anchor.get_node_or_null("BubbleStackBox") as VBoxContainer
	if not _stack_box:
		_stack_box = VBoxContainer.new()
		_stack_box.name = "BubbleStackBox"
		_stack_box.set_anchors_preset(Control.PRESET_FULL_RECT)
		_stack_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stack_box.alignment = BoxContainer.ALIGNMENT_END
		_stack_box.add_theme_constant_override("separation", 6)
		bubble_anchor.add_child(_stack_box)

func show_thought(text: String, duration_sec: float = 5.0, emotion: String = "confuse") -> void:
	var msg: String = text.strip_edges()
	if msg.is_empty():
		return
	_ensure_stack_box()
	_is_showing = true
	if thought_label:
		thought_label.text = msg
	_apply_avatar(emotion)

	visible = true
	if bubble_anchor:
		bubble_anchor.visible = true
		bubble_anchor.modulate.a = 1.0

	if not _stack_box:
		return

	while _stack_box.get_child_count() >= MAX_STACKED_BUBBLES:
		var oldest := _stack_box.get_child(0)
		_stack_box.remove_child(oldest)
		oldest.queue_free()

	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if bubble_panel:
		var base_style := bubble_panel.get_theme_stylebox("panel")
		if base_style:
			card.add_theme_stylebox_override("panel", base_style)

	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 8)
	card.add_child(hbox)

	var avatar := TextureRect.new()
	avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	avatar.custom_minimum_size = Vector2(32.0, 32.0)
	avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var tex: Texture2D = EmotionAvatarClass.get_emotion_texture("may", emotion)
	if tex == null and ResourceLoader.exists(FALLBACK_AVATAR_PATH):
		tex = load(FALLBACK_AVATAR_PATH) as Texture2D
	avatar.texture = tex
	hbox.add_child(avatar)

	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.text = msg
	lbl.add_theme_font_override("font", BUBBLE_FONT)
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color(0.94, 0.97, 1.0, 1.0))
	hbox.add_child(lbl)

	card.modulate.a = 0.0
	_stack_box.add_child(card)

	if is_inside_tree():
		var tw := create_tween()
		tw.tween_property(card, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		if duration_sec > 0.0:
			tw.tween_interval(duration_sec)
			tw.tween_property(card, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			tw.tween_callback(func() -> void:
				if is_instance_valid(card):
					card.queue_free()
				if is_instance_valid(_stack_box) and _stack_box.get_child_count() <= 1:
					_is_showing = false
					visible = false
			)
	else:
		card.modulate.a = 1.0

func hide_thought(_instant: bool = false) -> void:
	_is_showing = false
	if _stack_box and is_instance_valid(_stack_box):
		for child in _stack_box.get_children():
			child.queue_free()
	visible = false
	if bubble_anchor:
		bubble_anchor.visible = false

func _apply_avatar(emotion: String) -> void:
	if not may_mini_avatar:
		return
	var tex: Texture2D = EmotionAvatarClass.get_emotion_texture("may", emotion)
	if tex == null and ResourceLoader.exists(FALLBACK_AVATAR_PATH):
		tex = load(FALLBACK_AVATAR_PATH) as Texture2D
	may_mini_avatar.texture = tex
