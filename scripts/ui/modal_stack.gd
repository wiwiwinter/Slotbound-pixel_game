class_name ModalStack
extends Node

# Centralized LIFO modal stack for Android Back and Escape key handling (P4-5).
var _stack: Array[Dictionary] = []


func push(control: Control, close_cb: Callable, return_focus: Control = null) -> void:
	if control == null:
		return
	# Deduplicate if the same modal is pushed again while already tracked.
	for i in range(_stack.size() - 1, -1, -1):
		if _stack[i]["control"] == control:
			_stack.remove_at(i)
	_stack.append({
		"control": control,
		"close": close_cb,
		"focus": return_focus,
	})
	_focus_first_control_in(control)


func _focus_first_control_in(root_ctrl: Control) -> void:
	if root_ctrl == null or not root_ctrl.is_inside_tree():
		return
	var vp := root_ctrl.get_viewport()
	if vp != null:
		var cur := vp.gui_get_focus_owner()
		if cur != null and root_ctrl.is_ancestor_of(cur):
			return
	for node in root_ctrl.find_children("*", "BaseButton", true, false):
		var btn := node as BaseButton
		if btn != null and btn.is_visible_in_tree() and not btn.disabled and btn.focus_mode != Control.FOCUS_NONE:
			btn.grab_focus()
			return


func remove(control: Control) -> void:
	for i in range(_stack.size() - 1, -1, -1):
		if _stack[i]["control"] == control:
			_stack.remove_at(i)


func pop_top() -> bool:
	while not _stack.is_empty():
		var top: Dictionary = _stack.pop_back()
		var c: Variant = top.get("control")
		if is_instance_valid(c) and c is Control and (c as Control).visible:
			var cb: Callable = top["close"]
			if cb.is_valid():
				cb.call()
			var focus_target: Variant = top.get("focus")
			if is_instance_valid(focus_target) and focus_target is Control and (focus_target as Control).is_visible_in_tree():
				(focus_target as Control).grab_focus()
			return true
	return false


func has_open_modal() -> bool:
	for i in range(_stack.size() - 1, -1, -1):
		var c: Variant = _stack[i].get("control")
		if is_instance_valid(c) and c is Control and (c as Control).visible:
			return true
	return false
