extends Control

## Recovered Group Project Folder Window (Scene 7B -> 7C transition trigger).
## Shows the 2 restored files from GG Disk Snapshot v2 (18:55) and highlights that Report.docx
## is still missing, prompting the player to open MS Word (Visual Circuit Breaker Post-test).

signal open_word_requested
signal folder_closed

@onready var window_panel: PanelContainer = %WindowPanel
@onready var header_bar: PanelContainer = %HeaderBar
@onready var title_label: Label = %TitleLabel
@onready var btn_close: Button = %BtnClose
@onready var card_presentation: PanelContainer = %CardPresentation
@onready var card_diagram: PanelContainer = %CardNetworkDiagram
@onready var missing_report_label: Label = %MissingReportLabel
@onready var btn_acknowledge: Button = %BtnAcknowledge
@onready var btn_open_word_now: Button = %BtnOpenWordNow

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gs = get_node_or_null("/root/GlobalSettings")
	if gs and gs.has_method("make_window_draggable") and window_panel and header_bar:
		gs.make_window_draggable(window_panel, header_bar)
	if btn_close and not btn_close.pressed.is_connected(_on_close_pressed):
		btn_close.pressed.connect(_on_close_pressed)
	if btn_acknowledge and not btn_acknowledge.pressed.is_connected(_on_close_pressed):
		btn_acknowledge.pressed.connect(_on_close_pressed)
	if btn_open_word_now and not btn_open_word_now.pressed.is_connected(_on_open_word_pressed):
		btn_open_word_now.pressed.connect(_on_open_word_pressed)

func open_folder() -> void:
	show()
	move_to_front()

func _on_close_pressed() -> void:
	var gs = get_node_or_null("/root/GlobalSettings")
	if gs and gs.has_method("play_ui_click"):
		gs.call("play_ui_click")
	hide()
	folder_closed.emit()

func _on_open_word_pressed() -> void:
	var gs = get_node_or_null("/root/GlobalSettings")
	if gs and gs.has_method("play_ui_click"):
		gs.call("play_ui_click")
	hide()
	open_word_requested.emit()
