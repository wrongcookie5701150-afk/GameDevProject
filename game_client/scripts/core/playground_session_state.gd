class_name PlaygroundSessionState
extends RefCounted

## Single-Source-of-Truth OOP Session State for World Scenes, TaoDam, Chat & Story Progress.
## Keeps May <-> March and May <-> Mesa chat timelines, story flags, tasks, and world positions
## 100% continuous when transitioning back and forth between Scene 4, 5, 6, and 7.

var world_states: Dictionary = {} # scene_key -> Dictionary
var persistence_chat_summary: Array = [] # Persisted Persistence summary for Scene 7 fallback
var story_flags: Dictionary = {} # flag_name -> bool
var chat_histories: Dictionary = {
	"mesa": [
		{"sender": "May", "time": "14:33", "text": "ทำส่วนไหนกันอยู่หรอ?", "emotion": "normal"},
		{"sender": "Mesa", "time": "17:47", "text": "เราทำส่วนของเราเสร็จแล้ว เหลือแค่รายงานจ้า", "emotion": "smile"},
		{"sender": "Mesa", "time": "18:48", "text": "ฮาโหลล มีใครอยู่มั้ย? ส่งรายงานมาได้เลยนะ", "emotion": "smile"}
	],
	"march": []
}

var taodam_state: Dictionary = {
	"active_scene": "scene_05",
	"scene_05": {
		"wifi_disconnected": false,
		"personal_accounts_unlinked": false,
		"no_important_files": false,
		"isolation_completed": false
	},
	"scene_06": {
		"hash_verified": false,
		"event_log_verified": false,
		"drive_history_verified": false,
		"macro_inspected": false,
		"decoding_complete": false,
		"persistence_stopped": false,
		"helper_decoded": false,
		"mode_decoded": false
	}
}

func reset() -> void:
	world_states.clear()
	persistence_chat_summary.clear()
	story_flags.clear()
	chat_histories = {
		"mesa": [
			{"sender": "May", "time": "14:33", "text": "ทำส่วนไหนกันอยู่หรอ?", "emotion": "normal"},
			{"sender": "Mesa", "time": "17:47", "text": "เราทำส่วนของเราเสร็จแล้ว เหลือแค่รายงานจ้า", "emotion": "smile"},
			{"sender": "Mesa", "time": "18:48", "text": "ฮาโหลล มีใครอยู่มั้ย? ส่งรายงานมาได้เลยนะ", "emotion": "smile"}
		],
		"march": []
	}
	taodam_state = {
		"active_scene": "scene_05",
		"scene_05": {
			"wifi_disconnected": false,
			"personal_accounts_unlinked": false,
			"no_important_files": false,
			"isolation_completed": false
		},
		"scene_06": {
			"hash_verified": false,
			"event_log_verified": false,
			"drive_history_verified": false,
			"macro_inspected": false,
			"decoding_complete": false,
			"persistence_stopped": false,
			"helper_decoded": false,
			"mode_decoded": false
		}
	}

# --- Story Flags (prevent replaying old chat/intro when returning to earlier scenes) ---
func set_story_flag(flag_key: String, value: bool = true) -> void:
	story_flags[flag_key] = value

func get_story_flag(flag_key: String, default_val: bool = false) -> bool:
	return bool(story_flags.get(flag_key, default_val))

# --- Continuous OOP Chat Timeline ---
func get_chat_history(contact: String) -> Array[Dictionary]:
	var key: String = "mesa" if contact.to_lower() == "mesa" else "march"
	var out: Array[Dictionary] = []
	var raw: Array = chat_histories.get(key, [])
	for item in raw:
		if item is Dictionary:
			out.append((item as Dictionary).duplicate(true))
	return out

func append_chat_message(contact: String, entry: Dictionary) -> bool:
	var key: String = "mesa" if contact.to_lower() == "mesa" else "march"
	if not chat_histories.has(key):
		chat_histories[key] = []
	var arr: Array = chat_histories[key]
	# Deduplicate identical consecutive or already-recorded story beats
	var s_new: String = str(entry.get("sender", ""))
	var t_new: String = str(entry.get("text", ""))
	for existing in arr:
		if existing is Dictionary and str(existing.get("sender", "")) == s_new and str(existing.get("text", "")) == t_new:
			return false
	arr.append(entry.duplicate(true))
	return true

func save_world(scene_key: String, data: Dictionary) -> void:
	if scene_key.is_empty():
		return
	world_states[scene_key] = data.duplicate(true)

func has_world(scene_key: String) -> bool:
	return world_states.has(scene_key)

func load_world(scene_key: String) -> Dictionary:
	if world_states.has(scene_key):
		return (world_states[scene_key] as Dictionary).duplicate(true)
	return {}

func save_taodam_scene05(data: Dictionary) -> void:
	var s5: Dictionary = taodam_state.get("scene_05", {})
	for k in data.keys():
		s5[k] = data[k]
	taodam_state["scene_05"] = s5
	if bool(s5.get("isolation_completed", false)):
		taodam_state["active_scene"] = "scene_06"
	else:
		taodam_state["active_scene"] = "scene_05"

func get_taodam_scene05() -> Dictionary:
	return (taodam_state.get("scene_05", {}) as Dictionary).duplicate(true)

func save_taodam_scene06(data: Dictionary) -> void:
	var s6: Dictionary = taodam_state.get("scene_06", {})
	for k in data.keys():
		s6[k] = data[k]
	taodam_state["scene_06"] = s6
	taodam_state["active_scene"] = "scene_06"

func get_taodam_scene06() -> Dictionary:
	return (taodam_state.get("scene_06", {}) as Dictionary).duplicate(true)

func get_taodam_resume_scene() -> String:
	return str(taodam_state.get("active_scene", "scene_05"))
