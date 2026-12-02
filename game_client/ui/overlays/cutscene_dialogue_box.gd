extends PanelContainer

signal advance_requested

@onready var avatar_rect: TextureRect = %AvatarRect
@onready var speaker_name_label: Label = %SpeakerNameLabel
@onready var dialogue_text_label: Label = %DialogueTextLabel
@onready var prompt_arrow: Label = %PromptArrow


func _ready() -> void:
	gui_input.connect(_on_gui_input)


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		advance_requested.emit()
