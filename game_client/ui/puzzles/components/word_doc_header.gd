extends VBoxContainer

@onready var run_left_label: Label = %RunLeftLabel
@onready var run_right_label: Label = %RunRightLabel
@onready var type_label: Label = %TypeLabel
@onready var title_label: Label = %TitleLabel
@onready var sub_label: Label = %SubLabel


func configure(run_left: String, run_right: String, type_txt: String, title_txt: String, sub_txt: String) -> void:
	var rl: Label = run_left_label if run_left_label else get_node_or_null("%RunLeftLabel") as Label
	if rl:
		rl.text = run_left
	var rr: Label = run_right_label if run_right_label else get_node_or_null("%RunRightLabel") as Label
	if rr:
		rr.text = run_right
	var tl: Label = type_label if type_label else get_node_or_null("%TypeLabel") as Label
	if tl:
		tl.text = type_txt
	var ttl: Label = title_label if title_label else get_node_or_null("%TitleLabel") as Label
	if ttl:
		ttl.text = title_txt
	var sl: Label = sub_label if sub_label else get_node_or_null("%SubLabel") as Label
	if sl:
		sl.text = sub_txt
