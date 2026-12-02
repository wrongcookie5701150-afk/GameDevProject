class_name Player extends BasePlayer

# กำหนดความเร็วการเคลื่อนที่
@export var speed: float = 125.0

# using name space
@onready var _animated_sprite = $AnimatedSprite2D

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
				gs.call("play_sfx", "footstep_1" if _footstep_toggle else "footstep_2", 0.08, -6.0)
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
