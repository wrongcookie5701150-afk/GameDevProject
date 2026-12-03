class_name CharacterEmotionAvatar
extends TextureRect

## Reusable Control widget displaying crisp emotion sprites from
## march_icon.tscn, may_icon.tscn, and mesa_icon.tscn.

const MARCH_ICON_SCENE: PackedScene = preload("res://ui/icon_emotion/march_icon.tscn")
const MAY_ICON_SCENE: PackedScene = preload("res://ui/icon_emotion/may_icon.tscn")
const MESA_ICON_SCENE: PackedScene = preload("res://ui/icon_emotion/mesa_icon.tscn")

static var _cached_frames: Dictionary = {} # character_key -> SpriteFrames

var character_id: String = "march"
var emotion: String = "normal"

func _init(p_character: String = "march", p_emotion: String = "normal", p_size: Vector2 = Vector2(52, 64)) -> void:
	custom_minimum_size = p_size
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	set_character_emotion(p_character, p_emotion)

func set_character_emotion(p_character: String, p_emotion: String = "normal") -> void:
	character_id = p_character.to_lower().strip_edges()
	emotion = p_emotion.to_lower().strip_edges()
	texture = get_emotion_texture(character_id, emotion)

static func get_emotion_texture(p_character: String, p_emotion: String = "normal") -> Texture2D:
	var c: String = p_character.to_lower().strip_edges()
	var emo: String = p_emotion.to_lower().strip_edges()
	var frames: SpriteFrames = _get_frames_for(c)
	if frames == null:
		return null

	var candidates: Array[StringName] = _resolve_animation_candidates(emo)
	var chosen: StringName = &""
	for cand: StringName in candidates:
		if frames.has_animation(cand):
			chosen = cand
			break
	if chosen == &"":
		var names: PackedStringArray = frames.get_animation_names()
		if names.is_empty():
			return null
		chosen = StringName(names[0])

	if frames.get_frame_count(chosen) > 0:
		return frames.get_frame_texture(chosen, 0)
	return null

static func _resolve_animation_candidates(emo: String) -> Array[StringName]:
	match emo:
		"shock", "surprised":
			return [&"shock", &"normal", &"nomal"]
		"smile", "happy":
			return [&"smile", &"normal", &"nomal"]
		"tire", "tired", "sigh":
			return [&"tire", &"tired", &"confuse", &"normal", &"nomal"]
		"confuse", "confused":
			return [&"confuse", &"tired", &"tire", &"normal", &"nomal"]
		"serious", "normal", "nomal", "":
			return [&"normal", &"nomal", &"smile"]
		_:
			return [StringName(emo), &"normal", &"nomal"]

static func infer_emotion(p_character: String, msg_text: String) -> String:
	var c: String = p_character.to_lower()
	var t: String = msg_text
	if "แย่แล้ว" in t or "ไวรัส" in t or "เฮ้ย" in t or "โดน" in t or "อันตราย" in t or "ระวัง" in t or "ไหวป่าว" in t:
		return "shock"
	if "ยอดเยี่ยม" in t or "สุดยอด" in t or "สำเร็จ" in t or "สู้ๆ" in t or "เข้าใจแล้ว" in t or "รับทราบ" in t or "ฮาโหล" in t or "เสร็จแล้ว" in t or "เย้" in t or "เก่ง" in t or "ชาบู" in t:
		return "smile"
	if "?" in t or "มั้ย" in t or "หรอ" in t or "ตรงไหน" in t or "ยังไง" in t:
		return "confuse" if c == "march" else "tired"
	if "เผลอกด" in t or "เหนื่อย" in t or "รีบ" in t or "ง่วง" in t or "ล้า" in t or "นอน" in t:
		return "tired"
	return "normal"

static func _get_frames_for(p_character: String) -> SpriteFrames:
	var key: String = "march"
	if p_character == "may" or "เมย์" in p_character:
		key = "may"
	elif p_character == "mesa" or "เมษา" in p_character:
		key = "mesa"

	if _cached_frames.has(key):
		return _cached_frames[key] as SpriteFrames

	var packed: PackedScene = MARCH_ICON_SCENE
	if key == "may":
		packed = MAY_ICON_SCENE
	elif key == "mesa":
		packed = MESA_ICON_SCENE

	if packed == null:
		return null
	var inst: Node = packed.instantiate()
	var frames: SpriteFrames = null
	if inst:
		for child in inst.find_children("*", "AnimatedSprite2D", true, false):
			var anim_sprite := child as AnimatedSprite2D
			if anim_sprite and anim_sprite.sprite_frames:
				frames = anim_sprite.sprite_frames
				break
		inst.free()
	if frames:
		_cached_frames[key] = frames
	return frames
