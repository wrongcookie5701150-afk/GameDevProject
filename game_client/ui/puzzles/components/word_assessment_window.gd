extends PanelContainer

@onready var title_label: Label = %TitleBarLabel
@onready var word_scroll: ScrollContainer = %WordScroll
@onready var doc_vbox: VBoxContainer = %DocVBox
@onready var status_label: Label = %StatusBarLabel


func configure(window_title: String, status_text: String) -> void:
	var t_lbl: Label = title_label if title_label else get_node_or_null("%TitleBarLabel") as Label
	if t_lbl:
		t_lbl.text = window_title
	var s_lbl: Label = status_label if status_label else get_node_or_null("%StatusBarLabel") as Label
	if s_lbl:
		s_lbl.text = status_text
