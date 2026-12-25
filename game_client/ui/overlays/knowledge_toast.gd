extends CanvasLayer

@onready var message_label: Label = %MessageLabel


func show_message(message: String, duration: float = 3.0) -> void:
	var lbl: Label = message_label if message_label else get_node_or_null("%MessageLabel") as Label
	if lbl:
		lbl.text = message
	if duration > 0.0 and is_inside_tree():
		var toast_ref: WeakRef = weakref(self)
		var timer: SceneTreeTimer = get_tree().create_timer(duration)
		timer.timeout.connect(func() -> void:
			var target := toast_ref.get_ref() as Node
			if is_instance_valid(target):
				target.queue_free()
		)
