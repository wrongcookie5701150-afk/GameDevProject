extends PanelContainer

signal answered

const EmotionAvatarClass = preload("res://ui/icon_emotion/character_emotion_avatar.gd")

func _ready() -> void:
	gui_input.connect(_on_gui_input)
	_attach_mesa_caller_avatar()

func _attach_mesa_caller_avatar() -> void:
	var vbox := get_node_or_null("VBox") as VBoxContainer
	if not vbox or has_node("CallHBox"):
		return
	var header_lbl := vbox.get_node_or_null("HeaderLabel") as Label
	if header_lbl:
		header_lbl.text = "สายเรียกเข้า (Incoming Call)..."

	var hbox := HBoxContainer.new()
	hbox.name = "CallHBox"
	hbox.add_theme_constant_override("separation", 10)
	add_child(hbox)

	var avatar_box := PanelContainer.new()
	avatar_box.custom_minimum_size = Vector2(60, 60)
	avatar_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var asb := StyleBoxFlat.new()
	asb.bg_color = Color(0.12, 0.17, 0.28, 0.96)
	asb.border_width_left = 1
	asb.border_width_top = 1
	asb.border_width_right = 1
	asb.border_width_bottom = 1
	asb.border_color = Color(0.35, 0.85, 0.50, 0.9)
	asb.corner_radius_top_left = 6
	asb.corner_radius_top_right = 6
	asb.corner_radius_bottom_left = 6
	asb.corner_radius_bottom_right = 6
	asb.content_margin_left = 3.0
	asb.content_margin_right = 3.0
	asb.content_margin_top = 3.0
	asb.content_margin_bottom = 3.0
	avatar_box.add_theme_stylebox_override("panel", asb)
	hbox.add_child(avatar_box)

	var avatar := EmotionAvatarClass.new("mesa", "normal", Vector2(54, 54))
	avatar_box.add_child(avatar)

	vbox.reparent(hbox)
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		answered.emit()
