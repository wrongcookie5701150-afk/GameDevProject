class_name OSWindowStack
extends RefCounted

## OOP Window Layer Z-Order & Toggle Manager for simulated OS desktops.
## - Clicking/opening a window increments it to the top Z-layer and rebalances/decrements others.
## - Clicking a window's trigger again while it is already open & on top toggles it hidden (minimized).

const BASE_Z: int = 1
const Z_STEP: int = 1

var _stack: Array[Control] = []
var _states: Dictionary = {} # instance_id -> { "window": Control, "is_open": bool, "is_top": bool, "z": int }
var _tabs_container: HBoxContainer = null

func bind_taskbar(tabs_container: HBoxContainer) -> void:
	_tabs_container = tabs_container

func register_window(win: Control) -> void:
	if not is_instance_valid(win):
		return
	var wid: int = win.get_instance_id()
	if not _states.has(wid):
		_states[wid] = {
			"window": win,
			"is_open": win.visible,
			"is_top": false,
			"z": BASE_Z
		}
		if not _stack.has(win):
			_stack.append(win)

func is_window_open(win: Control) -> bool:
	if not is_instance_valid(win):
		return false
	var wid: int = win.get_instance_id()
	if _states.has(wid):
		return bool(_states[wid]["is_open"]) and win.visible
	return win.visible

func is_window_top(win: Control) -> bool:
	if not is_instance_valid(win):
		return false
	var wid: int = win.get_instance_id()
	if _states.has(wid):
		return bool(_states[wid]["is_top"]) and win.visible
	return false

func get_window_z(win: Control) -> int:
	if not is_instance_valid(win):
		return BASE_Z
	var wid: int = win.get_instance_id()
	if _states.has(wid):
		return int(_states[wid]["z"])
	return win.z_index

func get_top_visible_window() -> Control:
	_prune_invalid()
	for i in range(_stack.size() - 1, -1, -1):
		var w: Control = _stack[i]
		if is_instance_valid(w) and w.visible:
			return w
	return null

func bring_to_front(win: Control) -> void:
	if not is_instance_valid(win):
		return
	_prune_invalid()
	register_window(win)
	_stack.erase(win)
	_stack.append(win)
	win.show()
	_states[win.get_instance_id()]["is_open"] = true
	_rebalance_z_order()
	_sync_taskbar(win)

func hide_window(win: Control) -> void:
	if not is_instance_valid(win):
		return
	_prune_invalid()
	register_window(win)
	win.hide()
	var wid: int = win.get_instance_id()
	_states[wid]["is_open"] = false
	_states[wid]["is_top"] = false
	_rebalance_z_order()
	_sync_taskbar(get_top_visible_window())

func toggle_window(win: Control, on_open: Callable = Callable(), on_hide: Callable = Callable()) -> bool:
	if not is_instance_valid(win):
		return false
	_prune_invalid()
	register_window(win)
	var wid: int = win.get_instance_id()
	var state: Dictionary = _states[wid]
	var currently_top_open: bool = win.visible and bool(state["is_open"]) and bool(state["is_top"])
	if currently_top_open:
		hide_window(win)
		if on_hide.is_valid():
			on_hide.call()
		return false
	else:
		bring_to_front(win)
		if on_open.is_valid():
			on_open.call()
		return true

func unregister_window(win: Control) -> void:
	if not is_instance_valid(win):
		return
	var wid: int = win.get_instance_id()
	_stack.erase(win)
	_states.erase(wid)
	_rebalance_z_order()
	_sync_taskbar(get_top_visible_window())

func _rebalance_z_order() -> void:
	_prune_invalid()
	var top_visible: Control = get_top_visible_window()
	var z_cursor: int = BASE_Z
	for w in _stack:
		if not is_instance_valid(w):
			continue
		var wid: int = w.get_instance_id()
		if not _states.has(wid):
			continue
		var is_vis: bool = w.visible
		_states[wid]["is_open"] = is_vis
		_states[wid]["is_top"] = (w == top_visible and is_vis)
		if is_vis:
			_apply_window_layer(w, z_cursor, true)
			_states[wid]["z"] = z_cursor
			z_cursor += Z_STEP
		else:
			_apply_window_layer(w, 0, false)
			_states[wid]["z"] = 0

func _apply_window_layer(win: Control, z_val: int, is_visible_win: bool = true) -> void:
	if not is_instance_valid(win):
		return
	win.z_as_relative = true
	win.z_index = z_val
	if not is_visible_win:
		return
	# Keep tree order strictly synced with Z-order so GUI hit-testing matches visual top window 100%
	var p := win.get_parent()
	if p is Control and p.get_parent() and p.get_parent().name == "WindowContainer":
		(p as Control).z_as_relative = true
		(p as Control).z_index = z_val
		(p as Control).move_to_front()
	win.move_to_front()

func _sync_taskbar(active_win: Control) -> void:
	if not is_instance_valid(_tabs_container):
		return
	var tree := _tabs_container.get_tree()
	if not tree:
		return
	var gs := tree.root.get_node_or_null("GlobalSettings")
	if gs and gs.has_method("set_taskbar_tab_active"):
		gs.call("set_taskbar_tab_active", _tabs_container, active_win)

func _prune_invalid() -> void:
	var clean_stack: Array[Control] = []
	for w in _stack:
		if is_instance_valid(w):
			clean_stack.append(w)
	_stack = clean_stack
	var dead_ids: Array = []
	for wid in _states.keys():
		var w: Variant = _states[wid].get("window", null)
		if not is_instance_valid(w):
			dead_ids.append(wid)
	for wid in dead_ids:
		_states.erase(wid)
