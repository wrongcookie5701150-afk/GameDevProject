class_name PlaygroundSessionState
extends RefCounted

## Single-Source-of-Truth OOP Session State for World Scenes, TaoDam, Chat, Flashback & Story Progress.
## Keeps May <-> March and May <-> Mesa chat timelines, story flags, flashback triage actions,
## panel items, atmosphere toggles, and world positions 100% continuous across scenes.

var world_states: Dictionary = {} # scene_key -> Dictionary
var persistence_chat_summary: Array = [] # Persisted Persistence summary for Scene 7 fallback
var story_flags: Dictionary = {} # flag_name -> bool

# v2.0 Flashback, Stealth Baseline, Hint & Recovery State
var flashback_started: bool = false
var flashback_completed: bool = false
var self_initiated_actions: Dictionary = {
	"wifi_off": false,
	"autosync_paused": false,
	"event_checked": false,
	"drive_checked": false
}
var guided_containment_actions: Dictionary = {
	"wifi_off": false,
	"autosync_paused": false
}
var triage_logs_checked: Dictionary = {
	"event_viewer_lite": false,
	"drive_activity": false
}
var hint_tiers_used: Dictionary = {} # topic_id -> highest tier (1..3)
var safe_mode_active: bool = false
var persistence_cleaned: bool = false
var panel_items: Array[Dictionary] = []
var room_mood: String = "evening_warm"
var lamp_on: bool = true
var speaker_bgm_enabled: bool = true
var pretest_score: int = 0
var posttest_score: int = 0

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
	flashback_started = false
	flashback_completed = false
	self_initiated_actions = {
		"wifi_off": false,
		"autosync_paused": false,
		"event_checked": false,
		"drive_checked": false
	}
	guided_containment_actions = {
		"wifi_off": false,
		"autosync_paused": false
	}
	triage_logs_checked = {
		"event_viewer_lite": false,
		"drive_activity": false
	}
	hint_tiers_used.clear()
	safe_mode_active = false
	persistence_cleaned = false
	panel_items.clear()
	room_mood = "evening_warm"
	lamp_on = true
	speaker_bgm_enabled = true
	pretest_score = 0
	posttest_score = 0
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

# --- Flashback & Stealth Baseline Tracking (v2.0) ---
func record_self_initiated_action(action_key: String, value: bool = true) -> void:
	if action_key.is_empty():
		return
	self_initiated_actions[action_key] = value

func has_self_initiated_action(action_key: String) -> bool:
	return bool(self_initiated_actions.get(action_key, false))

func get_self_initiated_actions() -> Dictionary:
	return self_initiated_actions.duplicate(true)

func record_guided_containment_action(action_key: String, value: bool = true) -> void:
	if action_key.is_empty():
		return
	guided_containment_actions[action_key] = value

func mark_triage_log_checked(log_key: String, checked: bool = true) -> void:
	if log_key.is_empty():
		return
	triage_logs_checked[log_key] = checked

func is_triage_log_checked(log_key: String) -> bool:
	return bool(triage_logs_checked.get(log_key, false))

func get_baseline_score() -> int:
	var score: int = 0
	if has_self_initiated_action("wifi_off"):
		score += 3
	if has_self_initiated_action("autosync_paused"):
		score += 3
	if has_self_initiated_action("event_checked") or is_triage_log_checked("event_viewer_lite"):
		score += 2
	if has_self_initiated_action("drive_checked") or is_triage_log_checked("drive_activity"):
		score += 2
	pretest_score = clampi(score, 0, 10)
	return pretest_score

# --- On-Demand 3-Tier Hint Tracking ---
func record_hint_tier(topic_id: String, tier: int) -> int:
	if topic_id.is_empty():
		return 0
	var clamped: int = clampi(tier, 1, 3)
	var current: int = int(hint_tiers_used.get(topic_id, 0))
	var updated: int = maxi(current, clamped)
	hint_tiers_used[topic_id] = updated
	return updated

func get_hint_tier(topic_id: String) -> int:
	return int(hint_tiers_used.get(topic_id, 0))

func get_max_hint_tier_reached() -> int:
	var highest: int = 0
	for k in hint_tiers_used.keys():
		highest = maxi(highest, int(hint_tiers_used[k]))
	return highest

# --- Room Atmosphere Persistence ---
func set_room_atmosphere(mood: String, is_lamp_on: bool = true, is_speaker_enabled: bool = true) -> void:
	if not mood.is_empty():
		room_mood = mood
	lamp_on = is_lamp_on
	speaker_bgm_enabled = is_speaker_enabled

# --- Panel Items Collection (Unified 3-Tab Items) ---
func add_panel_item(entry: Dictionary) -> bool:
	var item_id: String = str(entry.get("id", ""))
	if item_id.is_empty():
		return false
	for existing: Dictionary in panel_items:
		if str(existing.get("id", "")) == item_id:
			return false
	panel_items.append(entry.duplicate(true))
	return true

func get_panel_items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item: Dictionary in panel_items:
		out.append(item.duplicate(true))
	return out

func has_panel_item(item_id: String) -> bool:
	for item: Dictionary in panel_items:
		if str(item.get("id", "")) == item_id:
			return true
	return false

func mark_panel_item_read(item_id: String) -> bool:
	for item: Dictionary in panel_items:
		if str(item.get("id", "")) == item_id:
			if bool(item.get("unread", false)):
				item["unread"] = false
				return true
			return false
	return false

func has_unread_panel_items() -> bool:
	for item: Dictionary in panel_items:
		if bool(item.get("unread", false)):
			return true
	return false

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
