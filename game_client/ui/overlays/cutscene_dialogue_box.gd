extends PanelContainer

signal advance_requested
signal sequence_line_started(index: int, speaker: String, text: String)
signal sequence_finished

const EmotionAvatarClass = preload("res://ui/icon_emotion/character_emotion_avatar.gd")
const DEFAULT_AVATAR_ICON: Texture2D = preload("res://assets/Icon32x32/dialogue_page.png")

@onready var avatar_rect: TextureRect = %AvatarRect
@onready var speaker_name_label: Label = %SpeakerNameLabel
@onready var dialogue_text_label: Label = %DialogueTextLabel
@onready var prompt_arrow: Label = %PromptArrow

var _sequence: Array[Dictionary] = []
var _seq_idx: int = -1
var _is_playing_sequence: bool = false
var _is_typing_line: bool = false
var _type_tween: Tween = null
var _on_finish_cb: Callable = Callable()


func _ready() -> void:
	gui_input.connect(_on_gui_input)


func is_dialogue_active() -> bool:
	return _is_playing_sequence and visible


func play_sequence(lines: Array, on_finished: Callable = Callable()) -> void:
	_sequence.clear()
	for entry in lines:
		if entry is Dictionary:
			_sequence.append((entry as Dictionary).duplicate(true))
	if _sequence.is_empty():
		hide()
		if on_finished.is_valid():
			on_finished.call()
		sequence_finished.emit()
		return

	_on_finish_cb = on_finished
	_is_playing_sequence = true
	_seq_idx = -1
	show()
	move_to_front()
	_advance_sequence()


func stop_sequence() -> void:
	if _type_tween and _type_tween.is_valid():
		_type_tween.kill()
	_type_tween = null
	_is_typing_line = false
	_is_playing_sequence = false
	_sequence.clear()
	_seq_idx = -1
	hide()


func advance_sequence_step() -> void:
	if not _is_playing_sequence:
		return
	if _is_typing_line:
		if _type_tween and _type_tween.is_valid():
			_type_tween.kill()
		if dialogue_text_label:
			dialogue_text_label.visible_ratio = 1.0
		_finish_line_typing()
		return
	_advance_sequence()


func _advance_sequence() -> void:
	_seq_idx += 1
	if _seq_idx >= _sequence.size():
		var cb: Callable = _on_finish_cb
		_on_finish_cb = Callable()
		stop_sequence()
		if cb.is_valid():
			cb.call()
		sequence_finished.emit()
		return

	var line: Dictionary = _sequence[_seq_idx]
	var spk: String = str(line.get("speaker", "เมย์"))
	var txt: String = str(line.get("text", ""))
	var char_id: String = str(line.get("character", "may"))
	var emo: String = str(line.get("emotion", "normal"))

	if speaker_name_label:
		speaker_name_label.text = spk
	if avatar_rect:
		var tex: Texture2D = EmotionAvatarClass.get_emotion_texture(char_id, emo)
		avatar_rect.texture = tex if tex else DEFAULT_AVATAR_ICON
	if prompt_arrow:
		prompt_arrow.visible = false

	_is_typing_line = true
	if dialogue_text_label:
		dialogue_text_label.visible_characters = -1
		dialogue_text_label.text = txt
		dialogue_text_label.visible_ratio = 0.0

		var speed_mult: float = 1.0
		var gs = get_node_or_null("/root/GlobalSettings")
		if gs and "text_speed_multiplier" in gs:
			speed_mult = float(gs.text_speed_multiplier)

		if speed_mult <= 0.0 or not is_inside_tree():
			dialogue_text_label.visible_ratio = 1.0
			_finish_line_typing()
		else:
			if _type_tween and _type_tween.is_valid():
				_type_tween.kill()
			var dur: float = clampf(float(txt.length()) * 0.022 * speed_mult, 0.12, 2.0)
			_type_tween = create_tween()
			_type_tween.tween_property(dialogue_text_label, "visible_ratio", 1.0, dur)
			_type_tween.finished.connect(_finish_line_typing)
	else:
		_finish_line_typing()

	sequence_line_started.emit(_seq_idx, spk, txt)


func _finish_line_typing() -> void:
	_is_typing_line = false
	if prompt_arrow:
		prompt_arrow.visible = true


func _input(event: InputEvent) -> void:
	if not _is_playing_sequence or not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if kev.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			if get_viewport():
				get_viewport().set_input_as_handled()
			advance_sequence_step()


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if _is_playing_sequence:
			accept_event()
			advance_sequence_step()
		else:
			advance_requested.emit()
