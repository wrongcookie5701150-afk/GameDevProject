class_name Playground
extends Node2D

signal dialogue_sequence_finished

@onready var room: Node2D = get_node_or_null("Room")
@onready var map: Node2D = get_node_or_null("Room") if get_node_or_null("Room") else get_node_or_null("Map")
@onready var player: BasePlayer = get_node_or_null("Player") as BasePlayer
@onready var inventory_bar: Control = get_node_or_null("Textbox/InventoryBar")
@onready var inspect_tutorial: Control = get_node_or_null("InspectTutotial") if get_node_or_null("InspectTutotial") else get_node_or_null("InspectTutorial")
@onready var dialogue_box_layer: CanvasLayer = get_node_or_null("Dialogue_Box") as CanvasLayer
@onready var universal_item_panel: Control = get_node_or_null("PlaygroundOverlays/UniversalItemPanel") as Control
@onready var item_pickup_showcase: Control = get_node_or_null("PlaygroundOverlays/ItemPickupShowcase") as Control

var _dlg_sequence: Array[Dictionary] = []
var _dlg_idx: int = -1
var _dlg_active: bool = false
var _dlg_typing: bool = false
var _dlg_tween: Tween = null
var _dlg_on_finished: Callable = Callable()
var _dlg_continue_sprite: Sprite2D = null

# Quick accessor properties for standard room interact objects
var desktop_object: InteractObject:
	get: return get_interact_object("computer")

var taodam_object: InteractObject:
	get: return get_interact_object("taodam")

var bookshelf_object: InteractObject:
	get: return get_interact_object("bookshelf")

var ev_drive_object: InteractObject:
	get: return get_interact_object("ev_drive")

var bed_object: InteractObject:
	get: return get_interact_object("bed")

var speaker_object: InteractObject:
	get: return get_interact_object("speaker")

var lamp_object: InteractObject:
	get: return get_interact_object("lamp")

var noteboard_object: InteractObject:
	get: return get_interact_object("note_board")


func _ready() -> void:
	if inspect_tutorial:
		inspect_tutorial.hide()
	if dialogue_box_layer:
		dialogue_box_layer.hide()
		var bg_panel := dialogue_box_layer.get_node_or_null("background") as Control
		if bg_panel and not bg_panel.gui_input.is_connected(_on_dialogue_bg_gui_input):
			bg_panel.mouse_filter = Control.MOUSE_FILTER_STOP
			bg_panel.gui_input.connect(_on_dialogue_bg_gui_input)
		var cont_node := dialogue_box_layer.find_child("ContinueText", true, false)
		if cont_node:
			for child in cont_node.get_children():
				if child is Sprite2D:
					_dlg_continue_sprite = child as Sprite2D
					break


func _process(_delta: float) -> void:
	if dialogue_box_layer and dialogue_box_layer.visible and is_instance_valid(_dlg_continue_sprite) and _dlg_continue_sprite.hframes >= 2:
		var hb_t: float = fmod(float(Time.get_ticks_msec()) * 0.001, 1.15)
		_dlg_continue_sprite.frame = 1 if ((hb_t < 0.14) or (hb_t >= 0.28 and hb_t < 0.42)) else 0


func set_inspect_tutorial_visible(is_shown: bool) -> void:
	if inspect_tutorial:
		inspect_tutorial.visible = is_shown


func show_player_bubble(text: String, duration_sec: float = 4.5) -> void:
	if is_instance_valid(player) and player.has_method("show_head_bubble"):
		player.call("show_head_bubble", text, duration_sec)


func is_dialogue_active() -> bool:
	return _dlg_active and dialogue_box_layer != null and dialogue_box_layer.visible


func play_dialogue_sequence(lines: Array, on_finished: Callable = Callable()) -> void:
	if not dialogue_box_layer:
		if on_finished.is_valid():
			on_finished.call()
		dialogue_sequence_finished.emit()
		return
	_dlg_sequence.clear()
	for entry in lines:
		if entry is Dictionary:
			_dlg_sequence.append((entry as Dictionary).duplicate(true))
	if _dlg_sequence.is_empty():
		stop_dialogue()
		if on_finished.is_valid():
			on_finished.call()
		dialogue_sequence_finished.emit()
		return

	_dlg_on_finished = on_finished
	_dlg_active = true
	_dlg_idx = -1
	dialogue_box_layer.show()
	_advance_dialogue_internal()


func stop_dialogue() -> void:
	if _dlg_tween and _dlg_tween.is_valid():
		_dlg_tween.kill()
	_dlg_tween = null
	_dlg_typing = false
	_dlg_active = false
	_dlg_sequence.clear()
	_dlg_idx = -1
	if dialogue_box_layer:
		dialogue_box_layer.hide()


func advance_dialogue() -> void:
	if not _dlg_active:
		return
	if _dlg_typing:
		if _dlg_tween and _dlg_tween.is_valid():
			_dlg_tween.kill()
		var rtl := get_dialogue_rich_text(dialogue_box_layer)
		if rtl:
			rtl.visible_ratio = 1.0
		_dlg_typing = false
		return
	_advance_dialogue_internal()


func _advance_dialogue_internal() -> void:
	_dlg_idx += 1
	if _dlg_idx >= _dlg_sequence.size():
		var cb: Callable = _dlg_on_finished
		_dlg_on_finished = Callable()
		stop_dialogue()
		if cb.is_valid():
			cb.call()
		dialogue_sequence_finished.emit()
		return

	var line: Dictionary = _dlg_sequence[_dlg_idx]
	apply_dialogue_box_line(dialogue_box_layer, line)

	var rtl := get_dialogue_rich_text(dialogue_box_layer)
	if rtl:
		var txt: String = str(line.get("text", ""))
		var speed_mult: float = 1.0
		var gs := get_node_or_null("/root/GlobalSettings")
		if gs and "text_speed_multiplier" in gs:
			speed_mult = float(gs.text_speed_multiplier)
		if speed_mult <= 0.0 or not is_inside_tree():
			rtl.visible_ratio = 1.0
			_dlg_typing = false
		else:
			rtl.visible_ratio = 0.0
			_dlg_typing = true
			if _dlg_tween and _dlg_tween.is_valid():
				_dlg_tween.kill()
			var dur: float = clampf(float(txt.length()) * 0.022 * speed_mult, 0.12, 2.0)
			var plain_txt: String = rtl.get_parsed_text()
			var total_chars: int = plain_txt.length()
			var track := {"last": 0, "next_t": 0.0}
			_dlg_tween = create_tween()
			_dlg_tween.tween_method(func(r: float) -> void:
				if not is_instance_valid(rtl):
					return
				rtl.visible_ratio = r
				if not _dlg_typing or total_chars <= 0:
					return
				var cur_chars: int = clampi(int(floor(r * float(total_chars))), 0, total_chars)
				if cur_chars <= int(track["last"]):
					return
				var seg: String = plain_txt.substr(int(track["last"]), cur_chars - int(track["last"]))
				track["last"] = cur_chars
				var has_glyph: bool = false
				for i in range(seg.length()):
					var cp: int = seg.unicode_at(i)
					var is_mark: bool = (cp == 0x0E31 or (cp >= 0x0E34 and cp <= 0x0E3A) or (cp >= 0x0E47 and cp <= 0x0E4E))
					if cp > 32 and not is_mark:
						has_glyph = true
						break
				if not has_glyph:
					return
				var cur_t: float = r * dur
				if cur_t < float(track["next_t"]):
					return
				track["next_t"] = cur_t + 0.076
				if gs and gs.has_method("play_key_type"):
					gs.call("play_key_type", -10.5, "char")
			, 0.0, 1.0, dur)
			_dlg_tween.finished.connect(func() -> void: _dlg_typing = false)


func _input(event: InputEvent) -> void:
	if not is_dialogue_active():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if kev.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			if get_viewport():
				get_viewport().set_input_as_handled()
			advance_dialogue()


func _on_dialogue_bg_gui_input(event: InputEvent) -> void:
	if not is_dialogue_active():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if get_viewport():
			get_viewport().set_input_as_handled()
		advance_dialogue()


static func get_dialogue_rich_text(dialogue_layer: CanvasLayer) -> RichTextLabel:
	if not dialogue_layer:
		return null
	return dialogue_layer.get_node_or_null("background/RichTextLabel") as RichTextLabel


static func apply_dialogue_box_line(dialogue_layer: CanvasLayer, line: Dictionary) -> void:
	if not dialogue_layer:
		return
	var char_id: String = str(line.get("character", "may")).to_lower()
	var emotion: String = str(line.get("emotion", "normal")).to_lower()
	var speaker: String = str(line.get("speaker", "เมย์"))
	var text_str: String = str(line.get("text", ""))

	var name_lbl := dialogue_layer.get_node_or_null("background/Panel/CharacterName") as Label
	if name_lbl:
		name_lbl.text = speaker

	var rtl := get_dialogue_rich_text(dialogue_layer)
	if rtl:
		rtl.text = text_str

	var may_ic := dialogue_layer.get_node_or_null("background/Panel/may_icon") as Control
	var mesa_ic := dialogue_layer.get_node_or_null("background/Panel/mesa_icon") as Control
	var march_ic := dialogue_layer.get_node_or_null("background/Panel/march_icon") as Control

	if may_ic:
		may_ic.visible = (char_id == "may")
		if may_ic.visible:
			_play_icon_emotion(may_ic, "may", emotion)
	if mesa_ic:
		mesa_ic.visible = (char_id == "mesa")
		if mesa_ic.visible:
			_play_icon_emotion(mesa_ic, "mesa", emotion)
	if march_ic:
		march_ic.visible = (char_id == "march")
		if march_ic.visible:
			_play_icon_emotion(march_ic, "march", emotion)


static func _play_icon_emotion(icon_root: Node, char_id: String, emotion: String) -> void:
	var anim_sprite: AnimatedSprite2D = icon_root.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if not anim_sprite:
		anim_sprite = icon_root.get_node_or_null("sprite") as AnimatedSprite2D
	if not anim_sprite or not anim_sprite.sprite_frames:
		return
	var target: String = emotion
	if char_id == "mesa":
		if target == "normal":
			target = "nomal"
		elif target == "tire":
			target = "tired"
	else:
		if target == "shock":
			target = "shout"
		elif target == "tired":
			target = "tire"
	if anim_sprite.sprite_frames.has_animation(target):
		anim_sprite.play(target)
	elif anim_sprite.sprite_frames.has_animation("normal"):
		anim_sprite.play("normal")
	elif anim_sprite.sprite_frames.has_animation("nomal"):
		anim_sprite.play("nomal")


func get_interact_object(id_or_name: String) -> InteractObject:
	var container: Node = get_node_or_null("Room/InteractObject")
	if not container:
		container = get_node_or_null("Map/InteractObject")
	if container:
		var direct: Node = container.get_node_or_null(id_or_name)
		if direct is InteractObject:
			return direct
		for child: Node in container.get_children():
			if child is InteractObject:
				if child.object_id.to_lower() == id_or_name.to_lower() or child.name.to_lower() == id_or_name.to_lower():
					return child
				if (id_or_name.to_lower() == "taodam" and child.name.to_lower() == "notebook") or \
				   (id_or_name.to_lower() == "computer" and child.name.to_lower() == "desktop") or \
				   (id_or_name.to_lower() == "ev_drive" and child.name.to_lower() == "evdrive") or \
				   (id_or_name.to_lower() == "flashdrive" and (child.name.to_lower() == "evdrive" or child.object_id.to_lower() == "ev_drive")):
					return child

	for node: Node in find_children("*", "InteractObject", true, false):
		var obj: InteractObject = node as InteractObject
		if obj:
			var obj_id_low := obj.object_id.to_lower()
			var name_low := obj.name.to_lower()
			var target_low := id_or_name.to_lower()
			if obj_id_low == target_low or name_low == target_low:
				return obj
			if target_low in ["ev_drive", "flashdrive", "evdrive"] and (obj_id_low in ["ev_drive", "flashdrive"] or name_low in ["evdrive", "ev_drive"]):
				return obj
	return null


func get_all_interact_objects() -> Array[InteractObject]:
	var list: Array[InteractObject] = []
	for node: Node in find_children("*", "InteractObject", true, false):
		var obj: InteractObject = node as InteractObject
		if obj:
			list.append(obj)
	return list


func show_inventory() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and inv.has_method("show_inventory"):
		inv.show_inventory()
	elif inventory_bar:
		inventory_bar.show()


func hide_inventory() -> void:
	var inv = get_node_or_null("/root/InventoryManager")
	if inv and inv.has_method("hide_inventory"):
		inv.hide_inventory()
	elif inventory_bar:
		inventory_bar.hide()
