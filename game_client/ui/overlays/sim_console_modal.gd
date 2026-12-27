extends PanelContainer

signal retry_pressed
signal continue_pressed

@onready var title_label: Label = %TitleLabel
@onready var output_log: RichTextLabel = %OutputLog
@onready var retry_button: Button = %RetryButton
@onready var continue_button: Button = %ContinueButton


func _ready() -> void:
	if retry_button:
		retry_button.pressed.connect(_on_retry_button_pressed)
	if continue_button:
		continue_button.pressed.connect(_on_continue_button_pressed)


func configure(title_text: String, retry_text: String, continue_text: String = "[OK] ดำเนินการต่อ (Complete)") -> void:
	var lbl: Label = title_label if title_label else get_node_or_null("%TitleLabel") as Label
	if lbl:
		lbl.text = title_text
	var retry_btn: Button = retry_button if retry_button else get_node_or_null("%RetryButton") as Button
	if retry_btn:
		retry_btn.text = retry_text
	var cont_btn: Button = continue_button if continue_button else get_node_or_null("%ContinueButton") as Button
	if cont_btn:
		cont_btn.text = continue_text


func open_console() -> void:
	show()
	move_to_front()
	var log_node: RichTextLabel = output_log if output_log else get_node_or_null("%OutputLog") as RichTextLabel
	if log_node:
		log_node.clear()
	var retry_btn: Button = retry_button if retry_button else get_node_or_null("%RetryButton") as Button
	if retry_btn:
		retry_btn.hide()
	var cont_btn: Button = continue_button if continue_button else get_node_or_null("%ContinueButton") as Button
	if cont_btn:
		cont_btn.hide()


func _on_retry_button_pressed() -> void:
	retry_pressed.emit()


func _on_continue_button_pressed() -> void:
	continue_pressed.emit()
