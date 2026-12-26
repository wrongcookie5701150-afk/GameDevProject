extends Control

## System power/boot status bar & Safe Mode indicator on May's Desktop (Scene 7A / T12).
## Authored scene-first in safe_mode_status_bar.tscn with %UniqueName bindings.

signal reboot_safe_mode_requested

@onready var safe_mode_tint: ColorRect = %SafeModeTintOverlay
@onready var safe_mode_watermark: Label = %SafeModeWatermark
@onready var safe_mode_corner_tl: Label = %SafeModeCornerTopLeft
@onready var bar_panel: PanelContainer = %BarPanel
@onready var status_dot: ColorRect = %StatusIndicatorDot
@onready var mode_badge_label: Label = %ModeBadgeLabel
@onready var btn_boot_menu: Button = %BtnBootMenu
@onready var btn_reboot_safe_mode: Button = %BtnRebootSafeMode
@onready var boot_menu_popup: PanelContainer = %BootMenuPopup
@onready var btn_confirm_safe_boot: Button = %BtnConfirmSafeBoot
@onready var btn_close_boot_menu: Button = %BtnCloseBootMenu

var _is_safe_mode: bool = false
var _is_cleaned: bool = false

func _ready() -> void:
	if btn_reboot_safe_mode and not btn_reboot_safe_mode.pressed.is_connected(_on_reboot_safe_mode_pressed):
		btn_reboot_safe_mode.pressed.connect(_on_reboot_safe_mode_pressed)
	if btn_boot_menu and not btn_boot_menu.pressed.is_connected(_on_boot_menu_toggled):
		btn_boot_menu.pressed.connect(_on_boot_menu_toggled)
	if btn_confirm_safe_boot and not btn_confirm_safe_boot.pressed.is_connected(_on_reboot_safe_mode_pressed):
		btn_confirm_safe_boot.pressed.connect(_on_reboot_safe_mode_pressed)
	if btn_close_boot_menu and not btn_close_boot_menu.pressed.is_connected(_hide_boot_menu):
		btn_close_boot_menu.pressed.connect(_hide_boot_menu)
	_refresh_visual_state()

func is_safe_mode() -> bool:
	return _is_safe_mode

func set_safe_mode(enabled: bool, persistence_cleaned: bool = false) -> void:
	_is_safe_mode = enabled
	_is_cleaned = persistence_cleaned
	if boot_menu_popup:
		boot_menu_popup.hide()
	_refresh_visual_state()

func _on_boot_menu_toggled() -> void:
	if not boot_menu_popup:
		return
	boot_menu_popup.visible = not boot_menu_popup.visible
	if boot_menu_popup.visible:
		boot_menu_popup.move_to_front()

func _hide_boot_menu() -> void:
	if boot_menu_popup:
		boot_menu_popup.hide()

func _on_reboot_safe_mode_pressed() -> void:
	if boot_menu_popup:
		boot_menu_popup.hide()
	if _is_safe_mode:
		return
	reboot_safe_mode_requested.emit()

func _refresh_visual_state() -> void:
	if safe_mode_tint:
		safe_mode_tint.visible = _is_safe_mode
	if safe_mode_watermark:
		safe_mode_watermark.visible = _is_safe_mode
	if safe_mode_corner_tl:
		safe_mode_corner_tl.visible = _is_safe_mode

	var bar_sb := StyleBoxFlat.new()
	bar_sb.content_margin_left = 12.0
	bar_sb.content_margin_right = 12.0
	bar_sb.content_margin_top = 5.0
	bar_sb.content_margin_bottom = 5.0
	bar_sb.border_width_left = 1
	bar_sb.border_width_top = 1
	bar_sb.border_width_right = 1
	bar_sb.border_width_bottom = 1
	bar_sb.corner_radius_top_left = 7
	bar_sb.corner_radius_top_right = 7
	bar_sb.corner_radius_bottom_left = 7
	bar_sb.corner_radius_bottom_right = 7
	bar_sb.shadow_size = 6
	bar_sb.shadow_color = Color(0, 0, 0, 0.28)

	if not _is_safe_mode:
		bar_sb.bg_color = Color(0.28, 0.06, 0.08, 0.96)
		bar_sb.border_color = Color(0.96, 0.34, 0.34, 0.92)
		if status_dot:
			status_dot.color = Color(1.0, 0.28, 0.28, 1.0)
		if mode_badge_label:
			mode_badge_label.text = "⚠ NORMAL MODE — Office_Update_Helper.dat [RUNNING]"
			mode_badge_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.88, 1.0))
		if btn_reboot_safe_mode:
			btn_reboot_safe_mode.disabled = false
			btn_reboot_safe_mode.text = "รีบูตเข้า Safe Mode"
		if btn_confirm_safe_boot:
			btn_confirm_safe_boot.disabled = false
	else:
		if _is_cleaned:
			bar_sb.bg_color = Color(0.06, 0.22, 0.14, 0.96)
			bar_sb.border_color = Color(0.35, 0.92, 0.58, 0.94)
			if status_dot:
				status_dot.color = Color(0.28, 0.96, 0.54, 1.0)
			if mode_badge_label:
				mode_badge_label.text = "🛡 SAFE MODE — วงจรฝังตัวถูกกำจัดแล้ว (ระบบปลอดภัยสำหรับกู้คืนไฟล์)"
				mode_badge_label.add_theme_color_override("font_color", Color(0.86, 1.0, 0.90, 1.0))
		else:
			bar_sb.bg_color = Color(0.09, 0.16, 0.22, 0.96)
			bar_sb.border_color = Color(0.38, 0.84, 0.68, 0.92)
			if status_dot:
				status_dot.color = Color(0.36, 0.92, 0.72, 1.0)
			if mode_badge_label:
				mode_badge_label.text = "🛡 SAFE MODE — โหลดเฉพาะไดรเวอร์พื้นฐาน (มัลแวร์ไม่ถูกปลุก)"
				mode_badge_label.add_theme_color_override("font_color", Color(0.86, 0.98, 0.94, 1.0))
		if btn_reboot_safe_mode:
			btn_reboot_safe_mode.disabled = true
			btn_reboot_safe_mode.text = "อยู่ใน Safe Mode แล้ว"
		if btn_confirm_safe_boot:
			btn_confirm_safe_boot.disabled = true

	if bar_panel:
		bar_panel.add_theme_stylebox_override("panel", bar_sb)
