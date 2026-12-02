extends PanelContainer

signal close_requested

@onready var title_bar: Panel = %TitleBar
@onready var exit_button: Button = %ExitButton
@onready var breach_desc: RichTextLabel = %BreachDesc


func _ready() -> void:
	if exit_button:
		exit_button.pressed.connect(_on_exit_button_pressed)


func set_description_bbcode(bbcode: String) -> void:
	var desc: RichTextLabel = breach_desc if breach_desc else get_node_or_null("%BreachDesc") as RichTextLabel
	if desc:
		desc.text = bbcode


func _on_exit_button_pressed() -> void:
	close_requested.emit()
