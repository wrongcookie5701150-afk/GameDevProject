extends PanelContainer

@onready var icon_rect: TextureRect = %IconRect
@onready var title_label: Label = %TitleLabel
@onready var body_label: Label = %BodyLabel


func setup(
	title_txt: String,
	body_txt: String,
	bg_col: Color,
	border_col: Color,
	title_col: Color,
	icon_tex: Texture2D = null
) -> void:
	var base_sb: StyleBox = get_theme_stylebox("panel")
	var sb: StyleBoxFlat = base_sb.duplicate() as StyleBoxFlat if base_sb is StyleBoxFlat else StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	add_theme_stylebox_override("panel", sb)

	var ico: TextureRect = icon_rect if icon_rect else get_node_or_null("%IconRect") as TextureRect
	if ico:
		if icon_tex:
			ico.texture = icon_tex
			ico.visible = true
		else:
			ico.visible = false

	var t_lbl: Label = title_label if title_label else get_node_or_null("%TitleLabel") as Label
	if t_lbl:
		t_lbl.text = title_txt
		t_lbl.add_theme_color_override("font_color", title_col)

	var b_lbl: Label = body_label if body_label else get_node_or_null("%BodyLabel") as Label
	if b_lbl:
		b_lbl.text = body_txt
