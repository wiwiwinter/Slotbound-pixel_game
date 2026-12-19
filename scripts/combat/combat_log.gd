class_name CombatLog
extends RefCounted

const MAX_LINES := 30

var _lines: Array[String] = []


func clear() -> void:
	_lines.clear()


func add_line(line: String) -> void:
	var trimmed := line.strip_edges()
	if trimmed.is_empty():
		return
	_lines.append(trimmed)
	while _lines.size() > MAX_LINES:
		_lines.pop_front()


func get_lines() -> Array[String]:
	return _lines.duplicate()


func get_formatted_text() -> String:
	if _lines.is_empty():
		return "No combat actions yet this battle."
	return "\n".join(_lines)
