class_name JsonStore
extends RefCounted

# Crash-safe JSON persistence using temp file -> flush -> backup -> atomic rename.


static func write_json_safe(path: String, payload: Dictionary) -> bool:
	var tmp_path := path + ".tmp"
	var bak_path := path + ".bak"
	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		push_warning("JsonStore: failed to open temp save file for writing: %s" % tmp_path)
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.flush()
	file.close()

	var abs_path := ProjectSettings.globalize_path(path)
	var abs_tmp := ProjectSettings.globalize_path(tmp_path)
	var abs_bak := ProjectSettings.globalize_path(bak_path)

	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(abs_path, abs_bak)

	var err := DirAccess.rename_absolute(abs_tmp, abs_path)
	if err != OK and FileAccess.file_exists(path):
		DirAccess.remove_absolute(abs_path)
		err = DirAccess.rename_absolute(abs_tmp, abs_path)
	if err != OK:
		push_warning("JsonStore: failed to rename temp save %s -> %s (err=%d)" % [tmp_path, path, err])
		return false
	return true


static func read_json_safe(path: String) -> Dictionary:
	var primary := _try_parse_json_dict(path)
	if not primary.is_empty():
		return primary
	var bak_path := path + ".bak"
	if FileAccess.file_exists(bak_path):
		var backup := _try_parse_json_dict(bak_path)
		if not backup.is_empty():
			push_warning("JsonStore: primary save at %s was missing/corrupt; restored from .bak backup" % path)
			return backup
	return {}


static func has_any_save(path: String) -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak")


static func clear_json_with_backup(path: String) -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		var p: String = path + suffix
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


static func _try_parse_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var text := file.get_as_text()
	file.close()
	if text.strip_edges().is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed as Dictionary
	return {}
