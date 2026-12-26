class_name Player extends BasePlayer

# กำหนดความเร็วการเคลื่อนที่
@export var speed: float = 125.0

# using name space
@onready var _animated_sprite = $AnimatedSprite2D
@onready var _head_bubble_stack: VBoxContainer = get_node_or_null("HeadBubbleStack") as VBoxContainer

const BUBBLE_FONT: FontFile = preload("res://assets/fonts/Noto_Sans_Thai/static/NotoSansThai-SemiBold.ttf")
const MAX_HEAD_BUBBLES: int = 3

# กำหนดตัวแปรเรื่มต้นสำหรับเทียบ state
var cardinal_direction : Vector2 = Vector2.DOWN #(0,1)
var direction : Vector2 = Vector2.ZERO #(0,0)
var state: String = "Idle"
var _footstep_timer: float = 0.0
var _footstep_toggle: bool = false
const FOOTSTEP_INTERVAL: float = 0.30

func _ready() -> void:
	move_speed = speed
	if _animated_sprite:
		_animated_sprite.play(state + "_" + AnimatedDirection())

# ฟังก์ชันหลักของการเคลื่อนที่
func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	direction = Input.get_vector("Left", "Right", "Up", "Down")
	if direction == Vector2.ZERO:
		direction = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")

	#print("State: ", state, " Direction: ", AnimatedDirection())

	var state_changed: bool = setState()
	var dir_changed: bool = setDirection()
	if (state_changed or dir_changed) and _animated_sprite:
		_animated_sprite.play(state + "_" + AnimatedDirection())

	# เสียงฝีเท้าตอนเดิน
	if movement_enabled and state == "Walk":
		_footstep_timer -= delta
		if _footstep_timer <= 0.0:
			_footstep_timer = FOOTSTEP_INTERVAL
			_footstep_toggle = not _footstep_toggle
			var gs = get_node_or_null("/root/GlobalSettings")
			if gs and gs.has_method("play_sfx"):
				gs.call("play_sfx", "footstep_1" if _footstep_toggle else "footstep_2", 0.08, 2.5)
	else:
		_footstep_timer = 0.05

# ส่ง flag "Walk" or "Idle"
func setState() -> bool:
	var new_state: String = "Idle" if direction == Vector2.ZERO else "Walk" #อ่านทิศทาง
	if new_state == state:
		return false
	state = new_state
	return true

# ส่ง flag Direction
func setDirection() -> bool:
	if direction == Vector2.ZERO:
		return false

	var new_direction : Vector2 = cardinal_direction
	if abs(direction.x) > abs(direction.y):
		new_direction = Vector2.LEFT if direction.x < 0 else Vector2.RIGHT
	elif abs(direction.y) > abs(direction.x):
		new_direction = Vector2.UP if direction.y < 0 else Vector2.DOWN
	else:
		if direction.x != 0:
			new_direction = Vector2.LEFT if direction.x < 0 else Vector2.RIGHT
		elif direction.y != 0:
			new_direction = Vector2.UP if direction.y < 0 else Vector2.DOWN

	if new_direction == cardinal_direction:
		return false
	cardinal_direction = new_direction
	return true

# ส่งทิศทางจริง
func AnimatedDirection() -> String:
	if cardinal_direction == Vector2.UP:
		return "Up"
	elif cardinal_direction == Vector2.LEFT:
		return "Left"
	elif cardinal_direction == Vector2.RIGHT:
		return "Right"
	return "Down"


func show_head_bubble(text: String, duration_sec: float = 4.5) -> void:
	var msg: String = text.strip_edges()
	if msg.is_empty():
		return
	if not _head_bubble_stack:
		_head_bubble_stack = get_node_or_null("HeadBubbleStack") as VBoxContainer
	if not _head_bubble_stack:
		return

	while _head_bubble_stack.get_child_count() >= MAX_HEAD_BUBBLES:
		var oldest := _head_bubble_stack.get_child(0)
		_head_bubble_stack.remove_child(oldest)
		oldest.queue_free()

	var bubble := PanelContainer.new()
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.10, 0.17, 0.92)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color(0.45, 0.80, 1.0, 0.88)
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_right = 10
	sb.corner_radius_bottom_left = 4
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 5.0
	sb.content_margin_bottom = 5.0
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 4
	bubble.add_theme_stylebox_override("panel", sb)

	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = msg
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.custom_minimum_size = Vector2(220.0, 0.0)
	lbl.add_theme_font_override("font", BUBBLE_FONT)
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0, 1.0))
	bubble.add_child(lbl)

	bubble.modulate.a = 0.0
	_head_bubble_stack.add_child(bubble)

	if is_inside_tree():
		var tw := create_tween()
		tw.tween_property(bubble, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_interval(maxf(duration_sec, 1.5))
		tw.tween_property(bubble, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void:
			if is_instance_valid(bubble):
				bubble.queue_free()
		)
	else:
		bubble.modulate.a = 1.0
