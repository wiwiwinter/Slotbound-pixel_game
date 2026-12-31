class_name CombatLog
extends RefCounted

const MAX_LINES := 30

var _entries: Array[Dictionary] = []


func clear() -> void:
	_entries.clear()


func add_line(line: String, category: StringName = &"") -> void:
	var trimmed := line.strip_edges()
	if trimmed.is_empty():
		return
	var cat := category if not category.is_empty() else _classify_line(trimmed)
	_entries.append({"text": trimmed, "cat": cat})
	while _entries.size() > MAX_LINES:
		_entries.pop_front()


func _classify_line(line: String) -> StringName:
	var low := line.to_lower()
	if low.contains("enemy ") or low.contains("foe") or low.contains("stunned") or low.contains("siphon") or low.contains("lock r"):
		return &"enemy"
	if low.contains("relic") or low.contains("imp") or low.contains("midas") or low.contains("chalice") or low.contains("shatter") or low.contains("necrosis") or low.contains("burst") or low.contains("sigil"):
		return &"relic"
	return &"player"


func get_lines(filter: StringName = &"all") -> Array[String]:
	var out: Array[String] = []
	for e in _entries:
		if filter == &"all" or StringName(e.get("cat", &"player")) == filter:
			out.append(String(e.get("text", "")))
	return out


func get_formatted_text(filter: StringName = &"all") -> String:
	var lines := get_lines(filter)
	if lines.is_empty():
		if filter == &"all":
			return "No combat actions yet this battle."
		return "No %s entries yet this battle." % String(filter)
	return "\n".join(lines)
