extends PanelContainer

signal proceed_pressed

@onready var next_button: Button = %NextButton


func _ready() -> void:
	if next_button:
		next_button.pressed.connect(_on_next_button_pressed)


func _on_next_button_pressed() -> void:
	proceed_pressed.emit()
